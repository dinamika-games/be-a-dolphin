extends SceneTree

## The things to find (TODO.md item 4): every region has its secrets (Secrets),
## the same every time, at sea, apart, clear of the places of the missions,
## most by the coast, all reached by water; one found counts, every tenth is
## a bonus, and what was found stays found when saved. The wrecks (Dives): she
## goes down when she slows over one, not when she races past; below, the
## finds can be picked up, not from the surface; she comes up when her breath
## runs low or she swims away; boats pass over her below; finds stay taken.
## Run with `godot --headless --path . --script dev/rules/test_finds.gd`.

const DT := 1.0 / 15.0
const REGIONS := ["losinj", "istria", "kornati", "sibenik", "korcula", "vis", "dubrovnik"]

var failures := 0


func _initialize() -> void:
    _check_laid()
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_found(data)
    _check_dive(data)
    _check_save(data)
    if failures == 0:
        print("PASS test_finds")
    quit(1 if failures > 0 else 0)


func _check_laid() -> void:
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var region := Region.load_region(id)
        var home := region.place(data.home)
        var spots := Secrets.lay(region, id, home)
        var again := Secrets.lay(region, id, home)
        _check(spots == again, "%s: the secrets are not the same every time" % id)
        _check(spots.size() >= 25, "%s: only %d secrets" % [id, spots.size()])
        var by_coast := 0
        for at in spots:
            var d := region.distance(at)
            _check(d >= Secrets.BY_COAST.x - 0.5, "%s: a secret on the coast" % id)
            if d <= Secrets.BY_COAST.y:
                by_coast += 1
            _check(region.reaches(home, at), "%s: a secret cut off by land" % id)
            for place: String in region.places:
                _check(
                    region.place(place).distance_to(at) >= Secrets.AWAY_FROM_PLACES,
                    "%s: a secret by the place %s" % [id, place]
                )
        _check(by_coast * 2 >= spots.size(), "%s: only %d secrets by the coast" % [id, by_coast])
        var wrecks := Dives.spots(region)
        _check(not wrecks.is_empty(), "%s has no wreck" % id)
        for wreck in wrecks:
            _check(not region.is_land(wreck["at"]), "%s: a wreck on land" % id)
            _check(region.reaches(home, wreck["at"]), "%s: a wreck cut off by land" % id)
        print("%s: %d secrets, %d wrecks" % [id, spots.size(), wrecks.size()])
        data = null


func _check_found(data: RegionData) -> void:
    var world := _world(data)
    var secrets := world.secrets
    var total := secrets.total
    world.take_events()
    for k in Secrets.BONUS_EVERY:
        world.swimmer.position = secrets.hidden[0]["at"]
        secrets.step(world, DT)
    var events := world.take_events()
    _check(secrets.found_here() == Secrets.BONUS_EVERY, "%d secrets found" % secrets.found_here())
    _check(secrets.total == total, "the total changed")
    _check(_count(events, "secret") == Secrets.BONUS_EVERY, "the secrets were not told")
    _check(_count(events, "secret_bonus") == 1, "the tenth secret gave no bonus")
    var xp := 0
    for one in events:
        if one["kind"] == "xp":
            xp += int(one["amount"])
    _check(
        xp == Secrets.XP * Secrets.BONUS_EVERY + Secrets.BONUS_XP,
        "the secrets gave %d experience" % xp
    )


func _check_dive(data: RegionData) -> void:
    var world := _world(data)
    var dives := world.dives
    _check(dives.wrecks.size() == 2, "Lošinj has %d wrecks, not 2" % dives.wrecks.size())
    var wreck: Vector2 = dives.wrecks[0]["at"]
    # Racing past: no dive.
    world.swimmer.position = wreck
    world.swimmer.speed = 1.0
    dives.step(world, Dives.DIVE_HOLD * 2.0)
    _check(not dives.diving, "racing over the wreck took her down")
    # Slowing down: a dive.
    world.swimmer.speed = 0.2
    dives.step(world, Dives.DIVE_HOLD * 0.6)
    dives.step(world, Dives.DIVE_HOLD * 0.6)
    _check(dives.diving, "slowing over the wreck did not take her down")
    var find: Dictionary = dives.finds[0]
    var left := dives.finds.size()
    # Not yet deep: nothing picked up.
    world.swimmer.position = find["at"]
    dives.step(world, DT)
    _check(dives.finds.size() == left, "a find was picked up from the surface")
    for k in 60:
        dives.step(world, DT)
    _check(dives.finds.size() == left - 1, "the find was not picked up below")
    _check(dives.taken.has(find["id"]), "the find is not kept")
    # Boats pass over her below.
    var boat: Creature = null
    for creature in world.creatures:
        if creature.kind == "boat" and creature.id.begins_with("sailing"):
            boat = creature
    boat.position = world.swimmer.position
    boat.speed = 5.0
    world.take_events()
    world.boats._collide(world)
    _check(_count(world.take_events(), "boat_hit") == 0, "a boat hit her below")
    # Out of breath, she comes up.
    var seconds := Dives.BREATH * world.experience.breath_scale()
    world.take_events()
    var t := 0.0
    while dives.diving and t < seconds * 2.0:
        dives.step(world, 0.5)
        t += 0.5
    _check(not dives.diving, "she never came up")
    _check(t <= seconds, "she came up after %.0f s, not before %.0f" % [t, seconds])
    _check(_count(world.take_events(), "surfaced") == 1, "her coming up was not told")
    # Swimming away brings her up too.
    dives.breath = 1.0
    world.swimmer.position = wreck
    world.swimmer.speed = 0.2
    dives.step(world, Dives.DIVE_HOLD + 0.1)
    _check(dives.diving, "she did not dive again")
    world.swimmer.position = wreck + Vector2(Dives.LEAVES + 10.0, 0.0)
    dives.step(world, DT)
    _check(not dives.diving, "swimming away kept her down")


func _check_save(data: RegionData) -> void:
    var world := _world(data)
    world.swimmer.position = world.secrets.hidden[3]["at"]
    world.secrets.step(world, DT)
    var gone: String = world.dives.finds[1]["id"]
    world.dives.taken[gone] = true
    var loaded := _world(data)
    loaded.from_dict(world.to_dict())
    _check(loaded.secrets.found_here() == 1, "the secret found was not saved")
    _check(
        not loaded.dives.finds.any(func(f: Dictionary) -> bool: return f["id"] == gone),
        "the find taken came back"
    )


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
