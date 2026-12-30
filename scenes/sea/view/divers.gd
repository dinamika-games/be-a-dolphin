class_name Divers
extends Node3D

## The snorkellers and the scuba divers (the pack be-a-dolphin-10-rigged-
## divers, assets/models/divers/), only to look at: the traffic's bathers by
## the towns' shores are drawn as snorkellers (grown-ups and children in
## their vests) and its divers at the wreck as scuba divers. The rules keep
## their hours and send them out of the water when a shark comes (Traffic);
## where they swim, and how, is the view's: about the place the rules give
## them (their anchor), each wanders slowly on its own.
##
## They keep their distance from Mira, as people in the water do from a wild
## dolphin (the codes of conduct ask the swimmers for some metres): they
## watch her, turning to face her and following her with their heads; when
## she comes too near, or heads for them fast, they dodge: out of her way
## (sideways to where she swims, and away), quickly, a scuba diver also up or
## down out of her depth, a snorkeller swimming off with the crawl. When she
## keeps a calm distance, the divers show her the OK sign, point her out, take
## a photograph of her; the children stop, tread water and wave.
##
## A shark is another matter: everybody near one flees from it as fast as
## they can (the snorkellers with the crawl, the divers with the flutter
## kick, rising). When the rules send them out of the water for it (Traffic,
## Chains' fourth link), they do not vanish: the snorkellers and the children
## swim to the nearest shore and climb out, the divers swim back to their
## dive boat and come up beside it; only then are they gone.
##
## How they swim (DiverMotion): the strokes are real ones, from the CMU
## swimming captures: the divers glide with the frog kick (the breast
## stroke's kick: the courses teach it to keep the silt down) and dart off with
## the flutter kick; the snorkellers float with a lazy flutter kick, swim
## with it, and sprint with the crawl; the children swim the breast stroke
## with their heads up and tread water. A grown-up snorkeller now and then
## takes a breath and duck-dives to look at the bottom, and comes up again.
## The divers breathe out every few seconds: a burst of bubbles rises to the
## surface (real divers breathe 12 to 20 times a minute).
##
## The swimmers are bathers too (Swimmers: who, and how they swim).

const DIRECTORY := "res://assets/models/divers"
const SCUBA := [
    "diver_scuba_blue",
    "diver_scuba_coral",
    "diver_scuba_guide",
    "diver_scuba_photographer",
    "diver_scuba_biologist",
]
const SNORKEL := ["diver_snorkel_red", "diver_snorkel_striped", "diver_snorkel_naturalist"]
const CHILDREN := ["diver_snorkel_child_yellow", "diver_snorkel_child_turquoise"]
const SHADER := preload("res://scenes/sea/view/diver.gdshader")

## The gaits of each kind (DiverMotion poses: gait_pose).
const GAITS_OF := {
    "scuba": ["hover", "frog", "flutter"],
    "snorkel": ["float", "swim", "crawl", "tread", "duck", "under", "surface"],
    "child": ["float", "paddle", "tread"],
    "swimmer": ["breast", "freestyle", "back", "float_back", "tread"],
    "kid": ["dog_paddle", "breast", "float_back", "tread"],
    "armbands": ["tread", "kick", "splash"],
    "mattress": ["mattress_relax", "mattress_paddle", "mattress_wave"],
    "carer": ["baby_hold", "baby_bounce", "baby_wade"],
}
## How near Mira may come before they dodge (metres), and how far they watch
## her; how fast they cruise and dart off (metres per second; with fins a
## grown-up sprints at about 1.5); how quickly they speed up, calm and alarmed.
const KEEP := {
    "scuba": 5.5,
    "snorkel": 6.0,
    "child": 5.0,
    "swimmer": 6.0,
    "kid": 5.0,
    "armbands": 4.5,
    "mattress": 6.0,
    "carer": 6.0,
}
const WATCH := 28.0
const CRUISE := {
    "scuba": 0.35,
    "snorkel": 0.45,
    "child": 0.3,
    "swimmer": 0.45,
    "kid": 0.3,
    "armbands": 0.2,
    "mattress": 0.15,
    "carer": 0.2,
}
## (A grown-up crawls off at about 1.3 m/s without fins; one wading with a baby
## in waist-deep water, or paddling a mattress, hardly half a metre a second.)
const BURST := {
    "scuba": 1.2,
    "snorkel": 1.5,
    "child": 0.75,
    "swimmer": 1.3,
    "kid": 0.7,
    "armbands": 0.45,
    "mattress": 0.5,
    "carer": 0.55,
}
const SPEED_UP := 0.5
const ALARMED_SPEED_UP := 2.8
## They foresee where Mira goes this many seconds ahead.
const FORESEE := 3.5
## They wander this far about their anchor and come back from farther.
const WANDER := 5.0
const LEASH := 22.0
## Kept this far off the coast and from each other.
const CLEAR := 3.0
const APART := 1.6
## People flee from a shark this near (metres); sent out of the water, they
## are gone when this near the shore or, a diver, up beside the boat; and at
## the latest after this many seconds.
const SHARK_FLEE := 45.0
const OUT_AT_SHORE := CLEAR + 1.0
const OUT_AT_BOAT := 6.0
const LEAVING_LONGEST := 150.0
## A diver fleeing rises this fast, and sent out, this fast (a safe ascent is
## about 0.15 m/s; this is a fright).
const FLEE_RISE := 0.15
const LEAVE_RISE := 0.35
## Nobody is ever nearer to Mira than this (metres between the middles).
const TOUCH := 1.6
## The divers keep this much water under them and over them (metres).
const OVER_BED := 1.2
const UNDER_SURFACE := 2.0
const SCUBA_DEEPEST := 9.0
## The hips of a floating snorkeller lie this deep.
const FLOAT_DEPTH := 0.12
## Turn rates (radians per second), calm and dodging.
const TURN := 1.2
const DODGE_TURN := 3.5

## The flutter kick with fins is this much wider than the capture's.
const FIN_KICK := 2.0
## Drawn this near the camera; posed every frame this near, else every third.
const DRAWN_TO := 220.0
const POSED_CLOSE := 60.0

var world: World
## Creature (bather or diver of the traffic) -> its group: Array of Person,
## the grown-up first.
var _people := {}
var _mira_last := Vector3.INF
var _mira_velocity := Vector3.ZERO
var _frame := 0
## The traffic's dive boat (Vector3.INF if none is out).
var _boat := Vector3.INF


class Person:
    extends RefCounted
    var creature: Creature
    var file := ""
    var kind := ""
    var node: Node3D
    var rig: Dictionary
    var at := Vector3.ZERO
    var velocity := Vector3.ZERO
    var heading := 0.0
    var gait := ""
    var gait_time := 0.0
    var phase := 0.0
    var pitch := PI * 0.5
    var roll := 0.0
    var bank := 0.0
    var turns := {}
    var fade_from := {}
    var fade := 1.0
    var own := 0.0
    var threat := 0.0
    var gesture := ""
    var gesture_t := 0.0
    var gesture_cool := 0.0
    var dive := ""
    var dive_t := 0.0
    var dive_depth := 0.0
    var next_dive := 0.0
    var home_depth := 0.0
    var head_high := 1.0
    var bubbles: CPUParticles3D
    ## Sent out of the water (by a shark): swimming out.
    var leaving := false
    var leave_t := 0.0
    ## The nearest shark within SHARK_FLEE (Vector3.INF: none).
    var shark := Vector3.INF
    var breath := 0.0
    ## A child's parent (null for one on their own or the parent), and where
    ## beside them it keeps (world metres).
    var lead: Person
    var slot := Vector3.ZERO
    ## Moved from the creature's place to the shallows (Divers.shallow_spot).
    var shift := Vector2.ZERO
    var shallow := false
    ## The figure's own player, for the kinds of Swimmers.CLIP_KINDS.
    var player: AnimationPlayer
    ## Out of the water and no longer drawn (its group stays till all are).
    var out := false
    ## How far turned onto the back (0 to 1; the body turns about as it rolls).
    var flip := 0.0


## The kind of a figure of the packs: "scuba", "snorkel" or "child" (a
## snorkeller in a vest), or a kind of Swimmers.SWIMMERS.
static func kind_of(file: String) -> String:
    if file.begins_with("diver_scuba"):
        return "scuba"
    if file.begins_with("diver_"):
        return "child" if file.contains("child") else "snorkel"
    for kind: String in Swimmers.SWIMMERS:
        if file in Swimmers.SWIMMERS[kind]:
            return kind
    return "swimmer"


## Where a figure's model is.
static func path_of(file: String) -> String:
    var directory := DIRECTORY if file.begins_with("diver_") else Swimmers.DIRECTORY
    return "%s/%s.glb" % [directory, file]


## Whether a kind wears fins (the ankles stretched, the blades in line).
static func has_fins(kind: String) -> bool:
    return kind in ["scuba", "snorkel"]


## Whether Divers draws this creature (else Sea's own views do).
static func draws(creature: Creature) -> bool:
    return creature.kind in ["bather", "diver"] and installed()


## Whether the pack is installed.
static func installed() -> bool:
    return ResourceLoader.exists("%s/%s.glb" % [DIRECTORY, SCUBA[0]])


## A number of a creature of the traffic to choose its figures by: its looks
## (the hash of its id: alike for bather_0_0 and bather_0_1, and in every
## region) mixed with its home.
static func looks_of(creature: Creature) -> int:
    return absi(hash([creature.looks, Vector2i(creature.home.round())]))


## The figure of a creature of the traffic: a diver one of the scuba divers,
## a bather a grown-up snorkeller or (two in five) a child.
static func figure_of(creature: Creature) -> String:
    var looks := looks_of(creature)
    if creature.kind == "diver":
        return SCUBA[looks % SCUBA.size()]
    if looks % 5 < 2:
        return CHILDREN[(looks / 5) % CHILDREN.size()]
    return SNORKEL[(looks / 5) % SNORKEL.size()]


## How deep the sea bed lies (as Sea lays it).
static func bed_depth(region: Region, at: Vector2) -> float:
    return lerpf(
        Region.COAST_DEPTH, Region.OPEN_DEPTH, smoothstep(0.0, Region.SHELF, region.distance(at))
    )


## The pose of the hips: laid down by `pitch` (0 upright, PI/2 prone, more
## head down) and rolled by `roll` about the body's length (right shoulder up).
static func hips(pitch: float, roll: float) -> Quaternion:
    return Quaternion(Vector3.RIGHT, pitch) * Quaternion(Vector3.UP, -roll)


## How far each gait lays the body down.
static func pitch_of(gait: String) -> float:
    if Swimmers.PITCH.has(gait):
        return Swimmers.PITCH[gait]
    match gait:
        "hover":
            return 1.35
        "flutter":
            return 1.62
        "tread":
            return 0.12
        "paddle":
            return 0.95
        "duck":
            return 2.35
        "surface":
            return 0.85
    return PI * 0.5


## A gait at `phase` (0 to 1) of its stroke and `t` seconds into it, as a
## pose for DiverMotion; "roll" is the roll of the body it asks for.
static func gait_pose(gait: String, phase: float, t: float, rig: Dictionary) -> Dictionary:
    var pose := {"t": t}
    match gait:
        "hover":
            # Still, a slow small frog kick now and then to stay put.
            pose["clip"] = "idle_hover"
            pose.merge({"legs": "breast", "legs_phase": phase, "legs_weight": 0.3})
        "frog":
            pose["clip"] = "swim"
            pose.merge({"legs": "breast", "legs_phase": phase})
        "flutter":
            pose["clip"] = "swim"
            pose.merge(
                {"legs": "flutter", "legs_phase": phase, "legs_gain": FIN_KICK, "legs_level": 0.75}
            )
        "float":
            pose["clip"] = "surface_idle"
            pose.merge(
                {"legs": "flutter", "legs_phase": phase, "legs_weight": 0.35, "legs_level": 0.75}
            )
        "swim":
            pose["clip"] = "surface_swim"
            pose.merge(
                {"legs": "flutter", "legs_phase": phase, "legs_gain": FIN_KICK, "legs_level": 0.75}
            )
        "crawl":
            pose["clip"] = "surface_swim"
            # Five beats of the kick to a stroke of the arms, as the subject swam.
            var beats := roundf(DiverMotion.period("crawl") / DiverMotion.period("flutter"))
            pose.merge(
                {
                    "arms": "crawl",
                    "arms_phase": phase,
                    "legs": "flutter",
                    "legs_phase": phase * beats,
                    "legs_gain": FIN_KICK,
                    "legs_level": 0.75
                }
            )
            # On the stool the subject could roll little; in the water a crawl
            # rolls 35 to 45 degrees.
            pose["roll"] = DiverMotion.roll("crawl", phase) * 2.0
        "tread":
            # The legs kick a slow breast stroke kick, the hands scull (the clip).
            pose["clip"] = "tread_water"
            pose.merge({"legs": "breast", "legs_phase": phase, "legs_weight": 0.6})
        "paddle":
            pose["clip"] = "surface_swim"
            pose.merge(
                {"arms": "breast", "arms_phase": phase, "legs": "breast", "legs_phase": phase}
            )
        "duck":
            pose["clip"] = "duck_dive"
        "under":
            pose["clip"] = "underwater_swim"
            pose.merge(
                {"legs": "flutter", "legs_phase": phase, "legs_gain": FIN_KICK, "legs_level": 0.75}
            )
        "surface":
            pose["clip"] = "return_to_surface"
            pose.merge({"legs": "flutter", "legs_phase": phase})
        _:
            Swimmers.pose(gait, phase, pose)
    if not DiverMotion.has_clip(rig, pose.get("clip", "")):
        for fallback: String in ["swim", "surface_swim", "tread_water"]:
            if DiverMotion.has_clip(rig, fallback):
                pose["clip"] = fallback
                break
    return pose


## The stroke whose period sets the pace of a gait, and how much slower it is
## swum here than the capture (fins, and a leisurely pace).
static func stroke_of(gait: String) -> Array:
    if Swimmers.STROKE.has(gait):
        return Swimmers.STROKE[gait]
    match gait:
        "hover":
            return ["breast", 2.2]
        "frog":
            return ["breast", 1.5]
        "flutter":
            return ["flutter", 1.6]
        "float":
            return ["flutter", 3.0]
        "swim", "under", "surface":
            return ["flutter", 2.0]
        "crawl":
            return ["crawl", 0.75]
        "tread":
            return ["breast", 1.3]
        "paddle", "breast":
            return ["breast", 1.0]
    return ["flutter", 2.0]


## Where a person would swim, at what velocity (world metres; +Y up): about
## its anchor, out of Mira's way. `wander` is where it drifts to when calm.
## Returns {"want": Vector3, "threat": 0..1, "away": Vector3}.
static func steer(
    kind: String,
    at: Vector3,
    anchor: Vector3,
    wander: Vector3,
    mira: Vector3,
    mira_velocity: Vector3,
    side: float,
    leash: float = LEASH
) -> Dictionary:
    var keep: float = KEEP[kind]
    var rel := at - mira
    if kind != "scuba":
        # At the surface: only the horizontal matters, unless she is deep below.
        rel.y = minf(0.0, rel.y + 1.5) * 0.5
    var d := maxf(rel.length(), 0.01)
    var away := rel / d
    var threat := 1.0 - smoothstep(keep * 0.6, keep * 1.5, d)
    var flat_v := Vector3(mira_velocity.x, 0.0, mira_velocity.z)
    var speed := mira_velocity.length()
    var lateral := Vector3.ZERO
    if speed > 0.6:
        var dir := mira_velocity / speed
        var ahead := clampf(rel.dot(dir) / speed, 0.0, 1e6)
        var miss := (rel - dir * rel.dot(dir)).length()
        if ahead < FORESEE and rel.dot(dir) > 0.0:
            var near := 1.0 - smoothstep(keep * 0.4, keep * 1.6, miss)
            var soon := 1.0 - ahead / FORESEE
            threat = maxf(threat, near * (0.4 + 0.6 * soon))
        # Out of her way: to the side of her path it already is on.
        var off := rel - dir * rel.dot(dir)
        if flat_v.length() > 0.3:
            off.y = 0.0 if kind != "scuba" else off.y
        lateral = (
            off.normalized() if off.length() > 0.3 else dir.cross(Vector3.UP).normalized() * side
        )
    var escape := away * 0.55 + lateral * 0.9
    if kind == "scuba":
        # Out of her depth: down if she is above or level, up if she is below.
        if absf(rel.y) < 2.5:
            escape.y += -0.5 if mira.y >= at.y - 0.5 else 0.5
    else:
        escape.y = 0.0
    escape = escape.normalized() if escape.length() > 0.01 else away
    var calm := Vector3.ZERO
    var to_goal := wander - at
    if kind != "scuba":
        to_goal.y = 0.0
    var cruise: float = CRUISE[kind]
    if to_goal.length() > 0.7:
        calm = to_goal.normalized() * minf(cruise, to_goal.length() * 0.25)
    var off_anchor := at - anchor
    off_anchor.y = 0.0
    if off_anchor.length() > leash:
        calm += -off_anchor.normalized() * cruise
    var want := calm.lerp(escape * float(BURST[kind]), threat)
    return {"want": want, "threat": threat, "away": away}


## The velocity a moment `dt` later, speeding up (or slowing) towards `want`,
## the quicker the more alarmed.
static func accelerate(velocity: Vector3, want: Vector3, threat: float, dt: float) -> Vector3:
    return velocity.move_toward(want, lerpf(SPEED_UP, ALARMED_SPEED_UP, threat) * dt)


## How a person swims from a shark (`shark`, or Vector3.INF if none near) or
## out of the water (`leaving`): away from it at full speed; sent out, a
## snorkeller towards `shore` (a direction), a diver towards `boat` (or
## Vector3.INF) and up. Vector3.ZERO if there is nothing to flee.
static func flee(
    kind: String, at: Vector3, shark: Vector3, leaving: bool, shore: Vector3, boat: Vector3
) -> Vector3:
    var away := Vector3.ZERO
    if shark != Vector3.INF:
        away = Vector3(at.x - shark.x, 0.0, at.z - shark.z)
        away = away.normalized() if away.length() > 0.01 else Vector3.RIGHT
    if not leaving and away == Vector3.ZERO:
        return Vector3.ZERO
    var dir := away
    if leaving:
        var to := shore
        if kind == "scuba" and boat != Vector3.INF:
            to = Vector3(boat.x - at.x, 0.0, boat.z - at.z)
        to.y = 0.0
        if to.length() > 0.01:
            dir = to.normalized() * 0.8 + away * 0.5
    dir.y = 0.0
    dir = dir.normalized() if dir.length() > 0.01 else away
    var want := dir * float(BURST[kind])
    if kind == "scuba":
        want.y = LEAVE_RISE if leaving else FLEE_RISE
    return want


## A step `step` from `at`, kept at sea `CLEAR` metres off the coast: the part
## towards the land is taken out where it would come nearer.
static func keep_off(region: Region, at: Vector3, step: Vector3) -> Vector3:
    var from := Vector2(at.x, -at.z)
    var to := from + Vector2(step.x, -step.z)
    var d := region.distance(to)
    if d >= CLEAR or d >= region.distance(from):
        return step
    var out := region.away_from_coast(from)
    var flat := Vector2(step.x, -step.z)
    var inward := flat.dot(-out)
    if inward > 0.0:
        flat += out * inward
    # Nudged out a little, if it is already too near.
    flat += out * maxf(0.0, CLEAR - region.distance(from)) * 0.05
    return Vector3(flat.x, step.y, -flat.y)


## `at` moved out to TOUCH from Mira (`mira`), if nearer (a snorkeller
## only across the surface), and not onto the land.
static func keep_clear(region: Region, at: Vector3, mira: Vector3, kind: String) -> Vector3:
    var off := at - mira
    if kind != "scuba":
        if absf(off.y) > 1.5:
            return at
        off.y = 0.0
    var d := off.length()
    if d >= TOUCH:
        return at
    var out := off / d if d > 0.01 else Vector3.RIGHT
    return at + keep_off(region, at, out * (TOUCH - d))


func build(of_world: World) -> void:
    world = of_world


## Each frame: the bathers and the divers of the traffic near the camera.
func draw(dt: float, camera: Camera3D) -> void:
    if world == null or not installed():
        return
    _frame += 1
    var from := Vector2(camera.global_position.x, -camera.global_position.z)
    var mira := Vector3(
        world.swimmer.position.x,
        world.swimmer.height - world.dives.depth,
        -world.swimmer.position.y
    )
    if _mira_last != Vector3.INF and dt > 0.0:
        var seen := (mira - _mira_last) / dt
        # (A jump, as on a new mission, is not a speed.)
        if seen.length() < 40.0:
            _mira_velocity = _mira_velocity.lerp(seen, clampf(dt * 6.0, 0.0, 1.0))
    _mira_last = mira
    var sharks: Array[Vector3] = []
    var boat := Vector3.INF
    for creature in world.creatures:
        if creature.kind == "shark" and creature.present:
            sharks.append(Vector3(creature.position.x, -0.35, -creature.position.y))
        elif creature.get_meta("traffic", "") == "traffic_dive_boat" and creature.present:
            boat = Vector3(creature.position.x, 0.0, -creature.position.y)
    _boat = boat
    for creature: Creature in _people.keys():
        var group: Array = _people[creature]
        # Sent out of the water by a shark: they swim out first.
        var scared := world.time < float(creature.get_meta("away_until", -1.0))
        var all_out := true
        for person: Person in group:
            if not creature.present and scared and not person.leaving:
                person.leaving = true
                person.leave_t = 0.0
                person.dive = "surface" if person.dive != "" else ""
            if person.leaving and not person.out and _out(person):
                person.out = true
                person.node.visible = false
            all_out = all_out and person.out
        var gone: bool = (
            not world.creatures.has(creature)
            or (not creature.present and not (group[0] as Person).leaving)
            or all_out
            or creature.position.distance_to(from) > DRAWN_TO + 20.0
        )
        if gone:
            for person: Person in group:
                person.node.queue_free()
            _people.erase(creature)
    for creature in world.creatures:
        if creature.kind not in ["bather", "diver"] or not creature.present:
            continue
        if _people.has(creature) or creature.position.distance_to(from) > DRAWN_TO:
            continue
        var group := _make_group(creature)
        if not group.is_empty():
            _people[creature] = group
    var people: Array[Person] = []
    for group: Array in _people.values():
        for person: Person in group:
            if not person.out:
                people.append(person)
    for person: Person in people:
        person.shark = Vector3.INF
        for shark in sharks:
            var near := Vector2(shark.x - person.at.x, shark.z - person.at.z).length()
            if (
                near < SHARK_FLEE
                and (
                    person.shark == Vector3.INF
                    or (
                        near
                        < (
                            Vector2(person.shark.x - person.at.x, person.shark.z - person.at.z)
                            . length()
                        )
                    )
                )
            ):
                person.shark = shark
        _move(person, people, mira, dt)
        var far := Vector2(person.at.x, -person.at.z).distance_to(from) > POSED_CLOSE
        var due := not far or (_frame + person.node.get_instance_id()) % 3 == 0
        _animate(person, mira, dt, due)


## Whether one sent out of the water is out: a snorkeller at the shore, a
## diver up beside the boat (or at the surface, if there is no boat).
func _out(person: Person) -> bool:
    if person.leave_t > LEAVING_LONGEST:
        return true
    if person.kind == "scuba":
        var by_boat := (
            _boat == Vector3.INF
            or Vector2(_boat.x - person.at.x, _boat.z - person.at.z).length() < OUT_AT_BOAT
        )
        return by_boat and person.at.y > -UNDER_SURFACE * 0.75 - 0.3
    return world.region.distance(Vector2(person.at.x, -person.at.z)) < OUT_AT_SHORE


## The figures of a creature (Swimmers.group_of), placed (Swimmers.arrange).
func _make_group(creature: Creature) -> Array:
    var files := Swimmers.group_of(creature)
    var group: Array = []
    for k in files.size():
        var person := _make(creature, files[k], k)
        if person != null:
            group.append(person)
    Swimmers.arrange(group, creature, world.region)
    return group


func _make(creature: Creature, file: String, index: int) -> Person:
    var person := Person.new()
    person.creature = creature
    person.file = file
    person.kind = kind_of(file)
    var path := path_of(file)
    if not ResourceLoader.exists(path):
        return null
    var model := (load(path) as PackedScene).instantiate() as Node3D
    var holder := Node3D.new()
    holder.add_child(model)
    add_child(holder)
    person.node = holder
    person.own = float((looks_of(creature) + index * 377) % 1000) / 1000.0
    person.heading = creature.heading
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    if person.kind in Swimmers.CLIP_KINDS:
        person.player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
        for clip in person.player.get_animation_list():
            person.player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    else:
        person.rig = DiverMotion.rig(model)
    dress(model)
    person.head_high = skeleton.get_bone_global_rest(skeleton.find_bone("head")).origin.y
    var spot := creature.position
    var bed := bed_depth(world.region, spot)
    if person.kind == "scuba":
        person.home_depth = clampf(
            bed - OVER_BED - 1.5 - person.own * 3.0, UNDER_SURFACE + 0.5, SCUBA_DEEPEST
        )
        person.at = Vector3(spot.x, -person.home_depth, -spot.y)
        person.gait = "hover"
        person.bubbles = DiverBubbles.make(model)
        person.breath = person.own * DiverBubbles.BREATH
    else:
        person.at = Vector3(spot.x, -FLOAT_DEPTH, -spot.y)
        person.gait = (GAITS_OF[person.kind] as Array)[0]
        person.next_dive = 10.0 + person.own * 30.0
        person.at.y = Swimmers.float_height(person)
    if person.player != null:
        person.player.play(person.gait)
        person.player.seek(person.own * person.player.current_animation_length, true)
    person.pitch = pitch_of(person.gait)
    person.flip = 1.0 if person.gait in Swimmers.SUPINE else 0.0
    person.gesture_cool = 3.0 + person.own * 6.0
    person.phase = person.own
    return person


## Drawn over the water and veiled by it (diver.gdshader), in the colours of
## their vertices, as made.
static func dress(model: Node3D) -> void:
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.get_active_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = SHADER
            material.render_priority = 1
            material.set_shader_parameter("seen_to", DRAWN_TO * 0.95)
            if made != null:
                material.set_shader_parameter("colour", made.albedo_color)
            part.set_surface_override_material(surface, material)
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        part.visibility_range_end = DRAWN_TO


## Where each person swims this frame.
func _move(person: Person, people: Array, mira: Vector3, dt: float) -> void:
    var creature := person.creature
    var base := creature.position + person.shift
    var anchor := Vector3(base.x, person.at.y, -base.y)
    var leash := LEASH
    var roam := WANDER
    if person.lead != null:
        # A child beside its parent.
        anchor = Vector3(
            person.lead.at.x + person.slot.x, person.at.y, person.lead.at.z + person.slot.z
        )
        leash = Swimmers.BESIDE
        roam = Swimmers.BESIDE_WANDER
    elif person.shallow:
        roam = 2.5
    var t := world.time
    # A slow drift about the anchor, its own for each.
    var o := person.own * TAU
    var wander := (
        anchor
        + (
            Vector3(
                sin(t * 0.031 + o) + 0.5 * sin(t * 0.077 + o * 2.0),
                0.0,
                cos(t * 0.027 + o * 1.3) + 0.5 * cos(t * 0.069 + o)
            )
            * roam
        )
    )
    var bed := bed_depth(world.region, Vector2(person.at.x, -person.at.z))
    if person.kind == "scuba":
        var deepest := minf(bed - OVER_BED, SCUBA_DEEPEST)
        wander.y = -clampf(
            person.home_depth + sin(t * 0.05 + o) * 1.0, UNDER_SURFACE, maxf(deepest, UNDER_SURFACE)
        )
    var side := 1.0 if person.own < 0.5 else -1.0
    var steering := steer(person.kind, person.at, anchor, wander, mira, _mira_velocity, side, leash)
    var want: Vector3 = steering["want"]
    person.threat = steering["threat"]
    # Room between them.
    for other: Person in people:
        if other == person:
            continue
        var apart := person.at - other.at
        if apart.length() < APART and apart.length() > 0.001:
            want += apart.normalized() * (APART - apart.length()) * 0.8
    # A snorkeller's duck dive takes them down and up again.
    if person.kind == "snorkel":
        if person.shark != Vector3.INF and person.dive in ["duck", "under"]:
            person.dive = "surface"
        want.y = _dive(person, bed, dt)
    elif person.kind != "scuba":
        want.y = 0.0
    var shore := -world.region.away_from_coast(Vector2(person.at.x, -person.at.z))
    # The little ones and the babies back into the shallows.
    if person.shallow and not person.leaving:
        var off_coast := world.region.distance(Vector2(person.at.x, -person.at.z))
        if off_coast > Swimmers.SHALLOW:
            want += (
                Vector3(shore.x, 0.0, -shore.y) * minf(0.5, (off_coast - Swimmers.SHALLOW) * 0.25)
            )
    # From a shark, or out of the water: everything else gives way.
    if person.leaving:
        person.leave_t += dt
    var fleeing := flee(
        person.kind, person.at, person.shark, person.leaving, Vector3(shore.x, 0.0, -shore.y), _boat
    )
    if fleeing != Vector3.ZERO:
        if person.kind == "snorkel":
            fleeing.y = want.y
        want = fleeing
        person.threat = 1.0
    person.velocity = accelerate(person.velocity, want, person.threat, dt)
    var step := keep_off(world.region, person.at, person.velocity * dt)
    person.at += step
    if dt > 0.0:
        person.velocity = step / dt
    # Never inside her: when she is quicker than any swimmer (she is), she
    # brushes them aside.
    person.at = keep_clear(world.region, person.at, mira, person.kind)
    # In the water: the divers between the bed and the surface, the others at it.
    if person.kind == "scuba":
        var deepest := minf(bed - OVER_BED, SCUBA_DEEPEST)
        var highest := -UNDER_SURFACE * 0.75 if not person.leaving else -0.4
        person.at.y = clampf(person.at.y, -maxf(deepest, UNDER_SURFACE), highest)
    elif person.dive == "":
        person.at.y = move_toward(person.at.y, Swimmers.float_height(person), dt * 0.8)


## The duck dive of a grown-up snorkeller: the vertical speed it asks for.
func _dive(person: Person, bed: float, dt: float) -> float:
    person.dive_t += dt
    match person.dive:
        "":
            person.next_dive -= dt
            var room := bed - 0.6
            if person.next_dive <= 0.0 and person.threat < 0.05 and room >= 1.0:
                person.dive = "duck"
                person.dive_t = 0.0
                person.dive_depth = minf(room, 2.5 + person.own * 1.5)
            return 0.0
        "duck":
            if person.dive_t > 1.2:
                person.dive = "under"
                person.dive_t = 0.0
            return -0.9
        "under":
            var hold := 5.0 + person.own * 6.0
            if person.dive_t > hold or person.threat > 0.6:
                person.dive = "surface"
                person.dive_t = 0.0
            return clampf((-person.dive_depth - person.at.y) * 0.8, -0.6, 0.6)
        "surface":
            if person.at.y >= -FLOAT_DEPTH - 0.05:
                person.dive = ""
                person.next_dive = 25.0 + person.own * 35.0
                return 0.0
            return 0.55
    return 0.0


## The gait for what a person does now, the turn of the body and its pose.
func _animate(person: Person, mira: Vector3, dt: float, due: bool) -> void:
    var flat := Vector2(person.velocity.x, -person.velocity.z)
    var speed := flat.length()
    var to_mira := mira - person.at
    var mira_near := to_mira.length() < WATCH
    var calm := person.threat < 0.05
    # The gait.
    var gait := person.gait
    match person.kind:
        "scuba":
            if person.threat > 0.3:
                gait = "flutter"
            elif speed > 0.15 or absf(person.velocity.y) > 0.25:
                gait = "frog"
            else:
                gait = "hover"
        "snorkel":
            if person.dive != "":
                gait = {"duck": "duck", "under": "under", "surface": "surface"}[person.dive]
            elif person.threat > 0.3:
                gait = "crawl"
            elif person.gesture == "wave":
                gait = "tread"
            elif speed > 0.18:
                gait = "swim"
            else:
                gait = "float"
        "child":
            if person.threat > 0.2 or speed > 0.15:
                gait = "paddle"
            elif person.gesture == "wave" or (mira_near and to_mira.length() < 15.0):
                gait = "tread"
            else:
                gait = "float"
        _:
            gait = Swimmers.gait(person, speed, mira_near and to_mira.length() < 15.0, world.time)
    if gait != person.gait:
        person.fade_from = person.turns.duplicate()
        person.fade = 0.0
        person.gait = gait
        person.gait_time = 0.0
        if gait in ["duck", "surface"]:
            person.phase = 0.0
        if person.player != null:
            person.player.play(gait, 0.5)
    person.gait_time += dt
    person.fade = minf(1.0, person.fade + dt / 0.4)
    # The pace: quicker the faster they swim (or the more alarmed).
    var stroke: Array = stroke_of(gait)
    var pace := 1.0 + clampf(speed / maxf(float(CRUISE[person.kind]), 0.1) - 1.0, -0.4, 0.6)
    pace += person.threat * 0.5
    person.phase = fposmod(
        person.phase + dt * pace / (DiverMotion.period(stroke[0]) * float(stroke[1])), 1.0
    )
    # The gestures to Mira when she keeps a calm distance.
    person.gesture_cool -= dt
    _gesture(person, to_mira, calm, speed, dt)
    # Where they face: where they swim, or, still, towards Mira as they watch her.
    var facing := person.heading
    if speed > 0.12 and person.gesture == "":
        facing = flat.angle()
    elif mira_near:
        facing = Vector2(to_mira.x, -to_mira.z).angle()
    var rate := lerpf(TURN, DODGE_TURN, person.threat)
    if person.gait in ["float", "float_back", "mattress_relax", "baby_hold", "baby_bounce"]:
        rate *= 0.4
    var turn := clampf(angle_difference(person.heading, facing), -rate * dt, rate * dt)
    person.heading = wrapf(person.heading + turn, -PI, PI)
    person.bank = lerpf(
        person.bank, clampf(turn / maxf(dt, 0.001) * 0.25, -0.5, 0.5), clampf(dt * 3.0, 0.0, 1.0)
    )
    # Laid down by the gait, tilted up or down as they rise or sink.
    var pitch := pitch_of(gait)
    if person.kind == "scuba" and speed + absf(person.velocity.y) > 0.1:
        pitch -= clampf(atan2(person.velocity.y, maxf(speed, 0.2)), -0.7, 0.7) * 0.8
    person.pitch = lerp_angle(person.pitch, pitch, clampf(dt * 2.5, 0.0, 1.0))
    var node := person.node
    # On the back the head leads: the body turns about as it rolls over.
    person.flip = move_toward(person.flip, 1.0 if gait in Swimmers.SUPINE else 0.0, dt * 2.0)
    var forward := Vector2.from_angle(person.heading + PI * person.flip)
    var bob := 0.0
    if person.kind != "scuba" and person.dive == "":
        bob = sin(world.time * 1.3 + person.own * 9.0) * 0.05
        if person.kind == "carer":
            # Standing: only the water moves.
            bob *= 0.3
    node.position = Vector3(person.at.x, person.at.y + bob, person.at.z)
    node.basis = Watersports._facing(forward)
    DiverBubbles.breathe(person, dt)
    if person.player != null:
        # The pack's own clip: quicker when they hurry.
        person.player.speed_scale = 1.0 + person.threat * 0.6
        return
    if not due:
        return
    var pose := gait_pose(gait, person.phase, person.gait_time, person.rig)
    if person.gesture != "":
        pose["gesture"] = person.gesture
        pose["gesture_t"] = person.gesture_t
        var length := clip_length(person, person.gesture)
        pose["gesture_weight"] = (
            smoothstep(0.0, 0.3, person.gesture_t)
            * (1.0 - smoothstep(length - 0.3, length, person.gesture_t))
        )
    var turns := DiverMotion.compute(person.rig, pose, has_fins(person.kind))
    # The head follows Mira while she is near; fleeing, it looks back at the shark.
    var watched := to_mira
    var share := 1.0 - smoothstep(WATCH * 0.6, WATCH, to_mira.length())
    if person.shark != Vector3.INF:
        watched = person.shark - person.at
        share = 0.7
    if share > 0.0:
        var skeleton: Skeleton3D = person.rig["skeleton"]
        var body := hips(person.pitch, float(pose.get("roll", 0.0)) + person.bank)
        var local := (skeleton.global_basis * Basis(body)).inverse() * watched
        DiverMotion.look(turns, local, 1.0, share)
    person.turns = DiverMotion.apply(
        person.rig,
        turns,
        person.fade_from,
        person.fade,
        hips(person.pitch, float(pose.get("roll", 0.0)) + person.bank)
    )


## How long a clip of a person lasts (seconds).
static func clip_length(person: Person, clip: String) -> float:
    if person.player != null:
        return (
            person.player.get_animation(clip).length if person.player.has_animation(clip) else 0.0
        )
    return DiverMotion.clip_length(person.rig, clip)


## A gesture to Mira now and then, when she keeps a calm distance and they
## are still: the divers show the OK sign, point her out, look round, take a
## photograph; the snorkellers and the children stop and wave.
func _gesture(person: Person, to_mira: Vector3, calm: bool, speed: float, dt: float) -> void:
    if person.gesture != "":
        person.gesture_t += dt
        var length := clip_length(person, person.gesture)
        if person.gesture_t >= length or not calm:
            person.gesture = ""
            person.gesture_cool = 8.0 + person.own * 10.0
        return
    var d := to_mira.length()
    if person.gesture_cool > 0.0 or not calm or speed > 0.25 or d < 6.0 or d > 20.0:
        return
    var choices: Array[String] = []
    if person.kind == "scuba":
        for clip: String in [
            "inspect_camera", "point_out", "ok_signal", "scan_reef", "look_around", "wave"
        ]:
            if DiverMotion.has_clip(person.rig, clip):
                choices.append(clip)
    elif person.kind == "mattress":
        choices.append("mattress_wave")
    elif person.dive == "" and person.player == null:
        choices.append("wave")
        if DiverMotion.has_clip(person.rig, "inspect_camera"):
            choices.append("inspect_camera")
        if person.kind == "snorkel":
            choices.append("surface_look")
    if choices.is_empty():
        return
    # A photographer photographs her, a guide points her out; else any.
    var pick := choices[int(world.time * 7.0 + person.own * 13.0) % choices.size()]
    if choices[0] in ["inspect_camera", "point_out"] and fmod(world.time, 3.0) < 1.8:
        pick = choices[0]
    person.gesture = pick
    person.gesture_t = 0.0
