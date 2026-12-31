extends "res://dev/rules/rule_test.gd"

## A weever in the sand: Mira swimming over it faints from its spines and is
## treated by a veterinarian; leaping over it does not hurt: run with `godot
## --headless --path . --script dev/rules/test_weever.gd`.

const DT := 1.0 / 30.0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 7)
    world.begin()
    quieten(world)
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
    quieten(leap)
    leap.swimmer.position = leap.drifters.weevers[0]
    leap.swimmer.leap_time = 0.3
    leap.step(DT, 0, 0.0, false)
    _check(leap.phase == World.Phase.SWIM, "a leap over a weever hurts")

    print("weever: %d weevers, %d failures" % [weevers.size(), failures])
    finish()


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
