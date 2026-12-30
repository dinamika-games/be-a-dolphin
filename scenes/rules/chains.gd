class_name Chains
extends RefCounted

## Chain reactions (TODO.md, item 2): one thing sets off the next, as a
## stolen car in GTA2 sets the police after a gang. Each link is an event of
## its own, which every system hears (World.event), so a chain runs through
## systems that know nothing of each other:
##
## * Fish caught: the shoal is scared, gulls gather over it (`gulls_gather`,
##   gulls circling there for two minutes); the gulls draw the nearest fishing
##   boat that is free (`boat_to_gulls`), which goes back home when they have
##   gone; fish snatched by its boat there make its fishermen cross (Harbour).
## * A boat under way tearing past the pod (`boat_tearing`) scatters it
##   (`pod_scattered`: its dolphins flee for a while, and the pod's mood
##   sinks, PodMood); the rangers come and slow the boat down (Rangers).
## * A shark chased off: the nearest town cheers at once (`town_cheer`).
## * The end of a bura: it has washed litter into the sea near the towns
##   (`storm_litter`), and the rangers ask for help.

## The gulls: how many come, how long they stay, how far round they circle,
## and at most one flock in this many seconds.
const GULLS := 3
const GULLS_STAY := 120.0
const GULLS_CIRCLE := 14.0
const GULLS_EVERY := 45.0
## A fishing boat sees gulls this far, goes to them at this speed, and stops
## this far from them.
const BOAT_SEES := 500.0
const BOAT_SPEED := 5.0
const BOAT_STOPS := 25.0
## A boat tears past the pod going faster than this (m/s), within this many
## metres of at least TEARING_DOLPHINS of its dolphins, at most once in
## TEARING_EVERY seconds; the dolphins flee for SCATTER_FOR seconds.
const TEARING_SPEED := 4.5
const TEARING_NEAR := 25.0
const TEARING_DOLPHINS := 2
const TEARING_EVERY := 120.0
const SCATTER_FOR := 12.0
## The pod is looked at for boats tearing past it this often (seconds).
const LOOK_EVERY := 1.0
## A chased shark makes the nearest town within this distance cheer.
const CHEER_REACH := 1200.0
const CHEER_XP := 3
## Litter the end of a bura leaves by each town (at most STORM_TOWNS towns).
const STORM_LITTER := 4
const STORM_TOWNS := 3
const STORM_SPREAD := 120.0

## The flocks of gulls: {"at", "until", "gulls": Array[Creature], "boat"}.
var flocks: Array[Dictionary] = []
var _flocked_at := -1000.0
var _looked := 0.0
var _weather_was := ""
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 1) -> void:
    # Luck of its own: the chains leave the world's luck as it was.
    _rng.seed = seed_value ^ 0x5EA6


func step(world: World, dt: float) -> void:
    for flock: Dictionary in flocks.duplicate():
        if world.time > float(flock["until"]):
            _flock_gone(world, flock)
    _looked += dt
    if _looked >= LOOK_EVERY:
        _looked = 0.0
        _look_for_tearing(world)
    for creature in world.creatures:
        if (
            creature.has_meta("scattered_until")
            and world.time > float(creature.get_meta("scattered_until"))
        ):
            creature.remove_meta("scattered_until")
            # Only who still flees: one that Mira called meanwhile (the calves
            # of a gather) follows her, and once stopped here for good.
            if creature.mode == Creature.Mode.FLEE:
                creature.mode = Creature.Mode.WANDER
                creature.goal = Vector2.ZERO
    var weather := world.weather.kind
    if _weather_was == "bura" and weather != "bura":
        _storm_litter(world)
    _weather_was = weather


func notice(world: World, happened: Dictionary) -> void:
    match str(happened.get("kind", "")):
        "caught":
            var at: Vector2 = happened.get("at", world.swimmer.position)
            if world.time - _flocked_at > GULLS_EVERY and _flock_near(at) == null:
                _gather_gulls(world, at)
        "chased":
            var at: Vector2 = happened.get("at", world.swimmer.position)
            var town := world.townsfolk.nearest(at, CHEER_REACH)
            if town != "":
                world.reward(CHEER_XP, 0, "The town cheers")
                world.event("town_cheer", {"town": town, "at": world.townsfolk.towns[town]})


func _flock_near(at: Vector2) -> Variant:
    for flock in flocks:
        if (flock["at"] as Vector2).distance_to(at) < GULLS_CIRCLE * 4.0:
            return flock
    return null


func _gather_gulls(world: World, at: Vector2) -> void:
    _flocked_at = world.time
    var flock := {"at": at, "until": world.time + GULLS_STAY, "gulls": [], "boat": null}
    for k in GULLS:
        var gull := Creature.new()
        gull.kind = "gull"
        gull.length = 0.6
        gull.cruise = _rng.randf_range(6.0, 8.0)
        gull.top = 10.0
        gull.turn_rate = deg_to_rad(120.0)
        gull.temporary = true
        gull.position = at + Vector2.from_angle(_rng.randf() * TAU) * 60.0
        gull.heading = _rng.randf() * TAU
        gull.goal = at
        gull.keep = GULLS_CIRCLE + k * 3.0
        gull.mode = Creature.Mode.CIRCLE
        world.creatures.append(gull)
        (flock["gulls"] as Array).append(gull)
    flocks.append(flock)
    world.event("gulls_gather", {"at": at})
    var boat := _free_fishing_boat(world, at)
    if boat != null:
        flock["boat"] = boat
        boat.set_meta("to_gulls", {"mode": boat.mode, "cruise": boat.cruise, "goal": boat.goal})
        boat.cruise = maxf(boat.cruise, BOAT_SPEED)
        boat.go_to(world.region.to_sea(at + (boat.position - at).normalized() * BOAT_STOPS, 6.0))
        world.event("boat_to_gulls", {"at": at, "boat": boat.id})


## The nearest fishing boat that may leave its place: no mission names it or
## points at it (Boats.is_sought) and it is not after gulls already.
static func _free_fishing_boat(world: World, at: Vector2) -> Creature:
    var best: Creature = null
    var best_d := BOAT_SEES
    for creature in world.creatures:
        if (
            creature.kind != "boat"
            or not creature.present
            or not creature.id.begins_with("fishing")
        ):
            continue
        if creature.has_meta("to_gulls") or Boats.is_sought(world, creature):
            continue
        var d := creature.position.distance_to(at)
        if d < best_d:
            best = creature
            best_d = d
    return best


func _flock_gone(world: World, flock: Dictionary) -> void:
    flocks.erase(flock)
    for gull: Creature in flock["gulls"]:
        world.creatures.erase(gull)
    var boat: Creature = flock["boat"]
    if boat != null and boat.has_meta("to_gulls"):
        var was: Dictionary = boat.get_meta("to_gulls")
        boat.remove_meta("to_gulls")
        if int(was["mode"]) == Creature.Mode.ROUTE:
            boat.cruise = float(was["cruise"])
            boat.mode = Creature.Mode.ROUTE
        else:
            # Home to its place, then it stays there as before.
            boat.go_to(boat.home)
            boat.set_meta("going_home", was)
    world.event("gulls_gone", {"at": flock["at"]})


## A boat under way, fast, close to dolphins of Mira's pod: it scatters them
## and calls the rangers.
func _look_for_tearing(world: World) -> void:
    var dolphins: Array[Creature] = []
    for creature in world.creatures:
        if creature.kind == "dolphin" and creature.pod == Pods.OWN and creature.present:
            dolphins.append(creature)
        elif creature.has_meta("going_home") and creature.has_arrived():
            var was: Dictionary = creature.get_meta("going_home")
            creature.remove_meta("going_home")
            creature.mode = int(was["mode"])
            creature.cruise = float(was["cruise"])
    for boat in world.creatures:
        if not Boats.is_under_way(boat) or boat.speed < TEARING_SPEED or not boat.present:
            continue
        if world.time - float(boat.get_meta("tore_at", -1000.0)) < TEARING_EVERY:
            continue
        var near: Array[Creature] = []
        for dolphin in dolphins:
            if dolphin.position.distance_to(boat.position) < TEARING_NEAR + boat.length * 0.5:
                near.append(dolphin)
        if near.size() < TEARING_DOLPHINS:
            continue
        boat.set_meta("tore_at", world.time)
        for dolphin in near:
            # The characters keep to what their missions have them do.
            if dolphin.id != "" or dolphin.mode == Creature.Mode.FOLLOW:
                continue
            dolphin.mode = Creature.Mode.FLEE
            dolphin.target = boat.position
            dolphin.set_meta("scattered_until", world.time + SCATTER_FOR)
        world.event("boat_tearing", {"boat": boat, "at": boat.position})
        world.event("pod_scattered", {"at": boat.position})


func _storm_litter(world: World) -> void:
    var towns := world.townsfolk.towns.keys()
    if towns.is_empty():
        return
    for k in mini(STORM_TOWNS, towns.size()):
        var at: Vector2 = world.townsfolk.towns[towns[k]]
        for n in STORM_LITTER:
            var spot := world.region.to_sea(
                (
                    at
                    + (
                        Vector2.from_angle(_rng.randf() * TAU)
                        * STORM_SPREAD
                        * _rng.randf_range(0.4, 1.0)
                    )
                ),
                4.0
            )
            world.things.append(Thing.new("litter", "litter", spot))
    world.event("storm_litter", {})
