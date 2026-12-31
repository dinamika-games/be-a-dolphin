extends "res://dev/rules/rule_test.gd"

## The sea caves and the rock arches (Caves, Cave, RockArches):
##
## * every cave lies under the cliff, its mouths at sea, clear of the coast;
## * every passage is reachable from the mouth, and what the cave holds can be
##   reached and swum back from on one breath, at a child's pace;
## * Mira dives in when she swims into a mouth, not when she glides past it;
## * a player who follows the arrow of a mission (Caves.approach) from out at sea
##   is soon in the cave, by the camera and by strokes alone, however easily
##   she leaps, at the pace Mira swims at;
## * a player who goes for what the cave holds (but the air) finds it and comes out, never
##   passing through a wall nor getting stuck;
## * a player who stays deep in the cave is turned back in time and comes out;
## * a player who steers anyhow never passes through a wall either, turns
##   back when the breath runs low and comes out before it runs out;
## * Mira swims through every arch, and never through its legs.
##
## Run: $GODOT --headless --path . --script dev/rules/test_caves.gd
##   [-- --shard=<i>/<n>]: shard i of n (from 0) checks every n-th cave from
##   the i-th (the last also the arches) and prints how often its players
##   touched a wall; precommit.py runs the shards side by side and checks the
##   share over them all.

const MiraPace := preload("res://dev/missions/mira_pace.gd")
const DT := 1.0 / 30.0
## ... and in the fast tier.
const QUICK_DT := 1.0 / 15.0
## A child's pace in a cave: the speed (share of the full one) she keeps.
const PACE := 0.45
## Following the arrow from out at sea, she is in the cave within this long
## (the slowest took 33 s on 2026-12-30), at the level of the middle of the story.
const ARROW_SECONDS := 60.0
const ARROW_LEVEL := 13
const TOUCH := 1.3
const TOUCHING_AT_MOST := 0.3

## How often the players who steer anyhow touch a wall (their nose within
## TOUCH of it): the passages are wide enough for a child.
var touching := 0
var frames := 0

var _dt := DT


func _initialize() -> void:
    _dt = QUICK_DT if quick else DT
    # Every check builds a world of its own; the coast of a region (read only
    # once loaded) is loaded once and shared, not for each (13 s for Lošinj).
    Region.reuse = true
    var shard := shard_of_arguments()[0]
    var shards := shard_of_arguments()[1]
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var region := Region.load_region("losinj")
    var caves := Caves.new(region)
    _check(caves.caves.size() >= 3, "only %d caves" % caves.caves.size())
    _check(caves.arches.centres.size() >= 3, "only %d arches" % caves.arches.centres.size())
    # Lošinj's caves, then those of the other regions (the Kornati, Šibenik,
    # ...), the n-th of them all in shard n % shards; each checked by worlds
    # of its own, so the same in any shard. A region is loaded only for a
    # shard with a cave in it.
    var ids := PackedStringArray([Regions.HOME])
    for region_id in Regions.ids():
        if region_id != Regions.HOME:
            ids.append(region_id)
    var n := 0
    for region_id in ids:
        var count := _cave_count(region_id)
        var mine: Array[int] = []
        for k in count:
            if (n + k) % shards == shard:
                mine.append(k)
        n += count
        if mine.is_empty():
            continue
        var other := data if region_id == Regions.HOME else Regions.data(region_id)
        var other_region := Region.load_region(region_id)
        var other_caves := caves if region_id == Regions.HOME else Caves.new(other_region)
        for k in mine:
            var cave := other_caves.caves[k]
            _check_layout(cave, other_region, other_caves.arches)
            _check_entering(other, cave)
            _check_arrow(other, cave)
            _check_exploring(other, cave)
            _check_lingering(other, cave)
            for j in 2 if quick else 4:
                _check_anyhow(other, cave, 100 + j)
    if shard == shards - 1:
        _check_arches(data)
    # (precommit.py sums this line over the shards.)
    print("  steering anyhow, touching a wall in %d of %d frames" % [touching, frames])
    if shards == 1:
        var share := float(touching) / maxf(1.0, float(frames))
        print("  steering anyhow, touching a wall %.0f %% of the time" % (share * 100.0))
        _check(share < TOUCHING_AT_MOST, "the players touch the walls too often")
    print(
        (
            "caves: %d caves, %d arches, %d failures"
            % [caves.caves.size(), caves.arches.centres.size(), failures]
        )
    )
    finish()


func _world(data: RegionData, seed_value: int) -> World:
    var world := World.new(data, [], seed_value)
    quieten(world)
    return world


## How many caves the region has, as Caves lists them (without loading it).
func _cave_count(region_id: String) -> int:
    var folder := (Caves.DIRECTORY % region_id) + "/caves"
    if not DirAccess.dir_exists_absolute(folder):
        return 0
    var count := 0
    for file in DirAccess.get_files_at(folder):
        if file.trim_suffix(".remap").ends_with(".tres"):
            count += 1
    return count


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
    # From between two linked nodes: to each end straight, and on by the links.
    for k in range(0, cave.data.links.size(), 2):
        var a := cave.data.links[k]
        var b := cave.data.links[k + 1]
        var middle := cave.nodes[a].lerp(cave.nodes[b], 0.5)
        var from := cave.distances_from(middle)
        for j in cave.nodes.size():
            for n in cave.neighbours[j].size():
                _check(
                    from[cave.neighbours[j][n]] <= from[j] + cave.lengths[j][n] + 0.01,
                    "%s: a longer way than need be to the node %d" % [cave.id, j]
                )
    # What it holds, and back out, on one breath at a child's pace.
    var lasts := Caves.BREATH * Caves.SPEED * Swimmer.pace_at(PACE) * Swimmer.TOP_SPEED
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
    var world := _world(data, 3)
    var mouth := cave.nodes[cave.data.mouths[0]]
    var out := cave.outward[0]
    world.swimmer.position = world.region.to_sea(mouth + out * 22.0, 2.0)
    world.swimmer.heading = atan2(-out.x, -out.y)
    world.experience.level = cave.data.level
    var t := 0.0
    while world.caves.inside == null and t < 20.0:
        var bank := world.swimmer.steer_towards(mouth)
        world.step(_dt, 1 if world.swimmer.since_kick > 2.0 else 0, bank, false)
        t += _dt
    _check(world.caves.inside == cave_of(world, cave.id), "%s: she does not dive in" % cave.id)

    # Gliding past the mouth along the coast, she does not dive in there.
    # (Into another mouth she may: the second mouth of the Blue Cave lies
    # where she starts, and a stroke there is a dive.)
    var past := _world(data, 4)
    past.experience.level = cave.data.level
    var along := Vector2(out.y, -out.x)
    past.swimmer.position = past.region.to_sea(mouth - along * 30.0, 2.0)
    var dived_here := false
    for k in int(12.0 / _dt):
        var aim := mouth + along * 40.0
        var outside := past.caves.inside == null
        past.step(
            _dt, 1 if past.swimmer.since_kick > 3.0 else 0, past.swimmer.steer_towards(aim), false
        )
        if outside and past.caves.inside != null:
            dived_here = dived_here or past.swimmer.position.distance_to(mouth) < 0.5
    _check(not dived_here, "%s: she dives in gliding past" % cave.id)


## A player follows the arrow of a cave's mission from out at sea (only the
## caves and the swimmer step, so this takes seconds): with the camera (an even
## effort, a stroke now and then, no leap by a stroke), and with the strokes of
## a player at the keys by the mouth (Caves.would_dive), with a leap as it is at
## first and as it is with three steps of it picked. A stroke every second by the
## mouth, whichever way she faced; since the strokes tell the effort, that was
## full speed, and she circled there too fast to turn in.
func _check_arrow(data: RegionData, cave: Cave) -> void:
    var world := _world(data, 6)
    var own := world.caves.cave(cave.id)
    var mouth := own.nodes[own.data.mouths[0]]
    var out := own.outward[0]
    world.experience.level = maxi(ARROW_LEVEL, own.data.level)
    world.caves.call_to(own.id, "")
    # (In the fast tier, only from near on one side; and two players steer anyhow, not four.)
    var outs: Array[float] = [38.0]
    var angles: Array[float] = [50.0]
    if not quick:
        outs = [120.0, 38.0]
        angles = [0.0, -50.0, 50.0]
    for with_camera: bool in [true, false]:
        for picks: int in [0, 3]:
            for angle: float in angles:
                for from: float in outs:
                    var mira := Swimmer.new()
                    world.swimmer = mira
                    world.caves.inside = null
                    world.caves._left_at = Vector2.INF
                    mira.position = world.region.to_sea(
                        mouth + out.rotated(deg_to_rad(angle)) * from, 6.0
                    )
                    var to := mouth - mira.position
                    mira.heading = atan2(to.x, to.y)
                    mira.leaps_when_fast = not with_camera
                    var who := "camera" if with_camera else "strokes"
                    _check(
                        _follow_arrow(world, own, with_camera, picks) < ARROW_SECONDS,
                        (
                            "%s: not in after %.0f s from %.0f m, %.0f degrees (%s, %d leap steps)"
                            % [own.id, ARROW_SECONDS, from, angle, who, picks]
                        )
                    )


## The seconds until she is in the cave (ARROW_SECONDS: not in time).
func _follow_arrow(world: World, cave: Cave, with_camera: bool, picks: int) -> float:
    var mira := world.swimmer
    var region := world.region
    var t := 0.0
    while t < ARROW_SECONDS:
        mira.speed_scale = world.experience.speed_scale()
        mira.agility = world.experience.agility()
        mira.leap_scale = 1.0 + Experience.LEAP_PER_STEP * picks
        var aim := world.caves.approach(world, cave.id, "")
        if not region.clear_line(mira.position, aim, 4.0):
            aim = region.way(mira.position, aim)[0]
        var stroke := false
        if with_camera:
            mira.effort = PACE
            stroke = mira.since_kick > 4.0
        elif world.caves.would_dive(world):
            stroke = mira.since_kick > 1.0
        else:
            var by_mouth := world.caves.calling_mouth(world, Caves.STROKE_NEAR) != Vector2.INF
            stroke = (
                mira.speed < float(MiraPace.SLOWER_THAN["typical"])
                and mira.since_kick > float(MiraPace.NOT_SOONER["typical"])
                and not (by_mouth and mira.would_leap())
            )
        world.caves.step(world, _dt, 1 if stroke else 0)
        if world.caves.inside != null:
            break
        if stroke:
            mira.kick()
        mira.step(_dt, world.caves.walls(), mira.steer_towards(aim), false)
        t += _dt
    return t


## A player who goes for what the cave holds finds all of
## it and comes out.
func _check_exploring(data: RegionData, cave: Cave) -> void:
    var world := _world(data, 5)
    world.caves.enter(world, cave.id)
    var inside := world.caves.inside
    var t := 0.0
    var kick_wait := 0.0
    while world.caves.inside != null and t < 240.0:
        _check_walls(world, inside, "exploring")
        var bank := world.swimmer.steer_towards(world.caves.aim(world))
        kick_wait -= _dt
        var kick := 0
        if world.swimmer.speed < PACE and kick_wait <= 0.0:
            kick = 1
            kick_wait = 1.6
        world.step(_dt, kick, bank, false)
        t += _dt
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
## and comes out before her breath runs out, or to a pocket of air on the way
## (the bear cave), where she breathes and may swim in again.
func _check_lingering(data: RegionData, cave: Cave) -> void:
    var world := _world(data, 9)
    world.experience.level = cave.data.level
    world.caves.enter(world, cave.id)
    var far := cave.distances_from(cave.nodes[cave.data.mouths[0]])
    var deepest := 0
    for k in cave.nodes.size():
        if not Array(cave.data.mouths).has(k) and far[k] > far[deepest]:
            deepest = k
    if quick:
        # (Two thirds of the breath spent already.)
        world.caves.breath = 0.35
    var t := 0.0
    var turned_back := false
    var breathed := false
    var least_breath := 1.0
    while world.caves.inside != null and not breathed and t < 300.0:
        _check_walls(world, world.caves.inside, "lingering")
        var kick := 1 if world.swimmer.speed < 0.2 and world.swimmer.since_kick > 3.0 else 0
        world.step(_dt, kick, world.swimmer.steer_towards(cave.nodes[deepest]), false)
        breathed = turned_back and world.caves.inside != null and world.caves.breath > 0.99
        turned_back = turned_back or world.caves.turning_back
        if world.caves.inside != null:
            least_breath = minf(least_breath, world.caves.breath)
        t += _dt
    _check(turned_back, "%s: the lingerer is not turned back" % cave.id)
    _check(
        world.caves.inside == null or breathed,
        "%s: the lingerer comes neither out nor to air" % cave.id
    )
    _check(least_breath > 0.0, "%s: the lingerer runs out of breath" % cave.id)
    print("  %s lingering: out after %.0f s, least breath %.2f" % [cave.id, t, least_breath])


## A player who steers anyhow: never through a wall, never stuck; out before
## the breath runs out.
func _check_anyhow(data: RegionData, cave: Cave, seed_value: int) -> void:
    var world := _world(data, seed_value)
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
        kick_wait -= _dt
        var kick := 0
        if kick_wait <= 0.0:
            kick = 1
            kick_wait = rng.randf_range(1.5, 6.0)
        world.step(_dt, kick, bank, false)
        turned_back = turned_back or world.caves.turning_back
        if world.caves.inside != null:
            least_breath = minf(least_breath, world.caves.breath)
        t += _dt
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
    var world := _world(data, 11)
    # The boats keep to their ways; one that happens to pass the arch would
    # run into her (the boats are tested in test_boats).
    for creature in world.creatures:
        if creature.kind == "boat":
            creature.present = false
    # Nor a weever lying in the sand of an arch's way through, which stings
    # her and sends her to the vet (the weevers are tested in test_weever).
    world.drifters.clear_weevers_near(world.region, Array(world.caves.arches.centres), 40.0)
    var arches := world.caves.arches
    # (In the fast tier, every third arch, from nearer.)
    var off := 14.0 if quick else 30.0
    for k in range(0, arches.centres.size(), 3 if quick else 1):
        var centre := arches.centres[k]
        var through := arches.throughs[k]
        for side: float in [1.0, -1.0]:
            var start := centre - through * side * off
            var goal := centre + through * side * off
            var passed := _swim(world, start, goal, 0.0)
            _check(passed, "arch %d: she does not swim through (side %d)" % [k, side])
        var across := Vector2(through.y, -through.x)
        for leg: Vector2 in [arches.legs[k * 2], arches.legs[k * 2 + 1]]:
            _swim(
                world, leg - through * (off - 5.0) + across * 0.3, leg + through * (off - 5.0), 0.0
            )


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
        kick_wait -= _dt
        var kick := 0
        if kick_wait <= 0.0:
            kick = 1
            kick_wait = 2.0
        world.step(_dt, kick, swimmer.steer_towards(goal) + bank_bias, false)
        if world.caves.arches.leg_distance(swimmer.position) < 0.0:
            _check(false, "she swims into an arch's leg at %s" % swimmer.position)
            return false
        reached = swimmer.position.distance_to(goal) < 6.0
        t += _dt
    return reached


func cave_of(world: World, id: String) -> Cave:
    return world.caves.cave(id)


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)
        print("FAIL: " + message)
