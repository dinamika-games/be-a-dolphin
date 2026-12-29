extends SceneTree

## Where a hunt sends Mira (HuntStep, FishGrounds, HudFish), without the bot:
##
## * a hunt without a place ("Bring me a fish") always points at fish that can
##   be caught, from wherever it can start: from the home of its giver and from
##   every place of its region;
## * the ground picked is the nearest by the way through the water;
## * when the fish of the ground are all caught, it points on to another one;
## * a hunt with a place points there, and there at a fish;
## * the HUD knows the fish a mission wants, and food when Mira is hungry.
##
## Run with `godot --headless --path . --script dev/rules/test_fish_grounds.gd -- --no-camera`.

const REGION := "losinj"

var failures := 0


func _initialize() -> void:
    var world := World.new(Regions.data(REGION), MissionRunner.load_catalog(), 1)
    world.begin()
    world.conversation = null
    for run in world.runner.runs():
        world.runner.errands.erase(run)
    world.runner.story = null
    var mission: Mission = load("res://data/missions/errand_a_fish_for_nona.tres")
    var run := MissionRun.new(mission)
    var step := run.current() as HuntStep
    run.state = step.new_state()
    step.begin(world, run)
    var starts := {"nona's home": world.character("nona").position}
    for place: String in world.region.places:
        starts[place] = world.region.place(place)
    for start: String in starts:
        world.swimmer.position = starts[start]
        run.state = step.new_state()
        _check_leads_to_fish(world, step, run, start)
    _check_next_ground(world, step, run)
    _check_place(world)
    _check_hud(world, run)
    print("test_fish_grounds: ", "OK" if failures == 0 else "%d failures" % failures)
    quit(mini(failures, 1))


func _expect(right: bool, what: String) -> void:
    if not right:
        failures += 1
        push_error("Failed: " + what)


## The arrow points at a living fish or at a ground with some, not at Mira.
func _check_leads_to_fish(world: World, step: HuntStep, run: MissionRun, start: String) -> void:
    var to := step.target(world, run)
    var near := world.nearest_fish(step.fish, to, 60.0)
    _expect(near != null, "from %s the arrow leads to no fish" % start)
    if near == null or world.nearest_fish(step.fish, world.swimmer.position, 150.0) != null:
        return
    var mira := world.swimmer.position
    var length := world.region.way_length(mira, to)
    for shoal in world.shoals:
        if FishGrounds.has_fish(shoal, step.fish) and shoal.anchor.distance_to(mira) < length:
            _expect(
                world.region.way_length(mira, shoal.anchor) >= length - 0.1,
                "from %s there is a nearer ground by water" % start
            )


func _check_next_ground(world: World, step: HuntStep, run: MissionRun) -> void:
    world.swimmer.position = world.character("nona").position
    run.state = step.new_state()
    var first := step.target(world, run)
    for shoal in world.shoals:
        if shoal.anchor.distance_to(first) < 200.0:
            for one in shoal.fish:
                one.alive = false
    world.time += 10.0
    var next := step.target(world, run)
    _expect(next.distance_to(first) >= 200.0, "the ground is empty, but the arrow stays")
    _expect(world.nearest_fish("", next, 60.0) != null, "the next ground is empty too")
    for one in world.fish:
        one.alive = true


func _check_place(world: World) -> void:
    var step := HuntStep.new()
    step.fish = "mullet"
    step.place = "rovenska"
    var run := MissionRun.new(Mission.new())
    run.state = step.new_state()
    var at := world.region.place("rovenska")
    world.swimmer.position = world.region.place("cikat")
    _expect(step.target(world, run) == at, "far off, the arrow points to the place")
    world.swimmer.position = at
    var fish := world.nearest_fish("mullet", at, 150.0)
    _expect(fish != null and step.target(world, run) == fish.position, "there, to a fish")


func _check_hud(world: World, run: MissionRun) -> void:
    world.phase = World.Phase.SWIM
    world.swimmer.position = world.character("nona").position
    var fish := HudFish.new()
    fish.step(world)
    _expect(not fish.wanted, "no hunt and not hungry: no fish wanted")
    world.hunger.full = 0.1
    fish.step(world)
    _expect(fish.wanted and fish.target != Vector2.INF, "hungry: the way to food")
    world.hunger.full = 1.0
    world.runner.errands.append(run)
    fish.step(world)
    _expect(fish.wanted and fish.kind == "", "Nona wants any fish")
    _expect(world.nearest_fish("", fish.target, 60.0) != null, "the golden arrow leads to fish")
