extends "res://dev/rules/rule_test.gd"

## Groups that give work (TODO.md item 8): the fishermen, the sailors, the
## rangers and the towns offer errands (Mission.group) only once they like
## Mira enough (World.liking, Mission.requires_liking); work done makes the
## group like her more; two rival errands (Mission.rival) close each other
## for a while when one is taken, and either pays; the job board
## (Talk.open_offers) lists the offers of several groups at once,
## the nearest first.
## Run with `godot --headless --path . --script dev/rules/test_groups.gd`.

const STEP := 5


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_liking(data)
    _check_gates(data)
    _check_rivals(data)
    _check_board(data)
    _check_sailors_cheer(data)
    if failures == 0:
        print("PASS test_groups")
    finish()


func _check_liking(data: RegionData) -> void:
    var world := _world(data)
    _check(world.liking(Harbour.FISHERMEN) == 0, "the fishermen like her from the start")
    world.harbour.fondness[Harbour.FISHERMEN] = Harbour.FOND
    _check(world.liking(Harbour.FISHERMEN) == 1, "fond fishermen do not like her")
    world.rangers.points = 30
    _check(world.liking(Rangers.ID) == 3, "the rangers at 30 points do not like her most")
    world.townsfolk.points["mali_losinj"] = Townsfolk.STARTS[2]
    _check(world.liking("mali_losinj") == 2, "Mali Lošinj does not like her")
    _check(world.liking("nowhere") == 0, "an unknown group likes her")
    # Work done for a group: it likes her more.
    for group: String in [Harbour.SAILORS, Rangers.ID, "veli_losinj"]:
        var before := _points(world, group)
        world.event("mission_done", {"title": "", "story": false, "group": group})
        _check(_points(world, group) > before, "work for %s did not make it like her more" % group)


func _check_gates(data: RegionData) -> void:
    var world := _world(data)
    var runner := world.runner
    var nets := runner.by_id("sardines_for_the_nets")
    var patrol := runner.by_id("the_rangers_litter_patrol")
    _check(nets != null and patrol != null, "the errands of the groups are missing")
    if nets == null or patrol == null:
        return
    _check(runner._is_open(patrol, STEP), "the rangers' patrol (no liking needed) is closed")
    _check(not runner._is_open(nets, STEP), "the fishermen offer work before they like her")
    world.harbour.fondness[Harbour.FISHERMEN] = Harbour.FOND
    _check(runner._is_open(nets, STEP), "fond fishermen offer no work")


func _check_rivals(data: RegionData) -> void:
    var world := _world(data)
    var runner := world.runner
    world.harbour.fondness[Harbour.FISHERMEN] = Harbour.FOND
    world.rangers.points = Rangers.FOND
    var nets := runner.by_id("sardines_for_the_nets")
    var reserve := runner.by_id("sardines_for_the_reserve")
    _check(
        runner._is_open(nets, STEP) and runner._is_open(reserve, STEP),
        "the rivals are not both open"
    )
    _check(runner.offer_from("rangers", STEP) != null, "the rangers offer nothing")
    runner.accept(nets, world)
    _check(not runner._is_open(reserve, STEP), "the rival stays open while the other runs")
    _check(
        float(runner.resting.get(reserve.id, 0.0)) >= MissionRunner.RIVAL_REST,
        "the rival does not rest after the other was taken"
    )
    # Pairs are both ways, even when only one names the other.
    _check(runner._rivals.get(reserve.id, []).has(nets.id), "the rivals are not paired both ways")
    var shows := runner.by_id("a_show_for_mali_losinj")
    _check(
        runner._rivals.get(shows.id, []).has("a_show_for_veli_losinj"),
        "the towns' shows are no rivals"
    )


func _check_board(data: RegionData) -> void:
    var world := _world(data)
    world.harbour.fondness[Harbour.FISHERMEN] = Harbour.FOND
    world.harbour.fondness[Harbour.SAILORS] = Harbour.FOND
    world.rangers.points = Rangers.FOND
    world.talk.update_shells(world)
    var offers := world.talk.open_offers(world)
    var groups := {}
    for offer in offers:
        groups[offer["group"]] = true
    _check(
        groups.size() >= 3,
        "the board lists the offers of only %d groups: %s" % [groups.size(), groups.keys()]
    )
    for k in range(1, offers.size()):
        _check(
            (
                float(offers[k - 1]["distance"]) <= float(offers[k]["distance"])
                or (bool(offers[k - 1]["story"]) and not bool(offers[k]["story"]))
            ),
            "the board is not the story first, then the nearest"
        )


## The sailors cheer as soon as they see her, though she swims on: no question,
## and the errand is done and paid at once (Mission.taken_within). Farther off
## nothing happens, and the boat rests before it asks again.
func _check_sailors_cheer(data: RegionData) -> void:
    var world := _world(data)
    var id := "ride_with_the_sailors"
    world.harbour.fondness[Harbour.SAILORS] = Harbour.FOND
    var mission := world.runner.by_id(id)
    var boat := world.character(mission.giver)
    var near := mission.taken_within
    _check(near > 0.0, "the sailors ask a question")
    for off: float in [near + 5.0, near - 2.0]:
        world.swimmer.position = boat.position + Vector2(off, 0.0)
        world.swimmer.since_kick = 0.0
        world.talk.update_shells(world)
        world.talk.maybe_talk(world)
        world.runner.step(world, 0.05)
        _check(
            world.runner.is_done(id) == (off < near),
            (
                "%.0f m from the sailors the errand is wrongly %s"
                % [off, "open" if off < near else "done"]
            )
        )
    _check(world.runner.errands.is_empty(), "the sailors' errand goes on after the cheer")
    _check(world.talk.queue.size() == 1, "the sailors do not cheer")
    _check(
        world.talk.queue.all(func(t: Conversation) -> bool: return t.answers.is_empty()),
        "the sailors' cheer asks for an answer"
    )
    _check(world.runner.offer_from(mission.giver, STEP) != mission, "the cheer comes at once again")


func _points(world: World, group: String) -> int:
    match group:
        Harbour.SAILORS, Harbour.FISHERMEN:
            return int(world.harbour.fondness[group])
        Rangers.ID:
            return world.rangers.points
    return int(world.townsfolk.points.get(group, 0))


func _world(data: RegionData) -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
    world.runner.story = null
    world.talk.queue.clear()
    world.conversation = null
    world.reputation.points = 1000
    world.update_reputation_ceiling()
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
