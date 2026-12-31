extends "res://dev/rules/rule_test.gd"

## The sharks and the tag at every place a mission sends Mira to guard or to
## play tag (GuardStep, TagStep), each played against the rule alone: no
## mission, a scripted Mira of a few lines in the real region. In
## seconds, it shows what the static checker (dev/missions/check_missions.gd)
## cannot: that the rules play out there.
##
## * Guard: a shark is sent to the place (Sharks.send); Mira swims to its
##   flank and lunges when beside it. Every shark must be chased off in time
##   (a bite costs time: the time allowed grows with the first two), and must
##   not grind along the coast for long.
## * Tag: the rivals of the step play with her at the place (TagGame); she
##   chases the nearest when she is it, and flees when not. She must tag at
##   least once (a reward always: MISSIONS.md), and no rival may sit on the
##   coast for long.
## * The chase: a dolphin who is it catches a Mira who swims away, slow or
##   fast, but not before TagGame.CATCH_EVERY, and then she is it (it trailed
##   her 6 m behind to the end of every game).
##
## Run with `godot --headless --path . --script dev/rules/test_guard_and_tag.gd`
## [-- --shard=<i>/<n>]: shard i of n (from 0) plays every n-th place from the
## i-th, the last also the free shark; each place plays the same either way (a
## world of its own), so the shards side by side (precommit.py) are the whole.
## The fast tier plays the first QUICK_PLACES places of each kind and the free shark, with
## nobody else in the sea.

const DT := 1.0 / 15.0
## ... and in the fast tier.
const QUICK_DT := 0.1
const QUICK_PLACES := 3
## A shark is chased off within this long (seconds), and this much longer for
## each bite, up to the second (a bite sends Mira to rest in a cove and back:
## two of them took 240 s at the crowns of Mana, just before the third ram).
const GUARD_LONGEST := 240.0
const BITE_COSTS := 120.0
const MOST_BITES := 2
## Mira is caught at the latest this long after it may (seconds), whether she
## strokes this seldom or this often (seconds between two strokes).
const CAUGHT_WITHIN := 20.0
const STROKES_EVERY: Array[float] = [4.0, 1.6, 0.8]
## Somebody this near the coast for this long in all is stuck on it.
const ON_COAST := 1.5
const ON_COAST_LONGEST := 15.0

var _dt := DT


func _initialize() -> void:
    _dt = QUICK_DT if quick else DT
    # A world for each place; the coast of a region (read only once loaded)
    # is loaded once and shared, not for each (13 s for Lošinj).
    Region.reuse = true
    var shard := shard_of_arguments()[0]
    var shards := shard_of_arguments()[1]
    var catalog := MissionRunner.load_catalog()
    var seen := {}
    var kinds := {}
    var played := 0
    var started := Time.get_ticks_msec()
    for mission in catalog:
        for step in mission.steps:
            var key := ""
            if step is GuardStep:
                key = "guard:" + (step as GuardStep).place
            elif step is TagStep:
                key = "tag:%s:%s" % [(step as TagStep).place, ",".join((step as TagStep).rivals)]
            if key == "" or seen.has(key):
                continue
            seen[key] = true
            if (seen.size() - 1) % shards != shard:
                continue
            var kind := key.get_slice(":", 0)
            kinds[kind] = int(kinds.get(kind, 0)) + 1
            if quick and kinds[kind] > QUICK_PLACES:
                continue
            played += 1
            if step is GuardStep:
                _guard(catalog, mission, step as GuardStep)
            else:
                _tag(catalog, mission, step as TagStep)
    print(
        (
            "%d places of %d in %.0f s"
            % [played, seen.size(), (Time.get_ticks_msec() - started) / 1000.0]
        )
    )
    if shard == shards - 1:
        _free_shark_waits(catalog)
        _is_caught()
    if failures == 0:
        print("PASS test_guard_and_tag")
    finish()


func _world(catalog: Array[Mission], place: String) -> World:
    var region_id := Regions.of_place(place)
    if region_id == "":
        return null
    var world := World.new(Regions.data(region_id), catalog, 3)
    # (Nobody's mission: no free shark meanwhile, nor hunger.)
    world.sharks.next = 1.0e9
    world.swimmer.position = world.region.to_sea(world.region.place(place), 6.0)
    quieten(world)
    return world


## Each shark of the step, one after the other, chased off from its flank.
func _guard(catalog: Array[Mission], mission: Mission, step: GuardStep) -> void:
    var world := _world(catalog, step.place)
    if world == null:
        _fail("%s: no place %s" % [mission.id, step.place])
        return
    var around := world.region.place(step.place)
    for n in step.sharks:
        var shark := world.send_shark(around)
        var time := 0.0
        var on_coast := 0.0
        var bites := int(world.counters.get("bites", 0))
        var allowed := GUARD_LONGEST
        while not shark.has_meta("chased") and time < allowed:
            world.hunger.full = 1.0
            var swimmer := world.swimmer
            # Beside the shark, on her side of it, a little ahead of its middle.
            var to_mira := swimmer.position - shark.position
            var side := Vector2(shark.forward().y, -shark.forward().x)
            if side.dot(to_mira) < 0.0:
                side = -side
            var aim := shark.position + side * 4.0 + shark.forward()
            var beside := shark.forward().dot(to_mira.normalized()) < 0.5
            var near := to_mira.length() < World.LUNGE_REACH + 2.0
            var strokes := 0
            if near and beside and swimmer.since_kick > 0.8:
                strokes = 1
            elif swimmer.speed < 0.45 and swimmer.since_kick > 1.6:
                strokes = 1
            world.step(_dt, strokes, swimmer.steer_towards(aim), false)
            time += _dt
            if world.region.distance(shark.position) < ON_COAST:
                on_coast += _dt
            var so_far := int(world.counters.get("bites", 0)) - bites
            allowed = GUARD_LONGEST + BITE_COSTS * mini(so_far, MOST_BITES)
        var bitten := int(world.counters.get("bites", 0)) - bites
        if not shark.has_meta("chased"):
            _fail(
                (
                    "%s, shark %d at %s: not chased off in %.0f s (%d bites, shark at (%.0f, %.0f))"
                    % [
                        mission.id,
                        n + 1,
                        step.place,
                        allowed,
                        bitten,
                        shark.position.x,
                        shark.position.y
                    ]
                )
            )
        elif on_coast > ON_COAST_LONGEST:
            _fail(
                (
                    "%s, shark %d at %s: on the coast for %.0f s"
                    % [mission.id, n + 1, step.place, on_coast]
                )
            )
        else:
            print(
                (
                    "  guard %-24s shark %d chased off in %3.0f s, %d bites"
                    % [step.place, n + 1, time, bitten]
                )
            )
        world.creatures.erase(shark)


## A whole game of tag: she must tag at least once and be tagged, nobody
## stuck on the coast.
func _tag(catalog: Array[Mission], mission: Mission, step: TagStep) -> void:
    var world := _world(catalog, step.place)
    if world == null:
        _fail("%s: no place %s" % [mission.id, step.place])
        return
    # (A visitor is in the sea only once its mission runs: Visitors.)
    for spec in world.data.characters:
        if spec.id in step.rivals:
            if spec.after != "":
                world.runner.done[spec.after] = 1
            if spec.until != "":
                world.runner.done.erase(spec.until)
    var players: Array[Creature] = []
    var around := world.region.place(step.place)
    for k in step.rivals.size():
        if not world.characters.has(step.rivals[k]):
            _fail("%s: no rival %s in %s" % [mission.id, step.rivals[k], world.data.id])
            return
        var rival := world.character(step.rivals[k])
        rival.present = true
        rival.position = world.region.to_sea(around + Vector2.from_angle(k * 2.1) * 12.0, 3.0)
        players.append(rival)
        if quick:
            world.creatures.append(rival)
    world.tag.start(players, step.seconds)
    var on_coast := {}
    # (Hit by a boat, she rests in a cove far off: nobody need catch her then.)
    var taken_away := false
    while world.tag.running:
        taken_away = taken_away or world.phase != World.Phase.SWIM
        world.hunger.full = 1.0
        var swimmer := world.swimmer
        var aim := world.tag.target(swimmer.position)
        if aim == Vector2.INF:
            # Not it: away from who is.
            var it := world.tag.it
            var away := (swimmer.position - it.position).normalized() if it != null else Vector2.UP
            aim = world.region.to_sea(swimmer.position + away * 40.0, 6.0)
        var strokes := 0
        var near := aim.distance_to(swimmer.position) < TagGame.REACH + World.LUNGE_REACH
        if world.tag.mira_is_it and near and swimmer.since_kick > 0.8:
            strokes = 1
        elif swimmer.speed < 0.45 and swimmer.since_kick > 1.6:
            strokes = 1
        world.step(_dt, strokes, swimmer.steer_towards(aim), false)
        for player in players:
            if world.region.distance(player.position) < ON_COAST:
                on_coast[player.id] = float(on_coast.get(player.id, 0.0)) + _dt
    var stuck := ""
    for id: String in on_coast:
        if float(on_coast[id]) > ON_COAST_LONGEST:
            stuck += " %s on the coast for %.0f s;" % [id, on_coast[id]]
    if world.tag.tags_by_mira < 1:
        _fail(
            (
                "%s, tag at %s: Mira never tagged anybody in %.0f s"
                % [mission.id, step.place, step.seconds]
            )
        )
    elif world.tag.times_mira_tagged < 1 and not taken_away:
        _fail("%s, tag at %s: nobody ever tagged Mira back" % [mission.id, step.place])
    elif stuck != "":
        _fail("%s, tag at %s:%s" % [mission.id, step.place, stuck])
    else:
        print(
            (
                "  tag   %-24s %d tags by Mira in %.0f s, she was tagged %d times"
                % [step.place, world.tag.tags_by_mira, step.seconds, world.tag.times_mira_tagged]
            )
        )


## While Mira leads someone (Grom's gift: Kiša and Pipo, from off Susak to
## the Srakane), no free shark comes, though one is due; once the guide is
## over, it comes (a shark at the calves' home while she has them with her,
## or after them, would be too brutal for the children who play).
func _free_shark_waits(catalog: Array[Mission]) -> void:
    var world := World.new(Regions.data(Regions.HOME), catalog, 3)
    world.begin()
    world.runner.story = null
    world.reputation.points = Reputation.STARTS[Sharks.FROM_STEP - 1]
    # (The ceiling follows the story, each step: the floor holds.)
    world.reputation.floor_step = Sharks.FROM_STEP
    var guide := GuideStep.new()
    guide.companions = ["kisa", "pipo"]
    guide.gather_at = "susak_north"
    guide.place = "srakane"
    var mission := Mission.new()
    mission.id = "test_free_shark"
    mission.title = "test"
    mission.story = false
    mission.steps = [guide]
    world.runner.catalog.append(mission)
    world.runner.accept(mission, world)
    quieten(world, [world.character("kisa"), world.character("pipo")])
    world.sharks.next = 1.0
    # (No story mission, which holds the sharks back too, starts meanwhile.)
    for k in 60 * 15:
        world.runner.story = null
        world.step(_dt, 0, 0.0, false)
    if world.sharks.free != null:
        _fail("a free shark came while Mira led Kiša and Pipo")
        return
    if not Sharks.is_leading(world):
        _fail("the guide of the test ended before the shark was due")
        return
    world.runner.errands.clear()
    for k in 5 * 15:
        world.runner.story = null
        world.step(_dt, 0, 0.0, false)
    if world.sharks.free == null:
        _fail("no free shark came after the guide, though one was due")
        return
    print("  the free shark waits while Mira leads, and comes after")


## Mira, away in the open sea from the one she just tagged.
func _is_caught() -> void:
    var data := Regions.data(Regions.HOME)
    var region := Region.load_region(Regions.HOME)
    var rng := RandomNumberGenerator.new()
    rng.seed = 1
    for every: float in STROKES_EVERY:
        var swimmer := Swimmer.new()
        swimmer.position = region.place(data.open_sea)
        var rival := Creature.new()
        rival.position = swimmer.position - swimmer.forward() * 8.0
        rival.heading = swimmer.heading
        var tag := TagGame.new()
        var players: Array[Creature] = [rival]
        tag.start(players, 75.0)
        tag.lunge(swimmer, World.LUNGE_REACH)
        var time := 0.0
        while tag.running and tag.times_mira_tagged == 0:
            if swimmer.since_kick >= every:
                swimmer.kick()
            swimmer.step(DT, region, swimmer.steer_towards(swimmer.position * 2.0), false)
            rival.step(DT, region, rng)
            tag.step(DT, swimmer)
            time += DT
        if tag.times_mira_tagged == 0 or time > TagGame.CATCH_EVERY + CAUGHT_WITHIN:
            _fail("a stroke every %.1f s: Mira is not caught in %.0f s" % [every, time])
        elif time < TagGame.CATCH_EVERY - DT:
            _fail("a stroke every %.1f s: Mira is caught after %.0f s already" % [every, time])
        elif not tag.mira_is_it or rival.it:
            _fail("Mira was caught, and is not it")
        else:
            print("  a stroke every %.1f s: caught after %.0f s" % [every, time])


func _fail(message: String) -> void:
    print("FAIL: " + message)
    failures += 1
