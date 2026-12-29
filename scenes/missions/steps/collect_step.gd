class_name CollectStep
extends MissionStep

## Pick up `count` things scattered around a place (litter for the yellow
## boat); Mira takes each by swimming over it. Things only to be visited and
## counted (`take` false: the seahorses, the noble pen shells, the lobsters of
## the region's small life, Drifters) stay where they are: swimming over one
## counts it.

## A thing to count is counted this near.
const SEEN_NEAR := 6.0

@export var thing := "litter"
@export var place := ""
@export var count := 3
@export var spread := 60.0
## Whether Mira takes them (false: she only counts them).
@export var take := true


## What the step keeps while it runs.
class State:
    extends StepState

    ## How many Mira had taken when the step began (to take).
    var start := 0
    ## The sights not yet counted (indices into _sights), and how many counted, of how many.
    var left: Array[int] = []
    var counted := 0
    var needed := 0


func new_state() -> StepState:
    return State.new()


func begin(world: World, run: MissionRun) -> void:
    if take:
        _state(run).start = world.picked(thing)
        world.scatter(thing, world.region.place(place), count, spread)
        return
    # The ones of the small life near the place; others are laid there, to stay.
    var around := world.region.place(place)
    var left: Array[int] = []
    var all := _sights(world)
    for k in all.size():
        if all[k].distance_to(around) < spread:
            left.append(k)
    if all.is_empty():
        for k in count:
            var at := world.region.to_sea(
                around + Vector2.from_angle(world.rng.randf() * TAU) * spread * world.rng.randf(),
                4.0
            )
            world.things.append(Thing.new(thing, thing, at, true))
        all = _sights(world)
        for k in all.size():
            left.append(k)
    if left.size() < count:
        push_warning("Only %d %s near %s, not %d" % [left.size(), thing, place, count])
    _state(run).left = left
    _state(run).counted = 0
    _state(run).needed = mini(count, left.size())


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if take:
        return world.picked(thing) - _state(run).start >= count
    var left: Array[int] = _state(run).left
    var all := _sights(world)
    for k: int in left.duplicate():
        if k < all.size() and all[k].distance_to(world.swimmer.position) < SEEN_NEAR:
            left.erase(k)
            _state(run).counted += 1
            world.event("counted", {"thing": thing, "at": all[k]})
    return _state(run).counted >= _state(run).needed


func target(world: World, run: MissionRun) -> Vector2:
    if take:
        var nearest := world.nearest_thing(thing, world.swimmer.position)
        return nearest if nearest != Vector2.INF else world.region.place(place)
    var all := _sights(world)
    var best := Vector2.INF
    for k: int in _state(run).left:
        if (
            k < all.size()
            and (
                best == Vector2.INF
                or (
                    all[k].distance_to(world.swimmer.position)
                    < best.distance_to(world.swimmer.position)
                )
            )
        ):
            best = all[k]
    return best if best != Vector2.INF else world.region.place(place)


func objective_text(world: World, run: MissionRun) -> String:
    var done := _state(run).counted
    if take:
        done = world.picked(thing) - _state(run).start
    return Grammar.format(tr(objective), {"picked": done, "count": count})


func finish(world: World, _run: MissionRun) -> void:
    if not take:
        world.things = world.things.filter(
            func(t: Thing) -> bool: return not (t.stays and t.kind == thing)
        )


## Where the things to count are: the small life of the region, else the
## things laid for this step.
func _sights(world: World) -> PackedVector2Array:
    match thing:
        "seahorse":
            return world.drifters.seahorses
        "pen_shell":
            return world.drifters.pen_shells
        "lobster":
            return world.drifters.lobsters
        "gorgonian":
            return world.drifters.gorgonians
    var result := PackedVector2Array()
    for one in world.things:
        if one.stays and one.kind == thing:
            result.append(one.position)
    return result


func _state(run: MissionRun) -> State:
    return run.state as State


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return (
        tr("Swim right over each one to pick it up. The arrow shows the nearest one.")
        if take
        else tr("Swim right over each one to count it. The arrow shows the nearest one.")
    )
