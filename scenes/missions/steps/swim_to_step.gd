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


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "Follow the arrow. Lift both hands over the Swim line to swim, and lift one elbow to turn."
    )
