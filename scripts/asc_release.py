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


def read_kvi(app_id,client):
    if os.environ.get("GITHUB_REF_NAME") != "asc/release-1.0.10-dry":
        raise SystemExit("Read-only check requires the Kvi preflight branch")
    info = client.call("GET", f"/apps/{app_id}?fields[apps]=bundleId")["data"]
    if info["attributes"]["bundleId"] != "com.keremsekerci.kartuli":
        raise SystemExit("Unexpected bundle")
    versions = client.all(f"/apps/{app_id}/appStoreVersions?filter[platform]=IOS&limit=50")
    for v in versions[:4]:
        a = v["attributes"]
        print("KVI version",a["versionString"],a["appStoreState"],a.get("releaseType"))
        if a['versionString'] not in ("1.0.9","1.0.10"):continue
        locs = client.all(f"/appStoreVersions/{v['id']}/appStoreVersionLocalizations?limit=50")
        for loc in locs:
            attrs=loc['attributes']
            sets=client.all(f"/appStoreVersionLocalizations/{loc['id']}/appScreenshotSets")
            print('KVI locale',attrs['locale'],[x['attributes']['screenshotDisplayType'] for x in sets],
                  'mentions7',any('7' in (attrs.get(k) or '') for k in ['description','promotionalText']))
    review = client.all(f"/reviewSubmissions?filter[app]={app_id}&filter[platform]=IOS&filter[state]=READY_FOR_REVIEW,WAITING_FOR_REVIEW,IN_REVIEW,UNRESOLVED_ISSUES")
    print("KVI review", [s["attributes"]["state"] for s in review])
    builds = client.call("GET",f"/builds?filter[app]={app_id}&sort=-uploadedDate&limit=5&include=preReleaseVersion")
    pv={v['id']:v['attributes']['version'] for v in builds.get('included',[]) if v['type']=='preReleaseVersions'}
    for b in builds["data"]:
        print("KVI build",pv.get(b['relationships']['preReleaseVersion']['data']['id']),b['attributes']['version'],b['attributes']['processingState'])
    print("KVI preflight complete; no Apple writes.")

def run(spec, dry, app_id, client):
    if not dry or spec["submit"]:
        raise SystemExit("This branch is read only")
    read_kvi(app_id,client)
if __name__=="__main__":
    main()
