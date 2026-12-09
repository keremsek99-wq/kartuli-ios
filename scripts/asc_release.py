#!/usr/bin/env python3
"""Prepares an App Store version page from a JSON spec and, only if the spec says "submit": true,
submits it for review.

    asc_release.py <spec.json> [--dry-run]

For the version in the spec it:
  1. waits, if "afterVersionLive" is set, until that version is on sale (otherwise it changes nothing),
  2. creates the version if it does not exist yet (App Store Connect copies the previous version's text),
  3. per localization: sets What's New, applies line replacements and deletions to the description,
     and replaces the screenshots of the existing screenshot sets with the files of one folder,
  4. sets the review notes and picks the build,
  5. submits it for review when the spec has "submit": true.
A version that is already submitted or on sale is left alone. --dry-run only reads and prints.

Every replacement is checked before anything is written: if a line to replace or delete is not in a
description, it stops without changing anything.

Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64 and ASC_APP_ID from the environment.
Prints store text (public anyway) and identifiers, never a key, a token or review contact details.
"""
import base64
import hashlib
import json
import os
import sys
import tempfile
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asc_signing import Client, token  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Version states whose page can still be changed.
EDITABLE = {"PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}


def edit_description(text, replace, delete):
    """Returns (new text, problems). Replacements match text inside one line; deletions match whole lines."""
    lines = [line.rstrip() for line in text.replace("\r\n", "\n").split("\n")]
    problems = []
    for old, new in replace:
        # The old text may be a whole line or one sentence of a paragraph line.
        hits = [i for i, line in enumerate(lines) if old in line]
        if len(hits) != 1 or lines[hits[0]].count(old) != 1:
            problems.append(f"replace: found {len(hits)}x: {old!r}")
            continue
        lines[hits[0]] = lines[hits[0]].replace(old, new)
    for old in delete:
        hits = [i for i, line in enumerate(lines) if line == old]
        if len(hits) != 1:
            problems.append(f"delete: found {len(hits)}x: {old!r}")
            continue
        index = hits[0]
        del lines[index]
        if index > 0 and lines[index - 1] == "" and (index == len(lines) or lines[index] == ""):
            del lines[index - 1]
    return "\n".join(lines).strip(), problems


def upload_screenshot(client, set_id, path):
    data = open(path, "rb").read()
    created = client.call("POST", "/appScreenshots", {"data": {
        "type": "appScreenshots",
        "attributes": {"fileName": os.path.basename(path), "fileSize": len(data)},
        "relationships": {"appScreenshotSet": {"data": {"type": "appScreenshotSets", "id": set_id}}},
    }})["data"]
    for op in created["attributes"]["uploadOperations"]:
        part = data[op["offset"]:op["offset"] + op["length"]]
        request = urllib.request.Request(op["url"], data=part, method=op["method"])
        for header in op.get("requestHeaders") or []:
            request.add_header(header["name"], header["value"])
        with urllib.request.urlopen(request, timeout=120) as response:
            response.read()
    client.call("PATCH", f"/appScreenshots/{created['id']}", {"data": {
        "type": "appScreenshots", "id": created["id"],
        "attributes": {"uploaded": True, "sourceFileChecksum": hashlib.md5(data).hexdigest()},
    }})
    return created["id"]


def wait_processed(client, ids):
    """Upload processing is asynchronous; report any screenshot Apple rejects."""
    for _ in range(40):
        states = {}
        for shot_id in ids:
            attrs = client.call("GET", f"/appScreenshots/{shot_id}")["data"]["attributes"]
            states[shot_id] = (attrs.get("assetDeliveryState") or {}).get("state")
        if all(state in ("COMPLETE", "FAILED") for state in states.values()):
            failed = [i for i, s in states.items() if s == "FAILED"]
            return failed
        time.sleep(5)
    return [i for i, s in states.items() if s != "COMPLETE"]


def main():
    spec_path = sys.argv[1]
    dry = "--dry-run" in sys.argv
    spec = json.load(open(spec_path, encoding="utf-8"))
    app_id = os.environ["ASC_APP_ID"]
    with tempfile.TemporaryDirectory() as tmp:
        key_path = os.path.join(tmp, "key.p8")
        with open(key_path, "wb") as handle:
            handle.write(base64.b64decode(os.environ["ASC_KEY_P8_BASE64"]))
        run(spec, dry, app_id, FreshClient(key_path))


class FreshClient(Client):
    """A token lasts about 16 minutes; uploading every screenshot can take longer."""

    def __init__(self, key_path):
        super().__init__(None)
        self.key_path, self.made = key_path, 0.0

    def call(self, method, path, body=None):
        if time.time() - self.made > 600:
            self.jwt, self.made = token(self.key_path), time.time()
        return super().call(method, path, body)


def run(spec, dry, app_id, client):
    versions = client.all(f"/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=50")
    by_string = {v["attributes"]["versionString"]: v for v in versions}
    for v in versions[:6]:
        print(f"version {v['attributes']['versionString']}: {v['attributes']['appStoreState']}")
    live = spec.get("afterVersionLive")
    if live:
        state = by_string[live]["attributes"]["appStoreState"] if live in by_string else "missing"
        if state != "READY_FOR_SALE":
            if not dry:
                print(f"\nNothing changed: {spec['version']} waits until {live} is on sale (now {state}).")
                return
            print(f"(dry run goes on although {live} is {state}; a real run would wait)")
    source = by_string[spec["copyFrom"]]
    target = by_string.get(spec["version"])
    if target and target["attributes"]["appStoreState"] not in EDITABLE:
        print(f"\nNothing changed: {spec['version']} is already {target['attributes']['appStoreState']}.")
        return

    source_locs = {l["attributes"]["locale"]: l for l in client.all(f"/appStoreVersions/{source['id']}/appStoreVersionLocalizations")}
    print("localizations:", ", ".join(sorted(source_locs)))

    # Check every edit against the text that the new version starts from.
    target_locs = {}
    if target:
        target_locs = {l["attributes"]["locale"]: l for l in client.all(f"/appStoreVersions/{target['id']}/appStoreVersionLocalizations")}
    problems, plans = [], {}
    for locale, loc_spec in spec["localizations"].items():
        base = (target_locs.get(locale) or source_locs.get(locale))
        if base is None:
            problems.append(f"{locale}: no such localization")
            continue
        current = base["attributes"].get("description") or ""
        new_text, found = edit_description(current, loc_spec.get("replace", []), loc_spec.get("delete", []))
        problems += [f"{locale}: {p}" for p in found]
        if len(new_text) > 4000 or len(loc_spec["whatsNew"]) > 4000:
            problems.append(f"{locale}: text longer than 4000")
        folder = os.path.join(ROOT, "AppStore", "screenshots", loc_spec["screenshots"])
        files = sorted(os.path.join(folder, f) for f in os.listdir(folder) if f.endswith(".png"))
        plans[locale] = (new_text, files)
        print(f"\n== {locale}: description {len(current)} -> {len(new_text)} chars, "
              f"{len(loc_spec.get('replace', []))} replaced, {len(loc_spec.get('delete', []))} deleted, "
              f"{len(files)} screenshots from {loc_spec['screenshots']}/")
        if loc_spec.get("show"):
            print(current)
    if problems:
        print("\nNot changed, because:\n  " + "\n  ".join(problems))
        sys.exit(1)
    if dry:
        sets = client.all(f"/appStoreVersionLocalizations/{source_locs['en-US']['id']}/appScreenshotSets")
        for s in sets:
            shots = client.all(f"/appScreenshotSets/{s['id']}/appScreenshots")
            print(f"en-US {spec['copyFrom']} set {s['attributes']['screenshotDisplayType']}: {len(shots)} screenshots")
        builds = client.all(f"/builds?filter[app]={app_id}&filter[version]={spec['build']}"
                            f"&filter[preReleaseVersion.version]={spec['version']}")
        print(f"build {spec['build']} for {spec['version']}: "
              + (builds[0]["attributes"].get("processingState") if len(builds) == 1 else f"found {len(builds)}"))
        if spec.get("submit"):
            print("would submit for review after preparing the page")
        print("\nDry run: all edits apply. Nothing was changed.")
        return

    if target is None:
        target = client.call("POST", "/appStoreVersions", {"data": {
            "type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": spec["version"],
                           "releaseType": source["attributes"].get("releaseType") or "AFTER_APPROVAL"},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}},
        }})["data"]
        print(f"\nCreated version {spec['version']}.")
        time.sleep(5)
        target_locs = {l["attributes"]["locale"]: l for l in client.all(f"/appStoreVersions/{target['id']}/appStoreVersionLocalizations")}

    display = spec["screenshotDisplayType"]
    for locale, loc_spec in spec["localizations"].items():
        new_text, files = plans[locale]
        loc = target_locs.get(locale)
        src = source_locs[locale]["attributes"]
        attrs = {"description": new_text, "whatsNew": loc_spec["whatsNew"]}
        for field in ("keywords", "promotionalText", "marketingUrl", "supportUrl"):
            if src.get(field) and not (loc and loc["attributes"].get(field)):
                attrs[field] = src[field]
        if loc is None:
            loc = client.call("POST", "/appStoreVersionLocalizations", {"data": {
                "type": "appStoreVersionLocalizations", "attributes": {"locale": locale, **attrs},
                "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": target["id"]}}},
            }})["data"]
        else:
            client.call("PATCH", f"/appStoreVersionLocalizations/{loc['id']}", {"data": {
                "type": "appStoreVersionLocalizations", "id": loc["id"], "attributes": attrs}})
        print(f"{locale}: text set")

        sets = {s["attributes"]["screenshotDisplayType"]: s for s in client.all(f"/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets")}
        shot_set = sets.get(display)
        if shot_set is None:
            shot_set = client.call("POST", "/appScreenshotSets", {"data": {
                "type": "appScreenshotSets", "attributes": {"screenshotDisplayType": display},
                "relationships": {"appStoreVersionLocalization": {"data": {"type": "appStoreVersionLocalizations", "id": loc["id"]}}},
            }})["data"]
        for old in client.all(f"/appScreenshotSets/{shot_set['id']}/appScreenshots"):
            client.call("DELETE", f"/appScreenshots/{old['id']}")
        ids = [upload_screenshot(client, shot_set["id"], path) for path in files]
        failed = wait_processed(client, ids)
        client.call("PATCH", f"/appScreenshotSets/{shot_set['id']}/relationships/appScreenshots",
                    {"data": [{"type": "appScreenshots", "id": i} for i in ids]})
        print(f"{locale}: {len(ids)} screenshots uploaded to {display}" + (f", NOT PROCESSED: {len(failed)}" if failed else ""))

    detail = client.call("GET", f"/appStoreVersions/{target['id']}/appStoreReviewDetail").get("data")
    if detail:
        client.call("PATCH", f"/appStoreReviewDetails/{detail['id']}", {"data": {
            "type": "appStoreReviewDetails", "id": detail["id"], "attributes": {"notes": spec["reviewNotes"]}}})
    else:
        old = client.call("GET", f"/appStoreVersions/{source['id']}/appStoreReviewDetail").get("data") or {"attributes": {}}
        keep = {k: v for k, v in old["attributes"].items() if v is not None and k != "notes"}
        client.call("POST", "/appStoreReviewDetails", {"data": {
            "type": "appStoreReviewDetails", "attributes": {**keep, "notes": spec["reviewNotes"]},
            "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": target["id"]}}}}})
    print("review notes set")

    builds = client.all(f"/builds?filter[app]={app_id}&filter[version]={spec['build']}"
                        f"&filter[preReleaseVersion.version]={spec['version']}")
    if len(builds) != 1:
        raise SystemExit(f"build {spec['build']}: found {len(builds)}")
    if builds[0]["attributes"].get("processingState") != "VALID":
        raise SystemExit(f"build {spec['build']}: {builds[0]['attributes'].get('processingState')}")
    client.call("PATCH", f"/appStoreVersions/{target['id']}/relationships/build",
                {"data": {"type": "builds", "id": builds[0]["id"]}})
    print(f"build {spec['build']} selected")
    if not spec.get("submit"):
        print(f"\nVersion {spec['version']} is prepared and NOT submitted for review.")
        return
    submit(client, app_id, target["id"])
    state = client.call("GET", f"/appStoreVersions/{target['id']}")["data"]["attributes"]["appStoreState"]
    print(f"\nVersion {spec['version']} submitted for review: {state}")


def submit(client, app_id, version_id):
    """Adds the version to the app's draft review submission (made if there is none) and submits it."""
    open_ones = client.all(f"/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS"
                           "&filter[state]=READY_FOR_REVIEW,WAITING_FOR_REVIEW,IN_REVIEW,UNRESOLVED_ISSUES")
    busy = [r for r in open_ones if r["attributes"]["state"] != "READY_FOR_REVIEW"]
    if busy:
        raise SystemExit(f"Not submitted: another submission is {busy[0]['attributes']['state']}.")
    if open_ones:
        submission = open_ones[0]
    else:
        submission = client.call("POST", "/reviewSubmissions", {"data": {
            "type": "reviewSubmissions", "attributes": {"platform": "IOS"},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})["data"]
    items = client.call("GET", f"/reviewSubmissions/{submission['id']}/items?include=appStoreVersion")
    listed = {((i.get("relationships", {}).get("appStoreVersion") or {}).get("data") or {}).get("id")
              for i in items.get("data", [])}
    if version_id not in listed:
        client.call("POST", "/reviewSubmissionItems", {"data": {
            "type": "reviewSubmissionItems",
            "relationships": {
                "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": submission["id"]}},
                "appStoreVersion": {"data": {"type": "appStoreVersions", "id": version_id}}}}})
    client.call("PATCH", f"/reviewSubmissions/{submission['id']}", {"data": {
        "type": "reviewSubmissions", "id": submission["id"], "attributes": {"submitted": True}}})


if __name__ == "__main__":
    main()
