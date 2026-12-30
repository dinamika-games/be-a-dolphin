class_name StayNearStep
extends MissionStep

## Swim beside somebody who moves (the yellow boat, so that they can
## photograph Mira's fin) for a while.

@export var character := ""
@export var route: Array[String] = []
@export var seconds := 20.0
@export var within := 14.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## Seconds near so far.
    var time := 0.0


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).time = 0.0
    var who := world.character(character)
    if not route.is_empty():
        who.route = world.places_of(route)
        who.route_next = 0
        who.mode = Creature.Mode.ROUTE
        # A boat moored at home (no route of its own) casts off at its pace.
        var spec := world.talk.character_data(world, character)
        if who.cruise <= 0.0 and spec != null:
            who.cruise = spec.cruise


func moves() -> Array[String]:
    return [character]


func update(world: World, run: MissionRun, dt: float) -> bool:
    var who := world.character(character)
    var near := world.dolphin_distance(who.position) < within
    who.waiting = not near and _state(run).time > 0.0
    if near:
        _state(run).time += dt
    return _state(run).time >= seconds


func target(world: World, _run: MissionRun) -> Vector2:
    return world.character(character).position


func objective_text(_world: World, run: MissionRun) -> String:
    var left := maxi(0, ceili(seconds - _state(run).time))
    return Grammar.format(tr(objective), {"seconds": left})


func finish(world: World, _run: MissionRun) -> void:
    var who := world.character(character)
    who.waiting = false
    world.send_home(who)


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr("Stay right beside them. The seconds count down only while you are close.")
