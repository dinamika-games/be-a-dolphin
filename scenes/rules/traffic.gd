class_name Traffic
extends RefCounted

## The busier crowd of the sea (TODO.md, item 5), as GTA2's streets were full
## of people going about their day: people with routines of their own, by
## the time of day (Weather.clock), laid from each region's data:
##
## * by day: bathers by the towns' shores, kayaks paddling from town to town
##   along the coast, divers round their moored dive boat at the first wreck,
##   motor boats going from town to town;
## * after dark: fishing boats with their lamps going out to the fishing
##   grounds and back (the lampare), and night divers at the wreck.
##
## Out of their hours they are not in the sea (Creature.present). They react
## to the others too: a shark sends the bathers and the divers near it out of
## the water for a while (Chains' fourth link). None of them is a character:
## they have no lines and no missions, and nobody seeks them.

const DAY_FROM := 0.3
const DAY_UNTIL := 0.72
const NIGHT_FROM := 0.78
const NIGHT_UNTIL := 0.2
## How many of each, per region.
const BATHER_TOWNS := 3
const BATHERS := 4
const KAYAKS := 3
const DIVERS := 3
const NIGHT_DIVERS := 2
const MOTOR_BOATS := 2
const LAMPARE := 3
## How far from the coast each keeps (metres).
const BATHERS_OFF := 10.0
const KAYAKS_OFF := 25.0
const BOATS_OFF := 40.0
## A shark sends the bathers and divers this near out of the water for this long.
const SHARK_SCARES := 500.0
const SCARED_FOR := 120.0

## The ways by water asked so far (`_reaches`).
static var _reached := {}

## Every member of the traffic, and its hours: {"creature", "from", "until"}.
var members: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func populate(world: World) -> void:
    _rng.seed = hash("traffic:" + world.data.id)
    members.clear()
    var region := world.region
    var towns: Array[Vector2] = []
    for town in world.data.towns:
        if region.has_place(town.place):
            towns.append(region.place(town.place))
    # Bathers by the towns' shores.
    for t in mini(BATHER_TOWNS, towns.size()):
        var shore := region.to_sea(towns[t], BATHERS_OFF)
        for k in BATHERS:
            var bather := _make(world, "bather", "bather_%d_%d" % [t, k], 1.7, 0.6)
            bather.home = region.to_sea(
                shore + Vector2.from_angle(_rng.randf() * TAU) * 12.0, BATHERS_OFF * 0.6
            )
            bather.position = bather.home
            bather.mode = Creature.Mode.IDLE
            _keep(bather, DAY_FROM, DAY_UNTIL)
    # Kayaks from town to town, one behind the other.
    if towns.size() >= 2:
        var route := PackedVector2Array(
            [region.to_sea(towns[0], KAYAKS_OFF), region.to_sea(towns[1], KAYAKS_OFF)]
        )
        if _reaches(region, route[0], route[1]):
            for k in KAYAKS:
                var kayak := _make(world, "kayak", "kayak_%d" % k, 4.5, 1.3 + 0.1 * k)
                kayak.route = route
                kayak.position = region.to_sea(route[0] + Vector2(k * 8.0, 0.0), KAYAKS_OFF * 0.6)
                kayak.mode = Creature.Mode.ROUTE
                _keep(kayak, DAY_FROM, DAY_UNTIL)
    # The dive boat at the first wreck, with its divers; night divers there too.
    var wrecks := Dives.spots(region)
    if not wrecks.is_empty():
        var wreck: Vector2 = wrecks[0]["at"]
        var boat := _make(world, "boat", "traffic_dive_boat", 9.0, 0.0)
        boat.position = region.to_sea(wreck + Vector2(18.0, 0.0), 6.0)
        boat.home = boat.position
        boat.mode = Creature.Mode.IDLE
        boat.turn_rate = deg_to_rad(25.0)
        _keep(boat, DAY_FROM, NIGHT_UNTIL)
        for k in DIVERS + NIGHT_DIVERS:
            var diver := _make(world, "diver", "diver_%d" % k, 1.8, 0.5)
            diver.goal = wreck
            diver.keep = 6.0 + k * 2.5
            diver.position = region.to_sea(wreck + Vector2.from_angle(k * 1.3) * diver.keep, 2.0)
            diver.mode = Creature.Mode.CIRCLE
            if k < DIVERS:
                _keep(diver, DAY_FROM + 0.05, DAY_UNTIL - 0.05)
            else:
                _keep(diver, NIGHT_FROM + 0.03, NIGHT_FROM + 0.15)
    # Motor boats from town to town (by day).
    if towns.size() >= 3:
        for k in MOTOR_BOATS:
            var route := PackedVector2Array()
            for t in 3:
                route.append(region.to_sea(towns[(t + k) % towns.size()], BOATS_OFF))
            if not _all_reached(region, route):
                continue
            var motor := _make(world, "boat", "traffic_motor_boat", 6.0, 6.0)
            motor.route = route
            motor.position = route[0]
            motor.mode = Creature.Mode.ROUTE
            motor.turn_rate = deg_to_rad(35.0)
            _keep(motor, DAY_FROM, DAY_UNTIL)
    # The lampare: out to a fishing ground at dusk, back and forth all night.
    var grounds: Array[Vector2] = []
    for ground in world.data.grounds:
        if region.has_place(ground.place):
            grounds.append(region.to_sea(region.place(ground.place), BOATS_OFF))
    if not towns.is_empty() and not grounds.is_empty():
        for k in LAMPARE:
            var harbour := region.to_sea(towns[k % towns.size()], BOATS_OFF)
            var ground := grounds[(k * 3) % grounds.size()]
            if not _reaches(region, harbour, ground):
                continue
            var lampara := _make(world, "boat", "traffic_lampara", 8.0, 2.5)
            lampara.route = PackedVector2Array([harbour, ground])
            lampara.position = harbour
            lampara.mode = Creature.Mode.ROUTE
            _keep(lampara, NIGHT_FROM, NIGHT_UNTIL)
    update(world)


## Whether the clock is within [from, until) (the hours may wrap past midnight).
static func is_within(clock: float, from: float, until: float) -> bool:
    if from <= until:
        return clock >= from and clock < until
    return clock >= from or clock < until


## Put everybody in the sea or take them out, by the clock (and the sharks).
func update(world: World) -> void:
    var clock := world.weather.clock
    for member in members:
        var creature: Creature = member["creature"]
        var scared := world.time < float(creature.get_meta("away_until", -1.0))
        creature.present = is_within(clock, member["from"], member["until"]) and not scared


func step(world: World, _dt: float) -> void:
    update(world)


func notice(world: World, happened: Dictionary) -> void:
    if str(happened.get("kind", "")) != "shark":
        return
    var at: Vector2 = happened.get("at", world.swimmer.position)
    var left := 0
    for member in members:
        var creature: Creature = member["creature"]
        if creature.kind not in ["bather", "diver"] or not creature.present:
            continue
        if creature.position.distance_to(at) < SHARK_SCARES:
            creature.set_meta("away_until", world.time + SCARED_FOR)
            creature.present = false
            left += 1
    if left > 0:
        world.event("bathers_leave", {"at": at, "count": left})


## How many of the traffic are in the sea now.
func present_count() -> int:
    return (
        members
        . filter(func(m: Dictionary) -> bool: return (m["creature"] as Creature).present)
        . size()
    )


## Whether there is a way by water from a to b, kept for every world of the
## region (each answer is a search; the coasts never change).
static func _reaches(region: Region, a: Vector2, b: Vector2) -> bool:
    var key := "%s|%s|%s" % [region.id, a, b]
    if not _reached.has(key):
        _reached[key] = region.reaches(a, b)
    return _reached[key]


static func _all_reached(region: Region, route: PackedVector2Array) -> bool:
    for k in route.size():
        if not _reaches(region, route[k], route[(k + 1) % route.size()]):
            return false
    return true


func _make(world: World, kind: String, id: String, length: float, cruise: float) -> Creature:
    var creature := Creature.new()
    creature.kind = kind
    creature.length = length
    creature.beam = length / 3.0
    creature.cruise = cruise
    creature.top = maxf(cruise * 1.3, 0.5)
    creature.heading = _rng.randf() * TAU
    creature.looks = absi(hash(id))
    # The boats go by their id (their model: Models.FILES); the others have none.
    if kind == "boat":
        creature.id = id
    creature.set_meta("traffic", id)
    world.creatures.append(creature)
    return creature


func _keep(creature: Creature, from: float, until: float) -> void:
    members.append({"creature": creature, "from": from, "until": until})
