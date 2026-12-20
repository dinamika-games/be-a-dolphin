class_name LobsterRig
extends RefCounted

## The rig of the spiny lobster, for lobster.gdshader.
##
## The made model is one mesh, but built of separate pieces: the body, ten
## legs, two long antennae, four short antennules, spines, and the fan of the
## tail. At load the pieces are found (the vertices joined by triangles, or
## lying on each other at a seam) and sorted by their shape:
## * a leg reaches down to the sand: its hip is where it meets the body (its
##   highest vertices), its foot its lowest;
## * a feeler (an antenna or an antennule) lies in front of the body and is
##   long: its root is its rearmost vertices;
## * the fan of the tail lies behind the body, and bends with the abdomen;
## * the rest is the body: its abdomen (behind ABDOMEN_FROM) bends in a tail
##   flip, the rest is still.
## UV2 says for each vertex which part it is (a leg or a feeler by number,
## TAIL, or BODY) and how far along it (0 at the root, 1 at the tip); the
## roots, the tips and the steps of the legs in the gait are uniforms.

const BODY := -1.0
const TAIL := -2.0
const PARTS := 16
## The model's front is to +Z: behind this the body is the abdomen.
const ABDOMEN_FROM := 0.03
## Where the legs bend: this far from the hip to the foot.
const KNEE := 0.45

var mesh: ArrayMesh
var roots := PackedVector3Array()
var tips := PackedVector3Array()
## When each leg steps, in [0, 1) of the gait: a wave from the back legs to
## the front, the two sides in opposite step; the feelers sway out of step.
var steps := PackedFloat32Array()
var legs := 0
var feelers := 0


func _init(source: Mesh) -> void:
    var arrays := source.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var pieces := _pieces(vertices, indices)
    var bottom := INF
    var top := -INF
    var front := -INF
    for v in vertices:
        bottom = minf(bottom, v.y)
        top = maxf(top, v.y)
    var body := _largest(pieces)
    for i: int in pieces[body]:
        front = maxf(front, vertices[i].z)
    var back := INF
    for i: int in pieces[body]:
        back = minf(back, vertices[i].z)

    var leg_pieces: Array[PackedInt32Array] = []
    var feeler_pieces: Array[PackedInt32Array] = []
    var uv2 := PackedVector2Array()
    uv2.resize(vertices.size())
    uv2.fill(Vector2(BODY, 0.0))
    for piece: PackedInt32Array in pieces:
        var box := _box(vertices, piece)
        if box.position.y < bottom + (top - bottom) * 0.25:
            leg_pieces.append(piece)
        elif box.position.z > front - 0.03 and box.size.z > 0.05:
            feeler_pieces.append(piece)
        elif box.end.z < back + 0.03:
            for i in piece:
                uv2[i] = Vector2(TAIL, 0.0)
    # The legs front to back, left and right.
    leg_pieces.sort_custom(
        func(a: PackedInt32Array, b: PackedInt32Array) -> bool:
            return _box(vertices, a).get_center().z > _box(vertices, b).get_center().z
    )
    legs = mini(leg_pieces.size(), 10)
    feelers = mini(feeler_pieces.size(), PARTS - legs)
    roots.resize(PARTS)
    tips.resize(PARTS)
    steps.resize(PARTS)
    var left := 0
    var right := 0
    for k in legs:
        var piece := leg_pieces[k]
        var box := _box(vertices, piece)
        roots[k] = _mean_where(
            vertices, piece, func(v: Vector3) -> bool: return v.y > box.end.y - 0.008
        )
        tips[k] = _mean_where(
            vertices, piece, func(v: Vector3) -> bool: return v.y < box.position.y + 0.008
        )
        var pair := left if roots[k].x < 0.0 else right
        if roots[k].x < 0.0:
            left += 1
        else:
            right += 1
        # The wave runs from the back pair to the front.
        steps[k] = fposmod(0.2 * pair + (0.5 if roots[k].x > 0.0 else 0.0), 1.0)
        _along(vertices, piece, roots[k], tips[k], k, uv2)
    for f in feelers:
        var k := legs + f
        var piece := feeler_pieces[f]
        var box := _box(vertices, piece)
        roots[k] = _mean_where(
            vertices, piece, func(v: Vector3) -> bool: return v.z < box.position.z + 0.01
        )
        tips[k] = _mean_where(
            vertices, piece, func(v: Vector3) -> bool: return v.z > box.end.z - 0.01
        )
        steps[k] = f * 0.37
        _along(vertices, piece, roots[k], tips[k], k, uv2)
    arrays[Mesh.ARRAY_TEX_UV2] = uv2
    mesh = ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    mesh.surface_set_material(0, source.surface_get_material(0))


static func _along(
    vertices: PackedVector3Array,
    piece: PackedInt32Array,
    root: Vector3,
    tip: Vector3,
    part: int,
    uv2: PackedVector2Array
) -> void:
    var axis := tip - root
    var length := maxf(axis.length_squared(), 1e-8)
    for i in piece:
        uv2[i] = Vector2(part, clampf((vertices[i] - root).dot(axis) / length, 0.0, 1.0))


## The pieces of the mesh: its vertices joined by triangles or lying on each
## other (where the texture has a seam).
static func _pieces(
    vertices: PackedVector3Array, indices: PackedInt32Array
) -> Array[PackedInt32Array]:
    # An Array, not a packed one: the lambda must change this one, not a copy.
    var parent: Array[int] = []
    parent.resize(vertices.size())
    for i in vertices.size():
        parent[i] = i
    var join := func(a: int, b: int) -> void:
        while parent[a] != a:
            a = parent[a]
        while parent[b] != b:
            b = parent[b]
        if a != b:
            parent[a] = b
    for k in range(0, indices.size(), 3):
        join.call(indices[k], indices[k + 1])
        join.call(indices[k + 1], indices[k + 2])
    var seen := {}
    for i in vertices.size():
        var key := (vertices[i] * 20000.0).round()
        if seen.has(key):
            join.call(i, seen[key])
        else:
            seen[key] = i
    var by_root := {}
    for i in vertices.size():
        var r := i
        while parent[r] != r:
            r = parent[r]
        if not by_root.has(r):
            by_root[r] = PackedInt32Array()
        var list: PackedInt32Array = by_root[r]
        list.append(i)
        by_root[r] = list
    var result: Array[PackedInt32Array] = []
    for r: int in by_root:
        result.append(by_root[r])
    return result


static func _largest(pieces: Array[PackedInt32Array]) -> int:
    var best := 0
    for k in pieces.size():
        if pieces[k].size() > pieces[best].size():
            best = k
    return best


static func _box(vertices: PackedVector3Array, piece: PackedInt32Array) -> AABB:
    var box := AABB(vertices[piece[0]], Vector3.ZERO)
    for i in piece:
        box = box.expand(vertices[i])
    return box


static func _mean_where(
    vertices: PackedVector3Array, piece: PackedInt32Array, keep: Callable
) -> Vector3:
    var sum := Vector3.ZERO
    var count := 0
    for i in piece:
        if keep.call(vertices[i]):
            sum += vertices[i]
            count += 1
    return sum / count if count > 0 else vertices[piece[0]]
