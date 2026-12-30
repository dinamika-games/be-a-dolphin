extends SceneTree

## Oki hides from a dolphin rushing in, offers its errand to one gliding in,
## and the bot finishes the errand: run with
## `godot --headless --path . --script dev/rules/test_oki.gd`.
##
## The bot starts a little way out from Oki, with the experience of a player to
## whom Oki offers this errand (as play_mission.gd builds its worlds). It once
## started at Veli Lošinj at the first level: since Mira swims slower, the 2 km
## round the island took her longer than the first free shark takes to come,
## and the bot turned back for it before it ever met Oki.

const Learnt := preload("res://dev/missions/learnt.gd")
const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 30.0
## Far enough to come in from full strokes and glide the last 40 metres.
const START_OUT := 120.0
## Oki offers the errand from this step of the reputation on.
const STEP := 7


func _initialize() -> void:
    var failures := 0
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 3)
    world.begin()
    # Every story is told, the reputation at Cave diver: only errands are left.
    for mission in world.runner.catalog:
        if mission.story:
            world.runner.done[mission.id] = 1
            if mission.reputation <= STEP:
                world.experience.add(mission.xp)
        elif mission.giver != "oki":
            world.runner.resting[mission.id] = 1.0e9
    world.runner.story = null
    # begin() offered the first story, done now: Mira must not take it.
    world.talk.queue.clear()
    world.conversation = null
    world.reputation.points = Reputation.STARTS[STEP - 1]
    Learnt.pick_all(world)
    var oki := world.character("oki")
    world.swimmer.position = world.region.to_sea(
        oki.position + world.region.away_from_coast(oki.position) * START_OUT, 6.0
    )
    var bot := Bot.new("typical")
    var hid := false
    var offered := false
    var finished := -1.0
    var invariants := Invariants.new()
    invariants.begin(world)
    while world.time < 1500.0 and finished < 0.0:
        bot.decide(world, DT)
        world.step(DT, bot.supermans, bot.bank, bot.holding)
        var broken := invariants.failure(world, DT, roundi(world.time / DT))
        if broken != "":
            failures += 1
            print("FAIL: oki: " + broken)
            break
        for event: Dictionary in world.take_events():
            match str(event["kind"]):
                "hid":
                    hid = true
                "offer":
                    if str(event["title"]) == "Something shiny for Oki":
                        offered = true
                "mission_done":
                    if str(event["title"]) == "Something shiny for Oki":
                        finished = world.time
    if not offered:
        failures += 1
        print("FAIL: Oki never offered its errand to the bot")
    if finished < 0.0:
        failures += 1
        print("FAIL: the bot did not finish Oki's errand in 1500 s")

    # A dolphin rushing at Oki makes it hide.
    var rush := World.new(data, MissionRunner.load_catalog(), 4)
    rush.begin()
    var rock := rush.character("oki").position
    rush.swimmer.position = rush.region.to_sea(rock + Vector2(30, 0), 4.0)
    for k in 90:
        var to_rock := rock - rush.swimmer.position
        rush.swimmer.heading = atan2(to_rock.x, to_rock.y)
        rush.swimmer.speed = 1.0
        rush.step(DT, 1 if k % 20 == 0 else 0, 0.0, false)
        for event: Dictionary in rush.take_events():
            if str(event["kind"]) == "hid":
                hid = true
    if not hid or rush.character("oki").hiding <= 0.0:
        failures += 1
        print("FAIL: Oki did not hide from a dolphin rushing in")
    print(
        (
            "Oki: offered %s, errand done at %.0f s, hid %s, %d failures"
            % [offered, finished, hid, failures]
        )
    )
    quit(1 if failures > 0 else 0)
