extends SceneTree

## The regions and the journeys between them (Regions, Journey; DESIGN.md
## section 2): a region opens with the mission that opens it and stays open; a
## step of another region points to the start of the route there; swimming out
## on the route makes the world of the next region, with the mission at the
## same step, the homes of the characters of both regions kept, and the way
## back open. Run with
## `godot --headless --path . --script dev/rules/test_journeys.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    _check(Regions.of_place("brijuni") == "istria", "brijuni is not in Istria")
    _check(Regions.of_place("veli_losinj") == "losinj", "veli_losinj is not in Lošinj")
    _check(Regions.of_character("jadra").has("istria"), "Jadra does not live in Istria")
    _check(Journey.region_to_start_at("coast:fazana") == "istria", "start at Fažana")
    _check(Journey.region_to_start_at("veli_losinj") == "losinj", "start at Veli Lošinj")
    _check(Journey.region_of({}) == Regions.HOME, "an old save is in the home waters")

    var catalog := MissionRunner.load_catalog()
    var world := World.new(Regions.data("losinj"), catalog, 3)
    var runner := world.runner
    _check(not Regions.open(runner).has("istria"), "Istria is open from the start")
    var friend := runner.by_id("nonas_old_friend")
    _check(friend != null and friend.opens_region == "istria", "no mission opens Istria")
    for mission in catalog:
        if mission.story and mission.number <= 7:
            runner.done[mission.id] = 1
    world.reputation.points = int(Reputation.STARTS[3])
    world.begin()
    runner.accept(friend, world)
    _check(Regions.open(runner).has("istria"), "Istria is not open once the mission is taken")
    var run := runner.errands[0]
    _check(run.state.away == "istria", "the step at the Brijuni is not away")
    var exit := world.region.place(world.data.exits["istria"])
    _check(world.target().distance_to(exit) < 1.0, "the arrow does not point to the route")
    _check(
        str(runner.objectives(world)[0][1]).contains("Istria"),
        "the objective does not name the route: %s" % runner.objectives(world)
    )
    world.step(DT, 0, 0.0, false)
    _check(runner.errands.size() == 1 and run.index == 0, "an away step went on")

    # With a treasure in her beak no journey begins: the arrow brings it home first.
    var treasure: Treasure = world.data.treasures[0]
    world.carrying = treasure.id
    var recipient := world.character(treasure.recipient)
    _check(
        world.target().distance_to(recipient.position) < 1.0,
        "the arrow points to the route while Mira carries a treasure, and no journey begins"
    )
    world.carrying = ""
    _check(world.target().distance_to(exit) < 1.0, "no way to the route without the treasure")

    # She has just arrived by this very route (blown back by a chase): the
    # arrow holds her at its start, so the journey is due after a moment.
    world.swimmer.position = exit
    world.set_meta("journey_armed", {})
    world.set_meta("arrived_at", world.time)
    _check(Journey.due(world) == "", "a journey due at once on arriving")
    world.time += Journey.STAY + 1.0
    _check(Journey.due(world) == "istria", "the arrow holds her on the route, and none is due")
    runner.errands.clear()
    _check(Journey.due(world) == "", "a journey due that no mission sends her on")
    runner.errands.append(run)
    world.remove_meta("arrived_at")

    # Kora lives elsewhere now (a mission moved her home): kept over the journeys.
    var kora := world.character("kora")
    kora.home = world.region.place("cikat")

    # On the route, after being away from it: the journey is due.
    world.swimmer.position = exit + Vector2(200.0, 0.0)
    _check(Journey.due(world) == "", "a journey due far from the route")
    world.swimmer.position = exit
    var to := Journey.due(world)
    _check(to == "istria", "no journey due on the route: '%s'" % to)
    if to != "istria":
        quit(1)
        return
    var istria := Journey.travel(world, to)
    _check(istria.data.id == "istria", "the journey did not reach Istria")
    var arrival := istria.region.place(istria.data.exits["losinj"])
    _check(
        istria.swimmer.position.distance_to(arrival) < 40.0,
        "Mira is not at the end of the route: %s" % istria.swimmer.position
    )
    _check(istria.time == world.time, "the time was not kept")
    _check(istria.runner.errands.size() == 1, "the mission was lost on the journey")
    var there := istria.runner.errands[0]
    _check(not there.state.is_away(), "the step is still away in Istria")
    _check(
        istria.target().distance_to(istria.region.place("brijuni")) < 1.0,
        "the arrow does not point to the Brijuni"
    )
    _check(Journey.due(istria) == "", "a journey back due on arriving")
    var saved := WorldSave.to_dict(istria)
    _check(saved["region"] == "istria", "the save does not say Istria")

    # The mission goes on at its second step after a journey (not from its first).
    there.index = 1
    there.state = there.current().new_state()
    var back := Journey.travel(istria, "losinj")
    _check(back.data.id == "losinj", "the way back did not reach Lošinj")
    _check(
        back.runner.errands.size() == 1 and back.runner.errands[0].index == 1,
        "the mission did not keep its step over the journey"
    )
    _check(
        back.character("kora").home.distance_to(back.region.place("cikat")) < 1.0,
        "Kora's home was lost over two journeys"
    )

    # Through a save in Istria and loading it: still in Istria, the homes kept.
    var loaded := World.new(Regions.data(Journey.region_of(saved)), catalog, 4)
    loaded.from_dict(saved)
    _check(loaded.data.id == "istria", "the save did not load in Istria")
    var home_again := Journey.travel(loaded, "losinj")
    _check(
        home_again.character("kora").home.distance_to(home_again.region.place("cikat")) < 1.0,
        "Kora's home was lost through a save"
    )

    # Every step of a mission names places and characters of a region.
    for mission in catalog:
        for step in mission.steps:
            for property in step.get_property_list():
                if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
                    continue
                if property["name"] in ["place", "to_place", "from", "to", "gather_at", "home"]:
                    var place := str(step.get(property["name"]))
                    _check(
                        place == "" or Regions.of_place(place) != "",
                        "%s: no region has the place %s" % [mission.id, place]
                    )

    print("test_journeys: %s" % ("OK" if failures == 0 else "%d failures" % failures))
    quit(0 if failures == 0 else 1)


func _check(ok: bool, what: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + what)
