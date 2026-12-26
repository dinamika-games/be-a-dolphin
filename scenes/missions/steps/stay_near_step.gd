class_name StayNearStep
extends MissionStep

## Swim beside somebody who moves (the yellow boat, so that they can
## photograph Mira's fin) for a while.

@export var character := ""
@export var route: Array[String] = []
@export var seconds := 20.0
@export var within := 14.0


func begin(world: World, run: MissionRun) -> void:
    run.state["time"] = 0.0
    var who := world.character(character)
    if not route.is_empty():
        who.route = world.places_of(route)
        who.route_next = 0
        who.mode = Creature.Mode.ROUTE
        # A boat moored at home (no route of its own) casts off at its pace.
        var spec := world.talk.character_data(world, character)
        if who.cruise <= 0.0 and spec != null:
            who.cruise = spec.cruise


func update(world: World, run: MissionRun, dt: float) -> bool:
    var who := world.character(character)
    var near := world.swimmer.position.distance_to(who.position) < within
    who.waiting = not near and float(run.state["time"]) > 0.0
    if near:
        run.state["time"] = float(run.state["time"]) + dt
    return float(run.state["time"]) >= seconds


func target(world: World, _run: MissionRun) -> Vector2:
    return world.character(character).position


func objective_text(_world: World, run: MissionRun) -> String:
    var left := maxi(0, ceili(seconds - float(run.state.get("time", 0.0))))
    return tr(objective).format({"seconds": left})


func finish(world: World, _run: MissionRun) -> void:
    var who := world.character(character)
    who.waiting = false
    world.send_home(who)
