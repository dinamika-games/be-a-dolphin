extends "res://dev/rules/rule_test.gd"

## The invariants every rule test checks at each step
## (dev/rules/invariants.gd), tested themselves:
##
## * Random play (strokes, banks and holds at random) in every region
##   breaks none of them: they flag no rule that holds.
## * Each, broken on purpose (a mutation of the world between two steps:
##   Mira put ashore, experience taken away, a mission undone, ...), is
##   flagged, by its own name: they would flag the rule that broke.
##
## In the fast tier (`quick`), two seconds of random play in every region, and the
## mutations in the smallest sea after a few steps.
##
## Run with `godot --headless --path . --script dev/rules/test_invariants.gd
## -- [--seconds=240]`.

const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 15.0
## Each mutation, by the invariant it must break.
const MUTATIONS: Array[String] = [
    "Mira ashore",
    "Mira jumped",
    "Mira's position is not a number",
    "Mira's speed outside 0 to 1.5",
    "Mira outside the region",
    "fullness outside 0 to 1",
    "hunger drained faster than she can swim",
    "experience fell",
    "the level fell",
    "experience past its level, not counted up",
    "reputation below its floor",
    "the reputation's floor fell",
    "a mission done is not done any more",
    "a counter fell",
    "something found is lost again",
    "the world's time did not go on by the step",
    "a creature in the world twice",
    "a creature in the land",
    "a creature is not anywhere",
    "a creature too fast",
    "a reward of nothing",
    "a mission done without a reward",
    "a counter below zero",
    "fleeing longer than she may",
    "an offer of a mission done",
]

var _catalog: Array[Mission] = []


func _initialize() -> void:
    var seconds := 2.0 if quick else 240.0
    for arg in arguments:
        if arg.begins_with("--seconds="):
            seconds = float(arg.trim_prefix("--seconds="))
    _catalog = MissionRunner.load_catalog()
    var started := Time.get_ticks_msec()
    for region_id in Regions.ids():
        _random_play(region_id, int(seconds / DT))
    _mutations()
    _taken_events()
    print("in %.0f s" % ((Time.get_ticks_msec() - started) / 1000.0))
    if failures == 0:
        print("PASS test_invariants")
    finish()


func _world(region_id: String, seed_value: int) -> World:
    var world := World.new(Regions.data(region_id), _catalog, seed_value)
    world.begin()
    return world


## Random strokes, banks and holds, a second each: no invariant breaks.
func _random_play(region_id: String, steps: int) -> void:
    var world := _world(region_id, 3)
    var rng := RandomNumberGenerator.new()
    rng.seed = 17
    var invariants := Invariants.new()
    invariants.begin(world)
    var bank := 0.0
    var holding := false
    for n in steps:
        var strokes := 0
        if n % 15 == 0:
            bank = rng.randf_range(-1.0, 1.0)
            holding = rng.randf() < 0.2
            strokes = 1 if rng.randf() < 0.5 else 0
        world.step(DT, strokes, bank, holding)
        world.take_events()
        var broken := invariants.failure(world, DT, n)
        if broken != "":
            _fail("%s, random play: %s" % [region_id, broken])
            return
    print("  %-10s %.0f s of random play held every invariant" % [region_id, steps * DT])


## A step of the world, then a mutation that breaks one rule on purpose: the
## invariant it is named by must be among those the check reports.
func _mutations() -> void:
    var flagged := 0
    for expected in MUTATIONS:
        var world := _world("korcula" if quick else Regions.HOME, 5)
        # A mission done, something found, a counter: there to be lost.
        world.runner.done[_catalog[0].id] = 1
        world.found["test"] = true
        world.counters["strokes_test"] = 3
        # (begin() offered the first story, just marked done: not to be heard.)
        world.talk.queue.clear()
        world.conversation = null
        for n in 5 if quick else 30:
            world.step(DT, 1 if n == 0 else 0, 0.0, false)
        var invariants := Invariants.new()
        invariants.begin(world)
        world.step(DT, 0, 0.0, false)
        if not invariants.check(world, DT, 0).is_empty():
            _fail("%s: the world broke an invariant before the mutation" % expected)
            continue
        world.step(DT, 0, 0.0, false)
        _mutate(world, expected)
        var names: Array[String] = []
        for broken in invariants.check(world, DT, 1):
            names.append(broken.invariant)
        if names.has(expected):
            flagged += 1
        else:
            _fail("not flagged: %s (flagged instead: %s)" % [expected, ", ".join(names)])
    print("  %d of %d invariants broken on purpose were flagged" % [flagged, MUTATIONS.size()])


## Breaks the rule `invariant` names, between two steps.
func _mutate(world: World, invariant: String) -> void:
    var swimmer := world.swimmer
    match invariant:
        "Mira ashore":
            swimmer.position = _land(world)
        "Mira jumped":
            swimmer.position = world.region.to_sea(swimmer.position + Vector2(60, 0), 4.0)
        "Mira's position is not a number":
            swimmer.position.x = NAN
        "Mira's speed outside 0 to 1.5":
            swimmer.speed = 2.0
        "Mira outside the region":
            swimmer.position = world.region.half_size * 1.5
        "fullness outside 0 to 1":
            world.hunger.full = 1.2
        "hunger drained faster than she can swim":
            world.hunger.full -= 0.1
        "experience fell":
            world.experience.points = -1 if world.experience.points == 0 else 0
        "the level fell":
            world.experience.level = 0
        "experience past its level, not counted up":
            world.experience.points = Experience.needed(world.experience.level)
        "reputation below its floor":
            world.reputation.points = -5
        "the reputation's floor fell":
            world.reputation.floor_step = 0
        "a mission done is not done any more":
            world.runner.done.clear()
        "a counter fell":
            world.counters["strokes_test"] = 0
        "something found is lost again":
            world.found.clear()
        "the world's time did not go on by the step":
            world.time += 5.0
        "a creature in the world twice":
            world.creatures.append(world.creatures[0])
        "a creature in the land":
            _first_dolphin(world).position = _land(world)
        "a creature is not anywhere":
            world.creatures[0].position.y = INF
        "a creature too fast":
            world.creatures[0].speed = 500.0
        "a reward of nothing":
            world.event("xp", {"amount": 0, "why": "test"})
        "a mission done without a reward":
            world.event("mission_done", {"title": "test", "story": false})
        "a counter below zero":
            world.counters["test"] = -1
        "fleeing longer than she may":
            world.phase = World.Phase.FLEE
            world.flee_time = World.FLEE_LONGEST + 30.0
        "an offer of a mission done":
            world.talk.offer(world, _catalog[0])
        _:
            push_error("no mutation for %s" % invariant)


## A point of land well in from a coast (`coast_distance` is exact only
## within Region.NEAR_COAST: there, at its least).
func _land(world: World) -> Vector2:
    for ring in world.region.islands:
        var centre := Vector2.ZERO
        for point in ring:
            centre += point
        centre /= ring.size()
        for share: float in [0.1, 0.2, 0.4]:
            for k in range(0, ring.size(), maxi(1, ring.size() / 16)):
                var inward := ring[k].lerp(centre, share)
                if (
                    world.region.is_land(inward)
                    and world.region.coast_distance(inward) <= -Region.NEAR_COAST + 0.5
                ):
                    return inward
    push_error("no land well in from a coast")
    return Vector2.ZERO


func _first_dolphin(world: World) -> Creature:
    for creature in world.creatures:
        if creature.kind == "dolphin" and creature.present:
            return creature
    return world.creatures[0]


func _fail(message: String) -> void:
    failures += 1
    print("FAIL: " + message)


## A reward is seen although the events of the step before were taken
## meanwhile, and were as many as those before the end of the mission.
func _taken_events() -> void:
    var world := _world("losinj", 1)
    var invariants := Invariants.new()
    invariants.begin(world)
    world.event("whistle")
    world.event("whistle")
    world.step(DT, 0, 0.0, false)
    invariants.failure(world, DT, 1)
    var before := world.take_events().size()
    world.step(DT, 0, 0.0, false)
    world.take_events()
    world.event("xp", {"amount": 5, "why": "a test"})
    for k in before:
        world.event("whistle")
    world.event("mission_done", {"title": "a test", "story": false, "group": ""})
    var broken := invariants.failure(world, DT, 2)
    if broken.contains("without a reward"):
        failures += 1
        print("FAIL: a reward went unseen: %s" % broken)
