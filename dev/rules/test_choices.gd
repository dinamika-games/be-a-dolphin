extends SceneTree

## The choices of the missions and their flags (MISSIONS.md, "Choices, for
## children"): a choice is asked when Mira stops by the speaker, the answer
## picked sets its flag (and clears the other's), gives its points, and its
## steps run next in the same mission; the flags open and close missions
## (requires_flags, excludes_flags), a story mission closed by them is passed
## over, a story mission waits for its `after`, a pod mission closed by them
## does not hold back the next; the flags are saved with the session, and a
## choice made is not asked again when the mission starts over after a load.
## The bot answers first or second as told: run with
## `godot --headless --path . --script dev/rules/test_choices.gd`.

const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 30.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")

    for answer: int in [0, 1]:
        var world := _world(data)
        var mission := _choice_mission()
        world.runner.catalog.append(mission)
        world.runner.accept(mission, world)
        var bot := Bot.new("typical", "first" if answer == 0 else "second")
        var asked := false
        var ended_at := Vector2.INF
        var invariants := Invariants.new()
        invariants.begin(world)
        while world.time < 600.0 and not world.runner.is_done(mission.id):
            bot.decide(world, DT)
            world.step(DT, bot.supermans, bot.bank, bot.holding)
            var broken := invariants.failure(world, DT, roundi(world.time / DT))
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
    quit(1 if failures > 0 else 0)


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
