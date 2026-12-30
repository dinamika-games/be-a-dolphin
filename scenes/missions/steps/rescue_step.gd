class_name RescueStep
extends MissionStep

## Bring somebody in the water back (DESIGN.md, section 4, "Rescues"): a child
## or a grown-up fallen overboard, floating in a life jacket, or a young
## vulture fallen into the sea. They are somewhere around a place; Mira swims
## to them, they hold on, and she tows them slowly to a boat that waits for
## them (`to_character`) or to a shore (`to_place`), `count` of them one after
## the other; the boat comes to the place meanwhile. Nobody drowns: they float
## until she comes.

## They hold on this near, are towed at most this fast (metres per second),
## and are safe this near the shore (to a boat: beside its hull).
const HOLD_ON := 5.0
const TOWED := 5.0
const SAFE_NEAR := 15.0
## Mira turns back for them when they are this far behind.
const LEFT_BEHIND := 30.0


## Who is in the water: what they look like (a kind of Creature), how long
## they are, and what they are called.
class Who:
    var kind: String
    var length: float
    var name: String

    func _init(looks: String, long: float, called: String) -> void:
        kind = looks
        length = long
        name = called


## Each `who`, by name.
# i18n: the name of who is rescued, over them in the water
static var kinds: Dictionary = {
    "child": Who.new("person", 1.2, "A child in the water"),
    "adult": Who.new("person", 1.8, "Somebody in the water"),
    "vulture": Who.new("vulture", 1.1, "A young vulture in the water"),
}

## Who: "child" (the castaway), "adult" (a fisherman, a kayaker) or "vulture".
@export var who := "child"
@export var place := ""
## How far around the place they are.
@export var spread := 40.0
## Where to: a boat (it comes to the place and waits there), or a place.
@export var to_character := ""
@export var to_place := ""
@export var count := 1


## What the step keeps while it runs.
class State:
    extends StepState

    ## How many are safe, and who is in the water now (null between).
    var saved := 0
    var person: Creature = null


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).saved = 0
    if to_character != "":
        # The boat comes to the place by the way by water, and waits there.
        var boat := world.character(to_character)
        boat.go_to(world.region.to_sea(world.region.place(place), maxf(5.0, boat.length * 0.6)))
    _fall_in(world, run)


func moves() -> Array[String]:
    var result: Array[String] = []
    if to_character != "":
        result.append(to_character)
    return result


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var person: Creature = _state(run).person
    var held := person.has_meta("follows_mira")
    if not held and person.position.distance_to(world.swimmer.position) < HOLD_ON:
        world.follow_mira(person, 2.0, TOWED)
        world.remark("", tr("Hold on! Now take them back, slowly."))
        return false
    if held and person.position.distance_to(_destination(world)) < _safe_near(world):
        world.creatures.erase(person)
        _state(run).person = null
        _state(run).saved += 1
        world.count("rescues")
        world.event("rescued", {"at": person.position})
        world.remark("", tr("They're waving at you!"))
        if _state(run).saved >= count:
            return true
        _fall_in(world, run)
    return false


## The person, until they hold on (or when they fell far behind); then where
## to take them.
func target(world: World, run: MissionRun) -> Vector2:
    var person: Creature = _state(run).person
    if person == null:
        return Vector2.INF
    if (
        person.has_meta("follows_mira")
        and person.position.distance_to(world.swimmer.position) < LEFT_BEHIND
    ):
        return _destination(world)
    return person.position


func objective_text(_world: World, run: MissionRun) -> String:
    return Grammar.format(tr(objective), {"saved": _state(run).saved, "count": count})


func finish(world: World, run: MissionRun) -> void:
    var person: Creature = _state(run).person
    if person != null:
        world.creatures.erase(person)
    if to_character != "":
        world.send_home(world.character(to_character))


func _fall_in(world: World, run: MissionRun) -> void:
    var kind: Who = kinds.get(who, kinds["child"])
    var person := Creature.new()
    person.kind = kind.kind
    person.length = kind.length
    person.name = tr(kind.name)
    var around := world.region.place(place)
    var offset := Vector2.from_angle(world.rng.randf() * TAU) * world.rng.randf_range(0.3, 1.0)
    person.position = world.region.to_sea(around + offset * spread, 4.0)
    person.home = person.position
    person.mode = Creature.Mode.IDLE
    person.cruise = 0.0
    person.temporary = true
    world.creatures.append(person)
    _state(run).person = person
    world.event("cry", {"at": person.position})


func _destination(world: World) -> Vector2:
    if to_character != "":
        return world.character(to_character).position
    return world.region.place(to_place)


func _safe_near(world: World) -> float:
    if to_character != "":
        return 10.0 + world.character(to_character).length * 0.5
    return SAFE_NEAR


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr("Swim to them: they hold on to you. Then swim slowly to the arrow, so they keep up.")
