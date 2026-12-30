class_name Sights
extends Node3D

## What stands by the sea besides the towns (Islands builds it): the chapels
## and the ruins of stone houses on the land, the bunkers of the old army on
## the headlands, the pebble beaches in the coves, the stone stairs down into
## the water of the harbours, and the small wooden boats (a gajeta and the
## pasaras) moored off the towns and the beaches, rocking on the swell
## (boat.gdshader). Each model is one multimesh.

## The models of each kind.
const CHAPELS := ["coastal_chapel_1", "coastal_chapel_2", "coastal_chapel_3"]
const RUINS := ["abandoned_stone_ruin_1", "abandoned_stone_ruin_2", "abandoned_stone_ruin_3"]
const BUNKERS := ["jna_bunker_1", "jna_bunker_2", "jna_bunker_3"]
## (Made sloping down to +Z, the sea.)
const BEACHES := ["mediterranean_beach_1", "mediterranean_beach_2", "mediterranean_beach_3"]
## (Made going down to -X, the sea.)
const STAIRS := ["stone_harbour_stairs_1", "stone_harbour_stairs_2", "stone_harbour_stairs_3"]
const BOATS := ["wooden_gajeta_1", "wooden_pasara_1", "wooden_pasara_2"]
const BOAT_SHADER := preload("res://scenes/sea/view/boat.gdshader")

## How many of each there are at most, how far apart at least (metres), and
## how far in from the coast (metres, the least and the most).
const CHAPEL_PLAN := [10, 500.0, 14.0, 60.0]
const RUIN_PLAN := [26, 220.0, 10.0, 140.0]
const BUNKER_PLAN := [10, 450.0, 5.0, 11.0]
const BEACH_PLAN := [16, 300.0]
## The sights keep this far from the middle of a town, beyond its reach.
const TOWN_ROOM := 40.0
## A headland: little land around it (the share of land in a circle this big);
## a cove: much.
const AROUND := 30.0
const HEADLAND := 0.35
const COVE := 0.62
## A beach lies where the coast is this low at most (metres above the sea);
## its middle lies this far out from the coast (over the rocky shore, which
## would hide it), and it is made this much bigger.
const BEACH_LOW := 1.6
const BEACH_OUT := 1.5
const BEACH_SIZE := 1.6
## Stairs along the quay of each town, this far apart along the coast.
const STAIRS_PER_TOWN := 3
const STAIRS_APART := 25.0
## Steel ladders up the quay of each town (Ladders), this far from stairs
## and from each other.
const LADDERS_PER_TOWN := 3
const LADDERS_APART := 15.0
## Boats moored off each town and each beach, this far out from the coast.
const BOATS_PER_TOWN := 5
const MOORED_OUT := Vector2(7.0, 16.0)
const BOAT_SINK := 0.25
## How far the sights are drawn (the buildings to the fog, the small ones nearer).
const BUILDINGS_TO := 950.0
const SMALL_TO := 450.0
## The sights of a model are drawn in chunks this big (metres).
const CHUNK := 400.0

## Where the trees must not grow: [point, radius] (rules metres).
var clear: Array[Array] = []
## The stairs down into the water: [foot, out, width, length] (rules metres:
## where they meet the water, the way out to sea, how wide and how long they
## are; for a ladder no length), which the
## boulders of the coast keep clear of (CoastRocks).
var stairs: Array[Array] = []
## The ladders up the quays (Ladders.spots): [top, out, how high the top].
var ladders: Array[Array] = []

var _islands: Islands
var _region: Region
var _rng := RandomNumberGenerator.new()
## Each model's transforms, by its file.
var _placed := {}
## Everything placed so far (rules metres), to keep apart.
var _taken: Array[Vector2] = []
## The coast every 10 m: [point, out].
var _coast: Array[Array] = []


func build(islands: Islands) -> void:
    _begin(islands)
    var towns := islands.town_reaches()
    _build_land(CHAPELS, CHAPEL_PLAN, towns, -1.0)
    _build_land(BUNKERS, BUNKER_PLAN, towns, HEADLAND)
    _build_land(RUINS, RUIN_PLAN, towns, -1.0)
    var moorings: Array[Array] = []
    _build_beaches(towns, moorings)
    for town in towns:
        _build_stairs(town[0], town[1] * Islands.QUAY_SHARE)
        _lay_ladders(town[0], town[1] * Islands.QUAY_SHARE)
        for k in BOATS_PER_TOWN:
            moorings.append([town[0], town[1] * 0.8])
    _moor(moorings)
    for file: String in _placed:
        _draw(file)


func _begin(islands: Islands) -> void:
    _islands = islands
    _region = islands.region
    _rng.seed = 23
    _walk_coast()


## Only the stairs and the ladders of the quays (`stairs`, `ladders`), nothing
## drawn: where `build` lays them (dev/rules/test_stairs.gd).
func lay_stairs(islands: Islands) -> void:
    _begin(islands)
    for town in islands.town_reaches():
        _build_stairs(town[0], town[1] * Islands.QUAY_SHARE)
        _lay_ladders(town[0], town[1] * Islands.QUAY_SHARE)


## The coast of the islands every 10 m, each point with the way out to sea.
func _walk_coast() -> void:
    for ring in _region.islands:
        if absf(Islands._area(ring)) < Islands.ISLET:
            continue
        var left := 0.0
        for i in ring.size():
            var p := ring[i]
            var q := ring[(i + 1) % ring.size()]
            var length := p.distance_to(q)
            while left < length:
                var at := p.lerp(q, left / maxf(length, 0.001))
                _coast.append([at, _region.away_from_coast(at)])
                left += 10.0
            left -= length
    # In a different order each time the coast is walked through, but always the same.
    for k in range(_coast.size() - 1, 0, -1):
        var j := _rng.randi_range(0, k)
        var swap: Array = _coast[k]
        _coast[k] = _coast[j]
        _coast[j] = swap


## The share of land in a circle of AROUND about `at`.
func _land_share(at: Vector2) -> float:
    var land := 0
    for k in 16:
        if _region.is_land(at + Vector2.from_angle(k * TAU / 16.0) * AROUND):
            land += 1
    return land / 16.0


func _free(at: Vector2, apart: float, towns: Array[Array]) -> bool:
    for town in towns:
        if at.distance_to(town[0]) < float(town[1]) + TOWN_ROOM:
            return false
    for other in _taken:
        if at.distance_to(other) < apart:
            return false
    for light in _islands.lighthouses:
        if at.distance_to(light) < 40.0:
            return false
    return _islands.cliffs.clearance(at) > 12.0


## Buildings on the land (`plan`: how many, how far apart, how far in), facing
## the sea; on a headland only, if `headland` is not negative.
func _build_land(files: Array, plan: Array, towns: Array[Array], headland: float) -> void:
    var count := 0
    for pair in _coast:
        if count >= int(plan[0]):
            return
        var out: Vector2 = pair[1]
        var at: Vector2 = pair[0] - out * _rng.randf_range(float(plan[2]), float(plan[3]))
        if -_region.distance(at) < float(plan[2]) * 0.8 or not _region.is_land(at):
            continue
        if not _free(at, float(plan[1]), towns):
            continue
        if headland >= 0.0 and _land_share(pair[0]) > headland:
            continue
        var file: String = files[count % files.size()]
        var mesh := Models.made_mesh(file)
        if mesh == null:
            continue
        var box := mesh.get_aabb()
        # Facing the sea (their fronts are made at -X), a little askew.
        var yaw := atan2(out.x, -out.y) + PI * 0.5 + _rng.randf_range(-0.3, 0.3)
        # Set on the lowest of its corners, so that it never floats on a slope.
        var basis := Basis(Vector3.UP, yaw)
        var ground := INF
        for corner: Vector3 in [
            box.position,
            box.end,
            Vector3(box.position.x, 0, box.end.z),
            Vector3(box.end.x, 0, box.position.z),
            Vector3.ZERO
        ]:
            var turned := basis * corner
            ground = minf(ground, _islands.height_at(at + Vector2(turned.x, -turned.z)))
        _put(file, Transform3D(basis, Vector3(at.x, ground - 0.15, -at.y)))
        _taken.append(at)
        clear.append([at, maxf(box.size.x, box.size.z) * 0.6 + 2.0])
        count += 1


## The pebble beaches, in the coves where the coast is low: from a little on
## the land down into the sea. Each gets a boat or two moored off it.
func _build_beaches(towns: Array[Array], moorings: Array[Array]) -> void:
    var count := 0
    for pair in _coast:
        if count >= int(BEACH_PLAN[0]):
            return
        var at: Vector2 = pair[0]
        var out: Vector2 = pair[1]
        var low := _islands.coast_height(at)
        if low > BEACH_LOW or not _free(at, float(BEACH_PLAN[1]), []):
            continue
        var near_town := false
        for town in towns:
            near_town = near_town or at.distance_to(town[0]) < float(town[1]) + 10.0
        if near_town or _land_share(at) < COVE:
            continue
        var file: String = BEACHES[count % BEACHES.size()]
        var mesh := Models.made_mesh(file)
        if mesh == null:
            continue
        var box := mesh.get_aabb()
        var middle := at + out * BEACH_OUT
        # Its top as high as the coast, its foot under the water.
        var size := Vector3(BEACH_SIZE, (low + 0.3) / maxf(box.end.y, 0.3), BEACH_SIZE)
        var basis := Basis(Vector3.UP, atan2(out.x, -out.y)).scaled_local(size)
        _put(file, Transform3D(basis, Vector3(middle.x, 0.0, -middle.y)))
        _taken.append(at)
        clear.append([middle, box.size.x * BEACH_SIZE * 0.6])
        moorings.append([at + out * 4.0, 12.0])
        count += 1


## Stairs down into the water along the quay of a town at `around`.
func _build_stairs(around: Vector2, reach: float) -> void:
    var done: Array[Vector2] = []
    for pair in _coast:
        if done.size() >= STAIRS_PER_TOWN:
            return
        var at: Vector2 = pair[0]
        var out: Vector2 = pair[1]
        if at.distance_to(around) > reach:
            continue
        var apart := true
        for other in done:
            apart = apart and other.distance_to(at) > STAIRS_APART
        # Not onto a pier, nor where the coast is not straight (a corner).
        if not apart or _region.is_land(at + out * 6.0) or _near_pier(at, 10.0):
            continue
        var file: String = STAIRS[done.size() % STAIRS.size()]
        var mesh := Models.made_mesh(file)
        if mesh == null:
            continue
        var box := mesh.get_aabb()
        # Nor where they would hang over the water, off the land.
        var foot := at + out * 0.8
        if (
            _region.coast_distance(foot) < 0.0
            or not Care.is_on_land(_region, foot - out * box.size.x, out, box.size.z * 0.5)
        ):
            continue
        var high := _islands.coast_height(at)
        # Its top at the quay, going down to the sea (made at -X), its foot
        # sunk in the water.
        var basis := Basis(Vector3.UP, atan2(out.x, -out.y) + PI * 0.5).scaled_local(
            Vector3(1.0, (high + 0.6) / maxf(box.end.y, 0.5), 1.0)
        )
        var middle := at - out * (box.size.x * 0.5 - 0.8)
        _put(file, Transform3D(basis, Vector3(middle.x, -0.6, -middle.y)))
        clear.append([middle, 3.0])
        stairs.append([at + out * 0.8, out, box.size.z, box.size.x])
        done.append(at)


## The ladders up the quay of the town around `around`, between its stairs.
## The shore is cut back for them as for the stairs (`stairs` gets each one,
## a metre wide): their rails stand at the edge of the land, 0.35 m in from
## the coast of the rules.
func _lay_ladders(around: Vector2, reach: float) -> void:
    var done: Array[Vector2] = []
    for pair in _coast:
        if done.size() >= LADDERS_PER_TOWN:
            return
        var at: Vector2 = pair[0]
        var out: Vector2 = pair[1]
        if at.distance_to(around) > reach:
            continue
        var apart := true
        for other in done:
            apart = apart and other.distance_to(at) > LADDERS_APART * 1.6
        for one: Array in stairs:
            apart = apart and (one[0] as Vector2).distance_to(at) > LADDERS_APART
        if not apart or _region.is_land(at + out * 6.0) or _near_pier(at, 8.0):
            continue
        var top := at - out * 0.35
        ladders.append([top, out, _islands.coast_height(at)])
        stairs.append([at + out * 0.3, out, 1.0])
        clear.append([top, 2.0])
        done.append(at)


## Whether a pier is within `reach` of `at`.
func _near_pier(at: Vector2, reach: float) -> bool:
    for pier in _region.piers:
        var root := pier.root
        var out := pier.out
        var length := pier.shape().length
        var t := clampf((at - root).dot(out), 0.0, length)
        if at.distance_to(root + out * t) < reach:
            return true
    return false


## The boats, each moored near one of `moorings` ([point, reach]): on the
## water off the coast, clear of the piers and of each other.
func _moor(moorings: Array[Array]) -> void:
    var boats: Array[Vector2] = []
    var k := 0
    for mooring in moorings:
        var around: Vector2 = mooring[0]
        for tries in 30:
            var at: Vector2 = (
                around + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * float(mooring[1])
            )
            # Out to the water, at its distance from the coast.
            var off := _region.coast_distance(at)
            if off >= Region.NEAR_COAST or off <= 0.0:
                continue
            var out := _region.away_from_coast(at)
            at += out * (_rng.randf_range(MOORED_OUT.x, MOORED_OUT.y) - off)
            if _region.is_land(at) or _region.coast_distance(at) < MOORED_OUT.x - 1.0:
                continue
            if _near_pier(at, 8.0):
                continue
            var apart := true
            for other in boats:
                apart = apart and other.distance_to(at) > 7.0
            if not apart:
                continue
            # Its bow to the coast, as a boat moored by a line ashore; askew.
            var yaw := atan2(out.x, -out.y) + PI * 0.5 + _rng.randf_range(-0.5, 0.5)
            _put(
                BOATS[k % BOATS.size()],
                Transform3D(Basis(Vector3.UP, yaw), Vector3(at.x, -BOAT_SINK, -at.y))
            )
            boats.append(at)
            k += 1
            break


func _put(file: String, transform: Transform3D) -> void:
    if not _placed.has(file):
        _placed[file] = [] as Array[Transform3D]
    (_placed[file] as Array[Transform3D]).append(transform)


func _draw(file: String) -> void:
    var mesh := Models.made_mesh(file)
    if mesh == null:
        return
    var boat := BOATS.has(file)
    if boat:
        mesh = _afloat(mesh)
    var small := boat or STAIRS.has(file) or BEACHES.has(file)
    # In chunks, each its own node in its middle: how far a node is drawn is
    # measured from it.
    var chunks := {}
    for transform: Transform3D in _placed[file]:
        var chunk := Vector2i(
            floori(transform.origin.x / CHUNK), floori(transform.origin.z / CHUNK)
        )
        if not chunks.has(chunk):
            chunks[chunk] = [] as Array[Transform3D]
        (chunks[chunk] as Array[Transform3D]).append(transform)
    for chunk: Vector2i in chunks:
        var middle := Vector3((chunk.x + 0.5) * CHUNK, 0.0, (chunk.y + 0.5) * CHUNK)
        var transforms: Array[Transform3D] = chunks[chunk]
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.mesh = mesh
        multimesh.instance_count = transforms.size()
        for k in transforms.size():
            multimesh.set_instance_transform(k, transforms[k].translated(-middle))
        var instance := MultiMeshInstance3D.new()
        instance.multimesh = multimesh
        instance.position = middle
        instance.visibility_range_end = (SMALL_TO if small else BUILDINGS_TO) + CHUNK * 0.7
        if small:
            instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(instance)


## A copy of a boat's mesh, drawn rocking on the swell (boat.gdshader).
static func _afloat(made: Mesh) -> Mesh:
    var mesh := made.duplicate() as Mesh
    var box := mesh.get_aabb()
    for surface in mesh.get_surface_count():
        var material := ShaderMaterial.new()
        material.shader = BOAT_SHADER
        var was := mesh.surface_get_material(surface) as BaseMaterial3D
        if was != null:
            material.set_shader_parameter("atlas", was.albedo_texture)
        material.set_shader_parameter("middle", Vector3(0.0, BOAT_SINK, 0.0))
        material.set_shader_parameter("length", box.size.x)
        mesh.surface_set_material(surface, material)
    return mesh
