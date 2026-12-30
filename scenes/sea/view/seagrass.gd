class_name Seagrass
extends Node3D

## The Posidonia of the meadows (assets/models/posidonia_patch.glb), swaying
## with the sea (seagrass.gdshader), the pebbles of the sandy shallows
## (assets/models/pebbles.glb), and the rest of the life of the bed
## (SeabedLife).
##
## The meadows are where the sea bed is painted green (sea_bed.gdshader, the
## same noise and depths): the patches grow there on a grid round Mira, a
## patch in a square or none, and are gathered again as she swims. Near her
## they have half their leaves and sway with all the sea does, farther only a
## few, swaying the cheap way (the meadow seen from above is still thick: the
## bed under them is green).

const MODEL := "posidonia_patch"
## Bigger than in life, as the small life of the sea (SmallLife): the camera
## is high above.
const SIZE := 1.3
## No patch grows this near a spot of `clear` (the homes of Jegi and Oki, the
## wrecks).
const CLEAR := 6.0
## A patch in each square this big, if the bed is a meadow there ...
const SQUARE := 4.0
## ... this far round Mira, with all its leaves this near.
const REACH := 24.0
const FULL := 9.0
## Of the leaves of the far patches, this share is kept ...
const SPARSE := 0.1
## ... and of the near ones, this share.
const NEAR_SHARE := 0.5
## The patches are gathered again when Mira has gone this far.
const GATHER_EVERY := 4.0
## The meadows, as on the sea bed (sea_bed.gdshader).
const MEADOW_FROM := 3.0
const MEADOW_TO := 22.0
## Mira never swims faster than this (m/s; a leap of hers is put down to it).
const MIRA_FASTEST := 12.0
## The pebbles (assets/models/pebbles.glb) lie in the sandy shallows, in this
## many squares out of a hundred, no deeper than this (metres).
const PEBBLES := "pebbles"
const PEBBLES_SHARE := 12
const PEBBLES_DEEPEST := 3.5
## Veiled as the pen shells (SmallLife.PEN_SHELL_HIDDEN_AT).
const HIDDEN_AT := 9.0

var world: World
## Where no seagrass grows (the rules' plane), within CLEAR.
var clear: Array[Vector2] = []
var _noise: Image
var _views: Array[MultiMeshInstance3D] = []
var _pebbles := MultiMeshInstance3D.new()
var _material := ShaderMaterial.new()
var _gathered_at := Vector2.INF
var _mira_was := Vector2.INF


## Grows the seagrass of `of`: the meadows by the noise of the sea bed.
func build(of: World, noise: NoiseTexture2D) -> void:
    world = of
    var mesh := Models.made_mesh(MODEL)
    if mesh == null:
        return
    if not SeaMaker.wait_for(noise):
        await noise.changed
    _noise = noise.get_image()
    _noise.decompress()
    _material.shader = preload("res://scenes/sea/view/seagrass.gdshader")
    _material.set_shader_parameter("atlas", Models.made_texture(mesh))
    _material.set_shader_parameter("noise_map", noise)
    _material.render_priority = 1
    # Out of the haze at the edge, wherever she is since the last gathering.
    _material.set_shader_parameter("seen_from_mira", REACH - GATHER_EVERY)
    LoadingCover.settle()
    # The far patches sway the cheap way (see the shader's `simple`).
    var far_material: ShaderMaterial = _material.duplicate()
    far_material.set_shader_parameter("simple", true)
    for leaves: Mesh in [leaves_of(mesh, NEAR_SHARE), leaves_of(mesh, SPARSE)]:
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_custom_data = true
        multimesh.mesh = leaves
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.material_override = _material if _views.is_empty() else far_material
        view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(view)
        _views.append(view)
    var stones := Models.made_mesh(PEBBLES)
    if stones != null:
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.mesh = stones
        _pebbles.multimesh = multimesh
        # Seen through the water as the rest of the life of the bed is
        # (seabed.gdshader, under_water.gdshaderinc), not pale on the sand.
        var stone_material := ShaderMaterial.new()
        stone_material.shader = preload("res://scenes/sea/view/seabed.gdshader")
        stone_material.set_shader_parameter("albedo_texture", Models.made_texture(stones))
        stone_material.render_priority = 1
        stone_material.set_shader_parameter("seen_from_mira", REACH - GATHER_EVERY)
        _pebbles.material_override = stone_material
        _pebbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(_pebbles)
    # The algae, the sea stars, the urchins and the sea cucumbers.
    var life := SeabedLife.new()
    add_child(life)
    life.build(world, self, noise)


func _process(delta: float) -> void:
    if _views.is_empty() or world == null:
        return
    var at := world.swimmer.position
    var velocity := Vector2.ZERO
    if _mira_was != Vector2.INF:
        # (Not when she is put somewhere else: a mission begins, a rescue.)
        velocity = ((at - _mira_was) / maxf(delta, 0.001)).limit_length(MIRA_FASTEST)
    _mira_was = at
    # She swims at the surface: only the grass of the shallows feels her.
    _material.set_shader_parameter("mira", Vector3(at.x, 0.0, -at.y))
    _material.set_shader_parameter("mira_velocity", Vector3(velocity.x, 0.0, -velocity.y))
    if at.distance_to(_gathered_at) > GATHER_EVERY:
        _gather(at)


## The patches in the squares round `at` (the rules' plane), where the bed is
## a meadow.
func _gather(at: Vector2) -> void:
    _gathered_at = at
    var full := PackedFloat32Array()
    var stones := PackedFloat32Array()
    var sparse := PackedFloat32Array()
    var low := Vector2i(floori((at.x - REACH) / SQUARE), floori((at.y - REACH) / SQUARE))
    var high := Vector2i(floori((at.x + REACH) / SQUARE), floori((at.y + REACH) / SQUARE))
    var near := clear.filter(
        func(spot: Vector2) -> bool: return spot.distance_to(at) < REACH + SQUARE + CLEAR
    )
    for x in range(low.x, high.x + 1):
        for y in range(low.y, high.y + 1):
            # Each square has its own place, turn and size, always the same.
            var seed := absi(hash(Vector2i(x, y)))
            var p := Vector2(
                (x + 0.15 + 0.7 * float(seed % 1000) / 1000.0) * SQUARE,
                (y + 0.15 + 0.7 * float(seed / 1000 % 1000) / 1000.0) * SQUARE
            )
            var away := p.distance_to(at)
            if away > REACH:
                continue
            var depth := bed_depth(p)
            var meadow := meadow_at(p, depth)
            if meadow < 0.2 and seed % 100 < PEBBLES_SHARE and depth < PEBBLES_DEEPEST:
                var turned := Basis(Vector3.UP, float(seed % 6283) / 1000.0)
                var stone := Transform3D(
                    turned.scaled(Vector3.ONE * (1.0 + float(seed / 100 % 50) / 100.0)),
                    Vector3(p.x, -depth - 0.04, -p.y)
                )
                stones.append_array(_rows_of(stone))
            if (
                meadow < 0.5
                or near.any(func(spot: Vector2) -> bool: return spot.distance_to(p) < CLEAR)
            ):
                continue
            var size := SIZE * (0.8 + 0.4 * float(seed / 1000000 % 1000) / 1000.0)
            var turn := float(seed % 6283) / 1000.0
            var basis := Basis(Vector3.UP, turn).scaled(Vector3.ONE * size)
            var where := Transform3D(basis, Vector3(p.x, -depth - 0.05, -p.y))
            var b := where.basis
            var o := where.origin
            var veil := clampf(depth / HIDDEN_AT, 0.25, 0.85)
            var row := PackedFloat32Array(
                [
                    b.x.x,
                    b.y.x,
                    b.z.x,
                    o.x,
                    b.x.y,
                    b.y.y,
                    b.z.y,
                    o.y,
                    b.x.z,
                    b.y.z,
                    b.z.z,
                    o.z,
                    veil,
                    depth,
                    0.0,
                    0.0
                ]
            )
            if away < FULL:
                full.append_array(row)
            else:
                sparse.append_array(row)
    if _pebbles.multimesh != null:
        _pebbles.multimesh.instance_count = stones.size() / 12
        if stones.size() > 0:
            _pebbles.multimesh.buffer = stones
    var buffers: Array[PackedFloat32Array] = [full, sparse]
    for k in 2:
        var multimesh := _views[k].multimesh
        multimesh.instance_count = buffers[k].size() / 16
        if multimesh.instance_count > 0:
            multimesh.buffer = buffers[k]
        _views[k].custom_aabb = AABB(
            Vector3(at.x - REACH - 4.0, -30.0, -at.y - REACH - 4.0),
            Vector3(REACH * 2.0 + 8.0, 32.0, REACH * 2.0 + 8.0)
        )


## A transform as a multimesh keeps it (the rows of its basis, each with the
## origin's part at the end).
static func _rows_of(where: Transform3D) -> PackedFloat32Array:
    var b := where.basis
    var o := where.origin
    return PackedFloat32Array(
        [b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z]
    )


## No patch (nor small life) grows over the wrecks of `region` (Dives.spots):
## spots of `clear` all over each and a little round it.
func clear_wrecks(region: Region) -> void:
    var step := CLEAR * 1.2
    for spot in Dives.spots(region):
        var half: Vector2 = Dives.SHAPES[spot["model"]][0] + Vector2(3.0, 3.0)
        var across := ceili(half.x / step)
        var along := ceili(half.y / step)
        for i in range(-across, across + 1):
            for j in range(-along, along + 1):
                var local := Vector2(i * half.x / across, j * half.y / along)
                clear.append(spot["at"] + Dives.on_wreck(spot, local))


## How deep the sea bed is at `p`, as sea_bed.gdshader makes it.
func bed_depth(p: Vector2) -> float:
    return bed_of(world.region, _noise, p)


## How deep the sea bed of `region` is at `p`, as sea_bed.gdshader makes it
## with `noise` (the image of its noise map).
static func bed_of(region: Region, noise: Image, p: Vector2) -> float:
    var d := maxf(region.distance(p), 0.0)
    var depth := lerpf(Region.COAST_DEPTH, Region.OPEN_DEPTH, smoothstep(0.0, Region.SHELF, d))
    var xz := Vector2(p.x, -p.y)
    depth += (sample(noise, xz * 0.05 * 0.03) - 0.5) * 2.0 * smoothstep(0.0, 30.0, d)
    return depth


## How much of a meadow the sea bed is at `p` (0..1), as sea_bed.gdshader.
func meadow_at(p: Vector2, depth: float) -> float:
    var xz := Vector2(p.x, -p.y)
    var patches := _sample(xz * 0.0009) * 0.6 + _sample(xz * 0.0033) * 0.4
    return (
        smoothstep(0.5, 0.62, patches)
        * smoothstep(MEADOW_FROM - 0.5, MEADOW_FROM + 1.0, depth)
        * (1.0 - smoothstep(MEADOW_TO - 4.0, MEADOW_TO + 3.0, depth))
    )


## How rocky the sea bed is at `p` (0..1), as sea_bed.gdshader.
func rocky_at(p: Vector2, depth: float) -> float:
    var xz := Vector2(p.x, -p.y)
    return (1.0 - smoothstep(2.0, 4.0, depth)) * smoothstep(0.4, 0.6, _sample(xz * 0.006))


## Whether the noise of the sea bed is there (bed_depth and the others need it).
func is_ready() -> bool:
    return _noise != null


## The noise of the sea bed at `uv` (repeating, smooth between its pixels).
func _sample(uv: Vector2) -> float:
    return sample(_noise, uv)


## `noise` at `uv` (wrapped round), filtered as the shaders' textures are.
static func sample(noise: Image, uv: Vector2) -> float:
    var size := Vector2(noise.get_size())
    var at := Vector2(fposmod(uv.x, 1.0), fposmod(uv.y, 1.0)) * size - Vector2(0.5, 0.5)
    var x0 := floori(at.x)
    var y0 := floori(at.y)
    var fx := at.x - x0
    var fy := at.y - y0
    var w := int(size.x)
    var h := int(size.y)
    var a := noise.get_pixel(posmod(x0, w), posmod(y0, h)).r
    var b := noise.get_pixel(posmod(x0 + 1, w), posmod(y0, h)).r
    var c := noise.get_pixel(posmod(x0, w), posmod(y0 + 1, h)).r
    var e := noise.get_pixel(posmod(x0 + 1, w), posmod(y0 + 1, h)).r
    return lerpf(lerpf(a, b, fx), lerpf(c, e, fx), fy)


## The patch with only a share of its leaves (each leaf has its own number,
## in the blue of its colour, rig_posidonia.py: the leaves of a low number
## are kept).
static func leaves_of(mesh: Mesh, share: float) -> ArrayMesh:
    var arrays := mesh.surface_get_arrays(0)
    var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    var kept := PackedInt32Array()
    for k in range(0, indices.size(), 3):
        if colours[indices[k]].b <= share:
            kept.append_array([indices[k], indices[k + 1], indices[k + 2]])
    arrays[Mesh.ARRAY_INDEX] = kept
    var thinned := ArrayMesh.new()
    thinned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return thinned
