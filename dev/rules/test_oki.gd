extends "res://dev/rules/rule_test.gd"

## Oki hides from a dolphin rushing in, offers its errand to one gliding in,
## and the errand can be done: run with
## `godot --headless --path . --script dev/rules/test_oki.gd`.
##
## Mira glides in from a little way out, with the experience of a player to whom
## Oki offers this errand (as built_world.gd builds its worlds); then she is put
## where the arrow points (follow_the_arrow). In the fast tier (`quick`), with
## nobody but Oki in the sea.

const Learnt := preload("res://dev/missions/learnt.gd")
const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 30.0
## She comes gliding from here, this fast (a share of her top speed).
const START_OUT := 30.0
const GLIDES := 0.2
## In the fast tier, the steps of the first world are longer.
const QUICK_DT := 0.1
## Offered and done within this long (seconds of the game, no way swum).
const LONGEST := 300.0
## Oki offers the errand from this step of the reputation on.
const STEP := 7


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 3)
    world.begin()
    # Every story is told, the reputation at Cave diver: only errands are left.
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
            if mission.reputation <= STEP:
                world.experience.add(mission.xp)
        elif mission.giver != "oki":
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    # begin() offered the first story, done now: Mira must not take it.
    world.talk.queue.clear()
    world.conversation = null
    world.reputation.points = Reputation.STARTS[STEP - 1]
    Learnt.pick_all(world)
    var oki := world.character("oki")
    world.swimmer.position = world.region.to_sea(
        oki.position + world.region.away_from_coast(oki.position) * START_OUT, 6.0
    )
    var hid := false
    var offered := false
    var finished := -1.0
    var invariants := Invariants.new()
    invariants.begin(world)
    var okis := world.runner.catalog.filter(
        func(mission: Mission) -> bool: return mission.giver == "oki" and not mission.story
    )
    quieten(world, [oki])
    if quick:
        world.runner.catalog = okis
        world.runner.closed = false
    var dt := QUICK_DT if quick else DT
    while world.time < LONGEST and finished < 0.0:
        var moved := false
        if offered or world.conversation != null:
            moved = follow_the_arrow(world, dt)
        else:
            world.swimmer.speed = GLIDES
            world.step(dt, 0, world.swimmer.steer_towards(oki.position), false)
        var broken := ""
        if moved:
            invariants = Invariants.new()
            invariants.begin(world)
        else:
            broken = invariants.failure(world, dt, roundi(world.time / dt))
        if broken != "":
            failures += 1
            print("FAIL: oki: " + broken)
            break
        for event: Dictionary in world.take_events():
            match str(event["kind"]):
                "hid":
                    hid = true
                "offer":
                    if str(event["title"]) == "Something shiny for Oki":
                        offered = true
                "mission_done":
                    if str(event["title"]) == "Something shiny for Oki":
                        finished = world.time
    if not offered:
        failures += 1
        print("FAIL: Oki never offered its errand to a dolphin gliding in")
    if finished < 0.0:
        failures += 1
        print("FAIL: Oki's errand was not done in %.0f s" % LONGEST)

    # A dolphin rushing at Oki makes it hide.
    var rush := World.new(data, MissionRunner.load_catalog(), 4)
    rush.begin()
    quieten(rush, [rush.character("oki")])
    var rock := rush.character("oki").position
    rush.swimmer.position = rush.region.to_sea(rock + Vector2(30, 0), 4.0)
    for k in 90:
        var to_rock := rock - rush.swimmer.position
        rush.swimmer.heading = atan2(to_rock.x, to_rock.y)
        rush.swimmer.speed = 1.0
        rush.step(DT, 1 if k % 20 == 0 else 0, 0.0, false)
        for event: Dictionary in rush.take_events():
            if str(event["kind"]) == "hid":
                hid = true
    if not hid or rush.character("oki").hiding <= 0.0:
        failures += 1
        print("FAIL: Oki did not hide from a dolphin rushing in")
    print(
        (
            "Oki: offered %s, errand done at %.0f s, hid %s, %d failures"
            % [offered, finished, hid, failures]
        )
    )
    finish()
