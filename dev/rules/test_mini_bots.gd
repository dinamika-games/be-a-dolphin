extends "res://dev/rules/rule_test.gd"

## Special cases, each played by a mini-bot (mini_bot.gd) set right before it,
## in a sea with nobody else in it:
##
## * through the narrow canal of Osor, both ways;
## * out of the innermost water of every harbour of every region, from any heading;
## * along with a ferry in its bow wave, without a stroke, never hit by it;
## * a leap, from rest, by strokes alone;
## * bitten by a shark some way from a cove of every region, she flees to it,
##   rests and swims on, never ashore.
##
## The tight spots of the missions are swum through in the static checker
## (check_missions.gd), which finds them; the children fallen overboard in
## test_castaway.gd; the caves, the sharks and tag in their own tests.
## Run with `godot --headless --path . --script dev/rules/test_mini_bots.gd
## [-- --shard=i/n]` (every n-th case).

const MiniBot := preload("res://dev/rules/mini_bot.gd")
const DT := 1.0 / 15.0
## A case takes the computer some two seconds at most; past this it is named,
## for it to be cut (not a failure: a busy computer is not a broken game).
const SLOW_MS := 3000
## Bitten so far from a cove by water (metres): near enough to reach it before
## she rests where she is (World.FLEE_LONGEST).
const BITTEN_FROM_COVE := 90.0
const CANAL := Vector2(145.0, -99.0)

var _cases := 0


func _initialize() -> void:
    Region.reuse = true
    _case("the canal of Osor", _canal)
    _case("the bow wave", _bow_wave)
    _case("a leap from rest", _leap)
    for id in Regions.ids():
        _case("out of the harbours of " + id, _harbours.bind(id))
        _case("bitten near a cove of " + id, _bitten.bind(id))
    print("mini-bots: %d failures" % failures)
    if failures == 0:
        print("PASS test_mini_bots")
    finish()


func _case(name: String, play: Callable) -> void:
    _cases += 1
    if _cases % shard_of_arguments()[1] != shard_of_arguments()[0]:
        return
    var started := Time.get_ticks_msec()
    play.call()
    var took := Time.get_ticks_msec() - started
    print("  %-36s %4d ms%s" % [name, took, "  SLOW: cut it" if took > SLOW_MS else ""])


func _world(id: String, keep: String = "") -> World:
    var world := World.new(Regions.data(id), [], 3)
    var kept: Array[Creature] = []
    if keep != "":
        kept.append(world.character(keep))
    # (Alone in the sea, also when the test runs by itself.)
    quick = true
    quieten(world, kept)
    world.sharks.next = 1.0e9
    world.boats.next_rescue = 1.0e9
    return world


## From the water before the canal to that after it (the places and the middle
## of test_checker.gd), and back.
func _canal() -> void:
    var region := Region.load_region("losinj")
    var way := region.way(region.place("fish_25"), region.place("nerezine"))
    var near: Array[Vector2] = []
    for j in range(1, way.size()):
        for k in 20:
            var point := way[j - 1].lerp(way[j], k / 20.0)
            if point.distance_to(CANAL) < 200.0:
                near.append(point)
    if near.size() < 2:
        _check(false, "the way from north to south does not go through the canal of Osor")
        return
    var ends: Array[Vector2] = [near[0], near[-1]]
    for k in 2:
        var swimmer := Swimmer.new()
        swimmer.position = ends[k]
        var longest := region.way_length(ends[k], ends[1 - k]) / 2.0 + 30.0
        var took := MiniBot.new().swim(swimmer, region, ends[1 - k], 15.0, longest)
        _check(took < INF, "stuck in the canal of Osor at %s, way %d" % [swimmer.position, k])


func _harbours(id: String) -> void:
    var data := Regions.data(id)
    var region := Region.load_region(id)
    var sea := region.place(data.open_sea)
    for place: String in region.places:
        var at := region.to_sea(region.place(place), 3.0)
        if region.distance(at) > 25.0 or not region.reaches(at, sea):
            continue
        # To the first point of the way out with room around it.
        var out := Vector2.INF
        for point in region.way(at, sea):
            if region.distance(point) > 30.0:
                out = point
                break
        if out == Vector2.INF or region.way_length(at, out) > 400.0:
            continue
        for k in 3:
            var swimmer := Swimmer.new()
            swimmer.position = at
            swimmer.heading = k * TAU / 3.0
            var longest := region.way_length(at, out) / 2.0 + 30.0
            var took := MiniBot.new().swim(swimmer, region, out, 15.0, longest)
            _check(
                took < INF, "%s: stuck at %s on the way out of %s" % [id, swimmer.position, place]
            )


func _bow_wave() -> void:
    var world := _world("losinj", "ferry_06")
    var ferry := world.character("ferry_06")
    # (Under way, once she has sailed straight on for five seconds.)
    var straight := 0.0
    for k in 120 * 15:
        var heading := ferry.heading
        ferry.step(DT, world.region, world.rng)
        var turned := absf(wrapf(ferry.heading - heading, -PI, PI)) > 0.002
        straight = 0.0 if turned or ferry.speed < ferry.cruise * 0.9 else straight + DT
        if straight >= 5.0:
            break
    ferry.set_meta("bow_ridden", true)
    world.experience.level = 4
    world.apply_body()
    var swimmer := world.swimmer
    var bow := ferry.length * 0.5 + Boats.BOW_WAVE * 0.5
    swimmer.position = ferry.position + ferry.forward() * bow
    swimmer.heading = ferry.heading
    swimmer.speed = 0.5
    var bot := MiniBot.new()
    var ridden := 0.0
    for k in 20 * 15:
        # (Along with the boat, a little ahead of the bow.)
        bot.aim_at(swimmer, world.region, ferry.position + ferry.forward() * (bow + 15.0))
        # (No stroke: the wave alone carries her.)
        world.step(DT, 0, bot.bank, false)
        if Boats.in_bow_wave(ferry, swimmer.position):
            ridden += DT
    _check(ridden >= 5.0, "only %.0f s in the bow wave of 20" % ridden)
    _check(int(world.counters.get("boat_hits", 0)) == 0, "the ferry hit her as she rode its wave")


func _leap() -> void:
    var world := _world("losinj")
    var data := world.data
    world.swimmer.position = world.region.place(data.open_sea)
    for k in 30 * 15:
        world.step(DT, 1 if k % 12 == 0 else 0, 0.0, false)
        if world.swimmer.leaps > 0:
            return
    _check(false, "no leap in 30 s of strokes, speed %.2f" % world.swimmer.speed)


func _bitten(id: String) -> void:
    var world := _world(id)
    var region := world.region
    # On the way from a cove to the first place farther than that.
    var at := Vector2.INF
    var cove := region.place(world.data.coves[0])
    for place: String in region.places:
        var way := region.way(cove, region.to_sea(region.place(place), 4.0))
        var from := cove
        var left := BITTEN_FROM_COVE
        for point in way:
            if from.distance_to(point) >= left:
                at = region.to_sea(from.move_toward(point, left), 4.0)
                break
            left -= from.distance_to(point)
            from = point
        if at != Vector2.INF:
            break
    if at == Vector2.INF:
        _check(false, "%s: no way out of the cove at %s" % [id, cove])
        return
    world.swimmer.position = at
    world.step(DT, 0, 0.0, false)
    var shark := world.send_shark(at)
    world.sharks.bite(world, shark)
    world.creatures.erase(shark)
    _check(world.phase == World.Phase.FLEE, "%s: a bite at %s, and she does not flee" % [id, at])
    var time := 0.0
    var ashore := false
    var rested := Vector2.INF
    while world.phase != World.Phase.SWIM and time < 180.0:
        world.step(DT, 0, 0.0, false)
        time += DT
        ashore = ashore or region.is_land(world.swimmer.position)
        if world.phase == World.Phase.REST and rested == Vector2.INF:
            rested = world.swimmer.position
    var away := _to_cove(world, rested) if rested != Vector2.INF else INF
    _check(away < 25.0, "%s: bitten at %s, she rests %.0f m from a cove" % [id, at, away])
    _check(not ashore, "%s: ashore as she fled from %s" % [id, at])
    _check(time < 180.0, "%s: not back 180 s after a bite at %s" % [id, at])


## The metres by water to the nearest cove.
func _to_cove(world: World, at: Vector2) -> float:
    var least := INF
    for cove in world.data.coves:
        least = minf(least, world.region.way_length(at, world.region.place(cove)))
    return least


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
