"""Texture the veterinarians anew, and rig their fingers.

The figures (dev/rig/source/veterinarians/veterinarian_NN.glb, as generated)
are coloured by projecting three photographs of the person (an atlas: from
the front, from the left side, from the back; orthographic) onto the mesh;
but as generated, every triangle takes the front or the back photograph, so
that whatever faces the sides (the arms, the flanks, the legs) is smeared
with the streaks the atlas is filled with past the person. This script maps
every triangle anew into the photograph which faces it best among those
that see it (a depth buffer for each), the side one serving both sides
(mirrored). The side photograph's place in the atlas is found for each
figure: where the colours it gives agree with the front's, on what both see.

The photographs carry the light they were taken in: the flanks and armpits
dark where the arms hung by them, the outlines darkened. Once the arms move,
that shade goes with the cloth, so the clothes are de-lit, as photogrammetric
textures are (Agisoft De-Lighter, Unity's De-Lighting Tool): the scrubs are of
one dye, so each pixel of them is brought to their usual brightness by its
neighbourhood's, keeping only the finer detail (wrinkles, stitching); the
game lights them anew. What no photograph sees squarely (the flanks behind
the hanging arms, faces seen at a slant, where the photographs give the
smear past the outline) is coloured as the nearest cloth seen squarely, of
its usual colour (as Waechter, Moehrle and Goesele, "Let there be color!",
2014, leave the views seen badly out).

As generated, they are skinned so that the hips are bound partly to the
hands hanging by them, the flanks to the arms, the shirt to the thighs:
standing, nothing shows, but a raised hand drags a sheet of the hip up with
it, and a raised knee tears the hem. This script rebinds whatever is bound to
a part of the body it is not of (another part's bones, as capsules, are
nearer than its own) to the nearest bone of the part it is of. Where the
parts meet (the armpits, the hips) the weights are then smoothed, so that the
skin there bends rather than creases (as the smooth weights of skinning tools
do), and again about any triangle that folds over in a test pose.

They come rigged with 17 bones down to the hands, and their hands are made
as mittens: the four fingers are one shape, the thumb a nub at the radial
edge. This script adds, to each hand, the bones such a hand can bend with:

* Fingers1.X at the knuckles (the metacarpophalangeal joints), and Fingers2.X
  at the middle joints (the proximal interphalangeal ones, the distal joints
  bending with them), the four fingers together;
* Thumb.X at the base of the thumb.

Each new bone's rest frame has +Y along the bone, +Z out of the palm's side
(the way the fingers curl) and +X the axis they curl about, so that a turn
about +X by a positive angle flexes it (VetMotion). The vertices bound to the
hand are shared out between the hand and the new bones by where they lie
along it, blended over a few millimetres at each joint.

Run:
    python3 dev/rig/vet_rig.py dev/rig/source/veterinarians assets/models
"""

import argparse
import io
import math
import pathlib
import struct
import sys
from typing import Any, Dict, List, Sequence, Tuple

from PIL import Image, ImageFilter

from rig_dolphin import append_view, read_glb, smoothstep, write_glb

Vector = Tuple[float, float, float]
Matrix = List[float]  # 4x4, column-major, as in glTF

# The knuckles and the middle joints, as shares of the hand's length from the
# wrist; the blend across a joint (metres).
KNUCKLES = 0.56
MIDDLES = 0.78
BLEND = 0.006
# The thumb: where along the hand it stands out (shares of the length), and how
# far out to the side its vertices start (a share of the half width).
THUMB_FROM = 0.25
THUMB_TO = 0.72
THUMB_OUT = 0.45

# The photographs: the axes of the mesh they show across and up, and the way
# they look from (the side one shows the left side, +X, and stands in for the
# right one, mirrored). The side one's scale is the front one's.
VIEWS = {
    "front": ((0, 1), (0.0, 0.0, 1.0)),
    "back": ((0, 1), (0.0, 0.0, -1.0)),
    "left": ((2, 1), (1.0, 0.0, 0.0)),
    "right": ((2, 1), (-1.0, 0.0, 0.0)),
}
# The depth buffers' cells (metres), and how far behind the nearest surface a
# triangle is still seen; the side photograph differs a little from the mesh
# (the arms), so whatever stands in front of it within this much across hides
# a triangle from it too.
CELL = 0.006
SEEN_WITHIN = 0.02
HIDDEN_NEAR = 0.04
# Inside an arm's outline in the side photograph, grown this much, only the
# arm takes it (the flank behind it shows once the arm moves).
ARM_AROUND = 0.07
# (Only by what stands this far in front: another part, not its own roundness.)
SEEN_BEHIND = 0.07
# A photograph seen at a slant is worth this much less than one seen straight.
SLANT = 0.25

SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
FORMATS = {5126: "f", 5121: "B", 5123: "H", 5125: "I"}


def read(document: Dict[str, Any], binary: bytearray, accessor: int) -> List[Tuple]:
    spec = document["accessors"][accessor]
    view = document["bufferViews"][spec["bufferView"]]
    count = SIZES[spec["type"]]
    code = FORMATS[spec["componentType"]]
    size = struct.calcsize("<" + code)
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    stride = view.get("byteStride", count * size)
    return [
        struct.unpack_from(f"<{count}{code}", binary, start + i * stride)
        for i in range(spec["count"])
    ]


def transform(m: Matrix, p: Sequence[float]) -> Vector:
    return (
        m[0] * p[0] + m[4] * p[1] + m[8] * p[2] + m[12],
        m[1] * p[0] + m[5] * p[1] + m[9] * p[2] + m[13],
        m[2] * p[0] + m[6] * p[1] + m[10] * p[2] + m[14],
    )


def multiply(a: Matrix, b: Matrix) -> Matrix:
    return [sum(a[k * 4 + r] * b[c * 4 + k] for k in range(4)) for c in range(4) for r in range(4)]


def rigid_inverse(m: Matrix) -> Matrix:
    """The inverse of a turn and a shift."""
    rows = [[m[c * 4 + r] for c in range(3)] for r in range(3)]
    t = (m[12], m[13], m[14])
    out = [0.0] * 16
    for r in range(3):
        for c in range(3):
            out[c * 4 + r] = rows[c][r]
    for r in range(3):
        out[12 + r] = -sum(rows[k][r] * t[k] for k in range(3))
    out[15] = 1.0
    return out


def cross(a: Vector, b: Vector) -> Vector:
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a: Sequence[float], b: Sequence[float]) -> float:
    return sum(x * y for x, y in zip(a, b))


def normalized(a: Sequence[float]) -> Vector:
    length = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / length, a[1] / length, a[2] / length)


def quaternion(x: Vector, y: Vector, z: Vector) -> List[float]:
    """Of the turn whose basis has these columns."""
    m = [[x[0], y[0], z[0]], [x[1], y[1], z[1]], [x[2], y[2], z[2]]]
    trace = m[0][0] + m[1][1] + m[2][2]
    if trace > 0.0:
        s = math.sqrt(trace + 1.0) * 2.0
        q = [(m[2][1] - m[1][2]) / s, (m[0][2] - m[2][0]) / s, (m[1][0] - m[0][1]) / s, s / 4]
    elif m[0][0] > m[1][1] and m[0][0] > m[2][2]:
        s = math.sqrt(1.0 + m[0][0] - m[1][1] - m[2][2]) * 2.0
        q = [s / 4, (m[0][1] + m[1][0]) / s, (m[0][2] + m[2][0]) / s, (m[2][1] - m[1][2]) / s]
    elif m[1][1] > m[2][2]:
        s = math.sqrt(1.0 + m[1][1] - m[0][0] - m[2][2]) * 2.0
        q = [(m[0][1] + m[1][0]) / s, s / 4, (m[1][2] + m[2][1]) / s, (m[0][2] - m[2][0]) / s]
    else:
        s = math.sqrt(1.0 + m[2][2] - m[0][0] - m[1][1]) * 2.0
        q = [(m[0][2] + m[2][0]) / s, (m[1][2] + m[2][1]) / s, s / 4, (m[1][0] - m[0][1]) / s]
    return q


def local(at: Vector, x: Vector, y: Vector, z: Vector) -> Matrix:
    return [*x, 0.0, *y, 0.0, *z, 0.0, *at, 1.0]


def hand(
    side: str,
    hand_bind: Matrix,
    points: List[Vector],
) -> Tuple[Dict[str, Tuple[Matrix, str]], Any]:
    """The new bones of one hand (their frames in the hand's, and parents), and
    how to share a vertex (in the hand's frame) out between them."""
    length = max(p[1] for p in points)
    tips = [p for p in points if p[1] > MIDDLES * length]
    middle = (sum(p[0] for p in tips) / len(tips), 0.0, sum(p[2] for p in tips) / len(tips))
    # The palm across: the long axis of the fingers' section.
    xx = sum((p[0] - middle[0]) ** 2 for p in tips)
    zz = sum((p[2] - middle[2]) ** 2 for p in tips)
    xz = sum((p[0] - middle[0]) * (p[2] - middle[2]) for p in tips)
    angle = 0.5 * math.atan2(2.0 * xz, xx - zz)
    across = (math.cos(angle), 0.0, math.sin(angle))
    # The thumb at the radial edge: -X of the left hand, +X of the right (as made).
    radial = -1.0 if side == "L" else 1.0
    if across[0] * radial < 0.0:
        across = (-across[0], 0.0, -across[2])
    # The palm faces the body (-X of the left hand in the figure, +X of the
    # right): its normal across the fingers, out of the palm.
    palm = normalized(cross(across, (0.0, 1.0, 0.0)))
    hand_global = rigid_inverse(hand_bind)
    inward = (-1.0 if side == "L" else 1.0, 0.0, 0.0)
    if (
        dot(transform(hand_global, palm), inward) - dot(transform(hand_global, (0, 0, 0)), inward)
        < 0
    ):
        palm = (-palm[0], 0.0, -palm[2])
    half = max(abs(dot((p[0] - middle[0], 0.0, p[2] - middle[2]), across)) for p in tips)

    y = (0.0, 1.0, 0.0)
    curl = cross(y, palm)
    bones: Dict[str, Tuple[Matrix, str]] = {}
    knuckles = (middle[0], KNUCKLES * length, middle[2])
    bones[f"Fingers1.{side}"] = (local(knuckles, curl, y, palm), f"Hand.{side}")
    bones[f"Fingers2.{side}"] = (
        local((0.0, (MIDDLES - KNUCKLES) * length, 0.0), (1, 0, 0), (0, 1, 0), (0, 0, 1)),
        f"Fingers1.{side}",
    )

    # The thumb: from its base by the palm to the farthest of its nub.
    def out_of(p: Vector) -> float:
        return dot((p[0] - middle[0], 0.0, p[2] - middle[2]), across)

    nub = [
        p
        for p in points
        if THUMB_FROM * length < p[1] < THUMB_TO * length and out_of(p) > THUMB_OUT * half
    ]
    tip = max(nub, key=lambda p: out_of(p) + p[1] * 0.5) if nub else (0.0, 0.5 * length, 0.0)
    base = (
        middle[0] + across[0] * half * 0.3,
        THUMB_FROM * length,
        middle[2] + across[2] * half * 0.3,
    )
    along = normalized((tip[0] - base[0], tip[1] - base[1], tip[2] - base[2]))
    thumb_palm = normalized(
        tuple(palm[k] - along[k] * dot(palm, along) for k in range(3))  # type: ignore[arg-type]
    )
    bones[f"Thumb.{side}"] = (
        local(base, cross(along, thumb_palm), along, thumb_palm),
        f"Hand.{side}",
    )

    def share(p: Vector) -> Dict[str, float]:
        thumb = smoothstep(THUMB_OUT * half - 0.004, THUMB_OUT * half + 0.004, out_of(p))
        thumb *= smoothstep(THUMB_FROM * length, THUMB_FROM * length + 0.01, p[1])
        thumb *= 1.0 - smoothstep(THUMB_TO * length - 0.004, THUMB_TO * length + 0.004, p[1])
        first = smoothstep(KNUCKLES * length - BLEND, KNUCKLES * length + BLEND, p[1])
        second = smoothstep(MIDDLES * length - BLEND, MIDDLES * length + BLEND, p[1])
        rest = 1.0 - thumb
        return {
            f"Hand.{side}": rest * (1.0 - first),
            f"Fingers1.{side}": rest * (first - second),
            f"Fingers2.{side}": rest * second,
            f"Thumb.{side}": thumb,
        }

    return bones, share


def fit(points: List[Tuple[float, float]], values: List[float]) -> List[float]:
    """Least squares: value = a x + b y + c."""
    rows = [(x, y, 1.0) for x, y in points]
    m = [[sum(r[i] * r[j] for r in rows) for j in range(3)] for i in range(3)]
    t = [sum(r[i] * v for r, v in zip(rows, values)) for i in range(3)]

    def det(a: List[List[float]]) -> float:
        return (
            a[0][0] * (a[1][1] * a[2][2] - a[1][2] * a[2][1])
            - a[0][1] * (a[1][0] * a[2][2] - a[1][2] * a[2][0])
            + a[0][2] * (a[1][0] * a[2][1] - a[1][1] * a[2][0])
        )

    whole = det(m)
    out = []
    for k in range(3):
        a = [row[:] for row in m]
        for r in range(3):
            a[r][k] = t[r]
        out.append(det(a) / whole)
    return out


def depths(
    positions: List[Vector],
    triangles: List[List[int]],
    axes: Tuple[int, int],
    toward: Vector,
    near: float,
) -> Tuple[Dict[Tuple[int, int], float], Any]:
    """The nearest surface to a photograph, cell by cell: its depth (larger is
    nearer), and the depth of a point."""
    deep = next(k for k in range(3) if k not in axes)
    sign = toward[deep]

    def depth(p: Sequence[float]) -> float:
        return p[deep] * sign

    buffer: Dict[Tuple[int, int], float] = {}
    for triangle in triangles:
        corners = [positions[i] for i in triangle]
        flat = [(c[axes[0]] / CELL, c[axes[1]] / CELL, depth(c)) for c in corners]
        (x0, y0, d0), (x1, y1, d1), (x2, y2, d2) = flat
        area = (x1 - x0) * (y2 - y0) - (x2 - x0) * (y1 - y0)
        if abs(area) < 1e-9:
            continue
        for x in range(math.floor(min(x0, x1, x2)), math.ceil(max(x0, x1, x2)) + 1):
            for y in range(math.floor(min(y0, y1, y2)), math.ceil(max(y0, y1, y2)) + 1):
                a = ((x1 - x) * (y2 - y) - (x2 - x) * (y1 - y)) / area
                b = ((x2 - x) * (y0 - y) - (x0 - x) * (y2 - y)) / area
                c = 1.0 - a - b
                if min(a, b, c) < -0.05:
                    continue
                d = a * d0 + b * d1 + c * d2
                if d > buffer.get((x, y), -1e9):
                    buffer[(x, y)] = d

    # The nearest within HIDDEN_NEAR of each cell (a square, by rows and columns).
    reach = round(near / CELL)
    rows: Dict[Tuple[int, int], float] = {}
    for (x, y), d in buffer.items():
        for dx in range(-reach, reach + 1):
            key = (x + dx, y)
            if d > rows.get(key, -1e9):
                rows[key] = d
    grown: Dict[Tuple[int, int], float] = {}
    for (x, y), d in rows.items():
        for dy in range(-reach, reach + 1):
            key = (x, y + dy)
            if d > grown.get(key, -1e9):
                grown[key] = d

    def seen(p: Sequence[float]) -> bool:
        cell = (round(p[axes[0]] / CELL), round(p[axes[1]] / CELL))
        return (
            depth(p) > buffer.get(cell, -1e9) - SEEN_WITHIN
            and depth(p) > grown.get(cell, -1e9) - SEEN_BEHIND
        )

    return buffer, seen


# A triangle is seen well by a photograph scored so (how square it faces it).
SEEN_WELL = 0.3
# The cells in which to look for the nearest triangles seen well (metres), and
# how many of them to take the most usual colour of.
FILL_CELL = 0.03
FILL_FROM = 12
# Seen squarely: scored so; the colours are weighed against the scores so
# (the sum of the channels' differences per point of score), and a colour
# off the usual of its part by so much at a slant is filled.
SQUARE = 0.6
# The clothes seen at a slant short of this are filled (a seam stretched
# along the photograph is worse than plain cloth).
CLOTHES_SEEN_WELL = 0.7
OFF_WEIGHT = 150.0
TOO_UNUSUAL = 90
# The shoes reach so high above the ankle joints (metres).
ANKLE_ABOVE = 0.02
# The triangles of the clothes to fill from are off their usual colour by
# less than this.
SOURCE_OFF = 70


def skin_like(c: Sequence[int]) -> bool:
    """Whether a colour is of skin (warm, red over blue), not of the clothes."""
    r, g, b = c[0], c[1], c[2]
    return r > b + 25 and r > g + 5


# De-lighting the clothes: the light over them varies slowly, so each pixel is
# brought to the clothes' usual brightness by its neighbourhood's (a blur this
# wide, in pixels), keeping the finer detail (wrinkles, stitching) within
# these bounds.
DELIGHT_BLUR = 16
DETAIL_LOW = 0.82
DETAIL_HIGH = 1.18


def cloth(c: Sequence[int]) -> bool:
    """Whether a colour is of the scrubs (teal: green and blue over red)."""
    return c[1] > c[0] * 1.25 + 5 and c[2] > c[0] * 1.15 + 3


def delight(atlas: Image.Image) -> Image.Image:
    """Takes the light the photographs were taken in off the clothes (as the
    photogrammetric de-lighters do), so that the shade under the arms and
    along the outlines does not go with them as they move: the game lights
    them anew."""
    pixels = list(atlas.getdata())
    brightness = [(r * 299 + g * 587 + b * 114) // 1000 for r, g, b in pixels]
    mask = [cloth(c) for c in pixels]
    masked = Image.new("L", atlas.size)
    masked.putdata([l if m else 0 for l, m in zip(brightness, mask)])
    weight = Image.new("L", atlas.size)
    weight.putdata([255 if m else 0 for m in mask])
    blur = ImageFilter.GaussianBlur(DELIGHT_BLUR)
    near = list(masked.filter(blur).getdata())
    share = list(weight.filter(blur).getdata())
    of_cloth = sorted(l for l, m in zip(brightness, mask) if m)
    usual = of_cloth[len(of_cloth) // 2] if of_cloth else 128
    out = []
    for c, l, m, n, w in zip(pixels, brightness, mask, near, share):
        if not m or w < 8 or l < 1:
            out.append(c)
            continue
        around = n * 255.0 / w
        detail = min(DETAIL_HIGH, max(DETAIL_LOW, l / max(around, 1.0)))
        scale = usual * detail / l
        out.append(tuple(min(255, int(ch * scale + 0.5)) for ch in c))
    result = Image.new("RGB", atlas.size)
    result.putdata(out)
    return result


def retexture(
    document: Dict[str, Any],
    binary: bytearray,
    mesh: Dict[str, list],
    names: List[str],
    binds: List[Matrix],
) -> Dict[str, list]:
    """Maps every triangle into the photograph that faces it best among those
    that see it; the vertices are split where the photographs meet."""
    positions: List[Vector] = mesh["POSITION"]
    uvs = mesh["TEXCOORD_0"]
    triangles = mesh["triangles"]
    normals = []
    for t in triangles:
        a, b, c = (positions[i] for i in t)
        normals.append(normalized(cross(tuple(b[k] - a[k] for k in range(3)), tuple(c[k] - a[k] for k in range(3)))))  # type: ignore[arg-type]

    # The front and the back photographs: as the mesh maps them.
    # (Robustly: some corners on the seams carry the other photograph. The
    # front is fitted first; the back starts as its mirror, half the atlas
    # lower.)
    maps: Dict[str, Tuple[List[float], List[float]]] = {}
    for view in ("front", "back"):
        axes, toward = VIEWS[view]
        corners = sorted({i for t, n in zip(triangles, normals) if dot(n, toward) > 0.8 for i in t})
        points = [(positions[i][axes[0]], positions[i][axes[1]]) for i in corners]
        if view == "front":
            mu = fit(points, [uvs[i][0] for i in corners])
            mv = fit(points, [uvs[i][1] for i in corners])
        else:
            fu, fv = maps["front"]
            mu, mv = [-fu[0], 0.0, fu[2]], [0.0, fv[1], fv[2] + 0.5]
        for attempt in range(3):
            kept = [
                (i, (x, y))
                for i, (x, y) in zip(corners, points)
                if abs(mu[0] * x + mu[1] * y + mu[2] - uvs[i][0])
                + abs(mv[0] * x + mv[1] * y + mv[2] - uvs[i][1])
                < 0.03 / (attempt + 1)
            ]
            mu = fit([q for _, q in kept], [uvs[i][0] for i, _ in kept])
            mv = fit([q for _, q in kept], [uvs[i][1] for i, _ in kept])
        maps[view] = (mu, mv)
    front_u, front_v = maps["front"]

    material = document["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image_index = document["textures"][material]["source"]
    view_spec = document["bufferViews"][document["images"][image_index]["bufferView"]]
    start = view_spec.get("byteOffset", 0)
    atlas = delight(
        Image.open(io.BytesIO(bytes(binary[start : start + view_spec["byteLength"]]))).convert(
            "RGB"
        )
    )
    stored = io.BytesIO()
    atlas.save(stored, "JPEG", quality=92)
    document["images"][image_index]["bufferView"] = append_view(document, binary, stored.getvalue())
    document["images"][image_index]["mimeType"] = "image/jpeg"
    width, height = atlas.size

    def colour(u: float, v: float) -> Tuple[int, int, int]:
        x = min(width - 1, max(0, int(u * width)))
        y = min(height - 1, max(0, int(v * height)))
        return atlas.getpixel((x, y))  # type: ignore[return-value]

    def project(view: str, p: Sequence[float], across: float) -> Tuple[float, float]:
        if view in maps:
            mu, mv = maps[view]
            return (mu[0] * p[0] + mu[1] * p[1] + mu[2], mv[0] * p[0] + mv[1] * p[1] + mv[2])
        # The side: the depth (+Z, her front, to the left) at the front's scale.
        return (across - front_u[0] * p[2], front_v[1] * p[1] + front_v[2])

    # Where the side photograph stands across: the colours agree best with the
    # front photograph's on the points both see at a slant.
    both = [positions[t[0]] for t, n in zip(triangles, normals) if n[0] > 0.45 and n[2] > 0.45]
    best = (1e18, 0.75)
    for step in range(-60, 61):
        across = 0.75 + step * 0.001
        error = 0.0
        for p in both:
            a = colour(*project("front", p, across))
            b = colour(*project("left", p, across))
            error += sum(abs(a[k] - b[k]) for k in range(3))
        best = min(best, (error, across))
    across = best[1]

    # Which arm, if any, each triangle is of (by the bone bound most), and the
    # outline of each arm in the side photograph.
    arm_of = []
    for t in triangles:
        bound: Dict[int, float] = {}
        for i in t:
            for j, w in zip(mesh["JOINTS_0"][i], mesh["WEIGHTS_0"][i]):
                bound[j] = bound.get(j, 0.0) + w
        name = names[max(bound, key=lambda j: bound[j])]
        arm_of.append(name[-1] if name.split(".")[0] in ("UpperArm", "Forearm", "Hand") else "")
    reach = round(ARM_AROUND / CELL)
    outlines: Dict[str, set] = {"L": set(), "R": set()}
    for t, arm in zip(triangles, arm_of):
        if not arm:
            continue
        for i in t:
            p = positions[i]
            z, y = round(p[2] / CELL), round(p[1] / CELL)
            for dz in range(-reach, reach + 1, 2):
                for dy in range(-reach, reach + 1, 2):
                    outlines[arm].add((z + dz, y + dy))

    def behind_arm(t: List[int], arm_side: str, own: str) -> bool:
        if own == arm_side:
            return False
        return any(
            (round(positions[i][2] / CELL), round(positions[i][1] / CELL)) in outlines[arm_side]
            for i in t
        )

    seen = {
        view: depths(
            positions, triangles, *VIEWS[view], HIDDEN_NEAR if view in ("left", "right") else 0.0
        )[1]
        for view in VIEWS
    }

    # The part of the body of each triangle, and the colour the front (or the
    # back) photograph gives the clothes (the trunk below the chest, the legs).
    def part_of_triangle(t: List[int]) -> str:
        bound: Dict[int, float] = {}
        for i in t:
            for j, w in zip(mesh["JOINTS_0"][i], mesh["WEIGHTS_0"][i]):
                bound[j] = bound.get(j, 0.0) + w
        return names[max(bound, key=lambda j: bound[j])]

    bones_of = [part_of_triangle(t) for t in triangles]
    # The shoes: below the ankles, whichever bone they move with.
    ankle = (
        min(rigid_inverse(binds[names.index(f"Foot.{side}")])[13] for side in "LR") + ANKLE_ABOVE
    )
    for k, t in enumerate(triangles):
        if (
            bones_of[k].split(".")[0] in ("Shin", "Foot")
            and max(positions[i][1] for i in t) < ankle
        ):
            bones_of[k] = "Foot." + (bones_of[k].split(".") + ["L"])[1]
        elif bones_of[k].startswith("Foot"):
            bones_of[k] = "Shin." + bones_of[k].split(".")[1]
    chest_y = rigid_inverse(binds[names.index("Chest")])[13] if binds else 1e9

    def middle_of(t: List[int]) -> Vector:
        return tuple(sum(positions[i][k] for i in t) / 3.0 for k in range(3))  # type: ignore[return-value]

    def clothes(t: List[int], bone: str) -> bool:
        kind = bone.split(".")[0]
        return kind in ("Thigh", "Shin") or (
            kind in ("Hips", "Spine") and middle_of(t)[1] < chest_y
        )

    chosen: List[str] = []
    quality: List[float] = []
    all_scores: List[List[Tuple[float, str]]] = []
    for t, n, arm, bone in zip(triangles, normals, arm_of, bones_of):
        middle = tuple(sum(positions[i][k] for i in t) / 3.0 for k in range(3))
        scores = []
        for view, (_, toward) in VIEWS.items():
            facing = dot(n, toward)
            looks = sum(seen[view](positions[i]) for i in t) + seen[view](middle)
            score = facing - (0.0 if looks >= 3 else 2.0)
            if view in ("left", "right") and behind_arm(t, "L" if view == "left" else "R", arm):
                score -= 3.0
            if view in ("left", "right"):
                score -= SLANT * 0.2  # (the front and the back are sharper)
                # Clothes take no skin from the side photograph (a hand by the
                # hip in it) where the front or the back gives cloth.
                if clothes(t, bone):
                    side = colour(*project(view, middle, across))
                    other = colour(*project("front" if n[2] >= 0.0 else "back", middle, across))
                    if skin_like(side) and not skin_like(other):
                        score -= 3.0
            scores.append((score, view))
        best = max(scores)
        chosen.append(best[1])
        quality.append(best[0])
        all_scores.append(scores)

    # The usual colour of each part of the body, from the triangles seen
    # squarely; a triangle seen at a slant takes the photograph agreeing
    # with it (not the smear past the outline, nor an arm in front).
    def worst(t: List[int], view: str, expected: Sequence[int]) -> int:
        """How far the colour of the farthest corner (or the middle) is off."""
        points = [positions[i] for i in t] + [middle_of(t)]
        return max(
            sum(abs(a - b) for a, b in zip(colour(*project(view, p, across)), expected))
            for p in points
        )

    def sample(t: List[int], view: str) -> Tuple[int, int, int]:
        points = [positions[i] for i in t] + [middle_of(t)]
        got = [colour(*project(view, p, across)) for p in points]
        return tuple(sorted(c[ch] for c in got)[2] for ch in range(3))  # type: ignore[return-value]

    def dressed(bone: str) -> str:
        """What a bone wears: the clothes, the shoes or nothing (bare)."""
        kind = bone.split(".")[0]
        if kind == "Foot":
            return "shoes"
        return "clothes" if kind in ("Hips", "Spine", "Chest", "Thigh", "Shin") else ""

    usual_of: Dict[str, List[Tuple[int, int, int]]] = {}
    for k, t in enumerate(triangles):
        if quality[k] >= SQUARE:
            usual_of.setdefault(dressed(bones_of[k]), []).append(sample(t, chosen[k]))
    usual = {
        part: tuple(sorted(c[ch] for c in got)[len(got) // 2] for ch in range(3))
        for part, got in usual_of.items()
    }
    unusual: set = set()
    for k, t in enumerate(triangles):
        if quality[k] >= SQUARE or not dressed(bones_of[k]):
            continue
        expected = usual[dressed(bones_of[k])]
        options = []
        for score, view in all_scores[k]:
            if score < -1.0:
                continue
            off = sum(abs(a - b) for a, b in zip(sample(t, view), expected))
            options.append((score - off / OFF_WEIGHT, off, view))
        if not options:
            continue
        _, off, view = max(options)
        chosen[k] = view
        if off > TOO_UNUSUAL:
            unusual.add(k)
            quality[k] = -1.0

    # Seen badly by every photograph (edge-on, or hidden): coloured as the
    # nearest triangle of its part seen squarely (flat), of the clothes' usual
    # colour on the clothes, not with the streaks past the person.
    def source(k: int) -> bool:
        if quality[k] < (CLOTHES_SEEN_WELL if dressed(bones_of[k]) == "clothes" else SQUARE):
            return False
        if not dressed(bones_of[k]):
            return True
        return worst(triangles[k], chosen[k], usual[dressed(bones_of[k])]) < SOURCE_OFF

    def alike(a: str, b: str) -> bool:
        """Of the same part of the body and clothed alike (not a shoe for a trouser)."""
        return part_of(a) == part_of(b) and (a.startswith("Foot") == b.startswith("Foot"))

    grid: Dict[Tuple[int, int, int], List[int]] = {}
    for k, t in enumerate(triangles):
        if source(k):
            m = middle_of(t)
            grid.setdefault(tuple(int(math.floor(c / FILL_CELL)) for c in m), []).append(k)  # type: ignore[arg-type]
    fill: Dict[int, int] = {}
    for k, t in enumerate(triangles):
        if quality[k] >= (CLOTHES_SEEN_WELL if dressed(bones_of[k]) == "clothes" else SEEN_WELL):
            continue
        m = middle_of(t)
        cell = tuple(int(math.floor(c / FILL_CELL)) for c in m)
        found: List[Tuple[float, int]] = []
        for reach in range(1, 4):
            found = []
            for dx in range(-reach, reach + 1):
                for dy in range(-reach, reach + 1):
                    for dz in range(-reach, reach + 1):
                        for g in grid.get((cell[0] + dx, cell[1] + dy, cell[2] + dz), ()):
                            if alike(bones_of[g], bones_of[k]):
                                found.append((math.dist(m, middle_of(triangles[g])), g))
            if len(found) >= FILL_FROM:
                break
        if not found:
            continue
        # The one of the nearest whose colour is the most usual among them (not
        # a crease, a seam or the background by the edge of a photograph).
        nearest = [g for _, g in sorted(found)[:FILL_FROM]]
        colours = {g: colour(*project(chosen[g], middle_of(triangles[g]), across)) for g in nearest}
        here = [sorted(c[ch] for c in colours.values())[len(colours) // 2] for ch in range(3)]
        fill[k] = min(nearest, key=lambda g: sum(abs(colours[g][ch] - here[ch]) for ch in range(3)))

    out: Dict[str, list] = {key: [] for key in mesh if key != "triangles"}
    out["triangles"] = []
    made: Dict[Tuple[int, str, int], int] = {}
    for k, (t, view) in enumerate(zip(triangles, chosen)):
        corners = []
        source = fill.get(k, -1)
        for i in t:
            key = (i, view, source)
            if key not in made:
                made[key] = len(out["POSITION"])
                for name in out:
                    if name == "triangles":
                        continue
                    out[name].append(mesh[name][i])
                if source >= 0:
                    out["TEXCOORD_0"][-1] = project(
                        chosen[source], middle_of(triangles[source]), across
                    )
                else:
                    out["TEXCOORD_0"][-1] = project(view, positions[i], across)
            corners.append(made[key])
        out["triangles"].append(corners)
    print(
        f"  the side photograph at {across:.3f}; triangles by photograph: "
        + ", ".join(f"{v} {chosen.count(v)}" for v in VIEWS)
        + f"; {len(fill)} filled ({len(unusual)} unusual); vertices {len(positions)} -> {len(out['POSITION'])}"
    )
    return out


# The capsules of the bones, for binding: each bone from its joint to the
# next, so thick (metres), and the part of the body it is of.
CAPSULES = {
    "Hips": ("Spine", 0.13),
    "Spine": ("Chest", 0.13),
    "Chest": ("Neck", 0.13),
    "Neck": ("Head", 0.06),
    "Head": (None, 0.1),
    "UpperArm": ("Forearm", 0.05),
    "Forearm": ("Hand", 0.045),
    "Hand": (None, 0.04),
    "Thigh": ("Shin", 0.08),
    "Shin": ("Foot", 0.06),
    "Foot": (None, 0.05),
}
# A vertex is bound wrongly to a part when another part's capsule is nearer
# than its own by this much (metres).
WRONG_BY = 0.03


def part_of(bone: str) -> str:
    kind, _, side = bone.partition(".")
    if kind in ("UpperArm", "Forearm", "Hand"):
        return "arm" + side
    if kind in ("Thigh", "Shin", "Foot"):
        return "leg" + side
    return "body"


def segment_distance(p: Sequence[float], a: Sequence[float], b: Sequence[float]) -> float:
    ab = [b[k] - a[k] for k in range(3)]
    length = dot(ab, ab)
    t = (
        0.0
        if length == 0.0
        else max(0.0, min(1.0, dot([p[k] - a[k] for k in range(3)], ab) / length))
    )
    return math.dist(p, [a[k] + ab[k] * t for k in range(3)])


def neighbours(
    mesh: Dict[str, list], triangles: List[List[int]]
) -> Tuple[Dict[int, set], Dict[int, list]]:
    """Each vertex's neighbours, and the vertices at its place (the mesh is
    split along its seams: neighbours are by place)."""
    at: Dict[Tuple[int, int, int], List[int]] = {}
    for i, p in enumerate(mesh["POSITION"]):
        at.setdefault(tuple(round(c * 2000) for c in p), []).append(i)  # type: ignore[arg-type]
    same = {i: group for group in at.values() for i in group}
    near: Dict[int, set] = {}
    for t in triangles:
        for i in t:
            for j in t:
                if i != j:
                    for a in same[i]:
                        near.setdefault(a, set()).update(same[j])
    for i in near:
        near[i] -= set(same[i])
    return near, same


def average(mesh: Dict[str, list], i: int, around: set) -> None:
    """The vertex takes the averaged weights of `around`."""
    joints, weights = mesh["JOINTS_0"], mesh["WEIGHTS_0"]
    total: Dict[int, float] = {}
    for j in around:
        for b, w in zip(joints[j], weights[j]):
            total[b] = total.get(b, 0.0) + w / len(around)
    pairs = sorted(total.items(), key=lambda item: -item[1])[:4]
    whole = sum(w for _, w in pairs) or 1.0
    pairs += [(0, 0.0)] * (4 - len(pairs))
    joints[i] = [b for b, _ in pairs]
    weights[i] = [w / whole for _, w in pairs]


def strays(mesh: Dict[str, list], names: List[str], triangles: List[List[int]]) -> int:
    """A vertex bound to a part of the body none of its neighbours is
    bound to most takes its neighbours' weights, averaged."""
    joints, weights = mesh["JOINTS_0"], mesh["WEIGHTS_0"]
    near, same = neighbours(mesh, triangles)

    def strongest(i: int) -> str:
        k = max(range(4), key=lambda k: weights[i][k])
        return part_of(names[joints[i][k]])

    fixed = 0
    for i in range(len(joints)):
        around = near.get(i, set())
        if not around:
            continue
        parts = {strongest(j) for j in around}
        mine = {part_of(names[j]) for j, w in zip(joints[i], weights[i]) if w > 0.05}
        if mine <= parts:
            continue
        average(mesh, i, around)
        fixed += 1
    return fixed


# The test poses: a part of the body turned about the joint at its root, about
# an axis (radians). A triangle stretched in one to this many times its size
# at rest (and this long, metres) is a web the generator left between two
# parts (a hand and the hip it hangs by): it goes.
TEST_POSES = [
    ("UpperArm.L", (0.0, 0.0, 1.0), 2.0),
    ("UpperArm.R", (0.0, 0.0, -1.0), 2.0),
    ("UpperArm.L", (1.0, 0.0, 0.0), -1.3),
    ("UpperArm.R", (1.0, 0.0, 0.0), -1.3),
    ("Thigh.L", (1.0, 0.0, 0.0), -1.6),
    ("Thigh.R", (1.0, 0.0, 0.0), -1.6),
]
WEB_STRETCH = 2.5
# A vertex moves apart from its neighbours when its share in a part's turn
# differs from theirs (the middle one) by this much.
MOVES_APART = 0.5
WEB_LONG = 0.06


def turn(p: Sequence[float], about: Sequence[float], axis: Sequence[float], angle: float) -> Vector:
    """Rodrigues' rotation of a point about an axis through `about`."""
    v = [p[k] - about[k] for k in range(3)]
    c, s = math.cos(angle), math.sin(angle)
    k_x_v = cross(tuple(axis), tuple(v))  # type: ignore[arg-type]
    k_d_v = dot(axis, v)
    return tuple(about[k] + v[k] * c + k_x_v[k] * s + axis[k] * k_d_v * (1 - c) for k in range(3))  # type: ignore[return-value]


def unweb(
    mesh: Dict[str, list], names: List[str], binds: List[Matrix], skin: Dict[str, Any], nodes: list
) -> int:
    """Takes the webs out; how many."""
    positions, joints, weights = mesh["POSITION"], mesh["JOINTS_0"], mesh["WEIGHTS_0"]
    children: Dict[str, List[str]] = {}
    for j in skin["joints"]:
        for c in nodes[j].get("children", []):
            if c in skin["joints"]:
                children.setdefault(nodes[j]["name"], []).append(nodes[c]["name"])
    near, _ = neighbours(mesh, mesh["triangles"])

    def moving(root: str) -> set:
        moved = {root}
        todo = [root]
        while todo:
            for c in children.get(todo.pop(), []):
                moved.add(c)
                todo.append(c)
        return {names.index(n) for n in moved if n in names}

    # A vertex that moves with a part, in a test pose, while its neighbours
    # do not (or not, while they do) takes their weights.
    rebound = 0
    for _ in range(4):
        for root, _axis, _angle in TEST_POSES:
            moved_k = moving(root)
            share = [
                sum(w for j, w in zip(joints[i], weights[i]) if j in moved_k)
                for i in range(len(positions))
            ]
            for i, around in near.items():
                if not around:
                    continue
                others = sorted(share[j] for j in around)
                if abs(share[i] - others[len(others) // 2]) > MOVES_APART:
                    average(mesh, i, around)
                    share[i] = sum(w for j, w in zip(joints[i], weights[i]) if j in moved_k)
                    rebound += 1
    print(f"  rebound {rebound} vertices moving apart from their neighbours in the test poses")

    # A web joins a forearm or a hand to the trunk or a leg (the skin of the
    # armpits, the shoulders and the hips joins neighbouring bones, and
    # stretches as skin does).
    def kind(i: int) -> str:
        k = max(range(4), key=lambda k: weights[i][k])
        return names[joints[i][k]].split(".")[0]

    def joins(t: List[int]) -> bool:
        kinds = {kind(i) for i in t}
        return bool(kinds & {"Forearm", "Hand"}) and bool(kinds - {"Forearm", "Hand", "UpperArm"})

    webs: set = set()
    for root, axis, angle in TEST_POSES:
        moved_k = moving(root)
        about = tuple(rigid_inverse(binds[names.index(root)])[12:15])
        posed = []
        for i, p in enumerate(positions):
            share = sum(w for j, w in zip(joints[i], weights[i]) if j in moved_k)
            q = turn(p, about, axis, angle)
            posed.append(tuple(p[k] * (1 - share) + q[k] * share for k in range(3)))
        for n, t in enumerate(mesh["triangles"]):
            if not joins(t):
                continue
            for k in range(3):
                a, b = t[k], t[(k + 1) % 3]
                rest = math.dist(positions[a], positions[b])
                now = math.dist(posed[a], posed[b])
                if now > WEB_LONG and now > WEB_STRETCH * max(rest, 1e-4):
                    webs.add(n)
    mesh["triangles"] = [t for n, t in enumerate(mesh["triangles"]) if n not in webs]
    return len(webs)


# The weights are smoothed this many times, half each time towards the
# neighbours', this many rings of vertices about where the parts of the body
# meet.
SMOOTHINGS = 4
SMOOTH_RINGS = 3


def smooth(mesh: Dict[str, list], names: List[str]) -> int:
    """Smooths the weights where the parts of the body meet (the armpits, the
    hips), so that the skin bends there instead of folding; how many vertices."""
    near, _ = neighbours(mesh, mesh["triangles"])
    joints, weights = mesh["JOINTS_0"], mesh["WEIGHTS_0"]

    def part(i: int) -> str:
        k = max(range(4), key=lambda k: weights[i][k])
        return part_of(names[joints[i][k]])

    band = {i for i, around in near.items() if any(part(j) != part(i) for j in around)}
    for _ in range(SMOOTH_RINGS):
        band |= {j for i in band for j in near.get(i, ())}
    band = {i for i in band if near.get(i)}
    for _ in range(SMOOTHINGS):
        new = {}
        for i in band:
            total: Dict[int, float] = {}
            for j, w in zip(joints[i], weights[i]):
                total[j] = total.get(j, 0.0) + w * 0.5
            around = near[i]
            for n in around:
                for j, w in zip(joints[n], weights[n]):
                    total[j] = total.get(j, 0.0) + w * 0.5 / len(around)
            pairs = sorted(
                ((j, w) for j, w in total.items() if w > 0.0), key=lambda item: -item[1]
            )[:4]
            whole = sum(w for _, w in pairs) or 1.0
            pairs += [(0, 0.0)] * (4 - len(pairs))
            new[i] = ([j for j, _ in pairs], [w / whole for _, w in pairs])
        for i, (j, w) in new.items():
            joints[i], weights[i] = j, w
    return len(band)


def posed_in(
    mesh: Dict[str, list], moved: set, about: Sequence[float], axis: Sequence[float], angle: float
) -> Tuple[List[Vector], List[float]]:
    """The places of the vertices with a part turned (linear blend skinning),
    and each vertex's share in the turn."""
    posed, shares = [], []
    for i, p in enumerate(mesh["POSITION"]):
        share = sum(w for j, w in zip(mesh["JOINTS_0"][i], mesh["WEIGHTS_0"][i]) if j in moved)
        q = turn(p, about, axis, angle)
        posed.append(tuple(p[k] * (1 - share) + q[k] * share for k in range(3)))
        shares.append(share)
    return posed, shares  # type: ignore[return-value]


def folded(
    mesh: Dict[str, list], names: List[str], binds: List[Matrix], skin: Dict[str, Any], nodes: list
) -> set:
    """The vertices of the triangles that fold over in a test pose (turned
    against how their part turns)."""
    children: Dict[str, List[str]] = {}
    for j in skin["joints"]:
        for c in nodes[j].get("children", []):
            children.setdefault(nodes[j]["name"], []).append(nodes[c]["name"])
    found: set = set()
    positions = mesh["POSITION"]
    for root, axis, angle in TEST_POSES:
        moved = {root}
        todo = [root]
        while todo:
            for c in children.get(todo.pop(), []):
                moved.add(c)
                todo.append(c)
        moved_k = {names.index(n) for n in moved if n in names}
        about = tuple(rigid_inverse(binds[names.index(root)])[12:15])
        posed, shares = posed_in(mesh, moved_k, about, axis, angle)
        for t in mesh["triangles"]:
            a, b, c = (positions[i] for i in t)
            rest = cross(tuple(b[k] - a[k] for k in range(3)), tuple(c[k] - a[k] for k in range(3)))  # type: ignore[arg-type]
            if dot(rest, rest) < 1e-12:
                continue
            a, b, c = (posed[i] for i in t)
            now = cross(tuple(b[k] - a[k] for k in range(3)), tuple(c[k] - a[k] for k in range(3)))  # type: ignore[arg-type]
            expected = turn(rest, (0.0, 0.0, 0.0), axis, angle * sum(shares[i] for i in t) / 3.0)
            if dot(expected, now) < 0.0:
                found.update(t)
    return found


# The folds are smoothed out so many times at most, this many rings about them.
UNFOLDINGS = 6
UNFOLD_RINGS = 2


def unfold(
    mesh: Dict[str, list], names: List[str], binds: List[Matrix], skin: Dict[str, Any], nodes: list
) -> str:
    """Smooths the weights about where the skin folds over in the test poses,
    again while that helps; how many folded vertices, before and after."""
    near, _ = neighbours(mesh, mesh["triangles"])
    joints, weights = mesh["JOINTS_0"], mesh["WEIGHTS_0"]
    first = last = len(folded(mesh, names, binds, skin, nodes))
    for _ in range(UNFOLDINGS):
        around = folded(mesh, names, binds, skin, nodes)
        if not around:
            break
        for _ in range(UNFOLD_RINGS):
            around |= {j for i in around for j in near.get(i, ())}
        saved = ([list(j) for j in joints], [list(w) for w in weights])
        for _ in range(2):
            new = {}
            for i in around:
                if not near.get(i):
                    continue
                total: Dict[int, float] = {}
                for j, w in zip(joints[i], weights[i]):
                    total[j] = total.get(j, 0.0) + w * 0.5
                for n in near[i]:
                    for j, w in zip(joints[n], weights[n]):
                        total[j] = total.get(j, 0.0) + w * 0.5 / len(near[i])
                pairs = sorted(
                    ((j, w) for j, w in total.items() if w > 0.0), key=lambda item: -item[1]
                )[:4]
                whole = sum(w for _, w in pairs) or 1.0
                pairs += [(0, 0.0)] * (4 - len(pairs))
                new[i] = ([j for j, _ in pairs], [w / whole for _, w in pairs])
            for i, (j, w) in new.items():
                joints[i], weights[i] = j, w
        now = len(folded(mesh, names, binds, skin, nodes))
        if now >= last:
            for i in range(len(joints)):
                joints[i], weights[i] = saved[0][i], saved[1][i]
            break
        last = now
    return f"{first} -> {last}"


def unbind(
    mesh: Dict[str, list], names: List[str], binds: List[Matrix], skin: Dict[str, Any], nodes: list
) -> None:
    """Rebinds what is bound to a part it is not of (the hips to the hands
    hanging by them, the flanks to the arms, the shirt to the thighs) to the
    nearest bone of the part it is of."""
    joint = {name: tuple(rigid_inverse(binds[k])[12:15]) for k, name in enumerate(names)}
    capsules = {}
    for name in names:
        kind, _, side = name.partition(".")
        if kind not in CAPSULES:
            continue
        nxt, radius = CAPSULES[kind]
        a = joint[name]
        if nxt is not None:
            b = joint[nxt + ("." + side if side else "")]
        elif kind == "Head":
            b = (a[0], a[1] + 0.2, a[2])
        elif kind == "Foot":
            b = (a[0], 0.02, a[2] + 0.15)
        else:  # the hand: on along the forearm
            elbow = joint["Forearm." + side]
            b = tuple(a[k] + (a[k] - elbow[k]) * 0.7 for k in range(3))
        capsules[names.index(name)] = (a, b, radius, part_of(name))
    joints = [list(j) for j in mesh["JOINTS_0"]]
    weights = [list(w) for w in mesh["WEIGHTS_0"]]
    moved = 0
    for i, p in enumerate(mesh["POSITION"]):
        near = {k: segment_distance(p, a, b) - r for k, (a, b, r, _) in capsules.items()}
        by_part: Dict[str, int] = {}
        for k, d in near.items():
            part = capsules[k][3]
            if part not in by_part or d < near[by_part[part]]:
                by_part[part] = k
        nearest = min(by_part.values(), key=lambda k: near[k])
        merged: Dict[int, float] = {}
        for j, w in zip(joints[i], weights[i]):
            if w <= 0.0:
                continue
            own = by_part.get(capsules[j][3], j) if j in capsules else j
            if j in capsules and near[own] > near[nearest] + WRONG_BY:
                j = nearest
                moved += 1
            merged[j] = merged.get(j, 0.0) + w
        pairs = sorted(merged.items(), key=lambda item: -item[1]) + [(0, 0.0)] * 4
        joints[i] = [j for j, _ in pairs[:4]]
        weights[i] = [w for _, w in pairs[:4]]
    mesh["JOINTS_0"] = joints
    mesh["WEIGHTS_0"] = weights
    stray = sum(strays(mesh, names, mesh["triangles"]) for _ in range(3))
    webs = unweb(mesh, names, binds, skin, nodes)
    smoothed = smooth(mesh, names)
    folds = unfold(mesh, names, binds, skin, nodes)
    print(
        f"  rebound {moved} weights of vertices bound to a part they are not of; {stray} strays;"
        f" {webs} webs; {smoothed} smoothed; folds in the test poses {folds}"
    )


def rig(document: Dict[str, Any], binary: bytearray) -> None:
    nodes = document["nodes"]
    skin = document["skins"][0]
    names = [nodes[j]["name"] for j in skin["joints"]]
    if "Fingers1.L" in names:
        raise ValueError("the fingers are rigged already")
    binds = [list(m) for m in read(document, binary, skin["inverseBindMatrices"])]
    primitive = document["meshes"][0]["primitives"][0]
    attributes = primitive["attributes"]
    mesh: Dict[str, list] = {name: read(document, binary, a) for name, a in attributes.items()}
    flat = [i[0] for i in read(document, binary, primitive["indices"])]
    mesh["triangles"] = [flat[k : k + 3] for k in range(0, len(flat), 3)]
    flat = [i[0] for i in read(document, binary, primitive["indices"])]
    mesh["triangles"] = [flat[k : k + 3] for k in range(0, len(flat), 3)]
    unbind(mesh, names, binds, skin, nodes)
    mesh = retexture(document, binary, mesh, names, binds)
    positions = mesh["POSITION"]
    joints = [list(j) for j in mesh["JOINTS_0"]]
    weights = [list(w) for w in mesh["WEIGHTS_0"]]

    for side in ("L", "R"):
        h = names.index(f"Hand.{side}")
        bound = [
            i
            for i in range(len(positions))
            if any(joints[i][k] == h and weights[i][k] > 0.0 for k in range(4))
        ]
        in_hand = {i: transform(binds[h], positions[i]) for i in bound}
        solid = [
            in_hand[i]
            for i in bound
            if sum(weights[i][k] for k in range(4) if joints[i][k] == h) > 0.5
        ]
        bones, share = hand(side, binds[h], solid)
        index: Dict[str, int] = {f"Hand.{side}": h}
        for name, (frame, parent) in bones.items():
            parent_node = skin["joints"][names.index(parent)]
            node = {
                "name": name,
                "translation": frame[12:15],
                "rotation": quaternion(tuple(frame[0:3]), tuple(frame[4:7]), tuple(frame[8:11])),
            }
            nodes.append(node)
            nodes[parent_node].setdefault("children", []).append(len(nodes) - 1)
            skin["joints"].append(len(nodes) - 1)
            names.append(name)
            parent_bind = binds[names.index(parent)]
            binds.append(multiply(rigid_inverse(frame), parent_bind))
            index[name] = len(names) - 1
        for i in bound:
            influence: Dict[int, float] = {}
            for k in range(4):
                if weights[i][k] <= 0.0:
                    continue
                if joints[i][k] == h:
                    for name, part in share(in_hand[i]).items():
                        influence[index[name]] = (
                            influence.get(index[name], 0.0) + weights[i][k] * part
                        )
                else:
                    influence[joints[i][k]] = influence.get(joints[i][k], 0.0) + weights[i][k]
            strongest = sorted(influence.items(), key=lambda item: -item[1])[:4]
            total = sum(w for _, w in strongest) or 1.0
            strongest += [(0, 0.0)] * (4 - len(strongest))
            joints[i] = [j for j, _ in strongest]
            weights[i] = [w / total for _, w in strongest]

    mesh["JOINTS_0"] = joints
    mesh["WEIGHTS_0"] = weights
    for name, values in mesh.items():
        if name == "triangles":
            continue
        old = document["accessors"][attributes[name]]
        if name == "JOINTS_0":
            continue
        payload = b"".join(struct.pack(f"<{len(v)}f", *v) for v in values)
        spec = {
            "bufferView": append_view(document, binary, payload),
            "componentType": 5126,
            "count": len(values),
            "type": old["type"],
        }
        if name == "POSITION":
            spec["min"] = [min(v[k] for v in values) for k in range(3)]
            spec["max"] = [max(v[k] for v in values) for k in range(3)]
        document["accessors"].append(spec)
        attributes[name] = len(document["accessors"]) - 1
    payload = b"".join(struct.pack("<3I", *t) for t in mesh["triangles"])
    document["accessors"].append(
        {
            "bufferView": append_view(document, binary, payload),
            "componentType": 5125,
            "count": 3 * len(mesh["triangles"]),
            "type": "SCALAR",
        }
    )
    primitive["indices"] = len(document["accessors"]) - 1
    payload = b"".join(struct.pack("<4B", *j) for j in joints)
    document["accessors"].append(
        {
            "bufferView": append_view(document, binary, payload),
            "componentType": 5121,
            "count": len(joints),
            "type": "VEC4",
        }
    )
    attributes["JOINTS_0"] = len(document["accessors"]) - 1
    payload = b"".join(struct.pack("<4f", *w) for w in weights)
    document["accessors"].append(
        {
            "bufferView": append_view(document, binary, payload),
            "componentType": 5126,
            "count": len(weights),
            "type": "VEC4",
        }
    )
    attributes["WEIGHTS_0"] = len(document["accessors"]) - 1
    payload = b"".join(struct.pack("<16f", *m) for m in binds)
    document["accessors"].append(
        {
            "bufferView": append_view(document, binary, payload),
            "componentType": 5126,
            "count": len(binds),
            "type": "MAT4",
        }
    )
    skin["inverseBindMatrices"] = len(document["accessors"]) - 1


def compact(document: Dict[str, Any], binary: bytearray) -> bytearray:
    """Keeps only the data still used (the accessors and views replaced go)."""
    used_accessors = set()
    for mesh in document["meshes"]:
        for primitive in mesh["primitives"]:
            used_accessors.update(primitive["attributes"].values())
            if "indices" in primitive:
                used_accessors.add(primitive["indices"])
    for skin in document.get("skins", []):
        used_accessors.add(skin["inverseBindMatrices"])
    for animation in document.get("animations", []):
        for sampler in animation["samplers"]:
            used_accessors.update((sampler["input"], sampler["output"]))
    accessors = sorted(used_accessors)
    accessor_at = {old: new for new, old in enumerate(accessors)}
    views = sorted(
        {document["accessors"][a]["bufferView"] for a in accessors}
        | {image["bufferView"] for image in document.get("images", []) if "bufferView" in image}
    )
    view_at = {old: new for new, old in enumerate(views)}
    out = bytearray()
    new_views = []
    for old in views:
        view = dict(document["bufferViews"][old])
        start = view.get("byteOffset", 0)
        out += b"\x00" * (-len(out) % 4)
        chunk = binary[start : start + view["byteLength"]]
        view["byteOffset"] = len(out)
        out += chunk
        new_views.append(view)
    document["bufferViews"] = new_views
    document["accessors"] = [dict(document["accessors"][a]) for a in accessors]
    for accessor in document["accessors"]:
        accessor["bufferView"] = view_at[accessor["bufferView"]]
    for image in document.get("images", []):
        if "bufferView" in image:
            image["bufferView"] = view_at[image["bufferView"]]
    for mesh in document["meshes"]:
        for primitive in mesh["primitives"]:
            primitive["attributes"] = {
                k: accessor_at[v] for k, v in primitive["attributes"].items()
            }
            if "indices" in primitive:
                primitive["indices"] = accessor_at[primitive["indices"]]
    for skin in document.get("skins", []):
        skin["inverseBindMatrices"] = accessor_at[skin["inverseBindMatrices"]]
    for animation in document.get("animations", []):
        for sampler in animation["samplers"]:
            sampler["input"] = accessor_at[sampler["input"]]
            sampler["output"] = accessor_at[sampler["output"]]
    document["buffers"][0]["byteLength"] = len(out)
    return out


def main() -> int:
    parser = argparse.ArgumentParser(
        description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter
    )
    parser.add_argument("source", help="the folder of the figures as generated")
    parser.add_argument("target", help="the folder to write the rigged figures to")
    arguments = parser.parse_args()
    for path in sorted(pathlib.Path(arguments.source).glob("veterinarian_*.glb")):
        document, binary = read_glb(path)
        rig(document, binary)
        binary = compact(document, binary)
        write_glb(pathlib.Path(arguments.target) / path.name, document, binary)
        print(f"{path.name}: the fingers rigged")
    return 0


if __name__ == "__main__":
    sys.exit(main())
