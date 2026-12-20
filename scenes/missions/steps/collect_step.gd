class_name CollectStep
extends MissionStep

## Pick up `count` things scattered around a place (litter for the yellow
## boat); Mira takes each by swimming over it.

@export var thing := "litter"
@export var place := ""
@export var count := 3
@export var spread := 60.0


func begin(world: World, run: MissionRun) -> void:
    run.state["start"] = world.picked(thing)
    world.scatter(thing, world.region.place(place), count, spread)


func update(world: World, run: MissionRun, _dt: float) -> bool:
    return world.picked(thing) - int(run.state["start"]) >= count


func target(world: World, _run: MissionRun) -> Vector2:
    var nearest := world.nearest_thing(thing, world.swimmer.position)
    return nearest if nearest != Vector2.INF else world.region.place(place)


func objective_text(world: World, run: MissionRun) -> String:
    return tr(objective).format(
        {"picked": world.picked(thing) - int(run.state.get("start", 0)), "count": count}
    )
