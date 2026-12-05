#!/usr/bin/env python3
"""
Draw the Adriatic and the Aegean from Natural Earth (public domain) as an SVG.

The SVG is the sketch for the painted map of the world select (see DESIGN.md,
"The world select"): the land and the islands, the ten worlds of data/worlds.json
as numbered spots, and the route of the journey between them.

The sources are pinned in dev/map/sources.json by URL and SHA-256; the
downloads are kept in .cache/map/ and never committed.

Run: python3 dev/map/make_map.py [--output dev/map/adriatic_aegean.svg]
"""

import argparse
import hashlib
import json
import math
import pathlib
import sys
import urllib.request
from typing import List, Sequence, Tuple

REPO = pathlib.Path(__file__).resolve().parent.parent.parent

#: The region, in degrees: from the north of the Adriatic to the south of the Aegean.
WEST, EAST, SOUTH, NORTH = 12.0, 26.5, 35.8, 46.0

#: Pixels per degree of latitude.
SCALE = 100.0

#: Points of a ring closer than this (in pixels) to the last kept one are dropped.
SIMPLIFY = 0.6

Point = Tuple[float, float]


def download(source: dict, cache: pathlib.Path) -> pathlib.Path:
    """Download a source into the cache once, and check its SHA-256."""
    path = cache / f"{source['name']}.geojson"
    if not path.exists():
        cache.mkdir(parents=True, exist_ok=True)
        print(f"Downloading {source['url']} ...", file=sys.stderr)
        request = urllib.request.Request(
            source["url"], headers={"User-Agent": "dinamika-games-dev"}
        )
        with urllib.request.urlopen(request, timeout=120) as response:
            path.write_bytes(response.read())
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if source["sha256"] and digest != source["sha256"]:
        raise SystemExit(
            f"{path}: SHA-256 {digest} differs from {source['sha256']} in sources.json"
        )
    if not source["sha256"]:
        print(f"{source['name']}: pin sha256 {digest} in sources.json", file=sys.stderr)
    return path


def project(lon: float, lat: float) -> Point:
    """Equirectangular, true to scale at the middle latitude of the region."""
    cos_mid = math.cos(math.radians((SOUTH + NORTH) / 2.0))
    return ((lon - WEST) * cos_mid * SCALE, (NORTH - lat) * SCALE)


def clip(ring: Sequence[Point], width: float, height: float) -> List[Point]:
    """Clip a ring to the rectangle [0, width] x [0, height] (Sutherland-Hodgman)."""
    edges = [
        (lambda p: p[0] >= 0.0, lambda a, b: _at_x(a, b, 0.0)),
        (lambda p: p[0] <= width, lambda a, b: _at_x(a, b, width)),
        (lambda p: p[1] >= 0.0, lambda a, b: _at_y(a, b, 0.0)),
        (lambda p: p[1] <= height, lambda a, b: _at_y(a, b, height)),
    ]
    result = list(ring)
    for inside, cross in edges:
        if not result:
            break
        points, result = result, []
        previous = points[-1]
        for point in points:
            if inside(point):
                if not inside(previous):
                    result.append(cross(previous, point))
                result.append(point)
            elif inside(previous):
                result.append(cross(previous, point))
            previous = point
    return result


def _at_x(a: Point, b: Point, x: float) -> Point:
    t = (x - a[0]) / (b[0] - a[0])
    return (x, a[1] + t * (b[1] - a[1]))


def _at_y(a: Point, b: Point, y: float) -> Point:
    t = (y - a[1]) / (b[1] - a[1])
    return (a[0] + t * (b[0] - a[0]), y)


def simplify(ring: Sequence[Point]) -> List[Point]:
    kept: List[Point] = []
    for point in ring:
        if not kept or math.dist(kept[-1], point) >= SIMPLIFY:
            kept.append(point)
    return kept


def rings_of(path: pathlib.Path) -> List[List[Point]]:
    """The outer rings and the holes of every polygon, projected."""
    data = json.loads(path.read_text(encoding="utf-8"))
    rings: List[List[Point]] = []
    for feature in data["features"]:
        geometry = feature["geometry"]
        polygons = (
            geometry["coordinates"]
            if geometry["type"] == "MultiPolygon"
            else [geometry["coordinates"]]
        )
        for polygon in polygons:
            for ring in polygon:
                lons = [p[0] for p in ring]
                lats = [p[1] for p in ring]
                if max(lons) < WEST or min(lons) > EAST or max(lats) < SOUTH or min(lats) > NORTH:
                    continue
                rings.append([project(p[0], p[1]) for p in ring])
    return rings


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument(
        "--output", type=pathlib.Path, default=REPO / "dev" / "map" / "adriatic_aegean.svg"
    )
    args = parser.parse_args()

    sources = json.loads((REPO / "dev" / "map" / "sources.json").read_text(encoding="utf-8"))
    worlds = json.loads((REPO / "data" / "worlds.json").read_text(encoding="utf-8"))
    width, height = project(EAST, SOUTH)

    paths = []
    for source in sources:
        for ring in rings_of(download(source, REPO / ".cache" / "map")):
            points = simplify(clip(ring, width, height))
            if len(points) >= 3:
                d = "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in points) + "Z"
                paths.append(d)

    route: List[Point] = []
    for world in worlds:
        route.extend(project(lon, lat) for lon, lat in world["route_from_previous"])
        route.append(project(world["lon"], world["lat"]))

    out = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width:.0f} {height:.0f}" '
        f'width="{width:.0f}" height="{height:.0f}">',
        "<!-- Generated by dev/map/make_map.py from Natural Earth (public domain). Do not edit. -->",
        f'<rect id="sea" width="{width:.0f}" height="{height:.0f}" fill="#2f6f9a"/>',
        '<path id="land" fill="#d9c9a3" stroke="#5a4a32" stroke-width="0.8" fill-rule="evenodd" d="'
        + "".join(paths)
        + '"/>',
        '<polyline id="route" fill="none" stroke="#ffffff" stroke-width="2.5" stroke-dasharray="6 6" points="'
        + " ".join(f"{x:.1f},{y:.1f}" for x, y in route)
        + '"/>',
        '<g id="worlds" font-family="sans-serif" font-size="14" font-weight="bold" text-anchor="middle">',
    ]
    for number, world in enumerate(worlds, start=1):
        x, y = project(world["lon"], world["lat"])
        out.append(
            f'<g id="{world["id"]}"><circle cx="{x:.1f}" cy="{y:.1f}" r="11" fill="#e8553e" stroke="#ffffff" '
            f'stroke-width="2"/><text x="{x:.1f}" y="{y + 5:.1f}" fill="#ffffff">{number}</text></g>'
        )
    out += ["</g>", "</svg>", ""]
    args.output.write_text("\n".join(out), encoding="utf-8")
    print(
        f"Wrote {args.output} ({args.output.stat().st_size // 1024} KiB, {len(paths)} rings)",
        file=sys.stderr,
    )


if __name__ == "__main__":
    main()
