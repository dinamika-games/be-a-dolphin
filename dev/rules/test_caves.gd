extends SceneTree

## The sea caves and the rock arches (Caves, Cave, RockArches):
##
## * every cave lies under the cliff, its mouths at sea, clear of the coast;
## * every passage is reachable from the mouth, and what the cave holds can be
##   reached and swum back from on one breath, at a child's pace;
## * Mira dives in when she swims into a mouth, not when she glides past it;
## * a player who goes for what the cave holds (but the air) finds it and comes out, never
##   passing through a wall nor getting stuck;
## * a player who stays deep in the cave is turned back in time and comes out;
## * a player who steers anyhow never passes through a wall either, turns
##   back when the breath runs low and comes out before it runs out;
## * Mira swims through every arch, and never through its legs.
##
## Run: $GODOT --headless --path . --script dev/rules/test_caves.gd

const DT := 1.0 / 30.0
## A child's pace in a cave: the speed (share of the full one) she keeps.
const PACE := 0.45
const TOUCH := 1.3
const TOUCHING_AT_MOST := 0.3

var failures := 0
## How often the players who steer anyhow touch a wall (their nose within
## TOUCH of it): the passages are wide enough for a child.
var touching := 0
var frames := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var region := Region.load_region("losinj")
    var caves := Caves.new(region)
    _check(caves.caves.size() >= 3, "only %d caves" % caves.caves.size())
    _check(caves.arches.centres.size() >= 3, "only %d arches" % caves.arches.centres.size())
    for cave in caves.caves:
        _check_layout(cave, region, caves.arches)
    for cave in caves.caves:
        _check_entering(data, cave)
        _check_exploring(data, cave)
        _check_lingering(data, cave)
        for k in 4:
            _check_anyhow(data, cave, 100 + k)
    _check_arches(data)
    # The caves of the other regions (the Kornati, Šibenik), as Lošinj's.
    for region_id in Regions.ids():
        if region_id == Regions.HOME:
            continue
        var other := Regions.data(region_id)
        var other_region := Region.load_region(region_id)
        var other_caves := Caves.new(other_region)
        for cave in other_caves.caves:
            _check_layout(cave, other_region, other_caves.arches)
            _check_entering(other, cave)
            _check_exploring(other, cave)
            _check_lingering(other, cave)
            for k in 4:
                _check_anyhow(other, cave, 100 + k)
    var share := float(touching) / maxf(1.0, float(frames))
    print("  steering anyhow, touching a wall %.0f %% of the time" % (share * 100.0))
    _check(share < TOUCHING_AT_MOST, "the players touch the walls too often")
    print(
        (
            "caves: %d caves, %d arches, %d failures"
            % [caves.caves.size(), caves.arches.centres.size(), failures]
        )
    )
    quit(1 if failures > 0 else 0)


func _check_layout(cave: Cave, region: Region, arches: RockArches) -> void:
    var mouths := Array(cave.data.mouths)
    for k in cave.nodes.size():
        var at := cave.nodes[k]
        if mouths.has(k):
            _check(
                not region.is_land(at) and region.coast_distance(at) >= 3.0,
                "%s: the mouth %d is not clear at sea" % [cave.id, k]
            )
            _check(arches.leg_distance(at) > 6.0, "%s: an arch at the mouth %d" % [cave.id, k])
        else:
            _check(region.is_land(at), "%s: the node %d is not under the land" % [cave.id, k])
        _check(cave.signed(at) < -2.0, "%s: the node %d is not in a passage" % [cave.id, k])
    var far := cave.distances_from(cave.nodes[cave.data.mouths[0]])
    for k in cave.nodes.size():
        _check(far[k] < INF, "%s: the node %d cannot be reached" % [cave.id, k])
    # What it holds, and back out, on one breath at a child's pace.
    var lasts := Caves.BREATH * Caves.SPEED * PACE * Swimmer.TOP_SPEED
    for j in cave.data.find_nodes.size():
        var node := cave.data.find_nodes[j]
        var there := far[node]
        if cave.data.find_kinds[j] != "through":
            there *= 2.0
        _check(
            there < lasts * 0.8,
            (
                "%s: the %s is %.0f m away and back; a breath lasts %.0f m"
                % [cave.id, cave.data.find_kinds[j], there, lasts]
            )
        )


## Swimming at the mouth, she dives in.
func _check_entering(data: RegionData, cave: Cave) -> void:
    var world := World.new(data, [], 3)
    var mouth := cave.nodes[cave.data.mouths[0]]
    var out := cave.outward[0]
    world.swimmer.position = world.region.to_sea(mouth + out * 22.0, 2.0)
    world.swimmer.heading = atan2(-out.x, -out.y)
    world.experience.level = cave.data.level
    var t := 0.0
    while world.caves.inside == null and t < 20.0:
        var bank := world.swimmer.steer_towards(mouth)
        world.step(DT, 1 if world.swimmer.since_kick > 2.0 else 0, bank, false)
        t += DT
    _check(world.caves.inside == cave_of(world, cave.id), "%s: she does not dive in" % cave.id)

    # Gliding past the mouth along the coast, she does not.
    var past := World.new(data, [], 4)
    past.experience.level = cave.data.level
    var along := Vector2(out.y, -out.x)
    past.swimmer.position = past.region.to_sea(mouth - along * 30.0, 2.0)
    for k in 30 * 12:
        var aim := mouth + along * 40.0
        past.step(
            DT, 1 if past.swimmer.since_kick > 3.0 else 0, past.swimmer.steer_towards(aim), false
        )
    _check(past.caves.inside == null, "%s: she dives in gliding past" % cave.id)


## A player who goes for what the cave holds (as the bot does) finds all of
## it and comes out.
func _check_exploring(data: RegionData, cave: Cave) -> void:
    var world := World.new(data, [], 5)
    world.caves.enter(world, cave.id)
    var inside := world.caves.inside
    var t := 0.0
    var kick_wait := 0.0
    while world.caves.inside != null and t < 240.0:
        _check_walls(world, inside, "exploring")
        var bank := world.swimmer.steer_towards(world.caves.aim(world))
        kick_wait -= DT
        var kick := 0
        if world.swimmer.speed < PACE and kick_wait <= 0.0:
            kick = 1
            kick_wait = 1.6
        world.step(DT, kick, bank, false)
        t += DT
    _check(world.caves.inside == null, "%s: the explorer does not come out" % cave.id)
    for j in cave.data.find_nodes.size():
        var kind := cave.data.find_kinds[j]
        if kind == "air":  # Only for breath, on the way or not.
            continue
        _check(
            world.counters.has("cave:%s:%s" % [cave.id, kind]),
            "%s: the explorer did not find the %s" % [cave.id, kind]
        )
    print("  %s: explored in %.0f s" % [cave.id, t])


## A player who stays at the far end of the cave: she turns back by herself
## and comes out before her breath runs out.
func _check_lingering(data: RegionData, cave: Cave) -> void:
    var world := World.new(data, [], 9)
    world.experience.level = cave.data.level
    world.caves.enter(world, cave.id)
    var far := cave.distances_from(cave.nodes[cave.data.mouths[0]])
    var deepest := 0
    for k in cave.nodes.size():
        if not Array(cave.data.mouths).has(k) and far[k] > far[deepest]:
            deepest = k
    var t := 0.0
    var turned_back := false
    var least_breath := 1.0
    while world.caves.inside != null and t < 300.0:
        _check_walls(world, world.caves.inside, "lingering")
        var kick := 1 if world.swimmer.speed < 0.2 and world.swimmer.since_kick > 3.0 else 0
        world.step(DT, kick, world.swimmer.steer_towards(cave.nodes[deepest]), false)
        turned_back = turned_back or world.caves.turning_back
        if world.caves.inside != null:
            least_breath = minf(least_breath, world.caves.breath)
        t += DT
    _check(turned_back, "%s: the lingerer is not turned back" % cave.id)
    _check(world.caves.inside == null, "%s: the lingerer does not come out" % cave.id)
    _check(least_breath > 0.0, "%s: the lingerer runs out of breath" % cave.id)
    print("  %s lingering: out after %.0f s, least breath %.2f" % [cave.id, t, least_breath])


## A player who steers anyhow: never through a wall, never stuck; out before
## the breath runs out.
func _check_anyhow(data: RegionData, cave: Cave, seed_value: int) -> void:
    var world := World.new(data, [], seed_value)
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value
    world.experience.level = cave.data.level
    world.caves.enter(world, cave.id)
    var inside := world.caves.inside
    var bank := 0.0
    var t := 0.0
    var kick_wait := 0.0
    var turned_back := false
    var least_breath := 1.0
    while world.caves.inside != null and t < 300.0:
        _check_walls(world, inside, "anyhow %d" % seed_value)
        frames += 1
        if inside.signed(world.swimmer.position + world.swimmer.forward() * Swimmer.NOSE) > -TOUCH:
            touching += 1
        bank = clampf(bank + rng.randf_range(-0.25, 0.25), -1.0, 1.0)
        kick_wait -= DT
        var kick := 0
        if kick_wait <= 0.0:
            kick = 1
            kick_wait = rng.randf_range(1.5, 6.0)
        world.step(DT, kick, bank, false)
        turned_back = turned_back or world.caves.turning_back
        if world.caves.inside != null:
            least_breath = minf(least_breath, world.caves.breath)
        t += DT
    _check(world.caves.inside == null, "%s: anyhow %d is still in the cave" % [cave.id, seed_value])
    _check(least_breath > 0.0, "%s: anyhow %d ran out of breath" % [cave.id, seed_value])
    _check(
        not world.region.is_land(world.swimmer.position),
        "%s: anyhow %d came out on the land" % [cave.id, seed_value]
    )
    print(
        (
            "  %s anyhow %d: out after %.0f s, turned back %s, least breath %.2f"
            % [cave.id, seed_value, t, turned_back, least_breath]
        )
    )


func _check_walls(world: World, cave: Cave, what: String) -> void:
    var swimmer := world.swimmer
    var at := swimmer.position
    var nose := at + swimmer.forward() * Swimmer.NOSE
    if cave.signed(at) > 0.0 or cave.signed(nose) > 0.0:
        _check(false, "%s %s: in the rock at %s" % [cave.id, what, at])


## Swimming at an arch along its way through, she passes under it; swimming
## at a leg, she slides round it.
func _check_arches(data: RegionData) -> void:
    var world := World.new(data, [], 11)
    # The boats keep to their ways; one that happens to pass the arch would
    # run into her (the boats are tested in test_boats).
    for creature in world.creatures:
        if creature.kind == "boat":
            creature.present = false
    # Nor a weever lying in the sand of an arch's way through, which stings
    # her and sends her to the vet (the weevers are tested in test_weever).
    world.drifters.clear_weevers_near(world.region, Array(world.caves.arches.centres), 40.0)
    var arches := world.caves.arches
    for k in arches.centres.size():
        var centre := arches.centres[k]
        var through := arches.throughs[k]
        for side: float in [1.0, -1.0]:
            var start := centre - through * side * 30.0
            var goal := centre + through * side * 30.0
            var passed := _swim(world, start, goal, 0.0)
            _check(passed, "arch %d: she does not swim through (side %d)" % [k, side])
        var across := Vector2(through.y, -through.x)
        for leg: Vector2 in [arches.legs[k * 2], arches.legs[k * 2 + 1]]:
            _swim(world, leg - through * 25.0 + across * 0.3, leg + through * 25.0, 0.0)


## Swims from `start` towards `goal` for 20 s, checking the legs; whether she
## came within 6 m of the goal.
func _swim(world: World, start: Vector2, goal: Vector2, bank_bias: float) -> bool:
    var swimmer := world.swimmer
    swimmer.position = start
    var to := goal - start
    swimmer.heading = atan2(to.x, to.y)
    swimmer.speed = 0.0
    swimmer.boost = 0.0
    var t := 0.0
    var kick_wait := 0.0
    var reached := false
    while t < 20.0 and not reached:
        kick_wait -= DT
        var kick := 0
        if kick_wait <= 0.0:
            kick = 1
            kick_wait = 2.0
        world.step(DT, kick, swimmer.steer_towards(goal) + bank_bias, false)
        if world.caves.arches.leg_distance(swimmer.position) < 0.0:
            _check(false, "she swims into an arch's leg at %s" % swimmer.position)
            return false
        reached = swimmer.position.distance_to(goal) < 6.0
        t += DT
    return reached


func cave_of(world: World, id: String) -> Cave:
    return world.caves.cave(id)


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
        print("FAIL: " + message)
