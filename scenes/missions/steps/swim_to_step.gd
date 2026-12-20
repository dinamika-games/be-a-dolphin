class_name SwimToStep
extends MissionStep

## Swim to a place, or to somebody (then they speak `done_lines`).

@export var place := ""
@export var character := ""
@export var radius := 12.0


func update(world: World, run: MissionRun, _dt: float) -> bool:
    return world.swimmer.position.distance_to(target(world, run)) < radius


func target(world: World, _run: MissionRun) -> Vector2:
    if character != "":
        return world.character(character).position
    return world.region.place(place)
