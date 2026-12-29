class_name GuardStep
extends MissionStep

## Keep the sharks away from the calves at a place: they come in from the open
## sea and circle; Mira rams each from the side until it turns back
## (DESIGN.md, section 4). Never failed: after a bite, the sharks wait.

@export var place := ""
@export var sharks := 1
## The next shark comes this many seconds after the last one is chased off.
@export var between := 8.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## The sharks sent so far, the seconds until the next, and those still circling.
    var sent := 0
    var wait := 0.0
    var circling: Array[Creature] = []


func new_state() -> StepState:
    return State.new()


func begin(_world: World, run: MissionRun) -> void:
    _state(run).sent = 0
    _state(run).wait = 0.0
    _state(run).circling = []


func update(world: World, run: MissionRun, dt: float) -> bool:
    var state := _state(run)
    state.circling.assign(
        state.circling.filter(func(s: Creature) -> bool: return world.has_creature(s))
    )
    if state.circling.is_empty():
        if state.sent >= sharks:
            return true
        state.wait -= dt
        if state.wait <= 0.0:
            state.circling.append(world.send_shark(world.region.place(place)))
            state.sent += 1
            state.wait = between
    return false


func target(world: World, run: MissionRun) -> Vector2:
    for shark in _state(run).circling:
        if world.has_creature(shark):
            return shark.position
    return world.region.place(place)


func objective_text(_world: World, run: MissionRun) -> String:
    var chased := _state(run).sent - _state(run).circling.size()
    return Grammar.format(tr(objective), {"chased": maxi(0, chased), "sharks": sharks})


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "Swim at the shark's side. Close to it, lift both hands over the Swim line: you ram it."
    )
