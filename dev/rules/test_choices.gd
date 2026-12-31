extends "res://dev/rules/rule_test.gd"

## The choices of the missions and their flags (MISSIONS.md, "Choices, for
## children"): a choice is asked when Mira stops by the speaker, the answer
## picked sets its flag (and clears the other's), gives its points, and its
## steps run next in the same mission; the flags open and close missions
## (requires_flags, excludes_flags), a story mission closed by them is passed
## over, a story mission waits for its `after`, a pod mission closed by them
## does not hold back the next; the flags are saved with the session, and a
## choice made is not asked again when the mission starts over after a load.
## Mira is put where the arrow points, and answers first or second. Run with
## `godot --headless --path . --script dev/rules/test_choices.gd`.

const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 30.0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")

    for answer: int in [0, 1]:
        var world := _world(data)
        var characters: Array[Creature] = []
        characters.assign(world.characters.values())
        quieten(world, characters)
        var mission := _choice_mission()
        world.runner.catalog.append(mission)
        world.runner.accept(mission, world)
        var asked := false
        var ended_at := Vector2.INF
        var invariants := Invariants.new()
        invariants.begin(world)
        while world.time < 600.0 and not world.runner.is_done(mission.id):
            var broken := ""
            if follow_the_arrow(world, DT, -1.0 if answer == 0 else 1.0):
                invariants = Invariants.new()
                invariants.begin(world)
            else:
                broken = invariants.failure(world, DT, roundi(world.time / DT))
            if broken != "":
                _check(false, "answer %d" % answer + ": " + broken)
                break
            for event: Dictionary in world.take_events():
                if str(event["kind"]) == "asked":
                    asked = true
                elif str(event["kind"]) == "mission_done":
                    ended_at = world.swimmer.position
        var flag := "test_left" if answer == 0 else "test_right"
        var other := "test_right" if answer == 0 else "test_left"
        _check(asked, "answer %d: the choice was never asked" % answer)
        _check(world.runner.is_done(mission.id), "answer %d: the mission is not done" % answer)
        _check(world.has_flag(flag), "answer %d: the flag %s is not set" % [answer, flag])
        _check(not world.has_flag(other), "answer %d: the other flag is set too" % answer)
        _check(
            _ended_at_place(world, ended_at, answer),
            "answer %d: the steps of the answer did not run" % answer
        )
        if answer == 0:
            _check(world.pods.points["cliff"] == 7, "the points of the answer were not given")
        else:
            _check(world.pods.points["cliff"] == 0, "the other answer's points were given")

    # The gates of the flags.
    var world := _world(data)
    var runner := world.runner
    var gated := Mission.new()
    gated.id = "gated"
    gated.story = false
    gated.giver = "iva"
    gated.requires_flags = ["test_left"]
    gated.excludes_flags = ["test_never"]
    runner.catalog.append(gated)
    runner._offered_by["iva"] = [gated]
    _check(runner.offer_from("iva", 15) == null, "a mission is offered without its flag")
    runner.set_flag("test_left")
    _check(runner.offer_from("iva", 15) == gated, "a mission is not offered with its flag")
    runner.set_flag("test_never")
    _check(runner.offer_from("iva", 15) == null, "a mission is offered with a flag it excludes")
    runner.set_flag("", ["test_never"])
    _check(not runner.has_flag("test_never"), "a flag is not cleared")

    # A story mission closed by the flags is passed over; one waits for its `after`.
    var stories: Array[Mission] = []
    for mission in runner.catalog:
        if mission.story:
            runner.done[mission.id] = 1
    runner.story = null
    for k in 3:
        var story := Mission.new()
        story.id = "story_%d" % k
        story.number = 100 + k
        story.giver = "nona"
        stories.append(story)
        runner.catalog.append(story)
    stories[0].requires_flags = ["test_right"]
    stories[1].after = "some_errand"
    _check(
        runner.next_story() == stories[1], "a story mission closed by the flags is not passed over"
    )
    _check(
        runner.offer_from("nona", 15) != stories[1], "a story mission is offered before its after"
    )
    runner.done["some_errand"] = 1
    _check(
        runner.offer_from("nona", 15) == stories[1],
        "a story mission is not offered after its after"
    )

    # A pod mission closed by the flags does not hold back the next number
    # (the pod missions of the game are done).
    for mission in runner.catalog:
        if mission.pod != "":
            runner.done[mission.id] = 1
    var first_pod := Mission.new()
    first_pod.id = "pod_first"
    first_pod.story = false
    first_pod.pod = "cliff"
    first_pod.number = 90
    first_pod.giver = "vela"
    first_pod.requires_flags = ["test_right"]
    var next_pod := first_pod.duplicate() as Mission
    next_pod.id = "pod_next"
    next_pod.number = 91
    next_pod.requires_flags = []
    runner.catalog.append_array([first_pod, next_pod])
    runner._offered_by["vela"] = [first_pod, next_pod]
    _check(runner.offer_from("vela", 15) == next_pod, "a closed pod mission holds back the next")

    _check_nobody_shared()
    _check_gold_leads_on(data)

    # Saved with the session; a choice made is not asked again after a load.
    var players: Array[Dictionary] = [Session.new_player(0)]
    var session := Session.make(players)
    world.runner.done.erase("choice_test")
    var mission := _choice_mission()
    runner.catalog.append(mission)
    runner.accept(mission, world)
    session.world = JSON.parse_string(JSON.stringify(world.to_dict())) as Dictionary
    _check(session.flags().has("test_left"), "the session does not keep the flags")
    var loaded := World.new(data, runner.catalog, 7)
    loaded.from_dict(session.world)
    _check(loaded.has_flag("test_left"), "the flags are not loaded")
    var run := loaded.runner.story if loaded.runner.story != null else loaded.runner.errands[0]
    loaded.step(DT, 0, 0.0, false)
    _check(run.index >= 1, "a choice made is asked again after a load")
    _check(
        run.steps.size() == mission.steps.size() + 1,
        "the steps of the answer made are not put in after a load"
    )
    _check(loaded.pods.points["cliff"] == 0, "a choice made gives its points again after a load")

    print("choices: %d failures" % failures)
    finish()


## A world where every story is told and no errand is offered.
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
    world.reputation.points = Reputation.STARTS[6]
    world.swimmer.position = world.region.to_sea(
        world.character("iva").position + Vector2(40, 0), 4.0
    )
    return world


## Iva asks: left (a swim to Veli Lošinj, and points of the cliff pod) or
## right (a swim to the east sea).
func _choice_mission() -> Mission:
    var mission := Mission.new()
    mission.id = "choice_test"
    mission.title = "Choice test"
    mission.story = false
    mission.giver = "iva"
    var choice := ChoiceStep.new()
    choice.speaker = "iva"
    choice.lines = ["Who first?"]
    choice.done_lines = ["Go on, then!"]
    var left := ChoiceOption.new()
    left.answer = "Left!"
    left.flag = "test_left"
    left.lines = ["Left it is."]
    left.pod_points = {"cliff": 7}
    var to_left := SwimToStep.new()
    to_left.place = "veli_losinj"
    to_left.radius = 30.0
    left.steps = [to_left]
    var right := ChoiceOption.new()
    right.answer = "Right!"
    right.flag = "test_right"
    var to_right := SwimToStep.new()
    to_right.place = "east_sea"
    to_right.radius = 30.0
    right.steps = [to_right]
    choice.options = [left, right]
    mission.steps = [choice]
    return mission


func _ended_at_place(world: World, at: Vector2, answer: int) -> bool:
    var place := "veli_losinj" if answer == 0 else "east_sea"
    return at != Vector2.INF and at.distance_to(world.region.place(place)) < 35.0


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)


## Two missions under way never share whom they move: while the falkuša is led
## to Palagruža, she does not offer her regatta, nor does a game saved with
## both under way go on with both.
func _check_nobody_shared() -> void:
    var data: RegionData = load("res://data/regions/vis/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    var runner := world.runner
    var story := runner.by_id("the_far_rock")
    var regatta := runner.by_id("the_falkusa_regatta")
    for mission in runner.catalog:
        if mission.story and mission.number < story.number:
            runner.done[mission.id] = 1
        elif not mission.story and mission != regatta:
            runner.resting[mission.id] = 1.0e9
    runner.set_flag("storm_fisher_first")
    runner.story = null
    runner.errands.clear()
    var who := "komiza_falkusa"
    _check(runner.offer_from(who, 15) == story, "the falkuša does not offer the far rock")
    runner.accept(regatta, world)
    _check(runner.offer_from(who, 15) == null, "the far rock is offered during the regatta")
    runner.errands.clear()
    _check(runner.offer_from(who, 15) == story, "the far rock is not offered after the regatta")
    runner.accept(story, world)
    _check(runner.offer_from(who, 15) == null, "the regatta is offered on the way to Palagruža")
    var saved := runner.to_dict()
    saved["running"] = [story.id, regatta.id]
    runner.story = null
    runner.from_dict(saved, world)
    _check(runner.story != null and runner.errands.is_empty(), "a game goes on with both of them")
    runner.story = null
    runner.done[story.id] = 1
    for mission in runner.catalog:
        if mission.story:
            runner.done[mission.id] = 1
    _check(runner.offer_from(who, 15) == regatta, "the regatta is not offered after the far rock")


## What the story waits for has a gold shell: after "Nona's whistle", whoever
## follows only the gold shells (a mission taken is done at once here) comes to
## the great gathering, and then to "News from the south"; the errands that
## come again stay white, and so does all once the story goes on.
func _check_gold_leads_on(data: RegionData) -> void:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    var runner := world.runner
    for mission in runner.catalog:
        if mission.story and mission.number < 15:
            runner.done[mission.id] = 1
    runner.story = null
    var step := 11
    var small: Array[Mission] = [
        runner.by_id("news_from_ilovik"), runner.by_id("ride_with_the_sailors")
    ]
    var taken: Array[String] = []
    while taken.size() < 20 and not runner.is_done("the_great_gathering"):
        var gold: Mission = null
        _check(_gold(world, step, small), "two errands put out the gold shell")
        for id: String in world.characters:
            var offer := runner.offer_from(id, step)
            if runner.shell_of(id, step) == "story":
                gold = offer
                _check(offer.number > 0, "%s has a gold shell" % offer.id)
        if gold == null:
            break
        taken.append(gold.id)
        runner.done[gold.id] = 1
        runner.pods.reward(world, gold)
    print("  the gold shells: %s" % ", ".join(taken))
    _check(runner.is_done("the_great_gathering"), "the gold shells do not lead on")
    _check(runner.shell_of("nona", step) == "story", "the news from the south has no gold shell")
    for mission in runner.catalog:
        if not mission.story:
            _check(not Pods.lead_to_story(runner, mission), "%s still leads on" % mission.id)


## Whether somebody has a gold shell while Mira does two small errands already,
## the arrow points to that mission first once she takes it, and nobody offers
## a fourth.
func _gold(world: World, step: int, small: Array[Mission]) -> bool:
    var runner := world.runner
    for errand in small:
        runner.accept(errand, world)
    var found := false
    for id: String in world.characters:
        var offer := runner.offer_from(id, step)
        if offer == null:
            continue
        _check(runner.shell_of(id, step) == "story", "%s is offered as a third" % offer.id)
        if not found:
            found = true
            runner.accept(offer, world)
            _check(runner.runs()[0].mission == offer, "%s waits behind the errands" % offer.id)
            for other: String in world.characters:
                _check(runner.offer_from(other, step) == null, "%s offers a fourth" % other)
            runner.errands.erase(runner.runs()[0])
    runner.errands.clear()
    return found
