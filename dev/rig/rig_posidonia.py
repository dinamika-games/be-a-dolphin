"""Rig the Posidonia patch: give every vertex the root of its leaf.

The model (prompt 16) is a patch of Posidonia oceanica, about 4 m by 3.3 m
and 0.8 m tall, standing on y = 0: some seven hundred ribbon leaves, each a
strip of 8 segments (16 vertices, in order, two by two from the root up). Its
second UV set is made for swaying: u runs from 0 at the root of a leaf to 1 at
its tip.

The game sways the leaves by that UV alone (seagrass.gdshader), and draws
the patches far from Mira with only some of their leaves (Seagrass.leaves_of).
This script writes, as the vertex colour of every vertex, what tells the
leaves apart:

* red and green: the root of its leaf, x and z, from -EXTENT to EXTENT metres
  mapped to 0..1;
* blue: the leaf's own number (0..1, at random): the leaves below a share
  are the ones kept;
* alpha: how long the leaf is, as a share of LONGEST metres.

Run:
    python3 dev/rig/rig_posidonia.py dev/rig/source/posidonia_patch.glb \\
        assets/models/posidonia_patch.glb
"""

import argparse
import math
import pathlib
import random
import struct
import sys
from typing import Any, Dict, List, Tuple

from rig_dolphin import append_view, positions_of, read_glb, write_glb

EXTENT = 2.5
LONGEST = 2.0
#: The vertices of one leaf.
LEAF = 16


def pairs_of(document: Dict[str, Any], binary: bytearray, accessor: int) -> List[Tuple]:
    spec = document["accessors"][accessor]
    if spec["componentType"] != 5126 or spec["type"] != "VEC2":
        raise ValueError("TEXCOORD_1 must be float VEC2")
    view = document["bufferViews"][spec["bufferView"]]
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    stride = view.get("byteStride", 8)
    return [struct.unpack_from("<2f", binary, start + i * stride) for i in range(spec["count"])]


def rig(document: Dict[str, Any], binary: bytearray) -> int:
    primitive = document["meshes"][0]["primitives"][0]
    attributes = primitive["attributes"]
    positions = positions_of(document, binary, attributes["POSITION"])
    along = pairs_of(document, binary, attributes["TEXCOORD_1"])
    if len(positions) % LEAF != 0:
        raise ValueError(f"{len(positions)} vertices: not leaves of {LEAF}")
    rng = random.Random(7)
    colours = bytearray()
    for start in range(0, len(positions), LEAF):
        leaf = range(start, start + LEAF)
        if along[start][0] != 0.0 or along[start + LEAF - 1][0] != 1.0:
            raise ValueError(f"the leaf at vertex {start} does not run from root to tip")
        root = [(positions[start][i] + positions[start + 1][i]) * 0.5 for i in range(3)]
        length = 0.0
        for k in range(start, start + LEAF - 2, 2):
            a = [(positions[k][i] + positions[k + 1][i]) * 0.5 for i in range(3)]
            b = [(positions[k + 2][i] + positions[k + 3][i]) * 0.5 for i in range(3)]
            length += math.dist(a, b)
        if max(abs(root[0]), abs(root[2])) > EXTENT or length > LONGEST:
            raise ValueError(f"the leaf at vertex {start} is out of the range of the colours")
        phase = rng.random()
        colour = (
            (root[0] / EXTENT + 1.0) * 0.5,
            (root[2] / EXTENT + 1.0) * 0.5,
            phase,
            length / LONGEST,
        )
        packed = struct.pack("<4f", *colour)
        for _ in leaf:
            colours += packed
    view = append_view(document, binary, bytes(colours))
    document["accessors"].append(
        {"bufferView": view, "componentType": 5126, "count": len(positions), "type": "VEC4"}
    )
    attributes["COLOR_0"] = len(document["accessors"]) - 1
    return len(positions) // LEAF


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("source", type=pathlib.Path)
    parser.add_argument("target", type=pathlib.Path)
    args = parser.parse_args()
    document, binary = read_glb(args.source)
    leaves = rig(document, binary)
    write_glb(args.target, document, binary)
    print(f"Rigged {leaves} leaves into {args.target}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
