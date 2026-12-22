class_name GuideStep
extends MissionStep

## Lead somebody slower to a place (Kora to her meadow, the calves to shelter,
## the yellow boat to a ghost net): they follow Mira, and she waits for them.

@export var companions: Array[String] = []
## Where to: a place, or where somebody is.
@export var place := ""
@export var to_character := ""
## The companions swim at most this fast (metres per second).
@export var speed := 4.0
@export var radius := 25.0
## The companions stay at the place afterwards (it becomes their home).
@export var stay := false


func begin(world: World, _run: MissionRun) -> void:
    for id in companions:
        var who := world.character(id)
        who.present = true
        world.follow_mira(who, 6.0, speed)


func update(world: World, _run: MissionRun, _dt: float) -> bool:
    # Another mission that ended meanwhile may have sent a companion home
    # (two errands with Pipo at once); then it follows her again.
    if not world.tag.running:
        for id in companions:
            var who := world.character(id)
            if not who.has_meta("follows_mira"):
                world.follow_mira(who, 6.0, speed)
    var at := _destination(world)
    for id in companions:
        if world.character(id).position.distance_to(at) > radius:
            return false
    return true


func target(world: World, _run: MissionRun) -> Vector2:
    # Back to a companion who fell far behind; else on to the place.
    for id in companions:
        var who := world.character(id)
        if who.position.distance_to(world.swimmer.position) > 60.0:
            return who.position
    return _destination(world)


func finish(world: World, _run: MissionRun) -> void:
    for id in companions:
        var who := world.character(id)
        if stay:
            who.home = _destination(world)
        world.send_home(who)


func _destination(world: World) -> Vector2:
    if to_character != "":
        return world.character(to_character).position
    return world.region.place(place)
