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


func begin(world: World, _run: MissionRun) -> void:
    var who := world.character(character)
    var around := world.region.place(place)
    var offset := Vector2.from_angle(world.rng.randf() * TAU) * world.rng.randf_range(0.4, 1.0)
    who.position = world.region.to_sea(around + offset * spread, 8.0)
    who.home = who.position
    who.mode = Creature.Mode.IDLE
    who.present = true


func update(world: World, _run: MissionRun, _dt: float) -> bool:
    return world.swimmer.position.distance_to(world.character(character).position) < found_within


func target(world: World, _run: MissionRun) -> Vector2:
    return world.character(character).position


func is_vague(_world: World, _run: MissionRun) -> bool:
    return true
