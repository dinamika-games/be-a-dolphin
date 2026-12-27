class_name PodMood
extends RefCounted

## How Mira's own pod feels (TODO.md, item 1): glad or glum, from 0 to 100,
## drifting back to the middle by itself. What Mira does moves it, and what
## the others do to the pod too (a boat tearing through it, Chains); and the
## mood changes how the sea behaves:
##
## * Glad, the pod plays: its young swim beside Mira from an earlier
##   reputation step (`escort_from`), and dolphins leap beside her shows, each
##   leap worth a deed's points more (Harbour).
## * Glum, the pod keeps to its home: no young beside her, and Luna says why,
##   once, so that the children know how to cheer it up.
##
## Never a punishment: a glum pod only plays less, and the mood comes back to
## the middle by itself.

const MIDDLE := 50.0
const GLAD := 70.0
const GLUM := 30.0
## The mood comes back to the middle by one point in this many seconds.
const DRIFT := 15.0
## What moves the mood: an event's kind -> points.
const MOVES := {
    "tag_over": 15.0,
    "rescued": 8.0,
    "chased": 10.0,
    "show_over": 5.0,
    "delivered": 4.0,
    "mission_done": 5.0,
    "picked_litter": 1.0,
    "fed_by_pod": -15.0,
    "bite": -8.0,
    "boat_hit": -6.0,
    "pod_scattered": -10.0,
}
## Glad, the young of the pod swim beside her this many reputation steps
## earlier than World.ESCORT_FROM_STEP.
const GLAD_ESCORT_EARLIER := 4
## Glad, a dolphin of the pod this near leaps beside a deed of her show.
const LEAPS_WITH := 80.0

var mood := MIDDLE
## Whether Luna has said that the pod is glum since it became so.
var _told_glum := false


func is_glad() -> bool:
    return mood >= GLAD


func is_glum() -> bool:
    return mood <= GLUM


## The reputation step from which the young of the pod swim beside Mira.
func escort_from() -> int:
    if is_glum():
        return 1000
    if is_glad():
        return World.ESCORT_FROM_STEP - GLAD_ESCORT_EARLIER
    return World.ESCORT_FROM_STEP


## -1 glum, 0 neither, 1 glad (for the screen).
func face() -> int:
    return 1 if is_glad() else (-1 if is_glum() else 0)


func step(world: World, dt: float) -> void:
    var toward := MIDDLE - mood
    mood += clampf(toward, -dt / DRIFT, dt / DRIFT)
    if is_glum() and not _told_glum:
        _told_glum = true
        world.event("pod_glum", {})
        _tell(
            world, tr("The pod is sad. Play with us, keep the sea clean, chase the sharks!"), "luna"
        )
    elif not is_glum():
        _told_glum = false


func notice(world: World, happened: Dictionary) -> void:
    var kind := str(happened.get("kind", ""))
    if kind == "picked" and str(happened.get("thing", "")) == "litter":
        kind = "picked_litter"
    if kind == "show" and is_glad() and int(happened.get("combo", 0)) >= 1:
        var dolphin := _pod_dolphin_near(world, LEAPS_WITH)
        if dolphin != null:
            world.event("pod_leap", {"at": dolphin.position})
    if not MOVES.has(kind):
        return
    var was := face()
    mood = clampf(mood + float(MOVES[kind]), 0.0, 100.0)
    if face() != was:
        world.event("pod_mood", {"face": face()})
        if is_glad():
            _tell(world, tr("The pod is glad! The young ones want to swim with {mira}."))


func to_dict() -> Dictionary:
    return {"mood": mood}


func from_dict(saved: Dictionary) -> void:
    mood = clampf(float(saved.get("mood", MIDDLE)), 0.0, 100.0)


## A dolphin of Mira's own pod (not a character) within `reach` of her, or null.
static func _pod_dolphin_near(world: World, reach: float) -> Creature:
    var at := world.swimmer.position
    for creature in world.creatures:
        if (
            creature.kind == "dolphin"
            and creature.id == ""
            and creature.pod == Pods.OWN
            and creature.present
            and creature.position.distance_to(at) < reach
        ):
            return creature
    return null


func _tell(world: World, text: String, speaker: String = "") -> void:
    if world.conversation != null or not world.talk.queue.is_empty():
        return
    if world.remark_left > 1.0:
        return
    world.remark(speaker, text, 5.0)
