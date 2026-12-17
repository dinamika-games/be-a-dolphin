"""Rig the dolphin models: add a skeleton and skin weights to an unrigged GLB.

The models come from Blender without bones: one mesh, the snout towards -X,
the back towards +Y, the flukes towards +X, about 5.8 units long. This script
adds a chain of bones along the body and a bone in each pectoral flipper, and
binds every vertex to them by its place along the body, so that the game can
bend the body as a swimming dolphin does (scenes/level/dolphin/dolphin_body.gd).

The chain follows the anatomy of a bottlenose dolphin: the head and the chest
are nearly rigid, the bending starts behind the dorsal fin, and most of it is
in the tail stock (the peduncle) and at the root of the flukes.

Run:
    python3 dev/rig/rig_dolphin.py dev/rig/source/dolphin.glb scenes/level/dolphin/dolphin.glb
    python3 dev/rig/rig_dolphin.py dev/rig/source/dolphin_far.glb \
        scenes/level/dolphin/dolphin_far.glb
"""

import argparse
import json
import pathlib
import struct
import sys
from typing import Any, Dict, List, Sequence, Tuple

# The bones: name, parent, position at rest (in the model's units). The rest
# pose has no rotations, so a bone turns about the model's axes: about Z it
# pitches (the up and down of the tail beat), about Y it yaws (a turn).
BONES: List[Tuple[str, str, Tuple[float, float, float]]] = [
    ("Chest", "", (-0.6, 0.0, 0.0)),
    ("Head", "Chest", (-1.5, 0.0, 0.0)),
    ("Back", "Chest", (0.35, 0.0, 0.0)),
    ("Tail", "Back", (1.05, -0.05, 0.0)),
    ("Peduncle", "Tail", (1.7, -0.12, 0.0)),
    ("Flukes", "Peduncle", (2.3, -0.17, 0.0)),
    # Seen from the dolphin, the left side is +Z (the snout to -X, the back up).
    ("Flipper.L", "Chest", (-1.15, -0.3, 0.42)),
    ("Flipper.R", "Chest", (-1.15, -0.3, -0.42)),
]

# The bones of the body, along it from the snout to the flukes, for the weights.
SPINE = ["Head", "Chest", "Back", "Tail", "Peduncle", "Flukes"]

# The pectoral flippers stick out of the body here: along x, and from this
# distance from the middle on (the body is about 0.45 wide there).
FLIPPER_X = (-1.45, -0.35)
FLIPPER_Z = (0.44, 0.56)


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    t = min(1.0, max(0.0, (value - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def weights_of(position: Sequence[float]) -> Dict[int, float]:
    """The bones that move this vertex and how much, summing to 1."""
    index = {name: i for i, (name, _, _) in enumerate(BONES)}
    x, _, z = position
    weights: Dict[int, float] = {}

    # Along the spine: between the two nearest bones, eased so the skin bends smoothly.
    xs = [BONES[index[name]][2][0] for name in SPINE]
    if x <= xs[0]:
        weights[index[SPINE[0]]] = 1.0
    elif x >= xs[-1]:
        weights[index[SPINE[-1]]] = 1.0
    else:
        for k in range(len(xs) - 1):
            if xs[k] <= x < xs[k + 1]:
                t = smoothstep(xs[k], xs[k + 1], x)
                weights[index[SPINE[k]]] = 1.0 - t
                weights[index[SPINE[k + 1]]] = t
                break

    # The flippers: the further out, the more the flipper's bone moves it.
    if FLIPPER_X[0] <= x <= FLIPPER_X[1]:
        out = smoothstep(FLIPPER_Z[0], FLIPPER_Z[1], abs(z))
        if out > 0.0:
            flipper = index["Flipper.L" if z > 0.0 else "Flipper.R"]
            weights = {bone: w * (1.0 - out) for bone, w in weights.items()}
            weights[flipper] = weights.get(flipper, 0.0) + out

    weights = {bone: w for bone, w in weights.items() if w > 1e-4}
    total = sum(weights.values())
    return {bone: w / total for bone, w in weights.items()}


def read_glb(path: pathlib.Path) -> Tuple[Dict[str, Any], bytearray]:
    data = path.read_bytes()
    magic, version, _ = struct.unpack_from("<4sII", data, 0)
    if magic != b"glTF" or version != 2:
        raise ValueError(f"{path}: not a binary glTF 2.0")
    json_length, json_type = struct.unpack_from("<I4s", data, 12)
    if json_type != b"JSON":
        raise ValueError(f"{path}: the first chunk is not JSON")
    document = json.loads(data[20 : 20 + json_length])
    offset = 20 + json_length
    bin_length, bin_type = struct.unpack_from("<I4s", data, offset)
    if bin_type != b"BIN\x00":
        raise ValueError(f"{path}: the second chunk is not BIN")
    return document, bytearray(data[offset + 8 : offset + 8 + bin_length])


def write_glb(path: pathlib.Path, document: Dict[str, Any], binary: bytearray) -> None:
    text = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    text += b" " * (-len(text) % 4)
    binary += b"\x00" * (-len(binary) % 4)
    total = 12 + 8 + len(text) + 8 + len(binary)
    out = struct.pack("<4sII", b"glTF", 2, total)
    out += struct.pack("<I4s", len(text), b"JSON") + text
    out += struct.pack("<I4s", len(binary), b"BIN\x00") + bytes(binary)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(out)


def append_view(document: Dict[str, Any], binary: bytearray, payload: bytes) -> int:
    binary += b"\x00" * (-len(binary) % 4)
    document["bufferViews"].append(
        {"buffer": 0, "byteOffset": len(binary), "byteLength": len(payload)}
    )
    binary += payload
    document["buffers"][0]["byteLength"] = len(binary)
    return len(document["bufferViews"]) - 1


def positions_of(document: Dict[str, Any], binary: bytearray, accessor: int) -> List[Tuple]:
    spec = document["accessors"][accessor]
    if spec["componentType"] != 5126 or spec["type"] != "VEC3":
        raise ValueError("POSITION must be float VEC3")
    view = document["bufferViews"][spec["bufferView"]]
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    stride = view.get("byteStride", 12)
    return [struct.unpack_from("<3f", binary, start + i * stride) for i in range(spec["count"])]


def rig(document: Dict[str, Any], binary: bytearray) -> None:
    if document.get("skins"):
        raise ValueError("the model is rigged already")
    mesh_nodes = [i for i, node in enumerate(document["nodes"]) if "mesh" in node]
    if len(mesh_nodes) != 1:
        raise ValueError(f"expected one mesh node, got {len(mesh_nodes)}")
    mesh_node = mesh_nodes[0]
    parents = [i for i, n in enumerate(document["nodes"]) if mesh_node in n.get("children", [])]
    if len(parents) != 1:
        raise ValueError("expected the mesh under one root node")
    root = parents[0]

    # The bones as nodes, each placed relative to its parent.
    first = len(document["nodes"])
    index = {name: first + i for i, (name, _, _) in enumerate(BONES)}
    position = {name: at for name, _, at in BONES}
    for name, parent, at in BONES:
        base = position[parent] if parent else (0.0, 0.0, 0.0)
        document["nodes"].append(
            {"name": name, "translation": [a - b for a, b in zip(at, base)], "children": []}
        )
    for name, parent, _ in BONES:
        if parent:
            document["nodes"][index[parent]]["children"].append(index[name])
        else:
            document["nodes"][root]["children"].append(index[name])
    for node in document["nodes"][first:]:
        if not node["children"]:
            del node["children"]

    # The inverse bind matrices: the rest pose has no rotation, so a translation back.
    matrices = b""
    for _, _, (x, y, z) in BONES:
        matrices += struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -x, -y, -z, 1)
    view = append_view(document, binary, matrices)
    document["accessors"].append(
        {"bufferView": view, "componentType": 5126, "count": len(BONES), "type": "MAT4"}
    )
    document["skins"] = [
        {
            "name": "Dolphin",
            "inverseBindMatrices": len(document["accessors"]) - 1,
            "joints": [index[name] for name, _, _ in BONES],
            "skeleton": index[BONES[0][0]],
        }
    ]
    document["nodes"][mesh_node]["skin"] = 0

    # The weights of every vertex of every primitive, at most four bones each.
    for primitive in document["meshes"][document["nodes"][mesh_node]["mesh"]]["primitives"]:
        joints = b""
        weights = b""
        positions = positions_of(document, binary, primitive["attributes"]["POSITION"])
        for p in positions:
            pairs = sorted(weights_of(p).items(), key=lambda pair: -pair[1])[:4]
            total = sum(w for _, w in pairs)
            pairs += [(0, 0.0)] * (4 - len(pairs))
            joints += struct.pack("<4B", *[bone for bone, _ in pairs])
            weights += struct.pack("<4f", *[w / total for _, w in pairs])
        for name, payload, component, kind in [
            ("JOINTS_0", joints, 5121, "VEC4"),
            ("WEIGHTS_0", weights, 5126, "VEC4"),
        ]:
            view = append_view(document, binary, payload)
            document["accessors"].append(
                {
                    "bufferView": view,
                    "componentType": component,
                    "count": len(positions),
                    "type": kind,
                }
            )
            primitive["attributes"][name] = len(document["accessors"]) - 1

    document["asset"]["generator"] = (
        document["asset"].get("generator", "") + "; rigged by dev/rig/rig_dolphin.py"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("source", type=pathlib.Path, help="the unrigged GLB")
    parser.add_argument("target", type=pathlib.Path, help="where to write the rigged GLB")
    args = parser.parse_args()
    document, binary = read_glb(args.source)
    rig(document, binary)
    write_glb(args.target, document, binary)
    bones = ", ".join(name for name, _, _ in BONES)
    print(f"Wrote {args.target}: {len(BONES)} bones ({bones})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
