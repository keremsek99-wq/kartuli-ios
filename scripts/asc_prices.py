#!/usr/bin/env python3
"""Sets per-storefront prices for the in-app purchase from a JSON spec.

    asc_prices.py <spec.json> [--dry-run]

The spec names the base storefront and price (kept as it is) and the storefronts that get their own price.
Every other storefront keeps Apple's automatic price, worked out from the base price.
If "afterVersionLive" is set, nothing changes until that version is on sale. Running it again after the
prices are in place changes nothing. --dry-run only reads and prints.

Reads ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_P8_BASE64 from the environment.
"""
import base64
import json
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from asc_release import FreshClient  # noqa: E402


def price_point(client, iap, territory, wanted):
    """The price point whose customer price is closest to the wanted one (exact when Apple has it)."""
    points = client.all(f"/v2/inAppPurchases/{iap}/pricePoints?filter[territory]={territory}&limit=200")
    best = min(points, key=lambda p: abs(float(p["attributes"]["customerPrice"]) - float(wanted)))
    return best


def main():
    spec = json.load(open(sys.argv[1], encoding="utf-8"))
    dry = "--dry-run" in sys.argv
    with tempfile.TemporaryDirectory() as tmp:
        key_path = os.path.join(tmp, "key.p8")
        with open(key_path, "wb") as handle:
            handle.write(base64.b64decode(os.environ["ASC_KEY_P8_BASE64"]))
        run(spec, dry, FreshClient(key_path))


def run(spec, dry, client):
    iap = spec["iap"]
    live = spec.get("afterVersionLive")
    if live:
        app = os.environ["ASC_APP_ID"]
        versions = client.all(f"/apps/{app}/appStoreVersions?filter[platform]=IOS&filter[versionString]={live}")
        state = versions[0]["attributes"]["appStoreState"] if versions else "missing"
        print(f"version {live}: {state}")
        if state != "READY_FOR_SALE" and not dry:
            print(f"Nothing changed: prices wait until {live} is on sale.")
            return

    current = {}
    try:
        manual = client.call("GET", f"/v1/inAppPurchasePriceSchedules/{iap}/manualPrices"
                                    "?include=inAppPurchasePricePoint,territory&limit=200")
        points = {i["id"]: i for i in manual.get("included", []) if i["type"] == "inAppPurchasePricePoints"}
        for price in manual.get("data", []):
            rel = price["relationships"]
            territory = (rel.get("territory", {}).get("data") or {}).get("id")
            point = points.get((rel.get("inAppPurchasePricePoint", {}).get("data") or {}).get("id"))
            if territory and point and price["attributes"].get("endDate") is None:
                current[territory] = point["attributes"]["customerPrice"]
    except SystemExit as error:
        print(f"could not read current manual prices: {error}")
    print("current manual prices:", current or "none")

    base = spec["base"]
    wanted = {base["territory"]: base["price"], **spec["manual"]}
    chosen = {}
    for territory, price in wanted.items():
        point = price_point(client, iap, territory, price)
        attrs = point["attributes"]
        chosen[territory] = point
        note = "" if float(attrs["customerPrice"]) == float(price) else f" (closest to {price})"
        print(f"{territory}: {attrs['customerPrice']}{note}, proceeds {attrs['proceeds']}")

    if all(current.get(t) is not None and float(current[t]) == float(p["attributes"]["customerPrice"])
           for t, p in chosen.items()) and len(current) == len(chosen):
        print("Prices are already in place. Nothing changed.")
        return
    if dry:
        print("Dry run: nothing changed.")
        return

    included, refs = [], []
    for n, (territory, point) in enumerate(chosen.items()):
        ref = f"${{price{n}}}"
        refs.append({"type": "inAppPurchasePrices", "id": ref})
        included.append({"type": "inAppPurchasePrices", "id": ref, "attributes": {"startDate": None},
                         "relationships": {"inAppPurchasePricePoint": {"data": {"type": "inAppPurchasePricePoints", "id": point["id"]}}}})
    client.call("POST", "/v1/inAppPurchasePriceSchedules", {
        "data": {"type": "inAppPurchasePriceSchedules", "relationships": {
            "inAppPurchase": {"data": {"type": "inAppPurchases", "id": iap}},
            "baseTerritory": {"data": {"type": "territories", "id": base["territory"]}},
            "manualPrices": {"data": refs}}},
        "included": included})
    print("Prices set. Other storefronts keep Apple's automatic price from the base.")


if __name__ == "__main__":
    main()
