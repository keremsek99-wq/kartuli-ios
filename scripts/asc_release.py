#!/usr/bin/env python3
"""Prepares an App Store version page from a JSON spec and, only if the spec says "submit": true,
submits it for review.

    asc_release.py <spec.json> [--dry-run]
    asc_release.py --status      (reads where the app stands: versions, review, events, builds)

For the version in the spec it:
  1. waits, if "afterVersionLive" is set, until that version is on sale (otherwise it changes nothing),
  2. creates the version if it does not exist yet (App Store Connect copies the previous version's text);
     with "takeOver": "1.0.7" an unreleased version (say, a rejected one) is renamed to this version instead,
     keeping its page,
  3. per localization: sets What's New, applies line replacements and deletions to the description,
     and replaces the screenshots of the existing screenshot sets with the files of one folder,
  4. sets the review notes and picks the build,
  5. for a localization the app does not have yet ("newFrom": "en-US"), copies that locale's text, name and
     subtitle; "keywords" in a localization sets them instead of copying (checked against the name, subtitle
     and the keywords of the other localizations the same storefronts index), and a whole "description"
     replaces the copied text,
  6. creates or updates the In-App Event in "event" (texts, images, schedule for every territory the app is in),
  7. sets "name" and "subtitle" of a localization on the app info that goes with the new version,
     and with "rename" ({"from": "Kartuli", "to": "Kvi", "keep": ["Kartuli Full"]}) changes that word
     in every description and promotional text, leaving the "keep" phrases alone,
  8. submits the version, and the event with it, when the spec has "submit": true.
A version that is already submitted or on sale is left alone. --dry-run only reads and prints.

Every replacement is checked before anything is written: if a line to replace or delete is not in a
description, it stops without changing anything.

Reads ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8_BASE64 and ASC_APP_ID from the environment.
Prints store text (public anyway) and identifiers, never a key, a token or review contact details.
"""
import base64
import datetime
import hashlib
import json
import os
import re
import sys
import tempfile
import time
import urllib.request

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asc_signing import Client, token  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Version states whose page can still be changed.
EDITABLE = {"PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY"}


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


def rename_text(text, rule):
    """Returns (text, count): the brand word replaced as a whole word, the phrases in "keep" untouched."""
    if not rule or not text:
        return text, 0
    kept = {}
    for i, phrase in enumerate(rule.get("keep", [])):
        mark = f"\u0000{i}\u0000"
        kept[mark] = phrase
        text = text.replace(phrase, mark)
    text, count = re.subn(rf"\b{re.escape(rule['from'])}\b", rule["to"], text)
    for mark, phrase in kept.items():
        text = text.replace(mark, phrase)
    return text, count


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
    only_status = "--status" in sys.argv
    dry = "--dry-run" in sys.argv
    spec = None if only_status else json.load(open(sys.argv[1], encoding="utf-8"))
    app_id = os.environ["ASC_APP_ID"]
    with tempfile.TemporaryDirectory() as tmp:
        key_path = os.path.join(tmp, "key.p8")
        with open(key_path, "wb") as handle:
            handle.write(base64.b64decode(os.environ["ASC_KEY_P8_BASE64"]))
        if only_status:
            status(app_id, FreshClient(key_path))
        else:
            run(spec, dry, app_id, FreshClient(key_path))


def status(app_id, client):
    """Prints where the app stands on App Store Connect. Reads only: no PATCH, POST or DELETE."""
    app = client.call("GET", f"/apps/{app_id}?fields[apps]=name,bundleId")["data"]["attributes"]
    print(f"app: {app.get('name')} ({app.get('bundleId')})")
    for v in client.all(f"/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=50")[:5]:
        a = v["attributes"]
        build = client.call("GET", f"/appStoreVersions/{v['id']}/build").get("data")
        print(f"version {a['versionString']}: {a['appStoreState']}, release {a.get('releaseType')}, "
              f"build {build['attributes']['version'] if build else 'none'}, created {(a.get('createdDate') or '')[:10]}")
    subs = client.all(f"/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS&limit=50")
    open_states = {"READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW", "UNRESOLVED_ISSUES"}
    open_subs = [s for s in subs if s["attributes"]["state"] in open_states]
    print(f"review submissions: {len(subs)} in total, open: "
          + (", ".join(f"{s['id']} {s['attributes']['state']}" for s in open_subs) or "none"))
    for e in client.all(f"/apps/{app_id}/appEvents?limit=50"):
        a = e["attributes"]
        when = (a.get("territorySchedules") or [{}])[0]
        print(f"event {a['referenceName']}: {a['eventState']}, publish {when.get('publishStart')}, "
              f"runs {when.get('eventStart')} to {when.get('eventEnd')}")
    builds = client.call("GET", f"/builds?filter[app]={app_id}&sort=-uploadedDate&limit=5&include=preReleaseVersion")
    trains = {p["id"]: p["attributes"]["version"] for p in builds.get("included", []) if p["type"] == "preReleaseVersions"}
    for b in builds["data"]:
        train = trains.get(((b.get("relationships") or {}).get("preReleaseVersion") or {}).get("data", {}).get("id"))
        print(f"build {train} ({b['attributes']['version']}): {b['attributes']['processingState']}, "
              f"uploaded {(b['attributes'].get('uploadedDate') or '')[:16]}")
    print("\nStatus only: nothing was changed.")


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
    take_over = by_string.get(spec.get("takeOver")) if spec.get("takeOver") else None
    if target is None and take_over is not None:
        # An unreleased version (e.g. a rejected one) becomes this version: same page, new number.
        old, state = take_over["attributes"]["versionString"], take_over["attributes"]["appStoreState"]
        if state not in EDITABLE:
            print(f"\nNothing changed: {old} is {state} and cannot become {spec['version']}.")
            return
        if dry:
            print(f"(would rename version {old} ({state}) to {spec['version']} and prepare it)")
        else:
            client.call("PATCH", f"/appStoreVersions/{take_over['id']}", {"data": {
                "type": "appStoreVersions", "id": take_over["id"], "attributes": {"versionString": spec["version"]}}})
            print(f"\nRenamed version {old} to {spec['version']}.")
        target = take_over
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
        new_from = loc_spec.get("newFrom")
        base = target_locs.get(locale) or source_locs.get(locale) or (source_locs.get(new_from) if new_from else None)
        if base is None:
            problems.append(f"{locale}: no such localization")
            continue
        if "keywords" in loc_spec and len(loc_spec["keywords"]) > 100:
            problems.append(f"{locale}: keywords longer than 100")
        current = base["attributes"].get("description") or ""
        # A whole "description" (a new language's own text) takes the place of the copied one.
        new_text, found = edit_description(loc_spec.get("description", current), loc_spec.get("replace", []), loc_spec.get("delete", []))
        problems += [f"{locale}: {p}" for p in found]
        new_text, renamed = rename_text(new_text, spec.get("rename"))
        for field, limit in (("name", 30), ("subtitle", 30)):
            if len(loc_spec.get(field, "")) > limit:
                problems.append(f"{locale}: {field} longer than {limit}")
        if len(new_text) > 4000 or len(loc_spec["whatsNew"]) > 4000:
            problems.append(f"{locale}: text longer than 4000")
        folder = os.path.join(ROOT, "AppStore", "screenshots", loc_spec["screenshots"])
        files = sorted(os.path.join(folder, f) for f in os.listdir(folder) if f.endswith(".png"))
        plans[locale] = (new_text, files)
        print(f"\n== {locale}: description {len(current)} -> {len(new_text)} chars, "
              f"{len(loc_spec.get('replace', []))} replaced, {len(loc_spec.get('delete', []))} deleted, "
              f"{renamed} renamed, {len(files)} screenshots from {loc_spec['screenshots']}/")
        if "name" in loc_spec or "subtitle" in loc_spec:
            print(f"   name {loc_spec.get('name')!r} / subtitle {loc_spec.get('subtitle')!r}")
        if loc_spec.get("show"):
            print(current)
    problems += keyword_overlap(client, app_id, spec, source_locs)
    if spec.get("event"):
        problems += event_problems(spec["event"])
    if problems:
        print("\nNot changed, because:\n  " + "\n  ".join(problems))
        sys.exit(1)
    if dry:
        if spec.get("event"):
            events = client.all(f"/apps/{app_id}/appEvents?limit=50")
            print("events:", ", ".join(f"{e['attributes']['referenceName']} ({e['attributes']['eventState']})" for e in events) or "none")
            for e in events:
                if e["attributes"]["referenceName"] != spec["event"]["referenceName"]:
                    continue
                for l in client.all(f"/appEvents/{e['id']}/localizations"):
                    shots_ = client.all(f"/appEventLocalizations/{l['id']}/appEventScreenshots")
                    print(f"  event {l['attributes']['locale']}: " + ", ".join(
                        f"{x['attributes'].get('appEventAssetType')} {(x['attributes'].get('assetDeliveryState') or {}).get('state')}"
                        f" {(x['attributes'].get('assetDeliveryState') or {}).get('errors') or ''}" for x in shots_))
        for info in client.all(f"/apps/{app_id}/appInfos"):
            state = info["attributes"].get("state") or info["attributes"].get("appStoreState")
            for l in client.all(f"/appInfos/{info['id']}/appInfoLocalizations"):
                if l["attributes"]["locale"] in ("en-US", "fr-FR", "pt-BR"):
                    print(f"app info {state} {l['attributes']['locale']}: {l['attributes'].get('name')!r} / {l['attributes'].get('subtitle')!r}")
        if target:
            subs = client.all(f"/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS"
                              "&filter[state]=READY_FOR_REVIEW,WAITING_FOR_REVIEW,IN_REVIEW,UNRESOLVED_ISSUES")
            print("open review submissions:", ", ".join(r["attributes"]["state"] for r in subs) or "none")
            print(f"event territories: {len(available_territories(client, app_id))}")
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
        src = (source_locs.get(locale) or source_locs[loc_spec["newFrom"]])["attributes"]
        attrs = {"description": new_text, "whatsNew": loc_spec["whatsNew"]}
        for field in ("keywords", "promotionalText", "marketingUrl", "supportUrl"):
            if src.get(field) and not (loc and loc["attributes"].get(field)):
                attrs[field] = src[field]
        if "keywords" in loc_spec:
            attrs["keywords"] = loc_spec["keywords"]
        if spec.get("rename"):
            promo = attrs.get("promotionalText") or (loc["attributes"].get("promotionalText") if loc else None)
            if promo:
                attrs["promotionalText"] = rename_text(promo, spec["rename"])[0]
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
        existing = client.all(f"/appScreenshotSets/{shot_set['id']}/appScreenshots")
        if ([e["attributes"].get("fileName") for e in existing] == [os.path.basename(f) for f in files]
                and all((e["attributes"].get("assetDeliveryState") or {}).get("state") == "COMPLETE" for e in existing)):
            print(f"{locale}: screenshots already in place")
            continue
        for old in existing:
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
    new_locales = {l: s["newFrom"] for l, s in spec["localizations"].items() if s.get("newFrom")}
    if new_locales:
        ensure_app_info(client, app_id, new_locales)
    names = {l: {k: s[k] for k in ("name", "subtitle") if k in s} for l, s in spec["localizations"].items()
             if "name" in s or "subtitle" in s}
    if names:
        set_names(client, app_id, names)
    event_id = prepare_event(client, app_id, spec["event"]) if spec.get("event") else None
    if not spec.get("submit"):
        print(f"\nVersion {spec['version']} is prepared and NOT submitted for review.")
        return
    submit(client, app_id, target["id"], event_id)
    state = client.call("GET", f"/appStoreVersions/{target['id']}")["data"]["attributes"]["appStoreState"]
    print(f"\nVersion {spec['version']} submitted for review: {state}")


def submit(client, app_id, version_id, event_id=None):
    """Adds the version (and the event) to the app's draft review submission (made if there is none) and submits it."""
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
    items = client.call("GET", f"/reviewSubmissions/{submission['id']}/items?include=appStoreVersion,appEvent")
    listed = set()
    for item in items.get("data", []):
        for kind in ("appStoreVersion", "appEvent"):
            listed.add(((item.get("relationships", {}).get(kind) or {}).get("data") or {}).get("id"))
    for kind, plural, item_id in (("appStoreVersion", "appStoreVersions", version_id), ("appEvent", "appEvents", event_id)):
        if item_id and item_id not in listed:
            client.call("POST", "/reviewSubmissionItems", {"data": {
                "type": "reviewSubmissionItems",
                "relationships": {
                    "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": submission["id"]}},
                    kind: {"data": {"type": plural, "id": item_id}}}}})
    client.call("PATCH", f"/reviewSubmissions/{submission['id']}", {"data": {
        "type": "reviewSubmissions", "id": submission["id"], "attributes": {"submitted": True}}})


# ---------- keywords and new localizations ----------

def words(text):
    return {w for w in re.split(r"[^\w]+", (text or "").lower()) if w}


def keyword_overlap(client, app_id, spec, source_locs):
    """New keywords must not repeat the name, the subtitle or another indexed localization's keywords."""
    new = {l: s["keywords"] for l, s in spec["localizations"].items() if "keywords" in s}
    if not new:
        return []
    infos = client.all(f"/apps/{app_id}/appInfos")
    live = next((i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState"))
                 in ("READY_FOR_DISTRIBUTION", "READY_FOR_SALE")), infos[0])
    info_locs = {l["attributes"]["locale"]: l["attributes"] for l in client.all(f"/appInfos/{live['id']}/appInfoLocalizations")}
    en = dict(info_locs.get("en-US", {}))
    # A spec that renames the app is checked against the new name and subtitle, not the live ones.
    en.update({k: v for k, v in spec["localizations"].get("en-US", {}).items() if k in ("name", "subtitle")})
    print(f"en-US name: {en.get('name')!r}, subtitle: {en.get('subtitle')!r}")
    guarded = {"name/subtitle": words(en.get("name")) | words(en.get("subtitle"))}
    for locale in spec.get("keywordGuard", ["en-US"]):
        if locale in new:
            continue  # its keywords are being replaced; the new ones are checked below
        kw = (source_locs.get(locale) or {"attributes": {}})["attributes"].get("keywords") or ""
        print(f"{locale} keywords ({len(kw)}): {kw}")
        guarded[f"{locale} keywords"] = words(kw)
    problems = []
    for locale, kw in new.items():
        mine = words(kw)
        print(f"{locale} keywords ({len(kw)}): {kw}")
        others = dict(guarded, **{f"{l} keywords": words(k) for l, k in new.items() if l != locale})
        for where, taken in others.items():
            if mine & taken:
                problems.append(f"{locale}: keywords repeat {where}: {', '.join(sorted(mine & taken))}")
    return problems


def set_names(client, app_id, names):
    """Name and subtitle live on the app info; only the one in preparation with the new version can change."""
    infos = client.all(f"/apps/{app_id}/appInfos")
    editable = [i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState"))
                in ("PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED")]
    if not editable:
        raise SystemExit("no editable app info for the new names")
    info = editable[0]
    locs = {l["attributes"]["locale"]: l for l in client.all(f"/appInfos/{info['id']}/appInfoLocalizations")}
    for locale, attrs in names.items():
        if locale not in locs:
            raise SystemExit(f"{locale}: no app info localization to rename")
        client.call("PATCH", f"/appInfoLocalizations/{locs[locale]['id']}", {"data": {
            "type": "appInfoLocalizations", "id": locs[locale]["id"], "attributes": attrs}})
        print(f"{locale}: name {attrs.get('name')!r}, subtitle {attrs.get('subtitle')!r}")


def ensure_app_info(client, app_id, new_locales):
    """Name and subtitle live on the app info, not the version: copy them for each new localization."""
    infos = client.all(f"/apps/{app_id}/appInfos")
    editable = [i for i in infos if (i["attributes"].get("state") or i["attributes"].get("appStoreState"))
                in ("PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED")]
    if not editable:
        raise SystemExit("no editable app info for the new localizations")
    info = editable[0]
    locs = {l["attributes"]["locale"]: l for l in client.all(f"/appInfos/{info['id']}/appInfoLocalizations")}
    for locale, new_from in new_locales.items():
        src = locs[new_from]["attributes"]
        attrs = {k: src[k] for k in ("name", "subtitle", "privacyPolicyUrl", "privacyChoicesUrl", "privacyPolicyText") if src.get(k)}
        if locale in locs:
            have = locs[locale]["attributes"]
            missing = {k: v for k, v in attrs.items() if not have.get(k)}
            if missing:
                client.call("PATCH", f"/appInfoLocalizations/{locs[locale]['id']}", {"data": {
                    "type": "appInfoLocalizations", "id": locs[locale]["id"], "attributes": missing}})
            print(f"{locale}: app info there; filled {', '.join(missing) or 'nothing'} from {new_from}")
            continue
        client.call("POST", "/appInfoLocalizations", {"data": {
            "type": "appInfoLocalizations", "attributes": {"locale": locale, **attrs},
            "relationships": {"appInfo": {"data": {"type": "appInfos", "id": info["id"]}}}}})
        print(f"{locale}: name and subtitle copied from {new_from}")


# ---------- In-App Event ----------

EVENT_LIMITS = {"name": 30, "shortDescription": 50, "longDescription": 120}
EVENT_IMAGES = {"EVENT_CARD": (1920, 1080), "EVENT_DETAILS_PAGE": (1080, 1920)}


def png_size(path):
    with open(path, "rb") as handle:
        head = handle.read(24)
    return int.from_bytes(head[16:20], "big"), int.from_bytes(head[20:24], "big")


def stamp(text):
    return datetime.datetime.fromisoformat(text.replace("Z", "+00:00"))


def event_problems(ev):
    problems = []
    for locale, texts in ev["localizations"].items():
        for field, limit in EVENT_LIMITS.items():
            if not texts.get(field) or len(texts[field]) > limit:
                problems.append(f"event {locale}: {field} missing or longer than {limit}")
    for kind, size in EVENT_IMAGES.items():
        path = os.path.join(ROOT, ev["images"][kind])
        if png_size(path) != size:
            problems.append(f"event image {kind}: {png_size(path)}, needs {size}")
    publish, start, end = stamp(ev["publishStart"]), stamp(ev["eventStart"]), stamp(ev["eventEnd"])
    if not publish <= start < end:
        problems.append("event: dates out of order")
    if start - publish > datetime.timedelta(days=14):
        problems.append("event: published more than 14 days before it starts")
    if end - start > datetime.timedelta(days=31):
        problems.append("event: longer than 31 days")
    print(f"event: {len(ev['localizations'])} localizations, publish {ev['publishStart']}, "
          f"runs {ev['eventStart']} to {ev['eventEnd']}, {ev['purchaseRequirement']}")
    return problems


def available_territories(client, app_id):
    availability = client.call("GET", f"/apps/{app_id}/appAvailabilityV2")["data"]["id"]
    rows = client.all(f"/v2/appAvailabilities/{availability}/territoryAvailabilities?include=territory&limit=200")
    return sorted(r["relationships"]["territory"]["data"]["id"] for r in rows if r["attributes"].get("available"))


def upload_event_image(client, loc_id, kind, path):
    data = open(path, "rb").read()
    created = client.call("POST", "/appEventScreenshots", {"data": {
        "type": "appEventScreenshots",
        "attributes": {"fileName": os.path.basename(path), "fileSize": len(data), "appEventAssetType": kind},
        "relationships": {"appEventLocalization": {"data": {"type": "appEventLocalizations", "id": loc_id}}},
    }})["data"]
    for op in created["attributes"]["uploadOperations"]:
        part = data[op["offset"]:op["offset"] + op["length"]]
        request = urllib.request.Request(op["url"], data=part, method=op["method"])
        for header in op.get("requestHeaders") or []:
            request.add_header(header["name"], header["value"])
        with urllib.request.urlopen(request, timeout=120) as response:
            response.read()
    client.call("PATCH", f"/appEventScreenshots/{created['id']}", {"data": {
        "type": "appEventScreenshots", "id": created["id"], "attributes": {"uploaded": True}}})
    return created["id"]


def prepare_event(client, app_id, ev):
    """Creates the event (or updates it while still a draft); returns its id if it still needs review."""
    events = client.all(f"/apps/{app_id}/appEvents?limit=50")
    event = next((e for e in events if e["attributes"]["referenceName"] == ev["referenceName"]), None)
    if event and event["attributes"]["eventState"] not in ("DRAFT", "READY_FOR_REVIEW", "REJECTED"):
        print(f"event already {event['attributes']['eventState']}: left as it is")
        return None
    territories = available_territories(client, app_id)
    attrs = {"badge": ev["badge"], "purchaseRequirement": ev["purchaseRequirement"],
             "primaryLocale": ev["primaryLocale"], "priority": ev["priority"], "purpose": ev["purpose"],
             "territorySchedules": [{"territories": territories, "publishStart": ev["publishStart"],
                                     "eventStart": ev["eventStart"], "eventEnd": ev["eventEnd"]}]}
    if ev.get("deepLink"):
        attrs["deepLink"] = ev["deepLink"]
    if event is None:
        event = client.call("POST", "/appEvents", {"data": {
            "type": "appEvents", "attributes": {"referenceName": ev["referenceName"], **attrs},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})["data"]
        print(f"event created for {len(territories)} territories")
    else:
        client.call("PATCH", f"/appEvents/{event['id']}", {"data": {"type": "appEvents", "id": event["id"], "attributes": attrs}})
        print(f"event updated for {len(territories)} territories")
    locs = {l["attributes"]["locale"]: l for l in client.all(f"/appEvents/{event['id']}/localizations")}
    waiting, states = [], {}
    for locale, texts in ev["localizations"].items():
        texts = {k: texts[k] for k in EVENT_LIMITS}
        loc = locs.get(locale)
        if loc is None:
            loc = client.call("POST", "/appEventLocalizations", {"data": {
                "type": "appEventLocalizations", "attributes": {"locale": locale, **texts},
                "relationships": {"appEvent": {"data": {"type": "appEvents", "id": event["id"]}}}}})["data"]
        else:
            client.call("PATCH", f"/appEventLocalizations/{loc['id']}", {"data": {
                "type": "appEventLocalizations", "id": loc["id"], "attributes": texts}})
        have = client.all(f"/appEventLocalizations/{loc['id']}/appEventScreenshots")
        done = {h["attributes"].get("appEventAssetType") for h in have
                if (h["attributes"].get("assetDeliveryState") or {}).get("state") == "COMPLETE"}
        if done >= set(ev["images"]) and len(have) == len(ev["images"]):
            print(f"event {locale}: text set, images already in place")
            continue
        for old in have:
            client.call("DELETE", f"/appEventScreenshots/{old['id']}")
        ids = [upload_event_image(client, loc["id"], kind, os.path.join(ROOT, path)) for kind, path in ev["images"].items()]
        waiting.extend(ids)
        print(f"event {locale}: text set, {len(ids)} images uploaded")
    for _ in range(60):
        states = {i: (client.call("GET", f"/appEventScreenshots/{i}")["data"]["attributes"].get("assetDeliveryState") or {}).get("state")
                  for i in waiting}
        if all(state in ("COMPLETE", "FAILED") for state in states.values()):
            break
        time.sleep(10)
    if any(state != "COMPLETE" for state in states.values()):
        raise SystemExit(f"event images not processed: {sorted(set(states.values()))}")
    state = client.call("GET", f"/appEvents/{event['id']}")["data"]["attributes"]["eventState"]
    print(f"event images processed; event is {state}")
    return event["id"]


if __name__ == "__main__":
    main()
