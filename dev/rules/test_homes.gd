extends SceneTree

## Who a FindStep hid goes home after the mission, and who a GuideStep leads
## to stay lives there (FindStep, MissionRunner._complete, WorldSave). No bot:
## Mira is put beside whom she finds and where she leads. Run with
## `godot --headless --path . --script dev/rules/test_homes.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")

    # Found at Krivica, Grom goes home to the shelf off Susak after it.
    var world := _world(data)
    var home := world.character("grom").home
    var find := _find("grom", "krivica")
    var run := _accept(world, "find", [find])
    _check(world.character("grom").home != home, "the find did not hide Grom")
    # A save meanwhile keeps his home: the mission starts again when loaded.
    var saved: Array = WorldSave.to_dict(world)["homes"]["grom"]
    _check(
        Vector2(saved[0], saved[1]).distance_to(home) < 0.01,
        "a save during the find saves where Grom was hidden as his home"
    )
    _finish_find(world, run, "grom")
    _check(world.runner.is_done("test_find"), "the find is not done")
    _check(
        world.character("grom").home.distance_to(home) < 0.01,
        "Grom lives where he was found after the mission"
    )

    # Found, then led to stay at Čikat: he lives at Čikat.
    world = _world(data)
    var guide := GuideStep.new()
    guide.companions = ["grom"]
    guide.place = "cikat"
    guide.stay = true
    run = _accept(world, "find_stay", [_find("grom", "krivica"), guide])
    _finish_find(world, run, "grom")
    var cikat := world.region.place("cikat")
    for k in 600:
        world.swimmer.position = cikat
        world.character("grom").position = cikat
        world.step(DT, 0, 0.0, false)
        if world.runner.is_done("test_find_stay"):
            break
    _check(world.runner.is_done("test_find_stay"), "the guide is not done")
    _check(
        world.character("grom").home.distance_to(cikat) < 1.0,
        "Grom led to stay at Čikat does not live there"
    )

    print("homes: %d failures" % failures)
    quit(1 if failures > 0 else 0)


func _world(data: RegionData) -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
        else:
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    world.boats.next_rescue = 1.0e9
    return world


func _find(who: String, place: String) -> FindStep:
    var find := FindStep.new()
    find.character = who
    find.place = place
    find.spread = 40.0
    return find


func _accept(world: World, name: String, steps: Array[MissionStep]) -> MissionRun:
    var mission := Mission.new()
    mission.id = "test_" + name
    mission.title = name
    mission.story = false
    mission.steps = steps
    world.runner.catalog.append(mission)
    world.runner.accept(mission, world)
    for run in world.runner.runs():
        if run.mission == mission:
            return run
    return null


## Mira beside whom she looks for, until the find is over.
func _finish_find(world: World, run: MissionRun, who: String) -> void:
    for k in 300:
        if not run.current() is FindStep:
            return
        var at := world.character(who).position
        world.swimmer.position = at + Vector2(3.0, 0.0)
        world.step(DT, 0, 0.0, false)


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
