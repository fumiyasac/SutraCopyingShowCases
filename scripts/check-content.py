#!/usr/bin/env python3
"""Fixture validator. Spec §06."""
from __future__ import annotations

import datetime as dt
import json
import math
import re
import sys
from pathlib import Path

ERRORS: list[str] = []


def err(msg: str) -> None:
    ERRORS.append(msg)


def main(fixture_path: str, assets_path: str) -> int:
    fx = json.loads(Path(fixture_path).read_text())
    assets = json.loads(Path(assets_path).read_text())
    asset_keys = {a["assetKey"] for a in assets}

    # Photos ------------------------------------------------------------------
    photos = {p["id"]: p for p in fx["photos"]}
    for pid, p in photos.items():
        if p["assetKey"] not in asset_keys:
            err(f"photo {pid}: unknown assetKey {p['assetKey']}")
        if not p["alt"].isascii():
            err(f"photo {pid}: alt must be ASCII English")

    # Places ------------------------------------------------------------------
    places = {pl["id"]: pl for pl in fx["places"]}
    valid_cats = {"FOOD", "SHOPPING", "SIGHTS", "STAYS", "EVENTS"}
    for pid, pl in places.items():
        if pl["category"] not in valid_cats:
            err(f"place {pid}: bad category {pl['category']}")
        if not pl["photoIDs"]:
            err(f"place {pid}: photoIDs must not be empty")
        for ph in pl["photoIDs"]:
            if ph not in photos:
                err(f"place {pid}: unknown photoID {ph}")
        if pl["category"] == "EVENTS":
            if not (pl.get("startsAt") and pl.get("endsAt")):
                err(f"place {pid}: EVENTS require startsAt and endsAt")
            else:
                s = dt.datetime.fromisoformat(pl["startsAt"])
                e = dt.datetime.fromisoformat(pl["endsAt"])
                if e <= s:
                    err(f"place {pid}: endsAt must be after startsAt")
        else:
            if pl.get("startsAt") or pl.get("endsAt"):
                err(f"place {pid}: non-events must omit startsAt/endsAt")

    # Stories -----------------------------------------------------------------
    stories = {st["id"]: st for st in fx["stories"]}
    for sid, st in stories.items():
        if st["coverPhotoID"] not in photos:
            err(f"story {sid}: unknown coverPhotoID {st['coverPhotoID']}")
        if len(st["body"]) < 3:
            err(f"story {sid}: needs at least 3 paragraphs, has {len(st['body'])}")
        for para in st["body"]:
            if para.get("photoID") and para["photoID"] not in photos:
                err(f"story {sid} para {para['position']}: unknown photoID")
        word_count = sum(len(p["text"].split()) for p in st["body"])
        if not (180 <= word_count <= 300):
            err(f"story {sid}: {word_count} words, must be 180-300")
        expected_minutes = max(1, math.ceil(word_count / 200))
        if st["minutes"] != expected_minutes:
            err(f"story {sid}: minutes {st['minutes']}, expected {expected_minutes}")
        for plid in st["placeIDs"]:
            if plid not in places:
                err(f"story {sid}: unknown placeID {plid}")
        # publishedAt parseable
        dt.datetime.fromisoformat(st["publishedAt"])

    # "rain" only in story-rain's title/summary/tags
    pat = re.compile(r"rain", re.IGNORECASE)
    for sid, st in stories.items():
        fields = [st["title"], st["summary"], *st["tags"]]
        hit = any(pat.search(f) for f in fields)
        if sid == "story-rain":
            if not hit:
                err("story-rain should contain 'rain' in title/summary/tags")
        else:
            offenders = [f for f in fields if pat.search(f)]
            if offenders:
                err(f"story {sid}: 'rain' substring appears in {offenders}")

    # Itineraries -------------------------------------------------------------
    itins = {it["id"]: it for it in fx["itineraries"]}
    for iid, it in itins.items():
        if it["coverPhotoID"] not in photos:
            err(f"itinerary {iid}: unknown coverPhotoID")
        stops = it["stops"]
        if not stops:
            err(f"itinerary {iid}: stops cannot be empty")
            continue
        for i, stop in enumerate(stops, 1):
            if stop["position"] != i:
                err(f"itinerary {iid} stop {i}: position mismatch")
            if stop["placeID"] not in places:
                err(f"itinerary {iid} stop {i}: unknown placeID {stop['placeID']}")
            if stop["stayMinutes"] <= 0:
                err(f"itinerary {iid} stop {i}: stayMinutes must be positive")
        last = stops[-1]
        if last["nextMinutes"] != 0 or last["nextMode"] is not None:
            err(f"itinerary {iid}: last stop must have nextMinutes=0, nextMode=null")
        for stop in stops[:-1]:
            if stop["nextMinutes"] <= 0:
                err(f"itinerary {iid} stop {stop['position']}: nextMinutes must be positive")
            if stop["nextMode"] not in {"WALK", "BUS"}:
                err(f"itinerary {iid} stop {stop['position']}: bad nextMode {stop['nextMode']}")

    # Home --------------------------------------------------------------------
    home = fx["home"]
    if home["heroPlaceID"] not in places:
        err(f"home.heroPlaceID unknown: {home['heroPlaceID']}")
    for plid in home["pickPlaceIDs"]:
        if plid not in places:
            err(f"home.picks unknown: {plid}")
    for sid in home["storyIDs"]:
        if sid not in stories:
            err(f"home.stories unknown: {sid}")
    for iid in home["itineraryIDs"]:
        if iid not in itins:
            err(f"home.itineraries unknown: {iid}")

    # Report ------------------------------------------------------------------
    if ERRORS:
        for e in ERRORS:
            print(f"content: {e}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1], sys.argv[2]))
