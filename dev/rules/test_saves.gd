extends "res://dev/rules/rule_test.gd"

## A voyage saved and opened again goes on as it was, in every region: a world
## with something in every part of the save, written as the session writes it
## (JSON) and read into a new world, saves the same again; and a save of before,
## with none of the later parts, opens too.
## Run with `godot --headless --path . --script dev/rules/test_saves.gd`.

## (The first step of each, and what a mission under way moved, begin again.)
const LEFT_OUT: Array[String] = ["homes"]


func _initialize() -> void:
    for id in Regions.ids():
        _check_region(id)
    if failures == 0:
        print("PASS test_saves")
    finish()


func _check_region(id: String) -> void:
    var catalog := MissionRunner.load_catalog()
    var world := World.new(Regions.data(id), catalog, 5)
    world.begin()
    world.swimmer.heading = 1.25
    world.swimmer.swum = 1234.5
    world.hunger.full = 0.625
    world.hunger.fed_by_pod = 2
    world.care.health = 2.0
    world.experience.level = 6
    world.experience.points = 11
    world.experience.to_pick = 1
    world.experience.picks[Experience.STEPS[0]] = 2
    world.reputation.points = 130
    world.reputation.floor_step = 4
    world.counters["leaps"] = 7
    world.found["test:place"] = true
    world.pages["test_page"] = true
    world.weather.clock = 0.75
    world.weather.day = 4
    world.together.leaps = 3
    world.currents.rides = 5
    world.pods.points["cliff"] = 9
    world.runner.set_flag("bodo_now")
    # Some stories and errands done, and another under way.
    var under_way: Mission = null
    for mission in catalog:
        if mission.story and mission.number <= 5:
            world.runner.done[mission.id] = 1
        elif under_way == null and not mission.story and mission.region == id:
            under_way = mission
    world.talk.queue.clear()
    world.conversation = null
    world.runner.story = null
    world.runner.errands.clear()
    if under_way != null:
        world.runner.accept(under_way, world)
    var saved := _written(world.to_dict())
    var again := World.new(Regions.data(id), catalog, 6)
    again.from_dict(saved)
    var resaved := _written(again.to_dict())
    _check(saved.size() > 25, "%s: only %d parts are saved" % [id, saved.size()])
    for part: String in saved:
        if part in LEFT_OUT:
            continue
        _check(
            _same(saved[part], resaved.get(part)),
            "%s: %s was %s, and is %s" % [id, part, saved[part], resaved.get(part)]
        )
    _check(
        again.swimmer.position.distance_to(world.swimmer.position) < 4.0,
        "%s: Mira is somewhere else" % id
    )
    # (Of the worlds themselves: a part left out of both saves is alike in them.)
    var was := _of_the_world(world)
    var is_now := _of_the_world(again)
    for part: String in was:
        _check(
            _same(was[part], is_now[part]),
            "%s: %s was %s, and is %s" % [id, part, was[part], is_now[part]]
        )
    if under_way != null:
        var runs := again.runner.runs()
        _check(
            runs.size() == 1 and runs[0].mission.id == under_way.id,
            "%s: %s is not under way any more" % [id, under_way.id]
        )
    # A save of the first version (the same in every region).
    if id != Regions.HOME:
        return
    var old := World.new(Regions.data(id), catalog, 7)
    old.from_dict({"region": id, "xp": 3, "level": 2})
    _check(old.experience.level == 2 and old.hunger.full == 1.0, "%s: an old save is not read" % id)
    old.step(1.0 / 30.0, 1, 0.0, false)


## What a player would miss.
func _of_the_world(world: World) -> Dictionary:
    return {
        "her heading": world.swimmer.heading,
        "the metres swum": world.swimmer.swum,
        "how full she is": world.hunger.full,
        "how often the pod fed her": world.hunger.fed_by_pod,
        "her health": world.care.health,
        "her experience": [world.experience.level, world.experience.points],
        "her steps": [world.experience.picks, world.experience.to_pick],
        "her reputation": [world.reputation.points, world.reputation.floor_step],
        "the missions done": world.runner.done,
        "her choices": world.has_flag("bodo_now"),
        "the pods": world.pods.points,
        "the leaps": world.counters.get("leaps", 0),
        "the leaps together": world.together.leaps,
        "the currents ridden": world.currents.rides,
        "the places found": world.found.has("test:place"),
        "the pages found": world.pages.has("test_page"),
        "the hour": world.weather.clock,
        "the day": world.weather.day,
    }


func _written(save: Dictionary) -> Dictionary:
    return JSON.parse_string(JSON.stringify(save))


## Alike, the numbers but for the rounding of the JSON (and Mira, put a little
## farther out, by a metre or two).
func _same(a: Variant, b: Variant) -> bool:
    if (a is float or a is int) and (b is float or b is int):
        return absf(float(a) - float(b)) < (4.0 if absf(float(a)) > 100.0 else 0.0001)
    if a is Array and b is Array:
        var one: Array = a
        var other: Array = b
        return (
            one.size() == other.size()
            and range(one.size()).all(func(k: int) -> bool: return _same(one[k], other[k]))
        )
    if a is Dictionary and b is Dictionary:
        var one: Dictionary = a
        var other: Dictionary = b
        return (
            one.size() == other.size()
            and one.keys().all(
                func(key: Variant) -> bool: return other.has(key) and _same(one[key], other[key])
            )
        )
    return a == b


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
