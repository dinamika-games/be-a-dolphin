extends "res://dev/rules/rule_test.gd"

## A fish is caught by coming close, without a superman (World._snap_up), and
## not from afar, not while somebody talks, and not out of a herded shoal; a
## player who swims at half effort, or a little less, and steers at a mullet
## gets it. In the fast tier (`quick`), with nobody else in the sea. Run with
## `godot --headless --path . --script dev/rules/test_close_catch.gd -- --no-camera`.

const DT := 1.0 / 30.0

var world: World


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    world = World.new(data, MissionRunner.load_catalog(), 7)
    world.talk.queue.clear()
    world.conversation = null
    quieten(world)
    var at := world.swimmer.position
    var ahead := world.swimmer.forward()

    _only_fish("mullet", at - ahead * 4.0)
    _step(1)
    _check(world.caught("") == 1, "a fish close behind her is not caught")

    _only_fish("mullet", world.swimmer.position + ahead * 30.0)
    _step(1)
    _check(world.caught("") == 1, "a fish 30 m away is caught")

    var shoal := _only_fish("mullet", world.swimmer.position + ahead * 3.0)
    shoal.herded = true
    _step(1)
    _check(world.caught("") == 1, "a herded fish is eaten")

    for effort: float in [0.35, 0.5, 1.0]:
        var took := _chase(effort)
        print("effort %.2f: a mullet 40 m away caught after %.1f s" % [effort, took])
        _check(took < 60.0, "at effort %.2f a mullet cannot be caught" % effort)

    print("PASS test_close_catch" if failures == 0 else "FAIL test_close_catch")
    finish()


## One fish in the whole sea, there.
func _only_fish(kind: String, at: Vector2) -> Shoal:
    world.fish.clear()
    world.shoals.clear()
    var shoal := world.spawn_shoal(kind, at, 1, false)
    shoal.fish[0].position = at
    return shoal


func _step(count: int, bank: float = 0.0) -> void:
    for k in count:
        world.talk.queue.clear()
        world.conversation = null
        world.step(DT, 0, bank, false)
        world.take_events()


## Swims at the fish with one hand or the other up, no supermans; the seconds
## until it is caught (60: never).
func _chase(effort: float) -> float:
    var one := _only_fish("mullet", _open_water()).fish[0]
    var before := world.caught("")
    for k in roundi(60.0 / DT):
        # A hand is up or not: there is no half a turn.
        var turn := world.swimmer.steer_towards(one.position)
        world.swimmer.effort = effort
        _step(1, 0.0 if absf(turn) < 0.3 else signf(turn))
        if world.caught("") > before:
            return k * DT
    return 60.0


func _open_water() -> Vector2:
    for k in 16:
        var there := world.swimmer.position + Vector2.from_angle(k * TAU / 16.0) * 40.0
        if world.region.clear_line(world.swimmer.position, there, 4.0):
            return there
    return world.swimmer.position + world.swimmer.forward() * 40.0


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: ", message)
