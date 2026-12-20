class_name GuardStep
extends MissionStep

## Keep the sharks away from the calves at a place: they come in from the open
## sea and circle; Mira rams each from the side until it turns back
## (DESIGN.md, section 4). Never failed: after a bite, the sharks wait.

@export var place := ""
@export var sharks := 1
## The next shark comes this many seconds after the last one is chased off.
@export var between := 8.0


func begin(_world: World, run: MissionRun) -> void:
    run.state["sent"] = 0
    run.state["wait"] = 0.0
    run.state["sharks"] = []


func update(world: World, run: MissionRun, dt: float) -> bool:
    var mine: Array = run.state["sharks"]
    var left: Array = mine.filter(func(s: Creature) -> bool: return world.has_creature(s))
    run.state["sharks"] = left
    if left.is_empty():
        if int(run.state["sent"]) >= sharks:
            return true
        run.state["wait"] = float(run.state["wait"]) - dt
        if float(run.state["wait"]) <= 0.0:
            left.append(world.send_shark(world.region.place(place)))
            run.state["sent"] = int(run.state["sent"]) + 1
            run.state["wait"] = between
    return false


func target(world: World, run: MissionRun) -> Vector2:
    var mine: Array = run.state.get("sharks", [])
    for shark: Creature in mine:
        if world.has_creature(shark):
            return shark.position
    return world.region.place(place)


func objective_text(_world: World, run: MissionRun) -> String:
    var chased := int(run.state.get("sent", 0)) - (run.state.get("sharks", []) as Array).size()
    return tr(objective).format({"chased": maxi(0, chased), "sharks": sharks})
