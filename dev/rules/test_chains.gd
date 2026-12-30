extends SceneTree

## Chain reactions (Chains, TODO.md item 2): a fish caught brings gulls over
## the spot, the gulls bring the nearest free fishing boat, which goes home
## when they leave, and fish snatched by it there make the fishermen cross;
## a boat tearing past the pod scatters it, saddens it and brings the
## rangers, who slow the boat; a chased shark makes the nearest town cheer;
## the end of a bura leaves litter by the towns and the rangers ask for help.
## Run with `godot --headless --path . --script dev/rules/test_chains.gd`.

const DT := 1.0 / 15.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_gulls(data, false)
    _check_gulls(data, true)
    _check_tearing(data)
    _check_shark(data)
    _check_storm(data)
    if failures == 0:
        print("PASS test_chains")
    quit(1 if failures > 0 else 0)


## `moored`: the fishing boat first lies at its place (a boat without a route).
func _check_gulls(data: RegionData, moored: bool) -> void:
    var world := _world(data)
    var boat := Harbour._fishing_boat(world)
    if moored:
        boat.route = PackedVector2Array()
        boat.mode = Creature.Mode.IDLE
        boat.cruise = 0.0
        boat.home = boat.position
    var home := boat.position
    var mode := boat.mode
    var cruise := boat.cruise
    # A spot in open water 250 m from the boat, the line to it clear.
    var spot := Vector2.INF
    for k in 32:
        var at := home + Vector2.from_angle(TAU * k / 32.0) * 250.0
        if world.region.distance(at) > 20.0 and world.region.clear_line(home, at, 6.0):
            spot = at
            break
    _check(spot != Vector2.INF, "no open water near the fishing boat")
    world.take_events()
    world.event("caught", {"fish": "sardine", "at": spot})
    var events := world.take_events()
    _check(_count(events, "gulls_gather") == 1, "a fish caught brought no gulls")
    _check(_count(events, "boat_to_gulls") == 1, "the gulls drew no fishing boat")
    _check(world.chains.flocks.size() == 1, "no flock of gulls")
    var gulls := world.creatures.filter(
        func(c: Creature) -> bool: return c.kind == "gull" and c.temporary
    )
    _check(gulls.size() == Chains.GULLS, "%d gulls came, not %d" % [gulls.size(), Chains.GULLS])
    world.event("caught", {"fish": "sardine", "at": spot})
    _check(world.chains.flocks.size() == 1, "a second fish brought a second flock at once")
    # The boat goes there; fish snatched by it there make the fishermen cross.
    for k in int(100.0 / DT):
        world.chains.step(world, DT)
        boat.step(DT, world.region, world.rng)
        world.time += DT
    _check(
        boat.position.distance_to(spot) < Chains.BOAT_STOPS + 15.0,
        "the boat did not come to the gulls (%.0f m away)" % boat.position.distance_to(spot)
    )
    world.event("caught", {"fish": "sardine", "at": boat.position + Vector2(5.0, 0.0)})
    _check(world.harbour.marks() > 0, "fish snatched by the boat at the gulls made nobody cross")
    # The gulls go; the boat goes back to what it did (its route, or home,
    # where it stays).
    world.time += Chains.GULLS_STAY
    for k in int(300.0 / DT):
        world.chains.step(world, DT)
        boat.step(DT, world.region, world.rng)
        world.time += DT
    _check(world.chains.flocks.is_empty(), "the gulls never left")
    _check(
        not world.creatures.any(func(c: Creature) -> bool: return c.kind == "gull" and c.temporary),
        "the gulls were left in the sea"
    )
    _check(not boat.has_meta("going_home"), "the boat is still going home")
    _check(boat.mode == mode, "the boat did not go back to what it did")
    _check(is_equal_approx(boat.cruise, cruise), "the boat kept the speed of the chase")
    if mode != Creature.Mode.ROUTE:
        _check(
            boat.position.distance_to(home) < 30.0,
            "the boat did not go home (%.0f m away)" % boat.position.distance_to(home)
        )


func _check_tearing(data: RegionData) -> void:
    var world := _world(data)
    var boat: Creature = null
    for creature in world.creatures:
        if creature.kind == "boat" and creature.id.begins_with("sailing"):
            boat = creature
    var dolphins := world.creatures.filter(
        func(c: Creature) -> bool: return c.kind == "dolphin" and c.id == "" and c.pod == Pods.OWN
    )
    for k in 3:
        (dolphins[k] as Creature).position = boat.position + Vector2(5.0 + k * 3.0, 4.0)
    boat.speed = Chains.TEARING_SPEED + 1.0
    var mood := world.pod_mood.mood
    world.take_events()
    world.chains.step(world, Chains.LOOK_EVERY)
    var events := world.take_events()
    _check(_count(events, "boat_tearing") == 1, "a boat tearing past the pod was not seen")
    _check(_count(events, "pod_scattered") == 1, "the pod did not scatter")
    _check(world.pod_mood.mood < mood, "the scattered pod's mood did not sink")
    _check((dolphins[0] as Creature).mode == Creature.Mode.FLEE, "the dolphins do not flee")
    _check(world.rangers.called_to == boat, "the rangers were not called")
    world.chains.step(world, Chains.LOOK_EVERY)
    _check(
        _count(world.take_events(), "boat_tearing") == 0, "the same boat tore past twice at once"
    )
    # Mira calls one of them while it still flees (a calf of a gather).
    world.follow_mira(dolphins[1], 10.0, 9.0)
    world.time += Chains.SCATTER_FOR + 1.0
    world.chains.step(world, DT)
    _check((dolphins[0] as Creature).mode == Creature.Mode.WANDER, "the dolphins never came back")
    _check(
        (dolphins[1] as Creature).mode == Creature.Mode.FOLLOW,
        "a dolphin called while it fled stopped following Mira"
    )


func _check_shark(data: RegionData) -> void:
    var world := _world(data)
    var veli: Vector2 = world.townsfolk.towns["veli_losinj"]
    world.take_events()
    world.event("chased", {"at": veli + Vector2(300.0, 0.0)})
    var cheers := world.take_events().filter(
        func(e: Dictionary) -> bool: return e["kind"] == "town_cheer"
    )
    _check(cheers.size() == 1, "chasing a shark off made no town cheer")
    if cheers.size() == 1:
        _check(str(cheers[0]["town"]) == "veli_losinj", "the wrong town cheered")


func _check_storm(data: RegionData) -> void:
    var world := _world(data)
    var litter := world.things.filter(func(t: Thing) -> bool: return t.kind == "litter").size()
    world.weather.kind = "bura"
    world.chains.step(world, DT)
    world.weather.kind = "calm"
    world.take_events()
    world.chains.step(world, DT)
    _check(_count(world.take_events(), "storm_litter") == 1, "the end of the bura left no litter")
    var now := world.things.filter(func(t: Thing) -> bool: return t.kind == "litter").size()
    _check(
        now == litter + Chains.STORM_LITTER * Chains.STORM_TOWNS,
        "the bura left %d pieces of litter" % (now - litter)
    )
    for thing in world.things:
        _check(not world.region.is_land(thing.position), "litter on the land")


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
