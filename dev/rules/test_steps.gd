extends "res://dev/rules/rule_test.gd"

## The steps of the missions after chapter 1 (MISSIONS.md, "New step types and
## fields"), each in a mission of its own: a rescue of a
## child to a boat and of a young vulture to a shore (RescueStep), leaps near
## a place (LeapStep), a ride on a ferry's bow wave (BowRideStep, never hit by
## it), and things only counted, not taken (CollectStep.take: the seahorses
## and the pen shells of the meadow stay, things laid to be counted go when
## the step ends), and the yellow duck found and brought to its sailing boat
## (a thing of a mission with a model, ThingModels.MISSION_THINGS): run with
## `godot --headless --path . --script dev/rules/test_steps.gd`.
## Nobody swims the ways: Mira is put where the arrow points (follow_the_arrow),
## and the rules of the steps do the rest. In the fast tier (`quick`), with
## nobody else in the sea.

const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 15.0
## ... and in the fast tier.
const QUICK_DT := 0.1
const LONGEST := 900.0

var _dt := DT


func _initialize() -> void:
    _dt = QUICK_DT if quick else DT
    var data: RegionData = load("res://data/regions/losinj/region.tres")

    var child := RescueStep.new()
    child.who = "child"
    child.place = "south_cape"
    child.spread = 60.0
    child.to_character = "fishing_boat"
    child.count = 2
    var world := _play(data, "rescue", [child])
    _check(
        int(world.counters.get("rescues", 0)) == 2,
        "%d rescues, not 2" % world.counters.get("rescues", 0)
    )
    _check(
        not world.creatures.any(func(c: Creature) -> bool: return c.kind == "person"),
        "a rescued child is still in the water"
    )

    var vulture := RescueStep.new()
    vulture.who = "vulture"
    vulture.place = "south_cape"
    vulture.spread = 80.0
    vulture.to_place = "krivica"
    _play(data, "vulture", [vulture])

    var leap := LeapStep.new()
    leap.place = "veli_losinj_out"
    leap.count = 3
    world = _play(data, "leap", [leap])
    _check(world.swimmer.leaps >= 3, "%d leaps" % world.swimmer.leaps)

    var ride := BowRideStep.new()
    ride.boat = "ferry_06"
    ride.seconds = 12.0
    world = _play(data, "bow ride", [ride], "ferry_06")
    _check(
        int(world.counters.get("boat_hits", 0)) == 0, "the ferry ran into Mira while she rode it"
    )
    _check(not world.character("ferry_06").has_meta("bow_ridden"), "the ferry stays ridden")

    var seahorses := CollectStep.new()
    seahorses.thing = "seahorse"
    seahorses.take = false
    seahorses.place = "cikat"
    seahorses.count = 3
    seahorses.spread = 40.0
    var shell := CollectStep.new()
    shell.thing = "pen_shell"
    shell.take = false
    shell.place = "cikat"
    shell.count = 1
    shell.spread = 50.0
    var buoys := CollectStep.new()
    buoys.thing = "buoy"
    buoys.take = false
    buoys.place = "krivica"
    buoys.count = 2
    buoys.spread = 30.0
    world = _play(data, "count", [seahorses, shell, buoys])
    _check(
        (
            world.drifters.seahorses.size()
            == int(data.seahorses["cikat"]) + int(data.seahorses["ilovik_meadow"])
        ),
        "a seahorse was taken"
    )
    _check(
        not world.things.any(func(t: Thing) -> bool: return t.stays),
        "the things to count are left in the sea"
    )

    var duck: Mission = load("res://data/missions/errand_the_yellow_duck.tres")
    world = _play(data, "duck", duck.steps)
    _check(world.picked("toy_duck") == 1, "%d ducks found, not 1" % world.picked("toy_duck"))

    print("steps: %d failures" % failures)
    finish()


## An errand of these steps, from Veli Lošinj (or from beside
## somebody); every story is told and no other errand is offered.
func _play(data: RegionData, name: String, steps: Array[MissionStep], beside: String = "") -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 11)
    world.begin()
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
        else:
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    world.reputation.points = Reputation.STARTS[4]
    # As fast as she is by then: at level 1 she hardly catches up with a ferry,
    # which no mission asks of her so early.
    while world.experience.level < 4:
        world.experience.add(20)
    # No child falls off a sailing boat by itself meanwhile.
    world.boats.next_rescue = 1.0e9
    if beside != "":
        var who := world.character(beside)
        world.swimmer.position = world.region.to_sea(
            who.position + Vector2(-who.forward().y, who.forward().x) * 40.0, 6.0
        )
    # (The boats the steps are about.)
    var boats: Array[Creature] = []
    for id: String in ["fishing_boat", "ferry_06", "sailing_3"]:
        boats.append(world.character(id))
    quieten(world, boats)
    var mission := Mission.new()
    mission.id = "test_" + name
    mission.title = name
    mission.story = false
    mission.steps = steps
    world.runner.catalog.append(mission)
    world.runner.accept(mission, world)
    var invariants := Invariants.new()
    invariants.begin(world)
    while world.time < LONGEST and not world.runner.is_done(mission.id):
        var moved := follow_the_arrow(world, _dt)
        var broken := ""
        if moved:
            invariants = Invariants.new()
            invariants.begin(world)
        else:
            broken = invariants.failure(world, _dt, roundi(world.time / _dt))
        if broken != "":
            _check(false, name + ": " + broken)
            break
        world.take_events()
    _check(
        world.runner.is_done(mission.id),
        "%s: not done in %d s: %s" % [name, LONGEST, world.runner.objectives(world)]
    )
    print("  %-10s %4.0f s, %d supermans" % [name, world.time, world.swimmer.supermans])
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
