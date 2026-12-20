class_name Cliffs
extends Node3D

## The high cliffs of the coast, from the made cliff set (cliff_set.glb:
## blocks of limestone 20 m wide and deep, 31 m high, with a cave in one).
##
## Along a stretch of coast (STRETCHES), the blocks stand side by side, each
## overlapping the next (STEP, narrower than a block), every one turned a
## little, wider or narrower and higher or lower than its neighbours, so that
## the wall wanders as a real cliff does instead of lining up like bricks.
## Their faces stand 3.5 m out from the coast, in front of its rocky shore
## but short of where Mira can swim (4 m), so the rules do not change. The
## land behind them and the shore inside them are raised to their tops
## (`lift`, used by Islands.height_at and Islands.coast_height) and fall off
## inland, so that the cliff is the edge of a high plateau, not a wall
## standing on low ground. They are drawn in the colours of the rock of the
## coast (cliff.gdshader: their own texture turned to its limestone, with its
## spray band, wet stone and foam), cheaply, for they fill the screen.

const FILE := "res://assets/models/cliff_set.glb"
const SHADER := preload("res://scenes/sea/view/cliff.gdshader")
## The stretches: the place they are around, how far along the coast from it
## (metres), how high the blocks are (a share of their 31 m), and whether the
## block nearest the place has the cave.
const STRETCHES := [
    ["cres_cliffs", 330.0, 0.8, false],
    ["outer_coast", 45.0, 0.6, true],
]
## The height of the blocks as made, their width and depth.
const HEIGHT := 31.0
const SIZE := 20.0
## A block every STEP metres along the coast.
const STEP := 13.0
## How far its face stands out from the coast, and how deep it is sunk.
const OUT := 3.5
const SUNK := 1.5
## The raised land: as high as the blocks (less a little) to this far inland,
## then down to the land as it was over FALL metres.
const PLATEAU := 24.0
const FALL := 140.0
## Along the coast, the raised land ends over this many metres past the
## stretch.
const END := 70.0

## The cave: how far into its block the dark of the cave is seen (metres from
## the face, as made), and how far along the coast the rocky shore is pulled
## back behind the blocks (the cave's and the two set back beside it).
const CAVE_DARK := 6.0
const CAVE_MOUTH := 22.0

## [middle of the stretch on the coast, its reach, the height of its blocks].
var _stretches: Array[Array] = []
## Where the caves are on the coast.
var _caves := PackedVector2Array()
var _region: Region = null


## Finds the stretches on the coast of `region`; call before the land is made,
## which asks `lift`.
func find(region: Region) -> void:
    _region = region
    for stretch: Array in STRETCHES:
        if not region.has_place(stretch[0]):
            continue
        var at := region.place(stretch[0])
        # Onto the coast nearest the place.
        for step in 30:
            var off := region.distance(at)
            if absf(off) < 0.5:
                break
            at -= region.away_from_coast(at) * off
        _stretches.append([at, float(stretch[1]), HEIGHT * float(stretch[2]), stretch[3]])
        if stretch[3]:
            # The cave is the block nearest the place (see `build`).
            _caves.append(_nearest(_spots(at, float(stretch[1])), at))


## Whether `point` on the coast is at the mouth of a cave, where the rocky
## shore must not close it.
func at_cave(point: Vector2) -> bool:
    for cave in _caves:
        if point.distance_to(cave) < CAVE_MOUTH:
            return true
    return false


## How much higher the land is at `point` (metres) for the cliffs.
func lift(point: Vector2, inland: float) -> float:
    var most := 0.0
    for stretch in _stretches:
        var middle: Vector2 = stretch[0]
        var reach: float = stretch[1]
        var along := point.distance_to(middle)
        if along > reach + END + FALL:
            continue
        var top: float = stretch[2] + 0.3
        var fade := 1.0 - smoothstep(reach - 10.0, reach + END, along)
        var fall := 1.0 - smoothstep(PLATEAU, PLATEAU + FALL, inland)
        most = maxf(most, top * fade * fall)
    return most


## Places the blocks along every stretch.
func build() -> void:
    if _stretches.is_empty() or not ResourceLoader.exists(FILE):
        return
    var made: Node3D = (load(FILE) as PackedScene).instantiate()
    var meshes := {}
    for kind: String in ["cliff_high", "cliff_cave"]:
        var node := made.find_child(kind, true, false) as MeshInstance3D
        if node != null:
            meshes[kind] = node.mesh
    # Their own colour and relief, in cliff.gdshader.
    var stone := ShaderMaterial.new()
    stone.shader = SHADER
    var block := made.find_child("cliff_high", true, false) as MeshInstance3D
    var own := block.mesh.surface_get_material(0) as BaseMaterial3D if block != null else null
    if own != null:
        stone.set_shader_parameter("atlas", own.albedo_texture)
        stone.set_shader_parameter("relief", own.normal_texture)
    stone.set_shader_parameter("noise_map", Islands.noise_map())
    made.free()
    if not meshes.has("cliff_high"):
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    for stretch in _stretches:
        # Each stretch drawn by itself: the distance at which it is no longer
        # drawn is measured to the middle of what is drawn together.
        var blocks := {"cliff_high": [], "cliff_cave": []}
        var middle: Vector2 = stretch[0]
        var reach: float = stretch[1]
        var spots := _spots(middle, reach)
        # The cave in the block nearest the middle.
        var cave := -1
        if stretch[3] and meshes.has("cliff_cave") and not spots.is_empty():
            cave = Array(spots).find(_nearest(spots, middle))
        for k in spots.size():
            var at: Vector2 = spots[k]
            var out := _region.away_from_coast(at)
            var wide := rng.randf_range(0.85, 1.15)
            var deep := rng.randf_range(0.9, 1.1)
            var high := float(stretch[2]) / HEIGHT * rng.randf_range(0.94, 1.06)
            var sunk := SUNK
            if k == cave:
                # The cave as made, its mouth above the water.
                wide = 1.0
                high = maxf(high, 0.6)
                sunk = 0.0
            var turn := atan2(out.x, -out.y) + rng.randf_range(-0.2, 0.2)
            var face := OUT
            if cave >= 0 and absi(k - cave) == 1:
                # Beside the cave, square and set back, so that no corner
                # stands in front of its mouth.
                turn = atan2(out.x, -out.y)
                face = OUT - 2.0
            var basis := Basis(Vector3.UP, turn).scaled(Vector3(wide, high, deep))
            # Its face (at +z, SIZE/2 from its middle) OUT metres out at sea.
            var centre := at + out * (face - SIZE * 0.5 * deep)
            var place := Transform3D(basis, Vector3(centre.x, -sunk, -centre.y))
            if k == cave:
                _darken(place)
            blocks["cliff_cave" if k == cave else "cliff_high"].append(place)
        for kind: String in blocks:
            var places: Array = blocks[kind]
            if places.is_empty():
                continue
            var multimesh := MultiMesh.new()
            multimesh.transform_format = MultiMesh.TRANSFORM_3D
            multimesh.mesh = meshes[kind]
            multimesh.instance_count = places.size()
            for k in places.size():
                multimesh.set_instance_transform(k, places[k])
            var view := MultiMeshInstance3D.new()
            view.multimesh = multimesh
            view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            view.material_override = stone
            view.visibility_range_end = Islands.DRAWN_TO + reach
            add_child(view)


## The dark inside the cave of the block at `place`: a wall that takes no
## light, at its back, so that the mouth reads as a cave and not a recess.
func _darken(place: Transform3D) -> void:
    var wall := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(5.0, 5.0, 0.3)
    wall.mesh = box
    var dark := StandardMaterial3D.new()
    dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    dark.albedo_color = Color(0.04, 0.05, 0.06)
    wall.material_override = dark
    wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    wall.transform = place * Transform3D(Basis(), Vector3(0.0, 2.5, SIZE * 0.5 - CAVE_DARK))
    add_child(wall)


## Of `spots`, the one nearest `to`.
static func _nearest(spots: PackedVector2Array, to: Vector2) -> Vector2:
    var best := to
    var nearest := INF
    for spot in spots:
        if spot.distance_to(to) < nearest:
            nearest = spot.distance_to(to)
            best = spot
    return best


## The spots on the coast every STEP metres within `reach` of `middle`.
func _spots(middle: Vector2, reach: float) -> PackedVector2Array:
    var spots := PackedVector2Array()
    for ring in _region.islands:
        var count := ring.size()
        # How far along the next edge the next spot is.
        var next := 0.0
        for i in count:
            var p := ring[i]
            var q := ring[(i + 1) % count]
            var edge := p.distance_to(q)
            var done := next
            while done <= edge:
                var at := p.lerp(q, done / maxf(edge, 0.01))
                if at.distance_to(middle) <= reach:
                    spots.append(at)
                done += STEP
            next = done - edge
    return spots
