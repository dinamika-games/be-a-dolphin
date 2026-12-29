class_name LeapStep
extends MissionStep

## Leap `count` times near a place or somebody (a show for the people on the
## walls, a salute, teaching the calves): a superman when Mira is fast enough
## is a leap (Swimmer.kick).

@export var place := ""
@export var character := ""
@export var count := 3
@export var within := 30.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## The leaps that count so far, and each dolphin's leaps when last looked at.
    var leaps := 0
    var seen := PackedInt32Array()


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).leaps = 0
    _state(run).seen = _leaps_of(world)


## The leaps of each of the players' dolphins (either one's count: DESIGN.md,
## section 10).
func update(world: World, run: MissionRun, _dt: float) -> bool:
    var state := _state(run)
    var now := _leaps_of(world)
    var dolphins := world.dolphins()
    for k in dolphins.size():
        var seen := state.seen[k] if k < state.seen.size() else dolphins[k].leaps
        var near := dolphins[k].position.distance_to(target(world, run)) < within
        if dolphins[k].leaps > seen and near:
            state.leaps += 1
    state.seen = now
    return state.leaps >= count


static func _leaps_of(world: World) -> PackedInt32Array:
    var result := PackedInt32Array()
    for swimmer: Swimmer in world.dolphins():
        result.append(swimmer.leaps)
    return result


func target(world: World, _run: MissionRun) -> Vector2:
    if character != "":
        return world.character(character).position
    return world.region.place(place)


## Whether Mira is near enough for her leaps to count.
func is_near(world: World, run: MissionRun) -> bool:
    return world.dolphin_distance(target(world, run)) < within


func objective_text(_world: World, run: MissionRun) -> String:
    return Grammar.format(tr(objective), {"leaps": _state(run).leaps, "count": count})


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "Swim close, then lift both hands high, over the Jump line: you leap out of the water!"
    )
