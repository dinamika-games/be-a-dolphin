class_name FollowStep
extends MissionStep

## Follow somebody along a route of places (Nona around the harbour); they
## wait whenever Mira falls back too far.

@export var leader := ""
@export var route: Array[String] = []
## The leader waits when Mira is farther than this.
@export var keep_within := 30.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## The next place of the route.
    var next := 0


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).next = 0
    var who := world.character(leader)
    who.go_to(world.region.place(route[0]))


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var who := world.character(leader)
    var next := _state(run).next
    var gap := world.swimmer.position.distance_to(who.position)
    who.waiting = gap > keep_within
    if who.has_arrived():
        if next >= route.size() - 1:
            return gap < keep_within
        next += 1
        _state(run).next = next
        who.go_to(world.region.place(route[next]))
    return false


func target(world: World, _run: MissionRun) -> Vector2:
    return world.character(leader).position


func finish(world: World, _run: MissionRun) -> void:
    var who := world.character(leader)
    who.waiting = false
    world.send_home(who)


func _state(run: MissionRun) -> State:
    return run.state as State
