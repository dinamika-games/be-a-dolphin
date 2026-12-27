class_name Watersports
extends Node3D

## The water sports of the summer (the pack be-a-dolphin-watersports-10-rigged-
## assets, assets/models/watersports/): behind each ski boat of the rules (a
## boat whose id begins with "ski_boat" or "wakeboard_boat", Boats: it cuts Mira
## as every boat under way does) a water skier or a wakeboarder on the rope, and
## at the windsurf spots of the region (its places named "*_windsurf") a few
## windsurfers, only to look at: the rules know nothing of them.
##
## How they move, from the real sports:
## * The boats tow at the speeds of the guides (wakeboard 15 to 22 mph, two
##   skis 20 to 25 mph: BoatUS, Yamaha; the boats of the regions cruise at 9
##   and 10 m/s). The rope of the models is 15 m (the real ones 18 to 23 m).
## * The rider follows the boat's track at the rope's length and cuts across
##   the wake from side to side and back, a water skier every 6 s, a
##   wakeboarder every 8 s; edging into the cut, the rider rolls as the
##   pull across asks (tan(roll) = sideways acceleration / g).
## * Riders and windsurfers lean away from the pull as a person who is dragged
##   by the hand does: the lean, its sway and the knees of CMU trial 19_04
##   (assets/motions/tow.json, from dev/rig/tow_from_mocap.py), added to the
##   lean of the sport (a windsurfer and the rig hang to windward together).
## * The windsurfers sail across the wind (the beam reach, the easiest course),
##   on a loop: a leg, a turn, a leg back; at 6 m/s (12 knots). They sail in
##   the bura and the jugo as these blow, and else in the maestral, the summer
##   wind from the north-west of the Adriatic. They go home at night.

const DIRECTORY := "res://assets/models/watersports"
const TOWBOAT := "watersports_towboat"
const SKIERS := ["water_skier_01", "water_skier_02"]
const WAKEBOARDERS := ["wakeboarder_01", "wakeboarder_02"]
const WINDSURFERS := [
    "windsurfer_01", "windsurfer_02", "windsurfer_03", "windsurfer_04", "windsurfer_05"
]
const MOTION := "res://assets/motions/tow.json"

## The rope of the models (metres, from the handle to the boat's tow point).
const ROPE := 15.0
const ROPE_FROM_HANDLE := 0.36
## A rider cuts across the wake this far to each side, once in this many
## seconds there and back (skier, wakeboarder).
const CUT_WIDE := {"ski": 4.5, "wake": 5.5}
const CUT_EVERY := {"ski": 6.0, "wake": 8.0}
## Under this speed the boat no longer pulls the rider up: the rider sinks.
const PULLS_FROM := 4.0
## Riders lean back this much more than the dragged person of the capture.
const TOW_LEAN := 6.0

## The windsurfers of a spot; how long their legs are at most, how far apart
## the two legs of their loop (twice the radius of the turns), how far from
## the coast they keep, and how fast they sail.
const SURFERS_PER_SPOT := 3
const SURF_LEG := 110.0
const SURF_TURN := 7.0
const SURF_CLEAR := 14.0
const SURF_SPEED := 6.0
## They and the rig hang this far to windward (degrees).
const SURF_LEAN := 16.0
## The maestral blows to the south-east.
const MAESTRAL := Vector2(0.7071, -0.7071)

## Drawn this near the camera; posed every frame this near, else every fourth.
const DRAWN_TO := 320.0
const POSED_CLOSE := 120.0

var world: World
var _frames: Array = []
var _fps := 30.0
## Boat (Creature) -> its rider (a Dictionary: node, skeleton, bones, trail...).
var _riders := {}
## The windsurfers: each a Dictionary.
var _surfers: Array[Dictionary] = []
var _wind := Vector2.ZERO
var _frame := 0


static func is_towboat(creature: Creature) -> bool:
    return (
        creature.kind == "boat"
        and (creature.id.begins_with("ski_boat") or creature.id.begins_with("wakeboard_boat"))
    )


func build(of_world: World) -> void:
    world = of_world
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MOTION))
    if parsed is Dictionary:
        _frames = parsed["frames"]
        _fps = float(parsed["fps"])
    var spot := 0
    for place: String in world.region.places:
        if not place.ends_with("_windsurf"):
            continue
        for k in SURFERS_PER_SPOT:
            var file: String = WINDSURFERS[(spot * SURFERS_PER_SPOT + k) % WINDSURFERS.size()]
            var surfer := _load(file)
            if surfer.is_empty():
                continue
            surfer["spot"] = world.region.place(place)
            surfer["lane"] = float(k) - float(SURFERS_PER_SPOT - 1) * 0.5
            surfer["s"] = randf() * 400.0
            surfer["phase"] = randf() * 10.0
            _surfers.append(surfer)
        spot += 1


## Each frame: the riders behind the boats (whose views `views` holds) and the
## windsurfers.
func draw(dt: float, views: Dictionary, camera: Camera3D) -> void:
    _frame += 1
    var day := world.weather.is_day()
    var from := Vector2(camera.global_position.x, -camera.global_position.z)
    for boat: Creature in _riders.keys():
        if not views.has(boat) or not world.creatures.has(boat):
            (_riders[boat]["node"] as Node3D).queue_free()
            if _riders[boat].has("rope"):
                (_riders[boat]["rope"] as Node3D).queue_free()
            _riders.erase(boat)
    for boat: Creature in views:
        if not is_towboat(boat):
            continue
        var view: Node3D = views[boat]
        _spin_propeller(view, boat, dt)
        if not _riders.has(boat):
            var rider := _load(_rider_file(boat))
            if rider.is_empty():
                continue
            rider["kind"] = "wake" if boat.id.begins_with("wakeboard") else "ski"
            rider["trail"] = PackedVector2Array()
            rider["phase"] = float(absi(hash(boat.id)) % 100) * 0.13
            _riders[boat] = rider
        var rider: Dictionary = _riders[boat]
        (rider["node"] as Node3D).visible = day
        if rider.has("rope") and not day:
            (rider["rope"] as Node3D).visible = false
        if day:
            _tow(boat, view, rider, dt, from)
    _lay_surfers()
    for surfer in _surfers:
        (surfer["node"] as Node3D).visible = day
        if day:
            _sail(surfer, dt, from)


func _rider_file(boat: Creature) -> String:
    var files: Array = WAKEBOARDERS if boat.id.begins_with("wakeboard") else SKIERS
    return files[absi(hash(boat.id)) % files.size()]


## A model of the pack, in a holder of its own, with its bones by name and
## their rests (in the space of the skeleton).
func _load(file: String) -> Dictionary:
    var path := "%s/%s.glb" % [DIRECTORY, file]
    if not ResourceLoader.exists(path):
        return {}
    var model := (load(path) as PackedScene).instantiate() as Node3D
    var holder := Node3D.new()
    holder.add_child(model)
    add_child(holder)
    _limit_range(holder)
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    var bones := {}
    var rests := {}
    for i in skeleton.get_bone_count():
        bones[skeleton.get_bone_name(i)] = i
        rests[skeleton.get_bone_name(i)] = skeleton.get_bone_global_rest(i)
    var entry := {"node": holder, "skeleton": skeleton, "bones": bones, "rests": rests}
    # The rope of the model bends where its skin weights blend; a taut rope
    # is straight: drawn here from the handle to the boat instead.
    var made_rope := skeleton.find_child("tow_rope", true, false) as MeshInstance3D
    if made_rope != null:
        made_rope.visible = false
        var rope := MeshInstance3D.new()
        var mesh := CylinderMesh.new()
        mesh.top_radius = 0.012
        mesh.bottom_radius = 0.012
        mesh.height = 1.0
        mesh.radial_segments = 4
        mesh.rings = 1
        rope.mesh = mesh
        rope.material_override = Models.material(Color(0.95, 0.85, 0.3), 0.6)
        add_child(rope)
        _limit_range(rope)
        entry["rope"] = rope
        entry["handle"] = rests["tow_handle"]
    return entry


func _limit_range(node: Node) -> void:
    if node is GeometryInstance3D:
        (node as GeometryInstance3D).visibility_range_end = DRAWN_TO
        (node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for child in node.get_children():
        _limit_range(child)


## The capture's lean at `t` seconds, played forwards and backwards.
func _lean_at(t: float) -> Dictionary:
    if _frames.is_empty():
        return {"back": 14.0, "side": 0.0, "crouch": 0.95}
    var n := _frames.size()
    var f := fmod(t * _fps, float(2 * n - 2))
    if f > n - 1:
        f = float(2 * n - 2) - f
    var i := mini(int(f), n - 2)
    var a: Dictionary = _frames[i]
    var b: Dictionary = _frames[i + 1]
    var u := f - float(i)
    return {
        "back": lerpf(float(a["back"]), float(b["back"]), u),
        "side": lerpf(float(a["side"]), float(b["side"]), u),
        "crouch": lerpf(float(a["crouch"]), float(b["crouch"]), u),
    }


## The mean sideways lean of the capture (the dragged person leans off the
## pulled arm; a rider holds with both hands, and keeps only the sway).
func _side_mean() -> float:
    if _frames.is_empty():
        return 0.0
    var sum := 0.0
    for frame: Dictionary in _frames:
        sum += float(frame["side"])
    return sum / _frames.size()


## The basis that turns a model's front (+Z) to `forward` (the rules' x east, y north).
static func _facing(forward: Vector2) -> Basis:
    var ahead := Vector3(forward.x, 0.0, -forward.y).normalized()
    return Basis(Vector3.UP.cross(ahead).normalized(), Vector3.UP, ahead)


## The propeller of a ski boat turns with its speed.
func _spin_propeller(view: Node3D, boat: Creature, dt: float) -> void:
    var skeleton := view.find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton == null:
        return
    var bone := skeleton.find_bone("propeller")
    if bone < 0:
        return
    var turned := float(view.get_meta("propeller", 0.0)) + dt * boat.speed * 6.0
    view.set_meta("propeller", fmod(turned, TAU))
    var rest := skeleton.get_bone_rest(bone)
    skeleton.set_bone_pose_rotation(
        bone, (rest.basis * Basis(Vector3.UP, turned)).get_rotation_quaternion()
    )


## Where the rope is tied on the boat (the high point of the tower for a
## wakeboarder, the low eye at the stern for a skier), in the world.
func _tow_point(view: Node3D, kind: String) -> Vector3:
    var skeleton := view.find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton != null:
        var bone := skeleton.find_bone("tow_point_high" if kind == "wake" else "tow_point_low")
        if bone >= 0:
            return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
    return view.global_position - view.global_basis.z * -3.0


## The rider follows the boat's track at the rope's length, cutting across the
## wake, leaning back against the rope and into the cut.
func _tow(boat: Creature, view: Node3D, rider: Dictionary, dt: float, from: Vector2) -> void:
    var tied := _tow_point(view, rider["kind"])
    var at := Vector2(tied.x, -tied.z)
    var trail: PackedVector2Array = rider["trail"]
    if trail.is_empty():
        for k in 40:
            trail.append(at - boat.forward() * float(k))
    elif trail[0].distance_to(at) > 0.5:
        trail.insert(0, at)
        if trail.size() > 120:
            trail.resize(120)
    rider["trail"] = trail
    # On the track, a rope's length behind (along the track) ...
    var behind := trail[trail.size() - 1]
    var gone := 0.0
    var along := -boat.forward()
    for k in range(1, trail.size()):
        var step := trail[k - 1].distance_to(trail[k])
        if gone + step >= ROPE:
            behind = trail[k - 1].lerp(trail[k], (ROPE - gone) / maxf(step, 0.001))
            along = (trail[k - 1] - trail[k]).normalized()
            break
        gone += step
    # ... cutting across the wake, and on the rope's circle (the rope is taut).
    var t := world.time + float(rider["phase"])
    var kind: String = rider["kind"]
    var pulled := boat.speed >= PULLS_FROM
    var cut := sin(t * TAU / float(CUT_EVERY[kind])) * float(CUT_WIDE[kind])
    var wanted := behind + Vector2(-along.y, along.x) * (cut if pulled else 0.0)
    var spot := at + (wanted - at).normalized() * ROPE
    var last: Vector2 = rider.get("at", spot)
    var velocity: Vector2 = (spot - last) / maxf(dt, 0.001)
    var was: Vector2 = rider.get("velocity", velocity)
    rider["at"] = spot
    rider["velocity"] = velocity
    var heading: Vector2 = velocity.normalized() if velocity.length() > 1.0 else along
    var sideways := heading.cross(velocity - was) / maxf(dt, 0.001)
    # The rider sinks into the water when the boat stops pulling.
    var sink: float = rider.get("sink", 0.0)
    sink = move_toward(sink, 0.0 if pulled else 1.0, dt * (2.0 if pulled else 0.7))
    rider["sink"] = sink
    var node: Node3D = rider["node"]
    node.position = Vector3(spot.x, -0.75 * sink + sin(t * 2.3) * 0.03, -spot.y)
    node.basis = _facing(heading)
    var far := spot.distance_to(from) > POSED_CLOSE
    if far and (_frame + node.get_instance_id()) % 4 != 0:
        _tie(rider, tied)
        return
    var lean := _lean_at(t)
    var roll := clampf(atan(sideways / 9.81), -0.6, 0.6)
    rider["roll"] = lerpf(float(rider.get("roll", 0.0)), roll, clampf(dt * 4.0, 0.0, 1.0))
    var back := deg_to_rad(float(lean["back"]) + TOW_LEAN) * (1.0 - sink)
    var sway := deg_to_rad(float(lean["side"]) - _side_mean())
    # The board (or the skis) edges into the cut, the rider leans back from
    # the boat (towards -Z of the model: the rope runs to +Z).
    var board := Transform3D(Basis(Vector3.FORWARD, float(rider["roll"])), Vector3.ZERO)
    var body := Basis(Vector3.RIGHT, -back) * Basis(Vector3.FORWARD, sway)
    _pose(rider, board, body, Basis.IDENTITY)
    _tie(rider, tied)


## The board's bone turned by `board` (about its own origin, in the space of
## the skeleton), the rider by `body` about the feet and the mast by `mast`
## about its foot; the handle goes with the hands.
func _pose(entry: Dictionary, board: Transform3D, body: Basis, mast: Basis) -> void:
    var skeleton: Skeleton3D = entry["skeleton"]
    var bones: Dictionary = entry["bones"]
    var rests: Dictionary = entry["rests"]
    var board_rest: Transform3D = rests["board"]
    var board_now := board * board_rest
    _set_global(skeleton, bones["board"], board_now, Transform3D.IDENTITY)
    var rider_rest: Transform3D = rests["rider"]
    var turned := _about(body, rider_rest.origin)
    var rider_now := board * turned * rider_rest
    _set_global(skeleton, bones["rider"], rider_now, board_now)
    if bones.has("tow_handle"):
        var handle := board * turned * (rests["tow_handle"] as Transform3D)
        entry["handle"] = handle
        _set_global(skeleton, bones["tow_handle"], handle, Transform3D.IDENTITY)
    if bones.has("mast"):
        var mast_rest: Transform3D = rests["mast"]
        var mast_now := board * _about(mast, mast_rest.origin) * mast_rest
        _set_global(skeleton, bones["mast"], mast_now, board_now)


## A turn by `basis` about `pivot`.
static func _about(basis: Basis, pivot: Vector3) -> Transform3D:
    return Transform3D(basis, pivot - basis * pivot)


## Poses bone `bone` so that it lies at `wanted` (space of the skeleton),
## its parent lying at `parent`.
static func _set_global(
    skeleton: Skeleton3D, bone: int, wanted: Transform3D, parent: Transform3D
) -> void:
    var local := parent.affine_inverse() * wanted
    skeleton.set_bone_pose_position(bone, local.origin)
    skeleton.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())


## The far end of the rope goes to the boat's tow point.
## (The rope leaves the handle this far along the handle's bone.)
func _tie(rider: Dictionary, tied: Vector3) -> void:
    if not rider.has("rope"):
        return
    var skeleton: Skeleton3D = rider["skeleton"]
    var handle: Transform3D = rider["handle"]
    var start := skeleton.global_transform * (handle * Vector3(0.0, ROPE_FROM_HANDLE, 0.0))
    var rope: MeshInstance3D = rider["rope"]
    var along := tied - start
    var length := along.length()
    rope.visible = length > 0.1
    if length <= 0.1:
        return
    var up := along / length
    var side := up.cross(Vector3.UP if absf(up.y) < 0.95 else Vector3.RIGHT).normalized()
    rope.global_transform = Transform3D(
        Basis(side, up * length, side.cross(up)), start + along * 0.5
    )


## Where the wind blows to for the windsurfers.
func _surf_wind() -> Vector2:
    var wind := world.weather.wind()
    return wind.normalized() if wind.length() > 0.2 else MAESTRAL


## The loops of the windsurfers, laid anew when the wind turns: across the
## wind through their spot, each surfer on a lane of its own, the legs
## shortened to keep clear of the coast.
func _lay_surfers() -> void:
    var wind := _surf_wind()
    if wind.distance_to(_wind) < 0.1:
        return
    _wind = wind
    for surfer in _surfers:
        var across := Vector2(-wind.y, wind.x)
        var middle: Vector2 = surfer["spot"] + wind * float(surfer["lane"]) * (SURF_TURN * 4.0)
        var leg := SURF_LEG
        while leg > 30.0:
            var ok := true
            for side: float in [-1.0, 1.0]:
                var line := middle + wind * SURF_TURN * 0.5 * side
                var a := line - across * leg * 0.5
                var b := line + across * leg * 0.5
                if (
                    world.region.distance(a) < SURF_CLEAR
                    or world.region.distance(b) < SURF_CLEAR
                    or not world.region.clear_line(a, b, SURF_CLEAR)
                ):
                    ok = false
            if ok:
                break
            leg -= 10.0
        surfer["middle"] = middle
        surfer["leg"] = leg
        surfer["across"] = across
        (surfer["node"] as Node3D).visible = leg > 30.0


## A windsurfer goes round the loop: along the upwind leg, a turn, back along
## the downwind leg, a turn; hanging to windward with the rig.
func _sail(surfer: Dictionary, dt: float, from: Vector2) -> void:
    var leg: float = surfer["leg"]
    var node: Node3D = surfer["node"]
    if leg <= 30.0:
        node.visible = false
        return
    var across: Vector2 = surfer["across"]
    var wind := _wind
    var r := SURF_TURN * 0.5
    var turn := PI * r
    var loop := 2.0 * leg + 2.0 * turn
    var s := fmod(float(surfer["s"]) + dt * SURF_SPEED, loop)
    surfer["s"] = s
    var middle: Vector2 = surfer["middle"]
    var at: Vector2
    var heading: Vector2
    # Upwind leg across, a half circle downwind, the downwind leg back, a half
    # circle up again.
    if s < leg:
        at = middle - wind * r - across * (leg * 0.5 - s)
        heading = across
    elif s < leg + turn:
        var a := (s - leg) / r
        var centre := middle + across * leg * 0.5
        at = centre + across * sin(a) * r - wind * cos(a) * r
        heading = (across * cos(a) + wind * sin(a)).normalized()
    elif s < 2.0 * leg + turn:
        at = middle + wind * r + across * (leg * 0.5 - (s - leg - turn))
        heading = -across
    else:
        var a := (s - 2.0 * leg - turn) / r
        var centre := middle - across * leg * 0.5
        at = centre - across * sin(a) * r + wind * cos(a) * r
        heading = (-across * cos(a) - wind * sin(a)).normalized()
    # The rider stands on the board's left; the wind must come from there, so
    # on the other tack the model is mirrored.
    var left := Vector2(-heading.y, heading.x)
    var mirrored := left.dot(-wind) < 0.0
    var t := world.time + float(surfer["phase"])
    node.position = Vector3(at.x, sin(t * 1.7) * 0.04, -at.y)
    node.basis = _facing(heading) * Basis.from_scale(Vector3(-1.0 if mirrored else 1.0, 1.0, 1.0))
    if at.distance_to(from) > POSED_CLOSE and (_frame + node.get_instance_id()) % 4 != 0:
        return
    var lean := _lean_at(t)
    # To windward (+X of the model): a turn about the board's length.
    var hang := deg_to_rad(SURF_LEAN + (float(lean["back"]) - 14.0) * 0.5)
    var body := Basis(Vector3.BACK, -hang)
    var mast := Basis(Vector3.BACK, -hang * 0.9) * Basis(Vector3.RIGHT, sin(t * 0.8) * 0.04)
    var board := Transform3D(Basis(Vector3.BACK, -0.04 + sin(t * 1.3) * 0.02), Vector3.ZERO)
    _pose(surfer, board, body, mast)
    var skeleton: Skeleton3D = surfer["skeleton"]
    var bones: Dictionary = surfer["bones"]
    if bones.has("sail_2"):
        var rest := skeleton.get_bone_rest(bones["sail_2"])
        var flutter := sin(t * 2.1) * 0.03 + sin(t * 7.3) * 0.012
        skeleton.set_bone_pose_rotation(
            bones["sail_2"], (rest.basis * Basis(Vector3.UP, flutter)).get_rotation_quaternion()
        )
