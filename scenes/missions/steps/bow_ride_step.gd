class_name BowRideStep
extends MissionStep

## Ride the bow wave of a boat under way (DESIGN.md, section 9) for `seconds`
## in all: just in front of its bow it carries Mira at its speed without
## strokes (Boats). The arrow points just ahead of the bow; the boat does not
## steer away from her nor hurt her meanwhile (Crowd.avoids_mira, Boats.is_sought).

@export var boat := ""
@export var seconds := 12.0


func begin(world: World, run: MissionRun) -> void:
    run.state["time"] = 0.0
    world.character(boat).set_meta("bow_ridden", true)


func update(world: World, run: MissionRun, dt: float) -> bool:
    if Boats.in_bow_wave(world.character(boat), world.swimmer.position):
        run.state["time"] = float(run.state["time"]) + dt
    return float(run.state["time"]) >= seconds


## Just ahead of the middle of the bow.
func target(world: World, _run: MissionRun) -> Vector2:
    var who := world.character(boat)
    return who.position + who.forward() * (who.length * 0.5 + Boats.BOW_WAVE * 0.5)


func objective_text(_world: World, run: MissionRun) -> String:
    var left := maxi(0, ceili(seconds - float(run.state.get("time", 0.0))))
    return tr(objective).format({"seconds": left})


func finish(world: World, _run: MissionRun) -> void:
    world.character(boat).remove_meta("bow_ridden")
