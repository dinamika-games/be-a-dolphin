class_name SwimToStep
extends MissionStep

## Swim to a place, or to somebody (then they speak `done_lines`).

@export var place := ""
@export var character := ""
@export var radius := 12.0


func update(world: World, run: MissionRun, _dt: float) -> bool:
    # Either dolphin of two players counts (DESIGN.md, section 10).
    if world.dolphin_distance(target(world, run)) >= radius:
        return false
    # Somebody shy (Oki) takes nothing while hiding in the rocks.
    return character == "" or world.character(character).hiding <= 0.0


func target(world: World, _run: MissionRun) -> Vector2:
    if character != "":
        return world.character(character).position
    return world.region.place(place)
