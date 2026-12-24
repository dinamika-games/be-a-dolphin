extends SceneTree

## The people of the harbours remember what Mira does (Harbour, DESIGN.md
## section 3): snatching fish by the fishermen's boat makes them cross, at
## most three marks, which fade by themselves; cross, they keep their fish;
## fond, they toss her one, now and then; a rescue makes the sailors and the
## fishermen fond, and fond sailors cheer her; leaps by a boat under way and
## bow rides make a show, scored with a growing combo, always rewarded, the
## best kept; all of it is saved.
## Run with `godot --headless --path . --script dev/rules/test_harbour.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_heat(data)
    _check_toss(data)
    _check_rescue_and_cheer(data)
    _check_show(data)
    _check_save(data)
    if failures == 0:
        print("PASS test_harbour")
    quit(1 if failures > 0 else 0)


## Snatched fish by the boat: cross, up to three marks, fading within
## MOST_HEAT * COOLS seconds; fish caught far from the boat: nothing.
func _check_heat(data: RegionData) -> void:
    var world := _world(data)
    var boat := Harbour._fishing_boat(world)
    _check(boat != null, "no fishing boat in Lošinj")
    if boat == null:
        return
    world.event("caught", {"fish": "sardine", "at": boat.position + Vector2(200.0, 0.0)})
    _check(world.harbour.marks() == 0, "a fish far from the boat made the fishermen cross")
    for k in 5:
        world.event("caught", {"fish": "sardine", "at": boat.position + Vector2(5.0, 0.0)})
    _check(world.harbour.marks() == 3, "five snatched fish gave %d marks" % world.harbour.marks())
    _run(world, Harbour.COOLS * Harbour.MOST_HEAT + 1.0)
    _check(world.harbour.marks() == 0, "the heat did not fade by itself")


## Fond and not cross, the fishermen toss a fish when she comes by, at most
## once in TOSS_EVERY seconds; cross, they do not.
func _check_toss(data: RegionData) -> void:
    var world := _world(data)
    var boat := Harbour._fishing_boat(world)
    world.harbour.fondness[Harbour.FISHERMEN] = Harbour.FOND
    world.harbour.heat = 2.0
    world.hunger.full = 0.3
    world.take_events()
    _hold_by(world, boat, 2.0)
    _check(_count(world.take_events(), "fish_tossed") == 0, "cross fishermen tossed a fish")
    world.harbour.heat = 0.0
    var xp := world.experience.points
    _hold_by(world, boat, 2.0)
    _check(_count(world.take_events(), "fish_tossed") == 1, "fond fishermen tossed no fish")
    _check(world.experience.points > xp, "the tossed fish gave no experience")
    _hold_by(world, boat, 10.0)
    _check(_count(world.take_events(), "fish_tossed") == 0, "a second fish came at once")


## A rescue makes both fond (from nothing: three and two points, then a show
## or two); fond sailors on a boat near her cheer.
func _check_rescue_and_cheer(data: RegionData) -> void:
    var world := _world(data)
    world.event("rescued", {"at": world.swimmer.position})
    world.event("rescued", {"at": world.swimmer.position})
    _check(world.harbour.is_fond(Harbour.SAILORS), "two rescues did not make the sailors fond")
    _check(world.harbour.is_fond(Harbour.FISHERMEN), "two rescues did not make the fishermen fond")
    var sailing: Creature = null
    for creature in world.creatures:
        if creature.kind == "boat" and creature.id.begins_with("sailing"):
            sailing = creature
            break
    world.take_events()
    for k in 30:
        world.swimmer.position = sailing.position + Vector2(12.0, 0.0)
        world.harbour.step(world, DT)
    _check(_count(world.take_events(), "cheer") == 1, "the fond sailors did not cheer once")


## Bow rides make a show: 10, 20, 30... times the combo; it ends SHOW_GAP
## seconds after the last, rewarded, and the best is kept; one deed alone is
## no show.
func _check_show(data: RegionData) -> void:
    var world := _world(data)
    for k in 3:
        world.event("bow_ride", {"at": world.swimmer.position})
    _check(
        world.harbour.show_combo == 3,
        "three bow rides gave a combo of %d" % world.harbour.show_combo
    )
    _check(
        world.harbour.show_score == 60,
        "three bow rides scored %d, not 60" % world.harbour.show_score
    )
    var xp := world.experience.points
    world.take_events()
    _run_harbour(world, Harbour.SHOW_GAP + 0.5)
    var over := world.take_events().filter(
        func(e: Dictionary) -> bool: return e["kind"] == "show_over"
    )
    _check(over.size() == 1, "the show did not end")
    _check(world.harbour.best_show == 60, "the best show is %d, not 60" % world.harbour.best_show)
    _check(world.experience.points > xp, "the show gave no experience")
    world.event("bow_ride", {"at": world.swimmer.position})
    _run_harbour(world, Harbour.SHOW_GAP + 0.5)
    _check(_count(world.take_events(), "show_over") == 0, "one bow ride alone was a show")
    _check(world.harbour.best_show == 60, "a smaller show changed the best")


func _check_save(data: RegionData) -> void:
    var world := _world(data)
    world.harbour.fondness[Harbour.SAILORS] = 7
    world.harbour.heat = 1.5
    world.harbour.best_show = 140
    var loaded := _world(data)
    loaded.from_dict(world.to_dict())
    _check(
        int(loaded.harbour.fondness[Harbour.SAILORS]) == 7, "the sailors' fondness was not saved"
    )
    _check(is_equal_approx(loaded.harbour.heat, 1.5), "the heat was not saved")
    _check(loaded.harbour.best_show == 140, "the best show was not saved")


func _hold_by(world: World, boat: Creature, seconds: float) -> void:
    var left := seconds
    while left > 0.0:
        world.swimmer.position = boat.position + Vector2(6.0, 0.0)
        world.harbour.step(world, DT)
        world.time += DT
        left -= DT


func _run(world: World, seconds: float) -> void:
    _run_harbour(world, seconds)


func _run_harbour(world: World, seconds: float) -> void:
    var left := seconds
    while left > 0.0:
        world.time += 0.25
        world.harbour.step(world, 0.25)
        left -= 0.25


func _count(events: Array[Dictionary], kind: String) -> int:
    var result := 0
    for one in events:
        if one["kind"] == kind:
            result += 1
    return result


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
