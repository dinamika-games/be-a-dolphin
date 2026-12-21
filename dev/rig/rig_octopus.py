"""Rig an octopus: add a skeleton of many bones along each arm to its GLB.

The models (prompt 23, `octopus.glb` and its variants `octopus_2` to `_6`) are
a common octopus of about 0.5 m across with its arms spread on the ground,
+Y up, the eyes to +Z, made of separate objects: `mantle` (with the eyes) and
`arm_1` ... `arm_8`, each placed at the root of its arm.

The rig:

* `body`, at the middle of the arm crown, the root of all; `head`, its
  child, holds the mantle, the head and the eyes (it breathes and turns);
* each arm a chain of BONES_PER_ARM bones (`arm_<k>_<i>`) along its centre
  line, from its root to its tip, so that the arm can bend smoothly anywhere
  along it (OctopusMotion moves them).

The centre line of an arm is found from its surface: the distance of every
vertex from the root of the arm, walking over the surface (Dijkstra over its
edges, the vertices welded where the parts of the mesh meet), cut into
slices along the arm; the middle of each slice is a point of the line. So a
curled tip gets a curled line. Each vertex is then bound to the two bones
around the nearest point of the line (among those about as far along the arm
as the vertex is), in proportion; a vertex not reached over the surface (a
loose sucker) takes the place along the arm of its nearest reached vertex.

The bind pose has no rotations (each bone is placed by translation only);
the game computes the frames of the line itself (Godot: OctopusMotion).

Run:
    python3 dev/rig/rig_octopus.py dev/rig/source/octopus.glb assets/models/octopus.glb
"""

import argparse
import heapq
import math
import pathlib
import struct
import sys
from typing import Any, Dict, List, Sequence, Tuple

from rig_dolphin import append_view, positions_of, read_glb, write_glb

Point = Tuple[float, float, float]

BONES_PER_ARM = 24
ARMS = 8
# Vertices this near are welded into one (metres).
WELD = 1e-4
# The surface is walked from the vertices this much farther from the root
# than the nearest one.
ROOT_BAND = 0.006
# The line is found from this many slices of the arm, smoothed this many times.
SLICES = 60
SMOOTHING = 8
# A vertex is bound to the line where it is at most this share of the arm
# away from where its walk over the surface says it is.
WINDOW = 0.2


def indices_of(document: Dict[str, Any], binary: bytearray, accessor: int) -> List[int]:
    spec = document["accessors"][accessor]
    view = document["bufferViews"][spec["bufferView"]]
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    form = {5121: "<B", 5123: "<H", 5125: "<I"}[spec["componentType"]]
    size = struct.calcsize(form)
    return [struct.unpack_from(form, binary, start + i * size)[0] for i in range(spec["count"])]


def sub(a: Sequence[float], b: Sequence[float]) -> Point:
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def dot(a: Sequence[float], b: Sequence[float]) -> float:
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def length(a: Sequence[float]) -> float:
    return math.sqrt(dot(a, a))


def material_name(document: Dict[str, Any], primitive: Dict[str, Any]) -> str:
    if "material" not in primitive:
        return ""
    return str(document["materials"][primitive["material"]].get("name", "")).lower()


def walk(points: List[Point], triangles: List[Tuple[int, int, int]], root: Point) -> List[float]:
    """How far each point is from the root, over the surface (inf if not reached)."""
    key_of: Dict[Tuple[int, int, int], int] = {}
    welded: List[int] = []
    for p in points:
        key = (round(p[0] / WELD), round(p[1] / WELD), round(p[2] / WELD))
        welded.append(key_of.setdefault(key, len(key_of)))
    count = len(key_of)
    where: List[Point] = [(0.0, 0.0, 0.0)] * count
    for i, w in enumerate(welded):
        where[w] = points[i]
    neighbours: List[Dict[int, float]] = [dict() for _ in range(count)]
    for a, b, c in triangles:
        for u, v in ((a, b), (b, c), (c, a)):
            wu, wv = welded[u], welded[v]
            if wu != wv:
                d = length(sub(where[wu], where[wv]))
                neighbours[wu][wv] = d
                neighbours[wv][wu] = d
    nearest = min(length(sub(p, root)) for p in where)
    far = [math.inf] * count
    heap: List[Tuple[float, int]] = []
    for w in range(count):
        d = length(sub(where[w], root))
        if d <= nearest + ROOT_BAND:
            far[w] = d
            heap.append((d, w))
    heapq.heapify(heap)
    while heap:
        d, w = heapq.heappop(heap)
        if d > far[w]:
            continue
        for v, step in neighbours[w].items():
            if d + step < far[v]:
                far[v] = d + step
                heapq.heappush(heap, (d + step, v))
    # The unreached (loose parts) take the distance of their nearest reached vertex.
    reached = [w for w in range(count) if far[w] < math.inf]
    for w in range(count):
        if far[w] == math.inf:
            best = min(reached, key=lambda r: length(sub(where[r], where[w])))
            far[w] = far[best]
    return [far[welded[i]] for i in range(len(points))]


def centre_line(points: List[Point], along: List[float], root: Point) -> List[Point]:
    """BONES_PER_ARM points, evenly spaced, from the root to the tip.

    The middles of thin slices along the arm (of the skin only: `points` and
    `along` hold no suckers), smoothed, then spaced evenly along the line.
    """
    total = max(along)
    raw: List[Point] = [root]
    for k in range(1, SLICES + 1):
        middle = total * k / SLICES
        half = total / SLICES * 0.75
        near = [p for p, s in zip(points, along) if abs(s - middle) <= half]
        if near:
            raw.append(
                (
                    sum(p[0] for p in near) / len(near),
                    sum(p[1] for p in near) / len(near),
                    sum(p[2] for p in near) / len(near),
                )
            )
    raw[-1] = max(zip(points, along), key=lambda ps: ps[1])[0]
    for _ in range(SMOOTHING):
        raw = (
            [raw[0]]
            + [
                (
                    (raw[i - 1][0] + 2 * raw[i][0] + raw[i + 1][0]) / 4,
                    (raw[i - 1][1] + 2 * raw[i][1] + raw[i + 1][1]) / 4,
                    (raw[i - 1][2] + 2 * raw[i][2] + raw[i + 1][2]) / 4,
                )
                for i in range(1, len(raw) - 1)
            ]
            + [raw[-1]]
        )
    # Evenly along the line.
    lengths = [0.0]
    for a, b in zip(raw, raw[1:]):
        lengths.append(lengths[-1] + length(sub(b, a)))
    line: List[Point] = []
    j = 0
    for k in range(BONES_PER_ARM):
        at = lengths[-1] * k / (BONES_PER_ARM - 1)
        while j < len(raw) - 2 and lengths[j + 1] < at:
            j += 1
        span = max(lengths[j + 1] - lengths[j], 1e-9)
        t = max(0.0, min(1.0, (at - lengths[j]) / span))
        a, b = raw[j], raw[j + 1]
        line.append(tuple(a[i] + (b[i] - a[i]) * t for i in range(3)))  # type: ignore
    return line


def place_on_line(p: Point, s: float, total: float, line: List[Point]) -> float:
    """Where (in bones, 0 .. BONES_PER_ARM - 1) the point lies along the line."""
    best = (math.inf, 0.0)
    expected = s / total * (BONES_PER_ARM - 1) if total > 0 else 0.0
    window = WINDOW * (BONES_PER_ARM - 1)
    for i in range(BONES_PER_ARM - 1):
        if abs(i + 0.5 - expected) > window + 0.5:
            continue
        a, b = line[i], line[i + 1]
        ab = sub(b, a)
        t = max(0.0, min(1.0, dot(sub(p, a), ab) / max(dot(ab, ab), 1e-12)))
        q = (a[0] + ab[0] * t, a[1] + ab[1] * t, a[2] + ab[2] * t)
        d = length(sub(p, q))
        if d < best[0]:
            best = (d, i + t)
    return best[1] if best[0] < math.inf else expected


def rig(document: Dict[str, Any], binary: bytearray, name: str) -> None:
    if document.get("skins"):
        raise ValueError("the model is rigged already")
    nodes = document["nodes"]
    by_name = {node.get("name"): i for i, node in enumerate(nodes)}
    parts = ["mantle"] + [f"arm_{k + 1}" for k in range(ARMS)]
    for part in parts:
        if part not in by_name or "mesh" not in nodes[by_name[part]]:
            raise ValueError(f"expected a mesh node called {part}")
    for part in parts:
        node = nodes[by_name[part]]
        if any(key in node for key in ("rotation", "scale", "matrix")):
            raise ValueError(f"expected {part} placed by translation only")

    # The bones: body, mantle, then the arms.
    roots = {}
    for k in range(ARMS):
        roots[k] = tuple(nodes[by_name[f"arm_{k + 1}"]].get("translation", [0, 0, 0]))
    crown = (
        sum(r[0] for r in roots.values()) / ARMS,
        sum(r[1] for r in roots.values()) / ARMS,
        sum(r[2] for r in roots.values()) / ARMS,
    )
    bones: List[Tuple[str, int, Point]] = [("body", -1, crown), ("head", 0, crown)]

    # Each part's vertices in the model's space (the node's translation baked
    # in: a skinned mesh ignores its node's transform).
    lines: Dict[int, List[Point]] = {}
    # The bones and weights of each vertex, by part and primitive.
    weights_of: Dict[Tuple[str, int], List[List[Tuple[int, float]]]] = {}
    for part_number, part in enumerate(parts):
        node = nodes[by_name[part]]
        offset = tuple(node.get("translation", [0, 0, 0]))
        mesh = document["meshes"][node["mesh"]]
        points: List[Point] = []
        triangles: List[Tuple[int, int, int]] = []
        spans = []
        for primitive in mesh["primitives"]:
            first = len(points)
            local = positions_of(document, binary, primitive["attributes"]["POSITION"])
            points += [(p[0] + offset[0], p[1] + offset[1], p[2] + offset[2]) for p in local]
            if "indices" in primitive:
                flat = indices_of(document, binary, primitive["indices"])
            else:
                flat = list(range(len(local)))
            triangles += [
                (first + flat[i], first + flat[i + 1], first + flat[i + 2])
                for i in range(0, len(flat) - 2, 3)
            ]
            spans.append((primitive, first, len(local)))
        per_point: List[List[Tuple[int, float]]]
        if part == "mantle":
            per_point = [[(1, 1.0)] for _ in points]
        else:
            k = part_number - 1
            root = roots[k]
            along = walk(points, triangles, root)
            # The line from the skin only (the suckers sit on one side).
            skin = [
                i
                for primitive, first, count in spans
                if "skin" in material_name(document, primitive)
                for i in range(first, first + count)
            ]
            line = centre_line([points[i] for i in skin], [along[i] for i in skin], root)
            lines[k] = line
            first_bone = len(bones)
            for i, at in enumerate(line):
                bones.append((f"arm_{k + 1}_{i:02d}", 0 if i == 0 else first_bone + i - 1, at))
            total = max(along)
            per_point = []
            for p, s in zip(points, along):
                u = place_on_line(p, s, total, line)
                i = min(int(u), BONES_PER_ARM - 2)
                t = u - i
                per_point.append([(first_bone + i, 1.0 - t), (first_bone + i + 1, t)])
        for number, (primitive, first, count) in enumerate(spans):
            moved = b"".join(struct.pack("<3f", *points[first + i]) for i in range(count))
            view = append_view(document, binary, moved)
            lows = [min(points[first + i][a] for i in range(count)) for a in range(3)]
            highs = [max(points[first + i][a] for i in range(count)) for a in range(3)]
            document["accessors"].append(
                {
                    "bufferView": view,
                    "componentType": 5126,
                    "count": count,
                    "type": "VEC3",
                    "min": lows,
                    "max": highs,
                }
            )
            primitive["attributes"]["POSITION"] = len(document["accessors"]) - 1
            weights_of[(part, number)] = per_point[first : first + count]
        node.pop("translation", None)

    # The bones as nodes, each placed relative to its parent.
    first_node = len(nodes)
    for name_of, parent, at in bones:
        base = bones[parent][2] if parent >= 0 else (0.0, 0.0, 0.0)
        nodes.append({"name": name_of, "translation": [a - b for a, b in zip(at, base)]})
    for i, (_, parent, _) in enumerate(bones):
        if parent >= 0:
            nodes[first_node + parent].setdefault("children", []).append(first_node + i)

    # A new root holds the parts and the skeleton.
    root_node = len(nodes)
    part_nodes = [by_name[part] for part in parts]
    nodes.append({"name": name, "children": part_nodes + [first_node]})
    for scene in document["scenes"]:
        scene["nodes"] = [root_node] + [
            n for n in scene["nodes"] if n not in part_nodes and n != root_node
        ]

    matrices = b"".join(
        struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -x, -y, -z, 1)
        for _, _, (x, y, z) in bones
    )
    view = append_view(document, binary, matrices)
    document["accessors"].append(
        {"bufferView": view, "componentType": 5126, "count": len(bones), "type": "MAT4"}
    )
    document["skins"] = [
        {
            "name": name,
            "inverseBindMatrices": len(document["accessors"]) - 1,
            "joints": list(range(first_node, first_node + len(bones))),
            "skeleton": first_node,
        }
    ]
    if len(bones) > 255:
        raise ValueError("too many bones for byte joints")
    for part in parts:
        node = nodes[by_name[part]]
        node["skin"] = 0
        for number, primitive in enumerate(document["meshes"][node["mesh"]]["primitives"]):
            per_point = weights_of[(part, number)]
            joints = b""
            weights = b""
            for pairs in per_point:
                pairs = [pair for pair in pairs if pair[1] > 1e-4]
                total = sum(w for _, w in pairs)
                pairs += [(0, 0.0)] * (4 - len(pairs))
                joints += struct.pack("<4B", *[bone for bone, _ in pairs])
                weights += struct.pack("<4f", *[w / total for _, w in pairs])
            for attribute, payload, component in [
                ("JOINTS_0", joints, 5121),
                ("WEIGHTS_0", weights, 5126),
            ]:
                view = append_view(document, binary, payload)
                document["accessors"].append(
                    {
                        "bufferView": view,
                        "componentType": component,
                        "count": len(per_point),
                        "type": "VEC4",
                    }
                )
                primitive["attributes"][attribute] = len(document["accessors"]) - 1
    document["asset"]["generator"] = (
        document["asset"].get("generator", "") + "; rigged by dev/rig/rig_octopus.py"
    )
    reach = [length(sub(lines[k][-1], lines[k][0])) for k in range(ARMS)]
    print(f"  {len(bones)} bones; arm root to tip {min(reach):.3f} .. {max(reach):.3f} m")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("source", type=pathlib.Path, help="the unrigged GLB")
    parser.add_argument("target", type=pathlib.Path, help="where to write the rigged GLB")
    args = parser.parse_args()
    document, binary = read_glb(args.source)
    rig(document, binary, args.target.stem)
    write_glb(args.target, document, binary)
    print(f"Wrote {args.target}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
