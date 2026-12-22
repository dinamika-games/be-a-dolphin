"""Make the dolphins of the three pods ready for the game.

The thirty dolphins (dev/rig/source/dolphins/pod_0P_dolphin_NN.glb, with
roster.csv: which pod, how old, how long) come rigged with their own bones
(a spine, a head and a jaw, a tail of three bones, the flippers and the fluke
halves), lying with the snout to -Z, the back up and the left side to -X, at
their own length in metres. The game moves every dolphin with one gait
(scenes/sea/dolphin/dolphin_body.gd) on the bones of Mira's rig
(dev/rig/rig_dolphin.py), whose models lie with the snout to -X, the back up
and the left side to +Z, 5.81 units from the snout to the tip of the flukes.

So this script turns each dolphin into that frame and length, and binds it
to Mira's bones: the skin of the flippers keeps its weights (each pectoral
bone becomes the flipper's), everything else is bound along the spine by
where it lies (as rig_dolphin.py binds Mira), and the eyes go with the head.
The skin's painted texture is kept as it is.

It also writes roster.json beside the models: for each, its pod (island,
cliff, far), its age (calf, young, adult, old) and whether it leads.

Run:
    python3 dev/rig/pod_dolphins.py dev/rig/source/dolphins assets/models/dolphins
"""

import argparse
import csv
import json
import pathlib
import struct
import sys
from typing import Any, Dict, List, Tuple

from rig_dolphin import BONES, SPINE, read_glb, weights_of, write_glb

# The pods of the roster, by the names the game gives them.
PODS = {"Coastal": "cliff", "Open-sea": "far", "Island": "island"}
AGES = {"Calf": "calf", "Young": "young", "Adult": "adult", "Older adult": "old"}
# Mira's model, from the snout to the tip of the flukes (rig_dolphin.py).
SNOUT = -2.71
TIP = 3.10
FORMATS = {5126: "f", 5121: "B", 5123: "H", 5125: "I"}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
Matrix = Tuple[float, ...]  # column-major 4x4, as glTF stores them


def multiply(a: Matrix, b: Matrix) -> Matrix:
    return tuple(
        sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4)) for c in range(4) for r in range(4)
    )


def local_matrix(node: Dict[str, Any]) -> Matrix:
    if "matrix" in node:
        return tuple(node["matrix"])
    x, y, z, w = node.get("rotation", (0.0, 0.0, 0.0, 1.0))
    sx, sy, sz = node.get("scale", (1.0, 1.0, 1.0))
    tx, ty, tz = node.get("translation", (0.0, 0.0, 0.0))
    return (
        (1 - 2 * (y * y + z * z)) * sx,
        (2 * (x * y + z * w)) * sx,
        (2 * (x * z - y * w)) * sx,
        0.0,
        (2 * (x * y - z * w)) * sy,
        (1 - 2 * (x * x + z * z)) * sy,
        (2 * (y * z + x * w)) * sy,
        0.0,
        (2 * (x * z + y * w)) * sz,
        (2 * (y * z - x * w)) * sz,
        (1 - 2 * (x * x + y * y)) * sz,
        0.0,
        tx,
        ty,
        tz,
        1.0,
    )


def skinning(document: Dict[str, Any], binary: bytearray) -> List[Matrix]:
    """Each joint's matrix at rest (its place times its inverse bind), which
    carries the bound vertices to where the model shows them at rest."""
    parent = {c: k for k, node in enumerate(document["nodes"]) for c in node.get("children", [])}

    def world(k: int) -> Matrix:
        here = local_matrix(document["nodes"][k])
        return multiply(world(parent[k]), here) if k in parent else here

    skin = document["skins"][0]
    binds = read(document, binary, skin["inverseBindMatrices"])
    return [multiply(world(j), bind) for j, bind in zip(skin["joints"], binds)]


def carried(matrices: List[Matrix], joints: Tuple, weights: Tuple, p: Tuple, w: float) -> Tuple:
    """A point (w = 1) or a direction (w = 0) skinned by the blend of the joints."""
    out = [0.0, 0.0, 0.0]
    for j, share in zip(joints, weights):
        if share <= 0.0:
            continue
        m = matrices[j]
        for r in range(3):
            out[r] += share * (m[r] * p[0] + m[4 + r] * p[1] + m[8 + r] * p[2] + m[12 + r] * w)
    return tuple(out)


def read(document: Dict[str, Any], binary: bytearray, accessor: int) -> List[Tuple]:
    spec = document["accessors"][accessor]
    view = document["bufferViews"][spec["bufferView"]]
    size = SIZES[spec["type"]]
    code = FORMATS[spec["componentType"]]
    step = view.get("byteStride", size * struct.calcsize(code))
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    return [
        struct.unpack_from("<" + code * size, binary, start + k * step)
        for k in range(spec["count"])
    ]


def turned(p: Tuple[float, ...]) -> Tuple[float, float, float]:
    """From the source's frame (snout -Z, left -X) to the game's (snout -X, left +Z)."""
    return (p[2], p[1], -p[0])


class Writer:
    """A new binary glTF, built up buffer view by buffer view."""

    def __init__(self) -> None:
        self.document: Dict[str, Any] = {
            "asset": {"version": "2.0", "generator": "dev/rig/pod_dolphins.py"},
            "buffers": [{"byteLength": 0}],
            "bufferViews": [],
            "accessors": [],
        }
        self.binary = bytearray()

    def view(self, payload: bytes) -> int:
        self.binary += b"\x00" * (-len(self.binary) % 4)
        self.document["bufferViews"].append(
            {"buffer": 0, "byteOffset": len(self.binary), "byteLength": len(payload)}
        )
        self.binary += payload
        self.document["buffers"][0]["byteLength"] = len(self.binary)
        return len(self.document["bufferViews"]) - 1

    def accessor(self, values: List[Tuple], component: int, kind: str, bounds: bool = False) -> int:
        code = FORMATS[component]
        payload = b"".join(struct.pack("<" + code * len(v), *v) for v in values)
        spec: Dict[str, Any] = {
            "bufferView": self.view(payload),
            "componentType": component,
            "count": len(values),
            "type": kind,
        }
        if bounds:
            spec["min"] = [min(v[k] for v in values) for k in range(len(values[0]))]
            spec["max"] = [max(v[k] for v in values) for k in range(len(values[0]))]
        self.document["accessors"].append(spec)
        return len(self.document["accessors"]) - 1


def convert(source: pathlib.Path, target: pathlib.Path) -> str:
    document, binary = read_glb(source)
    joints_of_skin = document["skins"][0]["joints"]
    joint_names = [document["nodes"][j]["name"] for j in joints_of_skin]
    index = {name: k for k, (name, _, _) in enumerate(BONES)}
    flipper_of = {"pectoral.L": index["Flipper.L"], "pectoral.R": index["Flipper.R"]}

    # Every primitive, as the model shows it at rest, turned into the game's frame.
    matrices = skinning(document, binary)
    parts = []
    for node in document["nodes"]:
        if "mesh" not in node:
            continue
        for primitive in document["meshes"][node["mesh"]]["primitives"]:
            attributes = primitive["attributes"]
            bound_joints = read(document, binary, attributes["JOINTS_0"])
            bound_weights = read(document, binary, attributes["WEIGHTS_0"])
            rest = [
                carried(matrices, js, ws, q, 1.0)
                for q, js, ws in zip(
                    read(document, binary, attributes["POSITION"]), bound_joints, bound_weights
                )
            ]
            facing = []
            for q, js, ws in zip(
                read(document, binary, attributes["NORMAL"]), bound_joints, bound_weights
            ):
                n = carried(matrices, js, ws, q, 0.0)
                size = max(1e-9, sum(c * c for c in n) ** 0.5)
                facing.append(tuple(c / size for c in n))
            parts.append(
                {
                    "eye": node["name"].startswith("Eye"),
                    "material": primitive.get("material"),
                    "positions": [turned(q) for q in rest],
                    "normals": [turned(n) for n in facing],
                    "uvs": read(document, binary, attributes["TEXCOORD_0"]),
                    "joints": bound_joints,
                    "weights": bound_weights,
                    "indices": [i[0] for i in read(document, binary, primitive["indices"])],
                }
            )

    # The length: the body from the snout to the tip of the flukes, to Mira's.
    xs = [p[0] for part in parts if not part["eye"] for p in part["positions"]]
    scale = (TIP - SNOUT) / (max(xs) - min(xs))
    shift = SNOUT - min(xs) * scale

    out = Writer()
    doc = out.document
    # The materials as they are; the textures' images move over byte for byte.
    doc["materials"] = document["materials"]
    if "images" in document:
        doc["images"] = []
        for image in document["images"]:
            view = document["bufferViews"][image["bufferView"]]
            start = view.get("byteOffset", 0)
            payload = bytes(binary[start : start + view["byteLength"]])
            doc["images"].append(
                {
                    "name": image.get("name", ""),
                    "mimeType": image["mimeType"],
                    "bufferView": out.view(payload),
                }
            )
        doc["textures"] = document["textures"]
        if "samplers" in document:
            doc["samplers"] = document["samplers"]

    primitives = []
    for part in parts:
        positions = [(p[0] * scale + shift, p[1] * scale, p[2] * scale) for p in part["positions"]]
        joints: List[Tuple[int, ...]] = []
        weights: List[Tuple[float, ...]] = []
        for p, js, ws in zip(positions, part["joints"], part["weights"]):
            bound: Dict[int, float] = {}
            if part["eye"]:
                bound[index["Head"]] = 1.0
            else:
                flipper = {}
                for j, w in zip(js, ws):
                    name = joint_names[j]
                    if name in flipper_of and w > 0.0:
                        flipper[flipper_of[name]] = flipper.get(flipper_of[name], 0.0) + w
                on_flippers = min(1.0, sum(flipper.values()))
                # Along the spine by where it lies along the body only (Mira's
                # flippers are elsewhere than this dolphin's).
                spine = {
                    bone: w
                    for bone, w in weights_of((p[0], p[1], 0.0)).items()
                    if BONES[bone][0] in SPINE
                }
                whole = sum(spine.values()) or 1.0
                for bone, w in spine.items():
                    bound[bone] = w / whole * (1.0 - on_flippers)
                for bone, w in flipper.items():
                    bound[bone] = bound.get(bone, 0.0) + w
            pairs = sorted(bound.items(), key=lambda item: -item[1])[:4]
            whole = sum(w for _, w in pairs) or 1.0
            pairs += [(0, 0.0)] * (4 - len(pairs))
            joints.append(tuple(j for j, _ in pairs))
            weights.append(tuple(w / whole for _, w in pairs))
        attributes = {
            "POSITION": out.accessor(positions, 5126, "VEC3", bounds=True),
            "NORMAL": out.accessor(part["normals"], 5126, "VEC3"),
            "TEXCOORD_0": out.accessor(part["uvs"], 5126, "VEC2"),
            "JOINTS_0": out.accessor(joints, 5121, "VEC4"),
            "WEIGHTS_0": out.accessor(weights, 5126, "VEC4"),
        }
        primitive: Dict[str, Any] = {
            "attributes": attributes,
            "indices": out.accessor([(i,) for i in part["indices"]], 5125, "SCALAR"),
        }
        if part["material"] is not None:
            primitive["material"] = part["material"]
        primitives.append(primitive)
    doc["meshes"] = [{"name": "Dolphin", "primitives": primitives}]

    # The bones of Mira's rig, at rest without rotations (as rig_dolphin.py makes them).
    doc["nodes"] = [{"name": "Dolphin", "children": []}, {"name": "Skin", "mesh": 0, "skin": 0}]
    first = len(doc["nodes"])
    node_of = {name: first + k for k, (name, _, _) in enumerate(BONES)}
    at_of = {name: at for name, _, at in BONES}
    for name, parent, at in BONES:
        base = at_of[parent] if parent else (0.0, 0.0, 0.0)
        doc["nodes"].append({"name": name, "translation": [a - b for a, b in zip(at, base)]})
    for name, parent, _ in BONES:
        holder = doc["nodes"][node_of[parent]] if parent else doc["nodes"][0]
        holder.setdefault("children", []).append(node_of[name])
    doc["nodes"][0]["children"].insert(0, 1)
    doc["skins"] = [
        {
            "name": "Dolphin",
            "inverseBindMatrices": out.accessor(
                [(1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -x, -y, -z, 1) for _, _, (x, y, z) in BONES],
                5126,
                "MAT4",
            ),
            "joints": [node_of[name] for name, _, _ in BONES],
            "skeleton": node_of[BONES[0][0]],
        }
    ]
    doc["scenes"] = [{"name": "Scene", "nodes": [0]}]
    doc["scene"] = 0
    write_glb(target, doc, out.binary)
    vertices = sum(len(part["positions"]) for part in parts)
    return f"{vertices} vertices, scaled {scale:.3f}"


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument(
        "source", type=pathlib.Path, help="the folder of the dolphins and roster.csv"
    )
    parser.add_argument("target", type=pathlib.Path, help="where to write the models")
    args = parser.parse_args()
    args.target.mkdir(parents=True, exist_ok=True)
    roster = {}
    with open(args.source / "roster.csv", newline="", encoding="utf-8") as file:
        for row in csv.DictReader(file):
            pod = PODS[row["pod"]]
            number = int(row["id"].rsplit("_", 1)[1])
            name = f"{pod}_{number:02d}"
            told = convert(args.source / f"{row['id']}.glb", args.target / f"{name}.glb")
            roster[name] = {
                "pod": pod,
                "age": AGES[row["age_category"]],
                "leads": row["role"] == "Leader",
                "length": float(row["body_length_m"]),
            }
            print(f"{name}: {told}")
    (args.target / "roster.json").write_text(json.dumps(roster, indent=1) + "\n", encoding="utf-8")
    print(f"Wrote {len(roster)} dolphins to {args.target}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
