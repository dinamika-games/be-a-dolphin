class_name FindStep
extends MissionStep

## Find somebody or something hidden around a place (Pipo, the ghost net), by
## listening: the screen shows only a whistle from its side, louder as Mira
## comes nearer (DESIGN.md, section 5).

@export var character := ""
@export var place := ""
## How far around the place it hides.
@export var spread := 120.0
@export var found_within := 14.0


func begin(world: World, run: MissionRun) -> void:
    var who := world.character(character)
    var around := world.region.place(place)
    var offset := Vector2.from_angle(world.rng.randf() * TAU) * world.rng.randf_range(0.4, 1.0)
    var before: Vector2 = (run.found_homes.get(character, [who.home]) as Array)[0]
    who.position = world.region.to_sea(around + offset * spread, 8.0)
    # Hidden there while the mission runs; home again after it (MissionRun).
    who.home = who.position
    run.found_homes[character] = [before, who.home]
    who.mode = Creature.Mode.IDLE
    who.present = true


func moves() -> Array[String]:
    return [character]


func update(world: World, _run: MissionRun, _dt: float) -> bool:
    return world.dolphin_distance(world.character(character).position) < found_within


func target(world: World, _run: MissionRun) -> Vector2:
    return world.character(character).position


func is_vague(_world: World, _run: MissionRun) -> bool:
    return true


func kind_hint(_world: World, _run: MissionRun) -> String:
    # TRANSLATORS: How to do it now, shown under what to do: the body's moves.
    # "The Swim line", "the Jump line": the lines over the camera picture
    # with the words "Swim" and "Jump" (use the same words).
    return tr(
        "You cannot see them yet. Swim towards the rings: they grow bigger when you are close."
    )
