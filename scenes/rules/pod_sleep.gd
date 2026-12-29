class_name PodSleep
extends RefCounted

## The pod sleeps at night in a quiet bay, and the game suggests a break
## there (DESIGN.md, sections 2, 12 and 13). From late evening until sunrise
## the dolphins of Mira's own pod (not those with a name: they may still have
## work for her) swim to the bay by their home and rest there side by side,
## slowly, at the surface, as real dolphins sleep, with half the brain awake.
## When Mira comes to them, Luna asks whether she sleeps with them: if she
## does, the night passes at once, both players' dolphins wake fed, and the
## game suggests a break (a card that waits for a superman). Nothing forbids
## swimming on: "Swim on" goes on as before, and the pod asks again only the
## next night. A night mission (the weather "night") keeps the pod awake.

## The meta set on a sleeping dolphin (the escorts and the view ask it).
const ASLEEP := "asleep"
## The pod sleeps from this time of the clock until sunrise.
const FROM := 0.86
## The sleepers lie this far apart around the bay, and drift this slowly.
const APART := 5.0
const DOZE := 0.6
## On the way to the bay they swim this fast.
const TO_BAY := 6.0
## The bay is this far out from the coast by the home.
const OFF_COAST := 25.0
## Mira (or the partner) this near the bay is asked to sleep too.
const ASK_NEAR := 45.0

## Whether the pod sleeps now, and where.
var sleeping := false
var bay := Vector2.INF
## The night (Weather.day at its evening) the pod last asked: once a night.
var asked_night := -1
## How many nights Mira slept with the pod, in all.
var nights := 0


## Whether it is the pod's time to sleep (late evening to sunrise, and no
## night mission under way).
static func is_bedtime(world: World) -> bool:
    var clock := world.weather.clock
    return (clock >= FROM or clock < Weather.SUNRISE) and world.runner.weather() != "night"


## The night of the evening it began (a night runs over midnight).
static func night_of(weather: Weather) -> int:
    return weather.day if weather.clock >= 0.5 else weather.day - 1


## The pod's quiet bay: off the coast by its home.
static func bay_of(world: World) -> Vector2:
    var home := world.region.place(world.data.home)
    return world.region.to_sea(home, OFF_COAST)


## The dolphins who sleep: the pod's own, without a name, at home.
static func sleepers(world: World) -> Array[Creature]:
    var result: Array[Creature] = []
    for creature in world.creatures:
        if (
            creature.kind == "dolphin"
            and creature.id == ""
            and creature.pod == Pods.OWN
            and not creature.temporary
            and creature.present
        ):
            result.append(creature)
    return result


func step(world: World, _dt: float) -> void:
    var bedtime := is_bedtime(world)
    if bedtime and not sleeping:
        _fall_asleep(world)
    elif not bedtime and sleeping:
        _wake(world)
    if not sleeping:
        return
    var k := 0
    for dolphin in sleepers(world):
        k += 1
        var spot := world.region.to_sea(bay + Vector2.from_angle(k * 2.4) * APART * sqrt(k), 4.0)
        if world.tag.players.has(dolphin):
            # Playing tag with Mira: it comes when the game is over.
            continue
        dolphin.set_meta(ASLEEP, true)
        dolphin.go_to(spot)
        dolphin.top = DOZE if dolphin.position.distance_to(spot) < APART * 2.0 else TO_BAY
    _maybe_ask(world)


## Mira sleeps with the pod: the night passes, both wake fed and rested,
## and the game suggests a break (Talk closing the question "sleep").
func sleep(world: World) -> void:
    nights += 1
    world.count("nights")
    world.weather.wake()
    world.hunger.full = 1.0
    world.care.health = Care.HEALTH
    if world.partner != null:
        world.partner.hunger.full = 1.0
    world.apply_body()
    _wake(world)
    world.event("slept", {"at": world.swimmer.position, "nights": nights})
    var break_card := Conversation.new()
    break_card.speaker = "luna" if world.characters.has("luna") else ""
    break_card.speaker_name = world.talk.name_of(world, break_card.speaker)
    break_card.waits = true
    break_card.purpose = "break"
    break_card.lines.append(
        tr(
            (
                "Good morning! The whole pod slept well. A good moment for a break: stand up, "
                + "stretch, drink some water. A superman swims on."
            )
        )
    )
    world.talk.queue.append(break_card)


func to_dict() -> Dictionary:
    return {"asked_night": asked_night, "nights": nights}


func from_dict(saved: Dictionary) -> void:
    asked_night = int(saved.get("asked_night", -1))
    nights = int(saved.get("nights", 0))


func _fall_asleep(world: World) -> void:
    sleeping = true
    bay = bay_of(world)
    world.event("pod_sleeps", {"at": bay})


func _wake(world: World) -> void:
    sleeping = false
    for dolphin in sleepers(world):
        if dolphin.has_meta(ASLEEP):
            dolphin.remove_meta(ASLEEP)
            dolphin.top = maxf(dolphin.top, dolphin.cruise)
            dolphin.goal = Vector2.ZERO
            dolphin.mode = Creature.Mode.WANDER
    world.event("pod_wakes", {"at": bay})


## Near the sleeping pod, once a night, Luna asks whether Mira sleeps too.
func _maybe_ask(world: World) -> void:
    var night := night_of(world.weather)
    if (
        asked_night == night
        or world.dolphin_distance(bay) > ASK_NEAR
        or world.phase != World.Phase.SWIM
        or world.conversation != null
        or not world.talk.queue.is_empty()
        or world.tag.running
        or world.caves.inside != null
    ):
        return
    asked_night = night
    var ask := Conversation.new()
    ask.purpose = "sleep"
    ask.speaker = "luna" if world.characters.has("luna") else ""
    ask.speaker_name = world.talk.name_of(world, ask.speaker)
    ask.lines.append(
        Grammar.format(
            tr("Shh... the pod sleeps here in the quiet bay, with one eye open. Sleep with us?"),
            Talk.names()
        )
    )
    ask.answers = PackedStringArray([tr("Swim on"), tr("Sleep till morning")])
    world.talk.queue.append(ask)
    world.event("asked_to_sleep", {"at": bay})
