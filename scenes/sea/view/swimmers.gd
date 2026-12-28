class_name Swimmers
extends RefCounted

## The swimmers (the pack be-a-dolphin-35-rigged-swimmers, assets/models/
## swimmers/, the same skeleton) are bathers too: a bather of the traffic is a
## snorkeller, or a swimmer on their own, one on an air mattress, a parent with
## a child (or one in armbands, or both), or a grown-up holding a baby. The
## grown-ups swim the breast stroke or the back stroke (the CMU subject's) about
## the place, float on their backs, tread water and watch Mira; startled, they
## swim off with the crawl. A child dog-paddles or swims the breast stroke near
## its parent; a child in armbands kicks and splashes, upright. Children in
## armbands and babies stay in the shallows, by the shore, never without a
## grown-up (as the pack asks). One on a mattress lies on it and paddles off
## slowly; one holding a baby wades away and bounces it. They all keep their
## distance, dodge and flee from a shark to the shore as the snorkellers do.
##
## Divers draws them and moves them as the other bathers; here is who they
## are, where they keep and how they swim.

const DIRECTORY := "res://assets/models/swimmers"
## The swimmers of each kind: grown-ups and teenagers ("swimmer"), children
## ("kid"), children in armbands, riders of air mattresses and grown-ups
## holding a baby ("carer"); five of each.
const SWIMMERS := {
    "swimmer":
    [
        "swimmer_man_01",
        "swimmer_man_02",
        "swimmer_man_03",
        "swimmer_man_04",
        "swimmer_man_05",
        "swimmer_woman_01",
        "swimmer_woman_02",
        "swimmer_woman_03",
        "swimmer_woman_04",
        "swimmer_woman_05",
        "swimmer_teen_01",
        "swimmer_teen_02",
        "swimmer_teen_03",
        "swimmer_teen_04",
        "swimmer_teen_05",
    ],
    "kid":
    [
        "swimmer_child_01",
        "swimmer_child_02",
        "swimmer_child_03",
        "swimmer_child_04",
        "swimmer_child_05"
    ],
    "armbands":
    [
        "swimmer_armbands_01",
        "swimmer_armbands_02",
        "swimmer_armbands_03",
        "swimmer_armbands_04",
        "swimmer_armbands_05",
    ],
    "mattress":
    [
        "swimmer_mattress_01",
        "swimmer_mattress_02",
        "swimmer_mattress_03",
        "swimmer_mattress_04",
        "swimmer_mattress_05",
    ],
    "carer":
    [
        "swimmer_baby_caregiver_01",
        "swimmer_baby_caregiver_02",
        "swimmer_baby_caregiver_03",
        "swimmer_baby_caregiver_04",
        "swimmer_baby_caregiver_05",
    ],
}
## The kinds posed by the pack's own clips alone (played by their
## AnimationPlayer: no capture is near lying on a mattress or holding a baby).
const CLIP_KINDS := ["mattress", "carer"]
## The gaits that lay one on their back (the head leads the other way).
const SUPINE := ["back", "float_back", "mattress_relax", "mattress_paddle", "mattress_wave"]

## A child keeps this near its parent (metres), wandering this far about its
## place beside them.
const BESIDE := 3.0
const BESIDE_WANDER := 1.2
## Children in armbands and grown-ups holding a baby stay this near the shore
## (metres off the coast).
const SHALLOW := 9.0
## The hips of a rider lie this high over the water (the mattress under them),
## and of a grown-up holding a baby this deep (waist-deep, the baby held up).
const MATTRESS_HIGH := 0.12
const CARER_DEPTH := 0.3
## The flutter kick bare-footed is this much wider than the capture's (the
## subjects on their stool kicked short).
const BARE_KICK := 1.5
## How far each gait lays the body down (Divers.hips; negative on the back).
const PITCH := {
    "breast": 1.2,
    "back": -1.42,
    "float_back": -1.3,
    "dog_paddle": 0.9,
    "kick": 0.35,
    "splash": 0.1,
}
## The stroke whose period sets the pace of a gait, and how much slower it is
## swum here than the capture (Divers.stroke_of).
const STROKE := {
    "breast": ["breast", 1.0],
    "freestyle": ["crawl", 0.85],
    "back": ["back", 0.9],
    "float_back": ["flutter", 3.0],
    "dog_paddle": ["flutter", 1.2],
}


## The figures a creature of the traffic is drawn as, the grown-up first: a
## diver is one scuba diver; a bather a snorkeller (three in ten), a swimmer
## on their own (two in ten), one on an air mattress, a parent with a child,
## with a child in armbands, with both, or a grown-up holding a baby. The
## swimmers if their pack is installed, else a snorkeller.
static func group_of(creature: Creature) -> Array[String]:
    var looks := Divers.looks_of(creature)
    if creature.kind == "diver" or not installed():
        return [Divers.figure_of(creature)]
    var pick := (looks / 7) % 10
    var other := looks / 70
    var grown: String = SWIMMERS["swimmer"][other % 15]
    var kid: String = SWIMMERS["kid"][(other / 3) % 5]
    var armbands: String = SWIMMERS["armbands"][(other / 7) % 5]
    match pick:
        3, 4:
            return [grown]
        5:
            return [SWIMMERS["mattress"][other % 5]]
        6:
            return [grown, kid]
        7:
            return [grown, armbands]
        8:
            return [SWIMMERS["carer"][other % 5]]
        9:
            return [grown, armbands, kid]
    return [Divers.figure_of(creature)]


## Whether the swimmers' pack is installed.
static func installed() -> bool:
    return ResourceLoader.exists(Divers.path_of(SWIMMERS["swimmer"][0]))


## Whether a group stays in the shallows: with a child in armbands, or a baby.
static func shallow_group(files: Array[String]) -> bool:
    for file in files:
        if Divers.kind_of(file) in ["armbands", "carer"]:
            return true
    return false


## A place near `spot`, at sea, at most SHALLOW*0.6 off the coast (and
## Divers.CLEAR+1 at least): towards the shore across the slope.
static func shallow_spot(region: Region, spot: Vector2) -> Vector2:
    var at := spot
    for k in 30:
        var d := region.distance(at)
        if d <= SHALLOW * 0.6 and d >= Divers.CLEAR + 1.0:
            break
        var out := region.away_from_coast(at)
        var want := clampf(d, Divers.CLEAR + 1.5, SHALLOW * 0.55)
        at += out * (want - d) * 0.7
    return at


## How high the hips of one at the surface lie (world y).
static func float_height(person: Divers.Person) -> float:
    match person.kind:
        "mattress":
            return MATTRESS_HIGH
        "carer":
            return -CARER_DEPTH
        "armbands":
            # Held up by the bands at the shoulders.
            return -person.head_high * 0.6
    match person.gait:
        "tread":
            return -person.head_high * 0.85
        "back", "float_back":
            return -0.1
    return -Divers.FLOAT_DEPTH


## A swimmer's gait (a pose for DiverMotion) at `phase` of its stroke, merged
## into `pose`.
static func pose(gait: String, phase: float, pose: Dictionary) -> void:
    match gait:
        "breast":
            pose["clip"] = "breaststroke"
            pose.merge(
                {"arms": "breast", "arms_phase": phase, "legs": "breast", "legs_phase": phase}
            )
        "freestyle":
            pose["clip"] = "freestyle"
            var beats := roundf(DiverMotion.period("crawl") / DiverMotion.period("flutter"))
            pose.merge(
                {
                    "arms": "crawl",
                    "arms_phase": phase,
                    "legs": "flutter",
                    "legs_phase": phase * beats,
                    "legs_gain": BARE_KICK,
                    "legs_level": 0.75
                }
            )
            pose["roll"] = DiverMotion.roll("crawl", phase) * 2.0
        "back":
            # The subject's arms; the legs the flutter kick (the same beat
            # from the hips: on the stool the back stroke's legs hung).
            pose["clip"] = "backstroke"
            var beats := roundf(DiverMotion.period("back") / DiverMotion.period("flutter"))
            pose.merge(
                {
                    "arms": "back",
                    "arms_phase": phase,
                    "legs": "flutter",
                    "legs_phase": phase * beats,
                    "legs_gain": BARE_KICK,
                    "legs_level": 0.75
                }
            )
            pose["roll"] = DiverMotion.roll("back", phase) * 2.5
        "float_back":
            pose["clip"] = "float_back"
            pose.merge(
                {"legs": "flutter", "legs_phase": phase, "legs_weight": 0.25, "legs_level": 0.75}
            )
        "dog_paddle":
            pose["clip"] = "dog_paddle"
            pose.merge(
                {"legs": "flutter", "legs_phase": phase, "legs_weight": 0.6, "legs_level": 0.5}
            )
        "kick":
            pose["clip"] = "armbands_kick"
        "splash":
            pose["clip"] = "armbands_splash"


## The gait of a swimmer (a kind of SWIMMERS) for what it does now:
## `watching`, Mira near and calm; `time`, the world's.
static func gait(person: Divers.Person, speed: float, watching: bool, time: float) -> String:
    # At rest they take turns floating on their backs and treading water.
    var resting := fmod(time * 0.015 + person.own, 1.0) < 0.5
    var still := "float_back" if resting else "tread"
    if person.gesture == "wave" or watching:
        still = "tread"
    var gait := person.gait
    match person.kind:
        "swimmer":
            if person.threat > 0.3:
                gait = "freestyle"
            elif speed > 0.15:
                # Each has a stroke they like.
                gait = "breast" if person.own < 0.6 else "back"
            else:
                gait = still
        "kid":
            if person.threat > 0.2 or speed > 0.15:
                gait = "dog_paddle" if person.own < 0.5 else "breast"
            else:
                gait = still
        "armbands":
            if person.threat > 0.15 or speed > 0.12:
                gait = "kick"
            else:
                gait = "tread" if still == "tread" or resting else "splash"
        "mattress":
            if person.gesture == "mattress_wave":
                gait = "mattress_wave"
            elif person.threat > 0.2 or speed > 0.08:
                gait = "mattress_paddle"
            else:
                gait = "mattress_relax"
        "carer":
            if speed > 0.06:
                gait = "baby_wade"
            else:
                gait = "baby_bounce" if not resting else "baby_hold"
    return gait


## Places a group (Divers' people of one creature, the grown-up first): a
## group with a child in armbands or a baby in the shallows; the children
## beside the grown-up, on either side.
static func arrange(group: Array, creature: Creature, region: Region) -> void:
    var files: Array[String] = []
    for person: Divers.Person in group:
        files.append(person.file)
    var shallow := shallow_group(files)
    var shift := Vector2.ZERO
    if shallow:
        shift = shallow_spot(region, creature.position) - creature.position
    for k in group.size():
        var person: Divers.Person = group[k]
        person.shallow = shallow
        person.shift = shift
        if k > 0:
            person.lead = group[0]
            var side := Vector2.from_angle(person.own * TAU) * 1.9
            person.slot = Vector3(side.x, 0.0, -side.y)
        var spot := creature.position + shift
        person.at = Vector3(spot.x, person.at.y, -spot.y) + person.slot
