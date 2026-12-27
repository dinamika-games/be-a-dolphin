extends SceneTree

## The activities and their leaderboards (Activities, Leaderboards; TODO.md item
## 3): every region has starts of races, herding and frenzies, at sea, apart
## from each other and from every place of the missions, each race's rings
## along a way by water; a start begins only after Mira stays in its ring;
## a race through all its rings is timed, rewarded and put on the board; a
## shoal pushed into the cove scores; a frenzy's catches build a combo;
## a long bow ride is a wave-riding run; the boards keep the best five, best
## first (fastest for races); the session keeps its bests.
## Run with `godot --headless --path . --script dev/rules/test_activities.gd`.

const DT := 1.0 / 15.0
const REGIONS := ["losinj", "istria", "kornati", "sibenik", "korcula", "vis", "dubrovnik"]

var failures := 0


func _initialize() -> void:
    Leaderboards.file = "user://test_records.json"
    Leaderboards.clear()
    _check_starts()
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_hold(data)
    _check_race(data)
    _check_herd(data)
    _check_frenzy(data)
    _check_wave(data)
    _check_board()
    _check_save(data)
    Leaderboards.clear()
    if failures == 0:
        print("PASS test_activities")
    quit(1 if failures > 0 else 0)


func _check_starts() -> void:
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var world := World.new(data, MissionRunner.load_catalog(), 1)
        var starts := world.activities.starts
        var kinds := {}
        for start in starts:
            kinds[start["kind"]] = true
            var at: Vector2 = start["at"]
            _check(
                world.region.distance(at) >= Activities.OFF_COAST - 0.5,
                "%s: %s near the coast" % [id, start["key"]]
            )
            for place: String in world.region.places:
                _check(
                    world.region.place(place).distance_to(at) >= Activities.AWAY_FROM_PLACES,
                    "%s: %s by the place %s" % [id, start["key"], place]
                )
            for other in starts:
                if other != start:
                    _check(
                        (other["at"] as Vector2).distance_to(at) >= Activities.APART,
                        "%s: %s and %s too close" % [id, start["key"], other["key"]]
                    )
            if start["kind"] == Activities.RACE:
                var rings: PackedVector2Array = start["rings"]
                var from := at
                for ring in rings:
                    _check(
                        not world.region.is_land(ring),
                        "%s: a ring of %s on land" % [id, start["key"]]
                    )
                    _check(
                        world.region.reaches(from, ring),
                        "%s: a ring of %s cut off" % [id, start["key"]]
                    )
                    from = ring
        _check(kinds.has(Activities.RACE), "%s has no race" % id)
        _check(kinds.has(Activities.FRENZY), "%s has no frenzy" % id)
        print("%s: %d starts %s" % [id, starts.size(), kinds.keys()])


## Swimming through a start begins nothing; staying in it does.
func _check_hold(data: RegionData) -> void:
    var world := _world(data)
    var start: Vector2 = world.activities.starts[0]["at"]
    world.swimmer.position = start
    world.activities.step(world, Activities.START_HOLD * 0.5)
    world.swimmer.position = start + Vector2(50.0, 0.0)
    world.activities.step(world, DT)
    world.swimmer.position = start
    world.activities.step(world, Activities.START_HOLD * 0.6)
    _check(not world.activities.is_running(), "passing through a start began it")
    world.activities.step(world, Activities.START_HOLD * 0.6)
    _check(world.activities.is_running(), "staying in a start did not begin it")


func _check_race(data: RegionData) -> void:
    var world := _world(data)
    var index := _start_of(world, Activities.RACE)
    _begin(world, index)
    var rings: PackedVector2Array = world.activities.starts[index]["rings"]
    var xp := world.experience.points
    world.take_events()
    for ring in rings:
        world.activities.step(world, 10.0)
        world.swimmer.position = ring
        world.activities.step(world, DT)
    var over := _events(world.take_events(), "activity_over")
    _check(over.size() == 1, "a race through all its rings did not end")
    _check(not world.activities.is_running(), "the race goes on")
    _check(world.experience.points > xp, "the race gave no experience")
    if over.size() == 1:
        var time := float(over[0]["score"])
        _check(
            absf(time - (10.0 * rings.size() + DT * (rings.size() - 1))) < 0.2,
            "the race took %.1f s" % time
        )
        _check(int(over[0]["place"]) == 1, "the first race is not first on the board")
    # Away from it at the end, she may start it again.
    world.activities.step(world, DT)
    world.swimmer.position = world.activities.starts[index]["at"]
    world.activities.step(world, Activities.START_HOLD * 2.0)
    _check(world.activities.is_running(), "the start began nothing after she came back")
    # Its ring waits until she has left it (a run that ends in it).
    world.activities._end(world)
    world.activities.step(world, Activities.START_HOLD * 2.0)
    _check(not world.activities.is_running(), "a run ended in its ring began again at once")
    world.activities._left = -1
    world.activities.step(world, Activities.START_HOLD * 2.0)
    # Straying gives the race up, with no reward and no loss.
    var at: Vector2 = world.activities.starts[index]["at"]
    world.swimmer.position = at + Vector2(Activities.RACE_STRAYS * 3.0, 0.0)
    world.take_events()
    world.activities.step(world, DT)
    _check(
        _events(world.take_events(), "activity_given_up").size() == 1,
        "straying did not give the race up"
    )


func _check_herd(data: RegionData) -> void:
    var world := _world(data)
    var index := _start_of(world, Activities.HERD)
    if index < 0:
        print("(Lošinj has no herding)")
        return
    var shoals := world.shoals.size()
    _begin(world, index)
    _check(world.shoals.size() == shoals + 1, "herding brought no shoal")
    var shoal: Shoal = world.activities.run["shoal"]
    shoal.anchor = world.activities.starts[index]["goal"]
    world.take_events()
    world.activities.step(world, 20.0)
    var over := _events(world.take_events(), "activity_over")
    _check(over.size() == 1, "the shoal in the cove did not end the herding")
    if over.size() == 1:
        _check(float(over[0]["score"]) > 100.0, "the herding scored %s" % over[0]["score"])
    _check(world.shoals.size() == shoals, "the herded shoal was left in the sea")
    # Out of time, still points.
    _begin(world, index)
    world.take_events()
    world.activities.step(world, Activities.HERD_TIME + 1.0)
    over = _events(world.take_events(), "activity_over")
    _check(
        over.size() == 1 and float(over[0]["score"]) >= 5.0, "herding out of time scored nothing"
    )


func _check_frenzy(data: RegionData) -> void:
    var world := _world(data)
    var index := _start_of(world, Activities.FRENZY)
    _begin(world, index)
    for k in 3:
        world.activities.step(world, 1.0)
        world.event("caught", {"fish": "mullet", "at": world.swimmer.position})
    world.activities.step(world, Activities.FRENZY_COMBO + 1.0)
    world.event("caught", {"fish": "mullet", "at": world.swimmer.position})
    var expected := Activities.FRENZY_POINTS * (1 + 2 + 3 + 1)
    _check(
        int(world.activities.run["score"]) == expected,
        "the frenzy scored %d, not %d" % [int(world.activities.run["score"]), expected]
    )
    world.take_events()
    world.activities.step(world, Activities.FRENZY_TIME)
    _check(_events(world.take_events(), "activity_over").size() == 1, "the frenzy never ended")


func _check_wave(data: RegionData) -> void:
    var world := _world(data)
    world.activities.riding = 5.0
    world.swimmer.position = world.activities.starts[0]["at"] + Vector2(0.0, 30.0)
    world.take_events()
    world.activities.step(world, DT)
    var over := _events(world.take_events(), "activity_over")
    _check(
        over.size() == 1 and over[0]["activity"] == Activities.WAVE_RIDE,
        "a 5 s bow ride was no wave ride"
    )
    world.activities.riding = 1.0
    world.activities.step(world, DT)
    _check(_events(world.take_events(), "activity_over").is_empty(), "a 1 s bow ride counted")


func _check_board() -> void:
    Leaderboards.clear()
    for score: float in [30.0, 10.0, 50.0, 20.0, 40.0, 60.0]:
        Leaderboards.add("test_high", "A", score, false)
        Leaderboards.add("test_low", "B", score, true)
    var high := Leaderboards.board("test_high")
    var low := Leaderboards.board("test_low")
    _check(high.size() == Leaderboards.KEPT, "the board kept %d runs" % high.size())
    _check(
        float(high[0]["score"]) == 60.0 and float(high[4]["score"]) == 20.0,
        "the high board is out of order"
    )
    _check(
        float(low[0]["score"]) == 10.0 and float(low[4]["score"]) == 50.0,
        "the race board is out of order"
    )
    _check(
        Leaderboards.add("test_high", "C", 5.0, false) == 0, "a run below the five best got a place"
    )
    _check(Leaderboards.add("test_high", "C", 55.0, false) == 2, "a 55 is not second")


func _check_save(data: RegionData) -> void:
    var world := _world(data)
    world.activities.best["race:losinj:0"] = 77.5
    var loaded := _world(data)
    loaded.from_dict(world.to_dict())
    _check(
        is_equal_approx(float(loaded.activities.best.get("race:losinj:0", 0.0)), 77.5),
        "the bests were not saved"
    )


func _begin(world: World, index: int) -> void:
    world.swimmer.position = world.activities.starts[index]["at"]
    world.activities._left = -1
    world.activities.step(world, Activities.START_HOLD + 0.1)
    _check(world.activities.is_running(), "the start %d did not begin" % index)


func _start_of(world: World, kind: String) -> int:
    for k in world.activities.starts.size():
        if world.activities.starts[k]["kind"] == kind:
            return k
    return -1


func _events(events: Array[Dictionary], kind: String) -> Array[Dictionary]:
    return events.filter(func(e: Dictionary) -> bool: return e["kind"] == kind)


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
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
