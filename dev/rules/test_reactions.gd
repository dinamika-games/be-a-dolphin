extends SceneTree

## The systems that react to each other (TODO.md, item 1): the pod's mood
## (PodMood) rises with tag and rescues and sinks when the pod feeds Mira,
## drifts back to the middle, lets the young escort her earlier when glad and
## not at all when glum, and a glad pod leaps beside her shows for more
## points; the rangers (Rangers) patrol, grow fond of her for litter and
## rescues, answer a boat tearing past the pod by slowing it down, calm the
## fishermen faster and give her a badge; each town (Townsfolk) likes her by
## its own taste, only for deeds near it, and cheers once it likes her; all
## of it is saved.
## Run with `godot --headless --path . --script dev/rules/test_reactions.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_mood(data)
    _check_glad_show(data)
    _check_rangers(data)
    _check_rangers_calm(data)
    _check_towns(data)
    _check_save(data)
    if failures == 0:
        print("PASS test_reactions")
    quit(1 if failures > 0 else 0)


func _check_mood(data: RegionData) -> void:
    var world := _world(data)
    var mood := world.pod_mood
    _check(mood.face() == 0, "the pod's mood does not start in the middle")
    world.event("tag_over", {"tags": 2})
    world.event("rescued", {"at": world.swimmer.position})
    _check(mood.is_glad(), "tag and a rescue did not make the pod glad (%.0f)" % mood.mood)
    _check(
        mood.escort_from() < World.ESCORT_FROM_STEP, "a glad pod does not escort her any earlier"
    )
    for k in 3:
        world.event("fed_by_pod", {"lost_steps": 0})
    _check(mood.is_glum(), "being fed by the pod three times did not make it glum")
    _check(mood.escort_from() > 100, "a glum pod still escorts her")
    world.take_events()
    mood.step(world, DT)
    _check(_count(world.take_events(), "pod_glum") == 1, "Luna did not say the pod is glum")
    mood.mood = 0.0
    var seconds := (PodMood.MIDDLE + 1.0) * PodMood.DRIFT
    var left := seconds
    while left > 0.0:
        mood.step(world, 1.0)
        left -= 1.0
    _check(
        is_equal_approx(mood.mood, PodMood.MIDDLE),
        "the mood did not drift back to the middle (%.1f)" % mood.mood
    )


## A glad pod with a dolphin near her: each deed of her show is worth a
## deed's points more.
func _check_glad_show(data: RegionData) -> void:
    var plain := _world(data)
    for k in 3:
        plain.event("bow_ride", {"at": plain.swimmer.position})
    var glad := _world(data)
    glad.pod_mood.mood = 90.0
    var dolphin := PodMood._pod_dolphin_near(glad, 1.0e6)
    _check(dolphin != null, "no dolphin of the pod in Lošinj")
    dolphin.position = glad.swimmer.position + Vector2(10.0, 0.0)
    for k in 3:
        glad.event("bow_ride", {"at": glad.swimmer.position})
    _check(
        glad.harbour.show_score == plain.harbour.show_score + 3 * Harbour.SHOW_POINTS,
        (
            "the glad pod's leaps gave %d, not %d"
            % [glad.harbour.show_score, plain.harbour.show_score + 30]
        )
    )


func _check_rangers(data: RegionData) -> void:
    var world := _world(data)
    var rangers := world.rangers
    _check(rangers.boat != null, "no rangers' boat in Lošinj")
    if rangers.boat == null:
        return
    _check(world.creatures.has(rangers.boat), "the rangers' boat is not in the sea")
    _check(rangers.boat.route.size() >= 2, "the rangers' boat has no patrol")
    for k in 6:
        world.event("picked", {"thing": "litter"})
    _check(rangers.is_fond(), "six pieces of litter did not make the rangers fond")
    # A boat tearing past the pod calls them; near it, it slows down.
    var tearing: Creature = null
    for creature in world.creatures:
        if creature.kind == "boat" and creature.id.begins_with("sailing"):
            tearing = creature
            break
    var cruise := tearing.cruise
    world.event("boat_tearing", {"boat": tearing, "at": tearing.position})
    _check(rangers.called_to == tearing, "the rangers did not answer the call")
    _check(rangers.boat.mode == Creature.Mode.GO, "the rangers' boat does not sail to the boat")
    rangers.boat.position = tearing.position + Vector2(10.0, 0.0)
    world.take_events()
    rangers.step(world, DT)
    _check(_count(world.take_events(), "rangers_slow") == 1, "the rangers did not slow the boat")
    _check(tearing.cruise < cruise, "the boat did not slow down")
    _check(rangers.boat.mode == Creature.Mode.ROUTE, "the rangers did not go back to the patrol")
    world.time += Rangers.SLOW_FOR + 1.0
    rangers.step(world, DT)
    _check(is_equal_approx(tearing.cruise, cruise), "the boat never sped up again")
    # Fond, a badge by their boat, once.
    world.take_events()
    for k in 20:
        world.swimmer.position = rangers.boat.position + Vector2(5.0, 0.0)
        rangers.step(world, DT)
        world.time += DT
    _check(_count(world.take_events(), "ranger_badge") == 1, "the fond rangers gave no badge")


## Near the fishermen's boat, the rangers cool the heat twice as fast.
func _check_rangers_calm(data: RegionData) -> void:
    var alone := _world(data)
    var with_rangers := _world(data)
    for world: World in [alone, with_rangers]:
        world.harbour.heat = 2.0
    var fishing := Harbour._fishing_boat(with_rangers)
    with_rangers.rangers.boat.position = fishing.position + Vector2(30.0, 0.0)
    alone.rangers.boat.position = Harbour._fishing_boat(alone).position + Vector2(3000.0, 0.0)
    for world: World in [alone, with_rangers]:
        for k in 60:
            world.harbour.step(world, 1.0)
    _check(
        with_rangers.harbour.heat < alone.harbour.heat - 0.5,
        (
            "the rangers did not calm the fishermen (%.2f, %.2f)"
            % [with_rangers.harbour.heat, alone.harbour.heat]
        )
    )


## Each town by its taste: litter by Veli Lošinj (a fishing town) counts two
## there and nothing at a town far away; a show by Mali Lošinj (a summer
## town) two; liked, the town cheers once when she swims by.
func _check_towns(data: RegionData) -> void:
    var world := _world(data)
    var folk := world.townsfolk
    _check(folk.towns.has("veli_losinj"), "Veli Lošinj is not a town of Lošinj")
    _check(folk.taste_of("veli_losinj") == Townsfolk.FISHING, "Veli Lošinj is no fishing town")
    var veli: Vector2 = folk.towns["veli_losinj"]
    var far := ""
    for place: String in folk.towns:
        if (folk.towns[place] as Vector2).distance_to(veli) > Townsfolk.REACH * 1.5:
            far = place
    world.event("picked", {"thing": "litter", "at": veli})
    _check(
        int(folk.points["veli_losinj"]) == 2,
        "litter by Veli Lošinj gave it %d" % folk.points["veli_losinj"]
    )
    _check(int(folk.points[far]) == 0, "litter by Veli Lošinj counted at %s" % far)
    var mali: Vector2 = folk.towns["mali_losinj"]
    var before := int(folk.points["mali_losinj"])
    world.event("show_over", {"score": 60, "at": mali})
    _check(int(folk.points["mali_losinj"]) == before + 2, "a show by Mali Lošinj did not count two")
    for k in 8:
        world.event("picked", {"thing": "litter", "at": veli})
    _check(folk.likes("veli_losinj"), "Veli Lošinj does not like her after much litter")
    world.take_events()
    for k in 30:
        world.swimmer.position = veli
        folk.step(world, DT)
        world.time += DT
    _check(_count(world.take_events(), "town_cheer") >= 1, "Veli Lošinj did not cheer")
    world.take_events()
    for k in 30:
        folk.step(world, DT)
        world.time += DT
    _check(_count(world.take_events(), "town_cheer") == 0, "the town cheered again at once")


func _check_save(data: RegionData) -> void:
    var world := _world(data)
    world.pod_mood.mood = 81.0
    world.rangers.points = 9
    world.townsfolk.points["osor"] = 17
    var loaded := _world(data)
    loaded.from_dict(world.to_dict())
    _check(is_equal_approx(loaded.pod_mood.mood, 81.0), "the pod's mood was not saved")
    _check(loaded.rangers.points == 9, "the rangers' points were not saved")
    _check(int(loaded.townsfolk.points["osor"]) == 17, "the towns' points were not saved")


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
