#!/usr/bin/env python3
"""Validate the offline geographic reference for Lvyu's journey map.

No third-party dependencies. Run from the lvyu-dev repository root:

    python design/maps/tools/validate_journey_map.py

This checks the reference files, not the Flutter runtime. It intentionally
rejects any distance/duration/route field in the geographic reference.
"""
from __future__ import annotations

import json
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
MAPS = ROOT / "design" / "maps"
GEO_FILE = MAPS / "lvyu-journey-map.geo.json"
BASE_FILE = MAPS / "malaysia-adm1-basemap.json"
DART_SOURCES = [
    ROOT / "lib" / "features" / "academy" / "academy_catalog.dart",
    ROOT / "lib" / "features" / "academy" / "academy_places.dart",
]
FORBIDDEN_KEYS = re.compile(r"(distance|duration|eta|traveltime|routekm|mileage|kilometre|kilometer)", re.I)
EXPECTED_ANCHORS = {
    "anchor.klia", "anchor.kl", "anchor.penang",
    "anchor.melaka", "anchor.kotakinabalu", "anchor.kuching",
}
EXPECTED_REGIONS = {
    "MY-01", "MY-02", "MY-03", "MY-04", "MY-05", "MY-06", "MY-07", "MY-08",
    "MY-09", "MY-10", "MY-11", "MY-12", "MY-13", "MY-14", "MY-15", "MY-16",
}
STATE_CODES = {
    "MY-01", "MY-02", "MY-03", "MY-04", "MY-05", "MY-06", "MY-07", "MY-08",
    "MY-09", "MY-10", "MY-11", "MY-12", "MY-13",
}
TERRITORY_CODES = {"MY-14", "MY-15", "MY-16"}

errors: list[str] = []
checks = 0


def check(condition: bool, message: str) -> None:
    global checks
    checks += 1
    if not condition:
        errors.append(message)


def load(path: Path) -> dict:
    with path.open("r", encoding="utf-8") as handle:
        return json.load(handle)


def project(geo: dict, lon: float, lat: float) -> tuple[float, float]:
    p = geo["projection"]
    w = geo["world"]["width"]
    h = geo["world"]["height"]
    x = (lon - p["lonMin"]) / (p["lonMax"] - p["lonMin"]) * w
    y = (p["latMax"] - lat) / (p["latMax"] - p["latMin"]) * h
    return x, y


def walk_forbidden_keys(value: object, path: str = "$") -> None:
    if isinstance(value, dict):
        for key, child in value.items():
            if FORBIDDEN_KEYS.search(str(key)):
                errors.append(f"forbidden distance/route-like key at {path}.{key}")
            walk_forbidden_keys(child, f"{path}.{key}")
    elif isinstance(value, list):
        for index, child in enumerate(value):
            walk_forbidden_keys(child, f"{path}[{index}]")


def source_nodes() -> dict[str, dict]:
    """Read only stable identifiers and literal display fields from Dart."""
    found: dict[str, dict] = {}
    for path in DART_SOURCES:
        text = path.read_text(encoding="utf-8")
        parts = re.split(r"const JourneyNode _\w+ = JourneyNode\(", text)[1:]
        for part in parts:
            block = part.split("\n);", 1)[0]
            node_id = re.search(r"\n\s*id: '([^']+)'", block)
            if not node_id:
                continue
            def field(name: str) -> str:
                match = re.search(r"\n\s*" + name + r": '([^']*)'", block)
                return match.group(1) if match else ""
            found[node_id.group(1)] = {
                "title": field("title"),
                "place": field("place"),
                "subtitle": field("subtitle"),
                "file": path.relative_to(ROOT).as_posix(),
            }
    return found


def validate_from_source(geo: dict) -> None:
    dart_nodes = source_nodes()
    stations = {station["nodeId"]: station for station in geo["stations"]}
    check(len(dart_nodes) == 13, f"expected 13 Dart JourneyNodes, parsed {len(dart_nodes)}")
    check(set(stations) == set(dart_nodes), "geo station IDs differ from Dart JourneyNode IDs")
    job_ids = [s["nodeId"] for s in geo["stations"] if s["track"] == "job"]
    place_ids = [s["nodeId"] for s in geo["stations"] if s["track"] == "place"]
    check(len(job_ids) == 8, f"expected 8 job stations, got {len(job_ids)}")
    check(len(place_ids) == 5, f"expected 5 place stations, got {len(place_ids)}")
    check(geo["curriculum"]["jobOrder"] == job_ids, "jobOrder does not cover job stations in declared order")
    check(geo["curriculum"]["placeOrder"] == place_ids, "placeOrder does not cover place stations in declared order")
    for node_id, node in dart_nodes.items():
        station = stations.get(node_id)
        if station is None:
            continue
        check(station["sourcePlaceLabel"] == node["place"],
              f"{node_id}: sourcePlaceLabel '{station['sourcePlaceLabel']}' != Dart place '{node['place']}'")
    # This is a known, deliberately documented correction rather than a silent mismatch.
    kl = stations.get("place.kl", {})
    check(kl.get("sourcePlaceLabel") == "吉隆坡联邦直辖区" and kl.get("mapPlaceLabelZh") == "吉隆坡联邦直辖区",
          "place.kl source and map labels must both use the corrected Federal Territory label")
    pickup = stations.get("job.pickup", {})
    check(pickup.get("anchorId") == "anchor.klia", "job.pickup must be anchored at KLIA, not central Kuala Lumpur")
    for node_id, expected_anchor in {
        "place.kl": "anchor.kl", "place.penang": "anchor.penang", "place.melaka": "anchor.melaka",
        "place.sabah": "anchor.kotakinabalu", "place.sarawak": "anchor.kuching",
    }.items():
        check(stations.get(node_id, {}).get("anchorId") == expected_anchor,
              f"{node_id} must use {expected_anchor}")


def main() -> int:
    geo = load(GEO_FILE)
    base = load(BASE_FILE)
    walk_forbidden_keys(geo, "geo")

    check(geo.get("schemaVersion") == 1, "geo schemaVersion must be 1")
    check(base.get("schemaVersion") == 1, "basemap schemaVersion must be 1")
    dims = geo["world"]
    check(abs(dims["width"] - base["world"]["width"]) < 1e-6 and
          abs(dims["height"] - base["world"]["height"]) < 1e-6, "geo/basemap world dimensions differ")
    p = geo["projection"]
    check(p == base["projection"], "geo/basemap projections differ")
    cos_phi = math.cos(math.radians(p["standardParallel"]))
    expected_h = dims["width"] * (p["latMax"] - p["latMin"]) / ((p["lonMax"] - p["lonMin"]) * cos_phi)
    check(abs(dims["height"] - expected_h) < 0.01, "world height does not follow equirectangular projection")
    check(p["standardParallel"] == 4.0 and p["latMin"] > 0 and p["latMax"] < 8,
          "expected equatorial Malaysia projection at 4°N spanning <8°N")

    regions = {r["code"]: r for r in base["regions"]}
    check(set(regions) == EXPECTED_REGIONS, "basemap must contain 16 Malaysian ADM1 units")
    check(sum(1 for r in regions.values() if r["category"] == "State") == 13, "expected 13 states")
    check(sum(1 for r in regions.values() if r["category"] == "Federal Territory") == 3, "expected 3 federal territories")
    # Explicit geographic grouping: Peninsular states + KL + Putrajaya; East: Sabah, Sarawak, Labuan.
    check({r["code"] for r in regions.values() if r["group"] == "west"} == {
        "MY-01", "MY-02", "MY-03", "MY-04", "MY-05", "MY-06", "MY-07", "MY-08", "MY-09", "MY-10", "MY-11", "MY-14", "MY-16",
    }, "west group must be 11 peninsular states + KL + Putrajaya")
    check({r["code"] for r in regions.values() if r["group"] == "east"} == {"MY-12", "MY-13", "MY-15"},
          "east group must be Sabah, Sarawak, Labuan")

    poly_codes: list[str] = []
    total_points = 0
    for entry in base["polygons"]:
        code = entry["code"]
        poly_codes.append(code)
        check(bool(entry["polygons"]), f"{code}: no polygons")
        for polygon in entry["polygons"]:
            check(bool(polygon), f"{code}: empty polygon")
            for ring in polygon:
                total_points += len(ring)
                check(len(ring) >= 3, f"{code}: ring has <3 points")
                for x, y in ring:
                    check(-20 <= x <= dims["width"] + 20 and -20 <= y <= dims["height"] + 20,
                          f"{code}: ring vertex outside world bounds")
    check(sorted(poly_codes) == sorted(EXPECTED_REGIONS), "basemap polygon codes must match regions")

    anchors = {a["id"]: a for a in geo["anchors"]}
    check(set(anchors) == EXPECTED_ANCHORS, "expected six geographic anchors")
    check(len(anchors) == len(geo["anchors"]), "duplicate anchor id")
    for anchor in anchors.values():
        check(p["lonMin"] < anchor["lon"] < p["lonMax"] and p["latMin"] < anchor["lat"] < p["latMax"],
              f"{anchor['id']}: lat/lon outside map bounds")
        x, y = project(geo, anchor["lon"], anchor["lat"])
        check(abs(x - anchor["world"][0]) < 0.05 and abs(y - anchor["world"][1]) < 0.05,
              f"{anchor['id']}: stored world coords do not match projection")
        check(anchor["regionCode"] in regions, f"{anchor['id']}: unknown region code")
        check(anchor["source"]["dataset"].startswith("ne_10m_"), f"{anchor['id']}: unexpected source dataset")
        check("ne_id" in anchor["source"], f"{anchor['id']}: missing source record id")
        check(bool(anchor.get("precisionZh")), f"{anchor['id']}: missing precision disclosure")
    check(anchors["anchor.klia"]["regionCode"] == "MY-10", "KLIA must belong to Selangor (MY-10)")
    check(anchors["anchor.kl"]["regionCode"] == "MY-14", "Kuala Lumpur must be the federal territory (MY-14)")
    check(anchors["anchor.klia"]["source"].get("iata") == "KUL", "KLIA source record must be KUL")
    check(anchors["anchor.klia"]["precision"] == "airport_terminal_midpoint", "KLIA precision label mismatch")

    stations = geo["stations"]
    check(len(stations) == 13, "expected 13 stations")
    check(len({s["nodeId"] for s in stations}) == 13, "duplicate nodeId in stations")
    for station in stations:
        check(station["anchorId"] in anchors, f"{station['nodeId']}: anchor missing")
        check(station["track"] in {"job", "place"}, f"{station['nodeId']}: bad track")
        check(bool(station.get("noteZh")), f"{station['nodeId']}: missing location note")
        for key in ("mapPlaceLabelZh", "mapPlaceLabelEn", "mapPlaceLabelMs"):
            check(bool(station.get(key)), f"{station['nodeId']}: missing {key}")
    validate_from_source(geo)

    anchor_cluster: dict[str, str] = {}
    for cluster in geo["clusters"]:
        check(bool(cluster["anchorIds"]), f"{cluster['id']}: empty cluster")
        for aid in cluster["anchorIds"]:
            check(aid in anchors, f"{cluster['id']}: unknown anchor {aid}")
            check(aid not in anchor_cluster, f"{aid}: appears in more than one cluster")
            anchor_cluster[aid] = cluster["id"]
    check(set(anchor_cluster) == EXPECTED_ANCHORS, "clusters must partition the six anchors")
    check(set(geo["clusters"][0]["anchorIds"]) == {"anchor.klia", "anchor.kl"}, "first cluster must be the Klang Valley pair")

    # Names / rough positions used by the mock and design. They are not distance fields.
    waters = {w["id"] for w in geo["geographicContext"]["waterLabels"]}
    check(waters == {"label.malacca_strait", "label.south_china_sea"}, "water labels must be Malacca Strait and South China Sea")
    groups = {g["id"]: g for g in geo["geographicContext"]["groupLabels"]}
    check(set(groups) == {"label.west_malaysia", "label.east_malaysia"}, "missing west/east group labels")
    for label in geo["geographicContext"]["waterLabels"] + geo["geographicContext"]["groupLabels"]:
        x, y = project(geo, label["labelLon"], label["labelLat"])
        check(abs(x - label["labelWorld"][0]) < 0.05 and abs(y - label["labelWorld"][1]) < 0.05,
              f"{label['id']}: labelWorld does not match projection")
    check("不含纳闽" in groups["label.west_malaysia"]["note"],
          "west Malaysia label must note Labuan is not included")

    sources = {s["id"]: s for s in geo["sources"]}
    for needed in ("ne_admin1", "ne_places", "ne_airports"):
        check(needed in sources, f"missing source {needed}")
        if needed in sources:
            check(sources[needed]["license"] == "Public domain", f"{needed}: expected public-domain license")
    check(any("Made with Natural Earth" in note for note in [geo["dataQuality"]["coordinateUsage"], geo["sources"][0]["license"]]),
          "Natural Earth attribution note missing")

    print(f"Checked {checks} assertions")
    print(f"Basemap: {len(regions)} ADM1 units, {len(base['polygons'])} polygon groups, {total_points} simplified vertices, "
          f"{BASE_FILE.stat().st_size} bytes")
    print(f"Geo reference: {len(anchors)} anchors, {len(geo['clusters'])} clusters, {len(stations)} stations, "
          f"{GEO_FILE.stat().st_size} bytes")
    for station in stations:
        anchor = anchors[station["anchorId"]]
        print(f"  {station['nodeId']:14s} -> {station['anchorId']:19s} ({anchor['lat']:.6f}, {anchor['lon']:.6f})  {station['mapPlaceLabelZh']}")
    if errors:
        print(f"\nFAILED ({len(errors)}):")
        for error in errors:
            print("  - " + error)
        return 1
    print("\nOK: offline geographic reference is internally consistent.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
