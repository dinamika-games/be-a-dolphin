#!/usr/bin/env python3
"""
Make the coasts of a region of the sea (DESIGN.md, section 2) from OpenStreetMap.

Downloads the coastline of the region's box once from the Overpass API (cached in
.cache/map/, never committed), joins the ways into the rings of the islands, cuts
them to the box, scales them down (about eight times, so that crossing from one
island to the next takes about a minute) and simplifies them. Writes
data/regions/<region>/coast.json: the islands as rings of points in metres of
the game, x to the east and y to the north of the middle of the box, land on
the left of each ring (counter-clockwise).

The coastline is (c) OpenStreetMap contributors, under the Open Database
License (ODbL); see data/regions/LICENSE.

Run: python3 dev/map/make_region.py [--region losinj]
"""

import argparse
import json
import math
import pathlib
import sys
import urllib.parse
import urllib.request
from typing import Dict, List, Sequence, Tuple

REPO = pathlib.Path(__file__).resolve().parent.parent.parent

OVERPASS = [
    "https://maps.mail.ru/osm/tools/overpass/api/interpreter",
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
]

Point = Tuple[float, float]

#: The regions: the box (west, south, east, north in degrees), the scale, and
#: the names of the islands at a point on each (longitude, latitude).
REGIONS: Dict[str, dict] = {
    "losinj": {
        "box": (14.15, 44.43, 14.62, 44.95),
        "scale": 8.0,
        "names": {
            # Lošinj is cut in two by the canal of Privlaka in Mali Lošinj.
            "Lošinj": [(14.39, 44.63), (14.487, 44.516)],
            "Cres": [(14.44, 44.76)],
            "Susak": [(14.304, 44.511)],
            "Ilovik": [(14.550, 44.452)],
            "Sveti Petar": [(14.552, 44.466)],
            "Unije": [(14.248, 44.636), (14.25, 44.65), (14.24, 44.62)],
            "Vele Srakane": [(14.310, 44.582)],
            "Male Srakane": [(14.331, 44.564)],
        },
        # The places of the missions (longitude, latitude); a place on land
        # is moved out to the sea in front of its coast.
        "places": {
            "veli_losinj": (14.5040, 44.5225),
            "rovenska": (14.5085, 44.5195),
            "veli_losinj_out": (14.5200, 44.5260),
            "east_sea": (14.5450, 44.5350),
            "south_cape": (14.5080, 44.4900),
            "mali_losinj": (14.4685, 44.5330),
            "cikat": (14.4470, 44.5300),
            "outer_coast": (14.4480, 44.5050),
            # Jegi's cave and Oki's rocks, in the shallows of the outer coast.
            "jegi_cave": (14.45788, 44.51591),
            "octopus_rocks": (14.45548, 44.51881),
            "krivica": (14.4870, 44.5010),
            "nerezine": (14.4000, 44.6590),
            "osor": (14.3925, 44.6935),
            "cres_cliffs": (14.3330, 44.8850),
            "susak": (14.3105, 44.5135),
            "susak_shelf": (14.2990, 44.5020),
            "srakane": (14.3200, 44.5750),
            "unije": (14.2430, 44.6370),
            "ilovik": (14.5560, 44.4610),
            "ilovik_meadow": (14.5400, 44.4700),
            "open_sea": (14.2000, 44.5500),
        },
    }
}

#: A place is this far out from the coast, at least (metres of the game).
OFFSHORE = 25.0

#: Points of a ring closer than this to the line of their neighbours are
#: dropped (Douglas-Peucker), in metres of the game.
SIMPLIFY = 2.5

#: Islands smaller than this (square metres of the game) are left out.
SMALLEST = 150.0


def download(region: str, box: Sequence[float]) -> dict:
    path = REPO / ".cache" / "map" / f"{region}_coastline.json"
    if not path.exists():
        west, south, east, north = box
        query = (
            f'[out:json][timeout:120];way["natural"="coastline"]'
            f"({south},{west},{north},{east});out geom;"
        )
        data = urllib.parse.urlencode({"data": query}).encode()
        for url in OVERPASS:
            print(f"Downloading the coastline from {url} ...", file=sys.stderr)
            try:
                request = urllib.request.Request(
                    url, data=data, headers={"User-Agent": "dinamika-games-dev"}
                )
                with urllib.request.urlopen(request, timeout=180) as response:
                    text = response.read()
                json.loads(text)
            except (OSError, ValueError) as error:
                print(f"  failed: {error}", file=sys.stderr)
                continue
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(text)
            break
        else:
            raise SystemExit("Every Overpass server failed; try again later.")
    return json.loads(path.read_text(encoding="utf-8"))


def chains(ways: List[List[Point]]) -> Tuple[List[List[Point]], List[List[Point]]]:
    """Join the ways end to start: the closed rings, and the chains left open."""
    by_start: Dict[Point, List[Point]] = {}
    for way in ways:
        by_start.setdefault(way[0], []).append(way)
    used = set()
    rings, open_chains = [], []
    for way in ways:
        if id(way) in used:
            continue
        used.add(id(way))
        chain = list(way)
        while chain[-1] != chain[0]:
            candidates = [w for w in by_start.get(chain[-1], []) if id(w) not in used]
            if not candidates:
                break
            used.add(id(candidates[0]))
            chain.extend(candidates[0][1:])
        (rings if chain[-1] == chain[0] else open_chains).append(chain)
    # An open chain may start where another ends: join them too.
    joined = True
    while joined:
        joined = False
        for a in open_chains:
            for b in open_chains:
                if a is not b and a[-1] == b[0]:
                    a.extend(b[1:])
                    open_chains.remove(b)
                    joined = True
                    break
            if joined:
                break
    for chain in list(open_chains):
        if chain[-1] == chain[0]:
            open_chains.remove(chain)
            rings.append(chain)
    return rings, open_chains


def clip(ring: Sequence[Point], box: Sequence[float]) -> List[Point]:
    """Cut a ring to the box (Sutherland-Hodgman)."""
    west, south, east, north = box

    def at_x(a: Point, b: Point, x: float) -> Point:
        t = (x - a[0]) / (b[0] - a[0])
        return (x, a[1] + t * (b[1] - a[1]))

    def at_y(a: Point, b: Point, y: float) -> Point:
        t = (y - a[1]) / (b[1] - a[1])
        return (a[0] + t * (b[0] - a[0]), y)

    edges = [
        (lambda p: p[0] >= west, lambda a, b: at_x(a, b, west)),
        (lambda p: p[0] <= east, lambda a, b: at_x(a, b, east)),
        (lambda p: p[1] >= south, lambda a, b: at_y(a, b, south)),
        (lambda p: p[1] <= north, lambda a, b: at_y(a, b, north)),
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


def douglas_peucker(points: List[Point], tolerance: float) -> List[Point]:
    if len(points) < 3:
        return points
    a, b = points[0], points[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    worst, index = -1.0, 0
    for i in range(1, len(points) - 1):
        p = points[i]
        if length == 0.0:
            d = math.dist(p, a)
        else:
            d = abs(dy * (p[0] - a[0]) - dx * (p[1] - a[1])) / length
        if d > worst:
            worst, index = d, i
    if worst <= tolerance:
        return [a, b]
    left = douglas_peucker(points[: index + 1], tolerance)
    return left[:-1] + douglas_peucker(points[index:], tolerance)


def area(ring: Sequence[Point]) -> float:
    """The signed area, positive counter-clockwise (x east, y north)."""
    return 0.5 * sum(
        ring[i][0] * ring[(i + 1) % len(ring)][1] - ring[(i + 1) % len(ring)][0] * ring[i][1]
        for i in range(len(ring))
    )


def contains(ring: Sequence[Point], point: Point) -> bool:
    inside = False
    x, y = point
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, yi = ring[i]
        xj, yj = ring[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def nearest_on_coast(point: Point, rings: Sequence[Sequence[Point]]) -> Tuple[Point, Point]:
    """The nearest point on any coast, and the outward normal there (land on the left)."""
    best, best_d, normal = point, math.inf, (0.0, 0.0)
    for ring in rings:
        for i in range(len(ring)):
            a, b = ring[i], ring[(i + 1) % len(ring)]
            dx, dy = b[0] - a[0], b[1] - a[1]
            length2 = dx * dx + dy * dy
            if length2 == 0.0:
                continue
            t = max(0.0, min(1.0, ((point[0] - a[0]) * dx + (point[1] - a[1]) * dy) / length2))
            q = (a[0] + t * dx, a[1] + t * dy)
            d = math.dist(q, point)
            if d < best_d:
                length = math.sqrt(length2)
                best, best_d, normal = q, d, (dy / length, -dx / length)
    return best, normal


def to_sea(point: Point, rings: Sequence[Sequence[Point]]) -> Point:
    """The point itself when it is at sea, away from the coast; else just off the nearest coast."""
    on_land = any(contains(ring, point) for ring in rings)
    coast, normal = nearest_on_coast(point, rings)
    if not on_land and math.dist(coast, point) >= OFFSHORE:
        return point
    return (
        round(coast[0] + normal[0] * OFFSHORE * 1.5, 2),
        round(coast[1] + normal[1] * OFFSHORE * 1.5, 2),
    )


def main() -> None:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("--region", default="losinj", choices=list(REGIONS))
    args = parser.parse_args()
    region = REGIONS[args.region]
    box = region["box"]
    west, south, east, north = box
    middle = ((west + east) / 2.0, (south + north) / 2.0)
    metres_per_degree = 111_320.0
    cos_mid = math.cos(math.radians(middle[1]))

    def project(p: Point) -> Point:
        return (
            round((p[0] - middle[0]) * cos_mid * metres_per_degree / region["scale"], 2),
            round((p[1] - middle[1]) * metres_per_degree / region["scale"], 2),
        )

    data = download(args.region, box)
    ways = [
        [(node["lon"], node["lat"]) for node in element["geometry"]]
        for element in data["elements"]
        if element.get("type") == "way" and element.get("geometry")
    ]
    rings, open_chains = chains(ways)
    # A chain cut by the box (Cres, to the north) is closed straight across,
    # outside the box; clipping then runs the cut along the edge of the box.
    rings.extend(chain + [chain[0]] for chain in open_chains)

    islands = []
    for ring in rings:
        cut = clip(ring[:-1], box)
        if len(cut) < 3:
            continue
        points = [project(p) for p in cut]
        points = douglas_peucker(points + [points[0]], SIMPLIFY)[:-1]
        if len(points) < 3 or abs(area(points)) < SMALLEST:
            continue
        if area(points) < 0.0:
            points.reverse()
        name = ""
        for candidate, labels in region["names"].items():
            if any(contains(cut, at) for at in labels):
                name = candidate
        islands.append({"name": name, "points": [list(p) for p in points]})
    islands.sort(key=lambda island: -abs(area(island["points"])))

    places = {}
    for place, at in region["places"].items():
        places[place] = list(to_sea(project(at), [island["points"] for island in islands]))

    width, height = project((east, north))
    out = {
        "comment": "Generated by dev/map/make_region.py from OpenStreetMap (ODbL). Do not edit.",
        "attribution": "© OpenStreetMap contributors",
        "box_degrees": list(box),
        "scale": region["scale"],
        "half_size": [width, height],
        "places": places,
        "islands": islands,
    }
    path = REPO / "data" / "regions" / args.region / "coast.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(out, ensure_ascii=False, separators=(",", ":")) + "\n", "utf-8")
    named = [island["name"] for island in islands if island["name"]]
    print(
        f"Wrote {path} ({path.stat().st_size // 1024} KiB): {len(islands)} islands, "
        f"{sum(len(i['points']) for i in islands)} points; named: {', '.join(named)}",
        file=sys.stderr,
    )
    if open_chains:
        print(f"Closed {len(open_chains)} chains cut by the box.", file=sys.stderr)


if __name__ == "__main__":
    main()
