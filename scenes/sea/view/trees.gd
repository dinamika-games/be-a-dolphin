class_name Trees
extends Node3D

## The trees and the shrubs of the islands (Islands decides where they grow):
## the Aleppo pines, the holm oaks, the cypresses, the olives and the maquis
## of Lošinj, from their models (assets/models/<kind>.glb, prompt 15, and the
## variants <kind>_2 to _6: each tree one of its kind's, by where it grows).
##
## Each tree is drawn once: near the camera as its model (tree.gdshader, the
## near ones gathered as the camera moves), farther as a picture of
## its model on one quad facing the camera (tree_impostor.gdshader, the
## pictures baked by dev/rig/bake_impostors.gd). A model has some three
## thousand triangles; the islands have some twenty thousand trees, and the
## camera sees thousands of them at once.

## The kinds: the model, and how far its top sways in the wind (metres).
const KINDS := [
    ["maquis_shrub", 0.05],
    ["aleppo_pine", 0.3],
    ["holm_oak", 0.12],
    ["cypress", 0.2],
    ["olive", 0.1],
]
## The models of a kind: <kind>.glb and <kind>_2 to _<VARIANTS> (those made).
const VARIANTS := 6
const MAQUIS := 0
const PINE := 1
const OAK := 2
const CYPRESS := 3
const OLIVE := 4

## Nearer than this (metres from the camera) a tree is its model, farther its picture.
const NEAR := 70.0
## The models near the camera are gathered again when it has moved this far
## (they are gathered this much farther than NEAR, so that none is missing) ...
const GATHER_EVERY := 8.0
## ... or turned this much (radians). Only those in front of it are gathered:
## within this angle of where it looks (wider than its view), or this near.
const TURN_EVERY := 0.25
const FRONT := 1.25
const AROUND := 20.0
## The trees are looked up in squares this big.
const CELL_SIZE := 50.0
## The pictures are in chunks this big, drawn this far.
const PICTURE_CHUNK := 400.0
const PICTURES_TO := 700.0
## The pictures of the models (`variants`), side by side, each CELL big.
const PICTURES := "res://assets/models/tree_impostors.png"
const CELL := Vector2i(256, 512)

static var _variants: Array[Array] = []

## The camera the models gather around (the viewport's, if not given).
var camera: Camera3D

## Each tree's transform as the multimeshes keep it (12 numbers each), its
## model (its place in `variants`), and the trees in each square.
var _rows := PackedFloat32Array()
var _kinds := PackedInt32Array()
var _cells := {}
## A multimesh of each model, near the camera.
var _near: Array[MultiMeshInstance3D] = []
var _gathered_at := Vector3.INF
var _gathered_facing := Vector3.ZERO


## What a picture of a kind shows, in the model's metres: from the left edge,
## its width, up from the ground, its height (twice its width, as the cells).
static func frame(mesh: Mesh) -> Rect2:
    var box := mesh.get_aabb()
    var middle := box.position.x + box.size.x * 0.5
    var wide := box.size.x * 1.04
    var tall := box.end.y * 1.04
    if wide * 2.0 > tall:
        tall = wide * 2.0
    else:
        wide = tall * 0.5
    return Rect2(Vector2(middle - wide * 0.5, 0.0), Vector2(wide, tall))


## The models of all the kinds, each [its file, its kind], the kinds in
## order and the variants of each (those made): a model's place in this list
## is its column in the pictures.
static func variants() -> Array[Array]:
    if _variants.is_empty():
        for kind in KINDS.size():
            var base: String = KINDS[kind][0]
            for variant in VARIANTS:
                var file := base if variant == 0 else "%s_%d" % [base, variant + 1]
                if ResourceLoader.exists("%s/%s.glb" % [Models.DIRECTORY, file]):
                    _variants.append([file, kind])
    return _variants


## The model of `variant` (its place in `variants`), its parts drawn with
## tree.gdshader (made once).
static func model(variant: int) -> Mesh:
    var file: String = variants()[variant][0]
    var kind: int = variants()[variant][1]
    var mesh := Models.made_mesh(file)
    if mesh == null or mesh.has_meta("tree"):
        return mesh
    var tall := mesh.get_aabb().end.y
    var crown := _crown(mesh)
    for surface in mesh.get_surface_count():
        var made := mesh.surface_get_material(surface) as BaseMaterial3D
        var material := ShaderMaterial.new()
        material.shader = preload("res://scenes/sea/view/tree.gdshader")
        material.set_shader_parameter("atlas", made.albedo_texture)
        # The foliage is the see-through part, cut out or not as made.
        var foliage := made.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
        var cut := made.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
        material.set_shader_parameter(
            "alpha_cut", made.alpha_scissor_threshold if cut else (0.5 if foliage else 0.0)
        )
        material.set_shader_parameter("leaves", 1.0 if foliage else 0.0)
        material.set_shader_parameter("crown_middle", crown.get_center())
        material.set_shader_parameter("crown_radii", crown.size * 0.5)
        var glow := made.emission.r if made.emission_enabled else 0.0
        material.set_shader_parameter("glow", glow)
        material.set_shader_parameter("sway", float(KINDS[kind][1]))
        material.set_shader_parameter("height", tall)
        material.set_shader_parameter("near", NEAR)
        mesh.surface_set_material(surface, material)
    mesh.set_meta("tree", true)
    return mesh


## The box of the crown of a model: of the vertices of its foliage (its
## see-through surfaces), or the top two thirds of it if it has none.
static func _crown(mesh: Mesh) -> AABB:
    var crown := AABB()
    var found := false
    for surface in mesh.get_surface_count():
        var made := mesh.surface_get_material(surface) as BaseMaterial3D
        if made == null or made.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED:
            continue
        for vertex: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
            if not found:
                crown = AABB(vertex, Vector3.ZERO)
                found = true
            crown = crown.expand(vertex)
    if not found:
        var box := mesh.get_aabb()
        crown = AABB(
            box.position + Vector3(0, box.size.y / 3.0, 0), box.size * Vector3(1, 2.0 / 3.0, 1)
        )
    # (A flat crown would bend the normals too much.)
    crown.size = crown.size.max(Vector3.ONE * 0.5)
    return crown


## Plants the trees: each a place on the ground (3D), a kind, a size (1 the
## size of the model) and a turn about the upright.
func plant(
    places: PackedVector3Array,
    kinds: PackedInt32Array,
    sizes: PackedFloat32Array,
    turns: PackedFloat32Array
) -> void:
    var meshes: Array[Mesh] = []
    var frames: Array[Rect2] = []
    # The models of each kind.
    var of_kind: Array[PackedInt32Array] = []
    of_kind.resize(KINDS.size())
    for variant in variants().size():
        meshes.append(model(variant))
        frames.append(frame(meshes[variant]) if meshes[variant] != null else Rect2())
        of_kind[variants()[variant][1]].append(variant)
    if meshes.is_empty() or meshes.has(null) or not ResourceLoader.exists(PICTURES):
        push_error("The models of the trees or their pictures are missing")
        return
    _kinds.resize(places.size())
    _rows.resize(places.size() * 12)
    var pictures := {}  # chunk -> PackedFloat32Array, 16 numbers a tree
    for k in places.size():
        var at := places[k]
        # One of its kind's models, by where it grows.
        var models := of_kind[kinds[k]]
        var spot := Vector2i(roundi(at.x * 10.0), roundi(at.z * 10.0))
        var variant := models[absi(hash(spot)) % models.size()]
        _kinds[k] = variant
        var basis := Basis(Vector3.UP, turns[k]).scaled(Vector3.ONE * sizes[k])
        _put(_rows, k * 12, Transform3D(basis, at))
        var cell := Vector2i(floori(at.x / CELL_SIZE), floori(at.z / CELL_SIZE))
        # (A packed array is copied when changed: it must be put back.)
        var in_cell: PackedInt32Array = _cells.get(cell, PackedInt32Array())
        in_cell.append(k)
        _cells[cell] = in_cell
        var big := Vector2i(floori(at.x / PICTURE_CHUNK), floori(at.z / PICTURE_CHUNK))
        if not pictures.has(big):
            pictures[big] = PackedFloat32Array()
        var size := frames[variant].size * sizes[k]
        var quad := Transform3D(
            Basis.from_scale(Vector3(size.x, size.y, 1.0)), at - _middle(big, PICTURE_CHUNK)
        )
        var off := (
            (frames[variant].position.x + frames[variant].size.x * 0.5) / frames[variant].size.x
        )
        var buffer: PackedFloat32Array = pictures[big]
        var start := buffer.size()
        buffer.resize(start + 16)
        _put(buffer, start, quad)
        buffer[start + 12] = variant
        buffer[start + 13] = off
        pictures[big] = buffer

    for variant in variants().size():
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.mesh = meshes[variant]
        var instance := MultiMeshInstance3D.new()
        instance.multimesh = multimesh
        add_child(instance)
        _near.append(instance)

    var quad_mesh := QuadMesh.new()
    quad_mesh.center_offset = Vector3(0.0, 0.5, 0.0)
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/sea/view/tree_impostor.gdshader")
    material.set_shader_parameter("pictures", load(PICTURES))
    material.set_shader_parameter("columns", float(variants().size()))
    material.set_shader_parameter("near", NEAR)
    for big: Vector2i in pictures:
        var buffer: PackedFloat32Array = pictures[big]
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_custom_data = true
        multimesh.mesh = quad_mesh
        multimesh.instance_count = buffer.size() / 16
        multimesh.buffer = buffer
        var instance := MultiMeshInstance3D.new()
        instance.multimesh = multimesh
        instance.material_override = material
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        instance.position = _middle(big, PICTURE_CHUNK)
        # The quads turn in the shader: the box must hold them whichever way.
        instance.extra_cull_margin = 20.0
        instance.visibility_range_end = PICTURES_TO
        instance.visibility_range_end_margin = 200.0
        instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        add_child(instance)


func _process(_delta: float) -> void:
    if _near.is_empty():
        return
    if camera == null:
        camera = get_viewport().get_camera_3d()
        if camera == null:
            return
    var at := camera.global_position
    at.y = 0.0
    var facing := -camera.global_basis.z
    facing.y = 0.0
    facing = facing.normalized() if facing.length() > 0.01 else Vector3.FORWARD
    if (
        at.distance_to(_gathered_at) > GATHER_EVERY
        or facing.angle_to(_gathered_facing) > TURN_EVERY
    ):
        _gather(at, facing)


## The models of the trees near `at` and in front of it (`facing`) into the
## multimeshes, each model its own.
func _gather(at: Vector3, facing: Vector3) -> void:
    _gathered_at = at
    _gathered_facing = facing
    var reach := NEAR + GATHER_EVERY * 1.5
    var wide := cos(FRONT + TURN_EVERY)
    var buffers: Array[PackedFloat32Array] = []
    for variant in _near.size():
        buffers.append(PackedFloat32Array())
    var low := Vector2i(floori((at.x - reach) / CELL_SIZE), floori((at.z - reach) / CELL_SIZE))
    var high := Vector2i(floori((at.x + reach) / CELL_SIZE), floori((at.z + reach) / CELL_SIZE))
    for x in range(low.x, high.x + 1):
        for z in range(low.y, high.y + 1):
            var cell := Vector2i(x, z)
            if not _cells.has(cell):
                continue
            for k: int in _cells[cell]:
                var dx := _rows[k * 12 + 3] - at.x
                var dz := _rows[k * 12 + 11] - at.z
                var away := dx * dx + dz * dz
                if away > reach * reach:
                    continue
                # Behind the camera (and not right by it): not seen.
                var ahead := dx * facing.x + dz * facing.z
                if away > AROUND * AROUND and ahead < wide * sqrt(away):
                    continue
                buffers[_kinds[k]].append_array(_rows.slice(k * 12, k * 12 + 12))
    for variant in _near.size():
        var multimesh := _near[variant].multimesh
        multimesh.instance_count = buffers[variant].size() / 12
        if multimesh.instance_count > 0:
            multimesh.buffer = buffers[variant]
        _near[variant].custom_aabb = AABB(
            Vector3(at.x - reach, -50.0, at.z - reach), Vector3(reach * 2.0, 300.0, reach * 2.0)
        )


## A transform as a multimesh keeps it: the rows of its basis, each with the
## origin's part at the end.
static func _put(buffer: PackedFloat32Array, start: int, transform: Transform3D) -> void:
    var b := transform.basis
    var o := transform.origin
    var row := [b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z]
    for k in 12:
        buffer[start + k] = row[k]


static func _middle(chunk: Vector2i, size: float) -> Vector3:
    return Vector3((chunk.x + 0.5) * size, 0.0, (chunk.y + 0.5) * size)
