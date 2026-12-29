class_name CaveStep
extends MissionStep

## Find somebody or something deep in a sea cave (Caves): dive in at its
## mouth, find the way by sonar to what the cave holds there (`find`, one of
## its CaveData.find_kinds), and the step is done (then the speaker says
## `done_lines`, in the dark). The arrow points to the mouth; in the cave
## the bot (and the way-finding of the caves) goes for it first.

@export var cave := ""
@export var find := ""
## The character who is the find (Jegi): not at home outside meanwhile.
@export var character := ""


func begin(world: World, _run: MissionRun) -> void:
    world.caves.call_to(cave, find)
    if character != "":
        world.character(character).present = false


func update(world: World, _run: MissionRun, _dt: float) -> bool:
    world.caves.call_to(cave, find)
    return world.caves.is_at(world, cave, find)


func target(world: World, _run: MissionRun) -> Vector2:
    return world.caves.approach(world, cave, find)


func finish(world: World, _run: MissionRun) -> void:
    world.caves.call_to("", "")
    if character != "":
        world.character(character).present = true


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "In the dark cave, lift both hands over the Swim line: you click, and the walls light up."
    )
