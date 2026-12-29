class_name HuntStep
extends MissionStep

## Catch `count` fish of a kind (any kind when empty), with lunges. The arrow
## points to where they live, and near them to the nearest fish.

@export var fish := ""
@export var count := 3
@export var place := ""


## What the step keeps while it runs.
class State:
    extends StepState

    ## How many fish Mira had caught when the step began.
    var start := 0


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).start = world.caught(fish)


func update(world: World, run: MissionRun, _dt: float) -> bool:
    return _caught(world, run) >= count


func target(world: World, _run: MissionRun) -> Vector2:
    var at := world.region.place(place) if place != "" else world.swimmer.position
    if world.swimmer.position.distance_to(at) < 80.0 or place == "":
        var nearest := world.nearest_fish(fish, world.swimmer.position, 150.0)
        if nearest != null:
            return nearest.position
    return at


func objective_text(world: World, run: MissionRun) -> String:
    return Grammar.format(tr(objective), {"caught": _caught(world, run), "count": count})


func _caught(world: World, run: MissionRun) -> int:
    return world.caught(fish) - _state(run).start


func _state(run: MissionRun) -> State:
    return run.state as State
