"""Rig the castaway: add a skeleton and skin weights to the unrigged GLB.

The model (prompt 12) is a child of about 1.39 m in an orange life jacket,
standing on y = 0, facing +Z (so the child's right is -X). The right arm is
raised to wave (the upper arm out to the side, the forearm up), the left arm
hangs out and down. This script adds a humanoid skeleton (hips, spine, chest,
neck, head, the arms and the legs) and binds every vertex to the one or two
nearest bones of its part of the body, so that the game can scull with the
hands, kick with the legs and wave (Models.swim, "person").

Run:
    python3 dev/rig/rig_castaway.py dev/rig/source/castaway.glb assets/models/castaway.glb
"""

import argparse
import math
import pathlib
import struct
import sys
from typing import Any, Callable, Dict, List, Sequence, Tuple

from rig_dolphin import append_view, positions_of, read_glb, write_glb

Point = Tuple[float, float, float]

# The bones: name, parent, the joint where it turns (at rest, in metres) and
# where it ends (for the weights). The rest pose has no rotations.
BONES: List[Tuple[str, str, Point, Point]] = [
    ("Hips", "", (0.0, 0.6, 0.0), (0.0, 0.8, 0.0)),
    ("Spine", "Hips", (0.0, 0.8, 0.0), (0.0, 0.95, 0.0)),
    ("Chest", "Spine", (0.0, 0.95, 0.0), (0.0, 1.12, 0.0)),
    ("Neck", "Chest", (0.0, 1.12, 0.0), (0.0, 1.18, 0.0)),
    ("Head", "Neck", (0.0, 1.18, 0.0), (0.0, 1.39, 0.0)),
    # The right arm (-X), raised: the elbow bent up.
    ("UpperArm.R", "Chest", (-0.18, 1.01, 0.0), (-0.31, 1.0, 0.0)),
    ("LowerArm.R", "UpperArm.R", (-0.31, 1.0, 0.0), (-0.31, 1.17, 0.03)),
    ("Hand.R", "LowerArm.R", (-0.31, 1.17, 0.03), (-0.31, 1.32, 0.04)),
    # The left arm (+X), out and down.
    ("UpperArm.L", "Chest", (0.18, 0.99, 0.0), (0.33, 0.86, 0.01)),
    ("LowerArm.L", "UpperArm.L", (0.33, 0.86, 0.01), (0.40, 0.77, 0.02)),
    ("Hand.L", "LowerArm.L", (0.40, 0.77, 0.02), (0.49, 0.70, 0.04)),
    # The legs.
    ("UpperLeg.R", "Hips", (-0.09, 0.6, 0.0), (-0.1, 0.3, -0.02)),
    ("LowerLeg.R", "UpperLeg.R", (-0.1, 0.3, -0.02), (-0.1, 0.09, 0.0)),
    ("Foot.R", "LowerLeg.R", (-0.1, 0.09, 0.0), (-0.1, 0.02, 0.11)),
    ("UpperLeg.L", "Hips", (0.09, 0.6, 0.0), (0.1, 0.3, -0.02)),
    ("LowerLeg.L", "UpperLeg.L", (0.1, 0.3, -0.02), (0.1, 0.09, 0.0)),
    ("Foot.L", "LowerLeg.L", (0.1, 0.09, 0.0), (0.1, 0.02, 0.11)),
]

# The torso is a little wider than this (half), beyond are the arms.
TORSO_HALF_WIDTH = 0.165

# Which vertices each part of the body may take: the arms only beside the
# torso, each leg only on its side and below the jacket.
PARTS: Dict[str, Callable[[Point], bool]] = {
    "": lambda p: True,
    ".R_arm": lambda p: p[0] < -TORSO_HALF_WIDTH and p[1] > 0.93,
    ".L_arm": lambda p: p[0] > TORSO_HALF_WIDTH and p[1] > 0.65,
    ".R_leg": lambda p: p[0] < 0.0 and p[1] < 0.66,
    ".L_leg": lambda p: p[0] > 0.0 and p[1] < 0.66,
}


def part_of(name: str) -> str:
    if name.endswith((".R", ".L")):
        side = name[-2:]
        return side + ("_arm" if "Arm" in name or "Hand" in name else "_leg")
    return ""


def distance_to_segment(p: Sequence[float], a: Point, b: Point) -> float:
    ab = [b[k] - a[k] for k in range(3)]
    ap = [p[k] - a[k] for k in range(3)]
    length = sum(c * c for c in ab)
    t = 0.0 if length == 0.0 else max(0.0, min(1.0, sum(ab[k] * ap[k] for k in range(3)) / length))
    return math.dist(p, [a[k] + ab[k] * t for k in range(3)])


def weights_of(position: Sequence[float]) -> Dict[int, float]:
    """The bones that move this vertex and how much, summing to 1: the two
    nearest bones it may belong to, the nearer much more (blended at the
    joints, where both are about as near)."""
    near: List[Tuple[float, int]] = []
    for i, (name, _, start, end) in enumerate(BONES):
        if PARTS[part_of(name)](tuple(position)):
            near.append((distance_to_segment(position, start, end), i))
    near.sort()
    pairs = [(bone, 1.0 / (d + 0.01) ** 4) for d, bone in near[:2]]
    total = sum(w for _, w in pairs)
    return {bone: w / total for bone, w in pairs if w / total > 1e-3}


def rig(document: Dict[str, Any], binary: bytearray) -> None:
    if document.get("skins"):
        raise ValueError("the model is rigged already")
    mesh_nodes = [i for i, node in enumerate(document["nodes"]) if "mesh" in node]
    if len(mesh_nodes) != 1:
        raise ValueError(f"expected one mesh node, got {len(mesh_nodes)}")
    mesh_node = mesh_nodes[0]
    if any(mesh_node in n.get("children", []) for n in document["nodes"]):
        raise ValueError("expected the mesh as the root node")
    for key in ("translation", "rotation", "scale", "matrix"):
        if key in document["nodes"][mesh_node]:
            raise ValueError("expected the mesh node without a transform")

    # A new root holds the mesh and the skeleton.
    root = len(document["nodes"])
    document["nodes"].append({"name": "castaway", "children": [mesh_node]})
    document["nodes"][mesh_node]["name"] = "Castaway_Mesh"
    for scene in document["scenes"]:
        scene["nodes"] = [root if n == mesh_node else n for n in scene["nodes"]]

    # The bones as nodes, each placed relative to its parent.
    first = len(document["nodes"])
    index = {name: first + i for i, (name, _, _, _) in enumerate(BONES)}
    joint = {name: at for name, _, at, _ in BONES}
    for name, parent, at, _ in BONES:
        base = joint[parent] if parent else (0.0, 0.0, 0.0)
        document["nodes"].append(
            {"name": name, "translation": [a - b for a, b in zip(at, base)], "children": []}
        )
    for name, parent, _, _ in BONES:
        if parent:
            document["nodes"][index[parent]]["children"].append(index[name])
        else:
            document["nodes"][root]["children"].append(index[name])
    for node in document["nodes"][first:]:
        if not node["children"]:
            del node["children"]

    # The inverse bind matrices: the rest pose has no rotation, so a translation back.
    matrices = b""
    for _, _, (x, y, z), _ in BONES:
        matrices += struct.pack("<16f", 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, -x, -y, -z, 1)
    view = append_view(document, binary, matrices)
    document["accessors"].append(
        {"bufferView": view, "componentType": 5126, "count": len(BONES), "type": "MAT4"}
    )
    document["skins"] = [
        {
            "name": "Castaway",
            "inverseBindMatrices": len(document["accessors"]) - 1,
            "joints": [index[name] for name, _, _, _ in BONES],
            "skeleton": index[BONES[0][0]],
        }
    ]
    document["nodes"][mesh_node]["skin"] = 0

    # The weights of every vertex, at most four bones each (two here).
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
        document["asset"].get("generator", "") + "; rigged by dev/rig/rig_castaway.py"
    )


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("source", type=pathlib.Path, help="the unrigged GLB")
    parser.add_argument("target", type=pathlib.Path, help="where to write the rigged GLB")
    args = parser.parse_args()
    document, binary = read_glb(args.source)
    rig(document, binary)
    write_glb(args.target, document, binary)
    bones = ", ".join(name for name, _, _, _ in BONES)
    print(f"Wrote {args.target}: {len(BONES)} bones ({bones})")
    return 0


if __name__ == "__main__":
    sys.exit(main())
