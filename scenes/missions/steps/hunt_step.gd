class_name HuntStep
extends MissionStep

## Catch `count` fish of a kind (any kind when empty), with lunges. The arrow
## points to where they live (without a place, to the nearest ground with such
## fish), and near them to the nearest fish.

## The nearest fish is pointed at within this reach (metres).
const NEAR := 150.0
## Around the place, this near counts as there.
const THERE := 80.0
## When there are no fish anywhere, they are looked for again after this long (seconds).
const LOOK_AGAIN := 3.0

@export var fish := ""
@export var count := 3
@export var place := ""


## What the step keeps while it runs.
class State:
    extends StepState

    ## How many fish Mira had caught when the step began.
    var start := 0
    ## The ground the arrow points to, and when it was last looked for.
    var ground: Shoal = null
    var looked := -INF


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).start = world.caught(fish)


func update(world: World, run: MissionRun, _dt: float) -> bool:
    return _caught(world, run) >= count


func target(world: World, run: MissionRun) -> Vector2:
    var mira := world.swimmer.position
    if place != "":
        var at := world.region.place(place)
        if mira.distance_to(at) >= THERE:
            return at
    var nearest := world.nearest_fish(fish, mira, NEAR)
    if nearest != null:
        return nearest.position
    # None in reach (or all of them caught): on to the nearest ground with some.
    var state := _state(run)
    if state.ground == null or not FishGrounds.has_fish(state.ground, fish):
        if world.time - state.looked > LOOK_AGAIN:
            state.ground = FishGrounds.nearest(world, fish, mira)
            state.looked = world.time
    if state.ground != null:
        return state.ground.anchor
    return world.region.place(place) if place != "" else Vector2.INF


func objective_text(world: World, run: MissionRun) -> String:
    return Grammar.format(tr(objective), {"caught": _caught(world, run), "count": count})


func _caught(world: World, run: MissionRun) -> int:
    return world.caught(fish) - _state(run).start


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(world: World, run: MissionRun) -> String:
    var to := target(world, run)
    if to == Vector2.INF or to.distance_to(world.swimmer.position) > NEAR:
        # TRANSLATORS: How to find the fish, shown under what to do. The small
        # map in the corner has a little fish drawn wherever fish live.
        return tr(
            "Swim where the arrow points. On the small map, little fish show where fish live."
        )
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "Swim behind a fish. Close to it, lift both hands over the Swim line, and you catch it."
    )
