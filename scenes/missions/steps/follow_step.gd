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


func moves() -> Array[String]:
    return [leader]


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var who := world.character(leader)
    var next := _state(run).next
    var gap := world.dolphin_distance(who.position)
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


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "Stay close. To turn left, lift your right hand up to your head; to turn right, the left."
    )
