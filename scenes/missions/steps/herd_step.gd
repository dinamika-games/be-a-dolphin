class_name HerdStep
extends MissionStep

## Herd a shoal to a place (the great shoal, to the pod): the fish flee from
## Mira, so she swims around behind them and pushes them on (DESIGN.md,
## section 5). A helper swims along on the other side.

@export var fish := "sardine"
@export var count := 14
@export var from := ""
@export var to := ""
@export var helper := ""
@export var radius := 40.0


## What the step keeps while it runs.
class State:
    extends StepState

    ## The shoal herded.
    var shoal: Shoal = null


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).shoal = world.spawn_shoal(fish, world.region.place(from), count, true)
    if helper != "":
        world.follow_mira(world.character(helper), 14.0, 10.0)


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var shoal: Shoal = _state(run).shoal
    return shoal.anchor.distance_to(world.region.place(to)) < radius


func target(world: World, run: MissionRun) -> Vector2:
    # Behind the shoal, as seen from where it must go.
    var shoal: Shoal = _state(run).shoal
    var ahead := (world.region.place(to) - shoal.anchor).normalized()
    var behind := shoal.anchor - ahead * 18.0
    if world.swimmer.position.distance_to(behind) < 12.0:
        return world.region.place(to)
    return behind


func finish(world: World, run: MissionRun) -> void:
    var shoal: Shoal = _state(run).shoal
    shoal.herded = false
    if helper != "":
        world.send_home(world.character(helper))


func _state(run: MissionRun) -> State:
    return run.state as State
