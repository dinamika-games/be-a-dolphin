class_name HerdStep
extends MissionStep

## Herd a shoal to a place (the great shoal, to the pod): the fish flee from
## Mira, so she swims around behind them and pushes them on (DESIGN.md,
## section 5). A helper swims along on the other side.

## Mira pushes the shoal towards the next corner of its way by water (straight
## at the place, a shoal in a bay behind a cape was pressed into the coast and
## never came out: the hunts from the fishing grounds); the way is found anew
## once the shoal moved this far.
const WAY_AGAIN := 10.0
## A corner of the way counts as passed this near.
const CORNER_NEAR := 15.0
## Mira pushes from this far behind the shoal.
const BEHIND := 18.0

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
    ## The corner of the way it is pushed to, and where the shoal was then.
    var corner := Vector2.INF
    var corner_from := Vector2.INF


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    _state(run).shoal = world.spawn_shoal(fish, world.region.place(from), count, true)
    if helper != "":
        world.follow_mira(world.character(helper), 14.0, 10.0)


func moves() -> Array[String]:
    var result: Array[String] = []
    if helper != "":
        result.append(helper)
    return result


func update(world: World, run: MissionRun, _dt: float) -> bool:
    var shoal: Shoal = _state(run).shoal
    return shoal.anchor.distance_to(world.region.place(to)) < radius


func target(world: World, run: MissionRun) -> Vector2:
    # Behind the shoal, as seen from where it must go next.
    var shoal: Shoal = _state(run).shoal
    var next := corner(world, run)
    var behind := behind_of(shoal.anchor, next)
    if world.dolphin_distance(behind) < 12.0:
        return next
    return behind


## The next corner of the shoal's way by water to the place (the place, when
## the way is straight).
func corner(world: World, run: MissionRun) -> Vector2:
    var state := _state(run)
    var anchor := state.shoal.anchor
    if state.corner_from == Vector2.INF or anchor.distance_to(state.corner_from) > WAY_AGAIN:
        state.corner_from = anchor
        state.corner = next_corner(world.region, anchor, world.region.place(to))
    return state.corner


## The next corner of the way by water from `anchor` to `place` (also for the
## static herd walk of step_checks.gd).
static func next_corner(region: Region, anchor: Vector2, place: Vector2) -> Vector2:
    for point in region.way(anchor, place):
        if point.distance_to(anchor) > CORNER_NEAR:
            return point
    return place


## Where Mira pushes from: behind the shoal, as seen from the corner.
static func behind_of(anchor: Vector2, next: Vector2) -> Vector2:
    return anchor - (next - anchor).normalized() * BEHIND


func finish(world: World, run: MissionRun) -> void:
    var shoal: Shoal = _state(run).shoal
    shoal.herded = false
    if helper != "":
        world.send_home(world.character(helper))


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "The fish flee from you. Follow the arrow round behind them, and push them to the place."
    )
