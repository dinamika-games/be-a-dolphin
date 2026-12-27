extends SceneTree

## The boats (Boats): every boat goes round its route, none stuck on a coast;
## a boat under way that runs into Mira sends her to the veterinarian; a
## boat at rest does not, nor one she leaps over; she is warned of a boat
## coming at her; the ski boats tow on open water clear of the missions'
## places; and the bot gets out of the way of one: run with
## `godot --headless --path . --script dev/rules/test_boats.gd`.

const Invariants := preload("res://dev/rules/invariants.gd")
const DT := 1.0 / 15.0
## Every boat goes round its route within this long (seconds of the game) ...
const ROUTE_TIME := 3600.0
## ... and moves this far (metres) in this long, at least.
const STALL_DISTANCE := 30.0
const STALL_TIME := 180.0
## A ski boat's lane (the line between the places of its route) keeps this far
## from the coast, and this far from every other place of its region (where
## the missions send Mira: a fast boat there would cut her while she waits).
const TOW_LANE_CLEAR := 25.0
const TOW_LANE_AWAY := 60.0

var failures := 0


func _initialize() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_tow_lanes()
    _check_routes(data)
    _check_hit(data)
    _check_rest_and_leap(data)
    _check_bot(data)
    print("boats: %d failures" % failures)
    quit(1 if failures > 0 else 0)


## Each ski boat (Watersports) tows on open water, along a straight lane clear
## of the coast, far from every other place of its region.
func _check_tow_lanes() -> void:
    var lanes := 0
    for region_id in Regions.ids():
        var data := Regions.data(region_id)
        var region: Region = null
        for spec in data.characters:
            if not (spec.id.begins_with("ski_boat") or spec.id.begins_with("wakeboard_boat")):
                continue
            lanes += 1
            if region == null:
                region = Region.load_region(region_id)
            _check(
                spec.kind == "boat" and spec.route.size() == 2,
                "%s: a boat with two places" % spec.id
            )
            if spec.route.size() != 2:
                continue
            var a := region.place(spec.route[0])
            var b := region.place(spec.route[1])
            _check(
                (
                    region.clear_line(a, b, TOW_LANE_CLEAR)
                    and region.distance(a) >= TOW_LANE_CLEAR
                    and region.distance(b) >= TOW_LANE_CLEAR
                ),
                "%s: its lane comes nearer the coast than %.0f m" % [spec.id, TOW_LANE_CLEAR]
            )
            for place: String in region.places:
                if place in spec.route or place.begins_with("fish_"):
                    continue
                var at := region.place(place)
                var near := Geometry2D.get_closest_point_to_segment(at, a, b).distance_to(at)
                _check(
                    near >= TOW_LANE_AWAY,
                    "%s: its lane passes %.0f m from %s" % [spec.id, near, place]
                )
    _check(lanes >= 5, "only %d ski boats" % lanes)


## Each boat goes round its route and never sticks on a coast (it sails
## STALL_DISTANCE in every STALL_TIME).
func _check_routes(data: RegionData) -> void:
    var world := World.new(data, MissionRunner.load_catalog(), 3)
    world.begin()
    _past_offer(world)
    var away := world.region.place("jegi_cave")
    var boats: Array[Creature] = []
    var legs := {}
    var last := {}
    var was := {}
    var sailed := {}
    var stuck := {}
    for creature in world.creatures:
        if creature.kind == "boat" and creature.mode == Creature.Mode.ROUTE:
            boats.append(creature)
            legs[creature] = 0
            last[creature] = creature.route_next
            was[creature] = creature.position
            sailed[creature] = 0.0
    var t := 0.0
    var since_look := 0.0
    while t < ROUTE_TIME:
        # Mira out of everybody's way.
        world.swimmer.position = away
        world.step(DT, 0, 0.0, false)
        t += DT
        since_look += DT
        for creature in boats:
            # A boat out of the sea (out of its hours: Traffic) is not stuck.
            if not creature.present:
                sailed[creature] = STALL_DISTANCE
            sailed[creature] = (
                float(sailed[creature]) + creature.position.distance_to(was[creature])
            )
            was[creature] = creature.position
            if creature.route_next != int(last[creature]):
                last[creature] = creature.route_next
                legs[creature] = int(legs[creature]) + 1
        if since_look >= STALL_TIME:
            since_look = 0.0
            for creature in boats:
                if float(sailed[creature]) < STALL_DISTANCE:
                    stuck[creature] = creature.position
                sailed[creature] = 0.0
    for creature in boats:
        _check(not stuck.has(creature), "%s stuck at %s" % [creature.id, stuck.get(creature)])
        _check(
            int(legs[creature]) >= creature.route.size(),
            (
                "%s went only %d legs of its route of %d"
                % [creature.id, legs[creature], creature.route.size()]
            )
        )


## A ferry under way runs into her: she faints, and wakes at a veterinarian.
func _check_hit(data: RegionData) -> void:
    var world := World.new(data, MissionRunner.load_catalog(), 4)
    world.begin()
    _past_offer(world)
    var ferry := world.character("ferry_02")
    ferry.speed = ferry.cruise
    world.swimmer.position = ferry.position + ferry.forward() * 2.0
    world.step(DT, 0, 0.0, false)
    _check(world.phase == World.Phase.FAINT, "no faint when a boat hits her: %d" % world.phase)
    _check(int(world.counters.get("boat_hits", 0)) == 1, "the hit is not counted")
    var t := 0.0
    while world.phase != World.Phase.SWIM and t < 60.0:
        world.step(DT, 0, 0.0, false)
        t += DT
    _check(world.phase == World.Phase.SWIM, "not back after the veterinarian")

    # Warned before: a ferry coming at her from ahead.
    var warned := World.new(data, MissionRunner.load_catalog(), 5)
    warned.begin()
    _past_offer(warned)
    var boat := warned.character("ferry_02")
    boat.speed = boat.cruise
    warned.swimmer.position = boat.position + boat.forward() * (boat.length * 0.5 + 15.0)
    warned.swimmer.speed = 0.0
    var heard := false
    for k in 3:
        warned.step(DT, 0, 0.0, false)
        for event in warned.take_events():
            heard = heard or event["kind"] == "boat_near"
    _check(heard, "no warning of a boat coming at her")


func _check_rest_and_leap(data: RegionData) -> void:
    # A boat at rest (the divers', moored) does not hurt.
    var world := World.new(data, MissionRunner.load_catalog(), 6)
    world.begin()
    _past_offer(world)
    var divers := world.character("divers")
    world.swimmer.position = divers.position + Vector2(0.5, 0.0)
    world.step(DT, 0, 0.0, false)
    _check(world.phase == World.Phase.SWIM, "a moored boat hurt her")
    # Leaping over a boat under way does not hurt.
    var leap := World.new(data, MissionRunner.load_catalog(), 7)
    leap.begin()
    _past_offer(leap)
    var ferry := leap.character("ferry_02")
    ferry.speed = ferry.cruise
    leap.swimmer.position = ferry.position
    leap.swimmer.leap_time = 0.3
    leap.step(DT, 0, 0.0, false)
    _check(leap.phase == World.Phase.SWIM, "a leap over a boat hurt her")


## The bot, right in the way of the passenger ferry, swims out of it.
func _check_bot(data: RegionData) -> void:
    var hits := 0
    for seed_value in 5:
        var world := World.new(data, MissionRunner.load_catalog(), 20 + seed_value)
        world.begin()
        var bot := Bot.new("typical")
        _past_offer(world)
        var ferry := world.character("ferry_07")
        ferry.speed = ferry.cruise
        world.swimmer.position = world.region.to_sea(
            ferry.position + ferry.forward() * (ferry.length * 0.5 + 30.0), 2.0
        )
        world.swimmer.heading = ferry.heading + PI * 0.5
        var invariants := Invariants.new()
        invariants.begin(world)
        for k in 60 * 15:
            bot.decide(world, DT)
            world.step(DT, bot.supermans, bot.bank, bot.holding)
            var broken := invariants.failure(world, DT, roundi(world.time / DT))
            if broken != "":
                _check(false, "the ferry, seed %d" % seed_value + ": " + broken)
                break
        hits += int(world.counters.get("boat_hits", 0))
    _check(hits == 0, "the bot was hit by the ferry %d times of 5" % hits)


## Plays past the first offer (boats do not hurt her while she listens).
func _past_offer(world: World) -> void:
    var bot := Bot.new("typical")
    var invariants := Invariants.new()
    invariants.begin(world)
    for k in 120 * 15:
        if world.conversation == null and k > 30:
            return
        bot.decide(world, DT)
        world.step(DT, bot.supermans, bot.bank, bot.holding)
        var broken := invariants.failure(world, DT, roundi(world.time / DT))
        if broken != "":
            _check(false, "past the offer" + ": " + broken)
            break


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
