extends SceneTree

## The sessions and the second player: a session keeps its dolphins and the
## sea, is listed, opened and deleted; the texts take the player's name and
## pronouns; the partner swims from its own strokes, catches fish for the
## shared count, is carried back when it strays, and is saved: run with
## `godot --headless --path . --script dev/rules/test_sessions.gd`.

const DIRECTORY := "user://test_sessions_rules"

var failures := 0


func _initialize() -> void:
    Session.directory = DIRECTORY
    for session in Session.all():
        Session.remove(session.id)
    _check(Session.all().is_empty(), "the test directory is not empty")

    # Without a session, Mira is "she".
    Session.current = null
    var words := Session.words()
    _check(words["mira"] == "Mira" and words["she"] == "she", "the default words are wrong")

    # A session of two.
    var players: Array[Dictionary] = [Session.new_player(0), Session.new_player(1)]
    players[0]["name"] = "Luka"
    players[0]["female"] = false
    players[0]["nick"] = 3
    players[0]["look"] = DolphinLook.starting(0)
    players[1]["look"] = DolphinLook.starting(1)
    var session := Session.make(players)
    _check(session.player_count() == 2, "the session has %d players" % session.player_count())
    _check(session.name_of(1) == "Niko", "the second player is not Niko by default")

    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 3)
    world.begin()
    Session.current = session
    words = Talk.names()
    _check(
        words["mira"] == "Luka" and words["she"] == "he" and words["her"] == "him",
        "the words do not follow the player: %s" % words
    )
    world.remark("", tr("{mira} was hurt too badly. The veterinarian looks after {her}."))
    _check(
        world.remark_text == "Luka was hurt too badly. The veterinarian looks after him.",
        "the remark is %s" % world.remark_text
    )

    # The partner swims beside Mira, from its own strokes (no one talking).
    var partner := Partner.new(world)
    _check(
        partner.swimmer.position.distance_to(world.swimmer.position) < Partner.BESIDE + 5.0,
        "the partner starts far from Mira"
    )
    var start := partner.swimmer.position
    for k in 300:
        _step_quietly(world)
        partner.step(world, 1.0 / 30.0, 1 if k % 45 == 0 else 0, 0.3, false)
    _check(partner.swimmer.position.distance_to(start) > 10.0, "the partner does not swim")
    _check(partner.swimmer.supermans >= 6, "the partner's strokes are not counted")

    # A fish right ahead is caught, and counted for the pair.
    var caught_before := world.caught("")
    var school := world.spawn_shoal(
        "mullet", partner.swimmer.position + partner.swimmer.forward() * 3.0, 1, false
    )
    school.fish[0].position = partner.swimmer.position + partner.swimmer.forward() * 3.0
    partner.hunger.full = 0.5
    _step_quietly(world)
    partner.step(world, 1.0 / 30.0, 1, 0.0, false)
    _check(world.caught("") == caught_before + 1, "the partner's fish is not counted")
    _check(partner.hunger.full > 0.5, "the partner's fish does not feed it")

    # Too far, it is carried back to Mira.
    partner.swimmer.position = world.region.to_sea(
        world.swimmer.position + Vector2(Partner.TETHER + 40.0, 0.0), 6.0
    )
    var far := partner.swimmer.position.distance_to(world.swimmer.position)
    for k in 600:
        _step_quietly(world)
        partner.step(world, 1.0 / 30.0, 0, 0.0, false)
    var near := partner.swimmer.position.distance_to(world.swimmer.position)
    _check(near < far - 20.0, "the partner strays on (%.0f m, was %.0f m)" % [near, far])

    # Saved and opened again.
    partner.experience.add(50)
    session.world = world.to_dict()
    session.partner = partner.to_dict()
    _check(session.save(), "the session is not saved")
    var listed := Session.all()
    _check(listed.size() == 1 and listed[0].id == session.id, "the session is not listed")
    var opened := Session.open(session.id)
    _check(opened != null, "the session does not open")
    if opened != null:
        _check(opened.name_of(0) == "Luka" and not opened.is_female(0), "the first player changed")
        _check(int(opened.players[0]["nick"]) == 3, "the nick is not kept")
        _check(
            DolphinLook.body(opened.players[1]["look"]) == DolphinLook.body(players[1]["look"]),
            "the body of the second player is not kept"
        )
        var again := World.new(data, MissionRunner.load_catalog(), 4)
        again.from_dict(opened.world)
        _check(
            again.swimmer.position.distance_to(world.swimmer.position) < 5.0,
            "Mira is not where she was"
        )
        var second := Partner.new(again)
        second.from_dict(again, opened.partner)
        _check(
            (
                second.experience.points + second.experience.level * 1000
                == partner.experience.points + partner.experience.level * 1000
            ),
            "the partner's experience is not kept"
        )

    # The dolphins changed on the start screen: the sea and the progress stay.
    if opened != null:
        var changed: Array[Dictionary] = [opened.players[0].duplicate(true)]
        changed[0]["name"] = "  Bura  "
        changed[0]["female"] = true
        changed[0]["nick"] = 1
        changed[0]["look"]["body"] = "cliff_08"
        opened.change_players(changed)
        _check(opened.save(), "the changed session is not saved")
        var reopened := Session.open(session.id)
        _check(reopened.name_of(0) == "Bura" and reopened.is_female(0), "the change is lost")
        _check(int(reopened.players[0]["nick"]) == 1, "the changed nick is lost")
        _check(
            DolphinLook.body(reopened.players[0]["look"]) == "cliff_08", "the changed body is lost"
        )
        _check(reopened.name_of(1) == "Niko", "the second player changed with the first")
        var was: Array = opened.world["position"]
        var now: Array = reopened.world["position"]
        _check(
            (
                int(reopened.world["xp"]) == int(opened.world["xp"])
                and is_equal_approx(float(now[0]), float(was[0]))
                and is_equal_approx(float(now[1]), float(was[1]))
            ),
            "changing the dolphins changed the sea"
        )
        Session.current = reopened
        _check(Talk.names()["mira"] == "Bura", "the texts do not take the changed name")

    # Who swims this time: the first alone keeps the second dolphin as it was.
    if opened != null:
        var reopened := Session.open(session.id)
        _check(reopened.swimming_count() == 2, "both do not swim by default")
        reopened.swim(1)
        _check(reopened.swimming_count() == 1, "the first does not swim alone")
        _check(reopened.player_count() == 2, "swimming alone drops the second dolphin")
        _check(reopened.save(), "the session of one swimmer is not saved")
        var alone := Session.open(session.id)
        _check(alone.swimming_count() == 1, "who swims is not kept")
        _check(alone.partner == reopened.partner, "the waiting partner changed")
        alone.swim(2)
        _check(alone.swimming_count() == 2, "both do not swim again")

    # A session of one takes a friend: a second dolphin is added.
    var lone: Array[Dictionary] = [Session.new_player(0)]
    var solo := Session.make(lone)
    _check(solo.swimming_count() == 1, "a session of one swims with %d" % solo.swimming_count())
    solo.swim(2)
    _check(
        solo.player_count() == 2 and solo.swimming_count() == 2 and solo.name_of(1) == "Niko",
        "the friend does not join"
    )
    _check(
        not (solo.players[1]["look"] as Dictionary).is_empty(), "the friend's dolphin has no look"
    )
    # An old file without the choice: everyone swims.
    _check(Session.from_dict({"players": players}).swimming_count() == 2, "old files swim alone")

    # Deleted for good.
    Session.remove(session.id)
    _check(Session.all().is_empty(), "the session is not deleted")
    _check(Session.current == null, "the deleted session is still played")

    if failures == 0:
        print("PASS test_sessions")
    else:
        print("FAIL test_sessions: %d failures" % failures)
    quit(1 if failures > 0 else 0)


## A step of the world in which no one talks (a conversation would stop both).
func _step_quietly(world: World) -> void:
    world.step(1.0 / 30.0, 0, 0.0, false)
    world.conversation = null
    world.talk.queue.clear()


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: ", message)
