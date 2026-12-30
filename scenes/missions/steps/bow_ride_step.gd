class_name BowRideStep
extends MissionStep

## Ride the bow wave of a boat under way (DESIGN.md, section 9) for `seconds`
## in all: just in front of its bow it carries Mira at its speed without
## strokes (Boats). The arrow points just ahead of the bow; the boat does not
## steer away from her nor hurt her meanwhile (Crowd.avoids_mira, Boats.is_sought).

@export var boat := ""
@export var seconds := 12.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## Seconds ridden so far.
    var time := 0.0


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).time = 0.0
    world.character(boat).set_meta("bow_ridden", true)


func moves() -> Array[String]:
    return [boat]


func update(world: World, run: MissionRun, dt: float) -> bool:
    # Either dolphin of two players riding it counts (DESIGN.md, section 10).
    var who := world.character(boat)
    if world.dolphins().any(func(s: Swimmer) -> bool: return Boats.in_bow_wave(who, s.position)):
        _state(run).time += dt
    return _state(run).time >= seconds


## Just ahead of the middle of the bow.
func target(world: World, _run: MissionRun) -> Vector2:
    var who := world.character(boat)
    return who.position + who.forward() * (who.length * 0.5 + Boats.BOW_WAVE * 0.5)


func objective_text(_world: World, run: MissionRun) -> String:
    var left := maxi(0, ceili(seconds - _state(run).time))
    return Grammar.format(tr(objective), {"seconds": left})


func finish(world: World, _run: MissionRun) -> void:
    world.character(boat).remove_meta("bow_ridden")


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr("Swim just in front of the boat's bow. Its wave pushes you along: stay in it.")
