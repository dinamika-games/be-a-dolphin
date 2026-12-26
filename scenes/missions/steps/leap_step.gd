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

    ## The leaps that count so far, and Mira's leaps when last looked at.
    var leaps := 0
    var seen := 0


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).leaps = 0
    _state(run).seen = world.swimmer.leaps


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if world.swimmer.leaps > _state(run).seen:
        _state(run).seen = world.swimmer.leaps
        if world.swimmer.position.distance_to(target(world, run)) < within:
            _state(run).leaps += 1
    return _state(run).leaps >= count


func target(world: World, _run: MissionRun) -> Vector2:
    if character != "":
        return world.character(character).position
    return world.region.place(place)


## Whether Mira is near enough for her leaps to count.
func is_near(world: World, run: MissionRun) -> bool:
    return world.swimmer.position.distance_to(target(world, run)) < within


func objective_text(_world: World, run: MissionRun) -> String:
    return tr(objective).format({"leaps": _state(run).leaps, "count": count})


func _state(run: MissionRun) -> State:
    return run.state as State
