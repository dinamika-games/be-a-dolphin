class_name LeapStep
extends MissionStep

## Leap `count` times near a place or somebody (a show for the people on the
## walls, a salute, teaching the calves): a superman when Mira is fast enough
## is a leap (Swimmer.kick).

@export var place := ""
@export var character := ""
@export var count := 3
@export var within := 30.0


func begin(world: World, run: MissionRun) -> void:
    run.state["leaps"] = 0
    run.state["seen"] = world.swimmer.leaps


func update(world: World, run: MissionRun, _dt: float) -> bool:
    if world.swimmer.leaps > int(run.state["seen"]):
        run.state["seen"] = world.swimmer.leaps
        if world.swimmer.position.distance_to(target(world, run)) < within:
            run.state["leaps"] = int(run.state["leaps"]) + 1
    return int(run.state["leaps"]) >= count


func target(world: World, _run: MissionRun) -> Vector2:
    if character != "":
        return world.character(character).position
    return world.region.place(place)


## Whether Mira is near enough for her leaps to count.
func is_near(world: World, run: MissionRun) -> bool:
    return world.swimmer.position.distance_to(target(world, run)) < within


func objective_text(_world: World, run: MissionRun) -> String:
    return tr(objective).format({"leaps": int(run.state.get("leaps", 0)), "count": count})
