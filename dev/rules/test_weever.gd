extends SceneTree

## A weever in the sand: Mira swimming over it faints from its spines and is
## treated by a veterinarian; leaping over it does not hurt; the bot swims
## round it: run with `godot --headless --path . --script dev/rules/test_weever.gd`.

const DT := 1.0 / 30.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 7)
    world.begin()
    var weevers := world.drifters.weevers
    _check(weevers.size() > 5, "only %d weevers" % weevers.size())
    for at in weevers:
        _check(world.region.depth(at) <= Drifters.WEEVER_DEEPEST + 0.01, "a weever lies deep")

    # Right over one: she faints, and a veterinarian treats her.
    world.swimmer.position = weevers[0]
    world.swimmer.speed = 1.0
    world.step(DT, 0, 0.0, false)
    _check(world.phase == World.Phase.FAINT, "no faint over a weever: phase %d" % world.phase)
    _check(int(world.counters.get("weever_stings", 0)) == 1, "the sting is not counted")
    var t := 0.0
    while world.phase != World.Phase.SWIM and t < 60.0:
        world.step(DT, 0, 0.0, false)
        t += DT
    _check(world.phase == World.Phase.SWIM, "not back after the veterinarian")
    _check(world.care.health >= Care.HEALTH * 0.99, "not healed: %.0f" % world.care.health)
    var by_vet := INF
    for vet: Dictionary in world.care.vets:
        by_vet = minf(by_vet, world.swimmer.position.distance_to(vet["sea"]))
    _check(by_vet < 20.0, "not taken to a veterinarian: %.0f m from the nearest" % by_vet)

    # Leaping over one does not hurt.
    var leap := World.new(data, MissionRunner.load_catalog(), 8)
    leap.begin()
    leap.swimmer.position = leap.drifters.weevers[0]
    leap.swimmer.leap_time = 0.3
    leap.step(DT, 0, 0.0, false)
    _check(leap.phase == World.Phase.SWIM, "a leap over a weever hurts")

    # The bot, sent across one, swims round it.
    var round_it := World.new(data, MissionRunner.load_catalog(), 9)
    round_it.begin()
    var bot := Bot.new("typical")
    var w := round_it.drifters.weevers[0]
    var across := round_it.region.away_from_coast(w).orthogonal()
    round_it.swimmer.position = round_it.region.to_sea(w - across * 25.0, 2.0)
    round_it.swimmer.heading = atan2(across.x, across.y)
    for k in 30 * 30:
        bot.decide(round_it, DT)
        round_it.step(DT, bot.supermans, bot.bank, bot.holding)
    _check(int(round_it.counters.get("weever_stings", 0)) == 0, "the bot swam onto a weever")

    print("weever: %d weevers, %d failures" % [weevers.size(), failures])
    quit(1 if failures > 0 else 0)


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
