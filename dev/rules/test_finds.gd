extends SceneTree

## The things to find (TODO.md item 4): every region has its secrets (Secrets),
## the same every time, at sea, apart, clear of the places of the missions,
## most by the coast, all reached by water; one found counts, every tenth is
## a bonus, and what was found stays found when saved. The wrecks (Dives): she
## goes down when she slows over one, not when she races past; below, the
## finds can be picked up, not from the surface; she comes up when her breath
## runs low or she swims away; boats pass over her below; finds stay taken.
## The wrecks lie apart, in water deep enough to cover them, reached by water,
## and their shapes and finds match their models (the finds on the sherds the
## models mark, find_1, find_2...).
## Run with `godot --headless --path . --script dev/rules/test_finds.gd`.

const DT := 1.0 / 15.0
const REGIONS := ["losinj", "istria", "kornati", "sibenik", "korcula", "vis", "dubrovnik"]

var failures := 0


func _initialize() -> void:
    _check_models()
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
        for k in wrecks.size():
            var wreck := wrecks[k]
            var at: Vector2 = wreck["at"]
            var off := "%s: the wreck off %s" % [id, wreck["place"]]
            _check(not region.is_land(at), off + " is on land")
            _check(region.reaches(home, at), off + " is cut off by land")
            for other: Dictionary in wrecks.slice(k + 1):
                var apart := at.distance_to(other["at"])
                _check(apart > 2.0 * Dives.LEAVES, off + " is %.0f m from another" % apart)
            if _deep_of(wreck["place"]) > 0.0:
                _check(Dives.fits(region, wreck), off + " does not fit in the water")
                var depth := region.depth(at)
                _check(depth >= 5.0 and depth <= 16.0, off + " lies %.1f m deep" % depth)
                var from := at.distance_to(region.place(wreck["place"]))
                _check(from <= Dives.FARTHEST, off + " lies %.0f m from it" % from)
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
    _check(dives.wrecks.size() == 3, "Lošinj has %d wrecks, not 3" % dives.wrecks.size())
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


## Every wreck and find has its model, the shapes are the models' (drawn as
## large as Dives.SCALES says), and the finds lie on the sherds the models
## mark (but the Greek ship's last two, whose markers lie in one heap: off its
## hull, on the sand).
func _check_models() -> void:
    for wreck_of: Array in Dives.WRECKS:
        var model: String = wreck_of[0]
        _check(Dives.SHAPES.has(model), "%s has no shape" % model)
        _check(Dives.FINDS.has(model), "%s has no finds" % model)
    for look: String in Dives.LOOKS:
        _check(_exists(look), "the find %s has no model" % look)
    for model: String in Dives.SHAPES:
        if not _exists(model):
            _check(false, "the wreck %s has no model" % model)
            continue
        var scene: Node3D = (
            (load("%s/%s.glb" % [Models.DIRECTORY, model]) as PackedScene).instantiate()
        )
        var box := AABB()
        var markers := {}
        var first := true
        for found in scene.find_children("*", "MeshInstance3D", true, false):
            var part := found as MeshInstance3D
            var its := part.transform * part.mesh.get_aabb()
            if part.name.begins_with("find_"):
                markers[int(str(part.name).substr(5)) - 1] = its.get_center()
            box = its if first else box.merge(its)
            first = false
        # (In the metres of the sea: the model drawn Dives.SCALES larger.)
        var scale := Dives.scale_of(model)
        box = Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3.ZERO) * box
        for k: int in markers:
            markers[k] *= scale
        var shape: Array = Dives.SHAPES[model]
        var half := Vector2(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z))
        _check(
            absf(half.x - shape[0].x) < 0.2 and absf(half.y - shape[0].y) < 0.2,
            "%s: its shape is %s, its model %s" % [model, shape[0], half]
        )
        _check(absf(box.end.y - float(shape[1])) < 0.2, "%s: its height is not its model's" % model)
        var finds: Array = Dives.FINDS[model]
        for k in finds.size():
            _check(
                Dives.LOOKS.has(finds[k][0]), "%s: the find %s is unknown" % [model, finds[k][0]]
            )
            var at: Vector3 = finds[k][1]
            if model == "wrecks/wreck_greek_merchant" and k > 0:
                _check(
                    absf(at.x) > box.end.x * 0.5 or absf(at.z) > shape[0].y,
                    "%s: find %d lies in the hull" % [model, k + 1]
                )
                continue
            if markers.is_empty():
                continue
            _check(markers.has(k), "%s has no marker find_%d" % [model, k + 1])
            if markers.has(k):
                var marker: Vector3 = markers[k]
                _check(
                    (
                        Vector2(marker.x - at.x, marker.z - at.z).length() < 0.1
                        and absf(marker.y - at.y) < 0.05
                    ),
                    "%s: find %d at %s, its sherd at %s" % [model, k + 1, at, marker]
                )
        _check(
            markers.is_empty() or markers.size() == finds.size(),
            "%s: %d sherds, %d finds" % [model, markers.size(), finds.size()]
        )
        scene.free()


func _exists(model: String) -> bool:
    return ResourceLoader.exists("%s/%s.glb" % [Models.DIRECTORY, model])


func _deep_of(place: String) -> float:
    for wreck_of: Array in Dives.WRECKS:
        if wreck_of[1] == place:
            return wreck_of[2]
    return 0.0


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
