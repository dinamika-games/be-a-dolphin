extends "res://dev/rules/rule_test.gd"

## Mutation tests of the static checker (check_missions.gd, mission_walk.gd):
## the map is broken in memory the way it once was broken for real, and the
## checker must say so; and on the map as it is, it must not. Each case puts
## the map back after it.
##
## * The canal of Osor open to the ways on one side only (the "open" circle of
##   make_region.py on one bank): the way from one side to the other
##   goes round Lošinj, kilometres; the checker must find "a strait to widen"
##   (or the way only through water narrower than the game's ways).
## * A harbour shut by a sliver of the coast (the thin-land fix closing the
##   mouth of a harbour on the grid of the ways): the checker must find the harbour
##   not reached from the open sea (_check_places, by MissionWalk._reach).
##
## * The herd at the Srakane (hunt_at_the_srakane) under the rule it once
##   had: the shoal pushed straight at the place, over the island; the herd
##   walk (herd_walk.gd) must find it stuck, and under the rule as it is not.
##
## * Mira staying near the yellow boat and riding its bow wave at level 1 (a
##   new player is slow, Experience.speed_at): with the boat as fast as she is
##   at level 1, the step checks must find that she cannot keep up; at its own
##   speed, and at the last level, not.
##
## * Mira's own pace (mira_pace.gd): the estimate must give a way no less time
##   than she needs at her top speed, at the first level and at the last, must
##   take her for slower than she was before she sped up slowly, and must
##   not let who she leads swim away from her; and a find twice as far inside a
##   cave as a breath takes her must be flagged, one near the mouth not.
##
## * A gather (gather_walk.gd): the arrow points to the group nearest to where
##   Mira is now, so on the way from the first bay of Nona's whistle towards the
##   second the third becomes the nearest, and she must be taken to turn there.
##
## Run with `godot --headless --path . --script dev/missions/test_checker.gd`.

const MissionWalk := preload("res://dev/missions/mission_walk.gd")
const Records := preload("res://dev/missions/walk_records.gd")
## The narrowest of the canal of Osor (check_missions.gd --legs), and the
## places either side of it.
const CANAL := Vector2(145.0, -99.0)
const CANAL_SHUT := 40.0
const NORTH := "fish_25"
const SOUTH := "nerezine"
## A harbour, and the ring round it the sliver of coast shuts (metres).
const HARBOUR := "veli_losinj"
const RING := Vector2(90.0, 130.0)
## The herd: from the fishing ground off the Srakane to the Srakane.
const HERD_FROM := "fish_21"
const HERD_TO := "srakane"
const HERD_RADIUS := 40.0
## The gather of Nona's whistle: from the first bay, with two left.
const GATHER_FROM := "fish_5"
const GATHER_LEFT := ["ilovik_meadow", "south_cape"]
## A boat Mira stays near (the yellow boat of The yellow boat).
const KEEP_UP_BOAT := "yellow_boat"
const StepChecks := preload("res://dev/missions/step_checks.gd")
const GatherWalk := preload("res://dev/missions/gather_walk.gd")
const HerdWalk := preload("res://dev/missions/herd_walk.gd")
const MiraPace := preload("res://dev/missions/mira_pace.gd")
## The share of her top speed on a long way when a stroke was half of it.
const CRUISE_ONCE := 0.68

var _map: MissionWalk = null


func _initialize() -> void:
    var catalog := MissionRunner.load_catalog()
    _map = MissionWalk.new(catalog)
    # (In the fast tier, a region remembers its ways, and some are shut here.)
    var region := _map.region_info("losinj").region
    region.set("remembers", false)
    _canal(catalog[0])
    _harbour()
    _herd()
    _gather()
    _keep_up()
    _pace()
    _breath()
    region.set("remembers", true)
    if failures == 0:
        print("PASS test_checker")
    finish()


## A leg from one side of the canal to the other, as the checker walks it:
## its notes.
func _leg_notes(mission: Mission) -> Array[String]:
    var info := _map.region_info("losinj")
    var walk := Records.Walk.new()
    walk.mission = mission
    walk.region = "losinj"
    walk.at = info.region.place(NORTH)
    _map.call("_leg", walk, info.region.place(SOUTH), "mira", 0.0, "through the canal")
    return walk.notes


func _canal(mission: Mission) -> void:
    var region := _map.region_info("losinj").region
    var before := _leg_notes(mission)
    if _flags_canal(before):
        _fail("the canal as it is: flagged already: %s" % "; ".join(before))
        return
    var shut := _shut_cells(region, CANAL, 0.0, CANAL_SHUT)
    var after := _leg_notes(mission)
    _open(region, shut)
    if not _flags_canal(after):
        _fail("the canal shut on one side: not flagged (%s)" % "; ".join(after))
    else:
        print("  the canal shut (%d cells): flagged" % shut.size())


func _flags_canal(notes: Array[String]) -> bool:
    for note in notes:
        if note.contains("a strait to widen") or note.contains("narrower than the game's ways"):
            return true
    return false


func _harbour() -> void:
    var info := _map.region_info("losinj")
    var region := info.region
    var sea := region.place(info.data.open_sea)
    var harbour := region.place(HARBOUR)
    if _map.call("_reach", info, harbour, sea) != "yes":
        _fail("%s as it is: not reached from the open sea" % HARBOUR)
        return
    var shut := _shut_cells(region, harbour, RING.x, RING.y)
    var reach: String = _map.call("_reach", info, harbour, sea)
    _open(region, shut)
    if reach == "yes":
        _fail("%s shut by a ring of %d cells: still reached" % [HARBOUR, shut.size()])
    else:
        print("  %s shut (%d cells): flagged (%s)" % [HARBOUR, shut.size(), reach])


## Shuts the open cells of the grid of the ways between `inner` and `outer` metres
## of `around`; returns them, to open again.
func _shut_cells(region: Region, around: Vector2, inner: float, outer: float) -> Array[Vector2i]:
    var nav: AStarGrid2D = region._nav
    var result: Array[Vector2i] = []
    var centre: Vector2i = region._cell_of(around)
    var cells := ceili(outer / Region.GRID) + 1
    for dy in range(-cells, cells + 1):
        for dx in range(-cells, cells + 1):
            var cell := centre + Vector2i(dx, dy)
            var metres := Vector2(dx, dy).length() * Region.GRID
            if metres < inner or metres > outer or not nav.region.has_point(cell):
                continue
            if not nav.is_point_solid(cell):
                nav.set_point_solid(cell, true)
                result.append(cell)
    return result


func _open(region: Region, cells: Array[Vector2i]) -> void:
    var nav: AStarGrid2D = region._nav
    for cell in cells:
        nav.set_point_solid(cell, false)


func _herd() -> void:
    var region := _map.region_info("losinj").region
    var from := region.place(HERD_FROM)
    var to := region.place(HERD_TO)
    # (A shoal that does not flee along a coast it is pressed against stuck
    # in whole plays, by how she came at it; this walk's Mira does not come
    # at it so, and the walk cannot show that one.)
    for one: Array in [["as it is", false, false], ["straight", true, true]]:
        var problems: Array[String] = []
        var notes: Array[String] = []
        HerdWalk.walk(region, from, to, HERD_RADIUS, "herd", problems, notes, one[1])
        var sticks := problems.any(func(p: String) -> bool: return "shoal" in p)
        if sticks != one[2]:
            _fail(
                (
                    (
                        "the herd walk, pushed %s: %s"
                        % [one[0], "sticks" if sticks else "does not stick"]
                    )
                    + " (%s)" % "; ".join(problems)
                )
            )


func _gather() -> void:
    var region := _map.region_info("losinj").region
    var left: Array[Vector2] = []
    for place: String in GATHER_LEFT:
        left.append(region.place(place))
    var leg := GatherWalk.next(region, region.place(GATHER_FROM), left)
    if not leg.turned:
        _fail("gathering from %s: she is not taken to turn on the way" % GATHER_FROM)
        return
    var set_off := left[leg.group]
    var other := left[1 - leg.group]
    if leg.to.distance_to(other) >= leg.to.distance_to(set_off):
        _fail("gathering: she turns at %s, where no other group is nearer" % leg.to)
    var straight: Array[Vector2] = [set_off]
    if GatherWalk.next(region, region.place(GATHER_FROM), straight).turned:
        _fail("gathering the last group: there is no other to turn to")


func _keep_up() -> void:
    var info := _map.region_info("losinj")
    var stay := StayNearStep.new()
    stay.character = KEEP_UP_BOAT
    stay.route = [HERD_TO]
    var bow := BowRideStep.new()
    bow.boat = KEEP_UP_BOAT
    var spec: CharacterData = info.characters[KEEP_UP_BOAT]
    var cruise := spec.cruise
    var slowest := Swimmer.TOP_SPEED * Experience.SPEED_FIRST
    for one: Array in [[cruise, 1, false], [slowest, 1, true], [slowest, Experience.LEVELS, false]]:
        spec.cruise = one[0]
        for step: MissionStep in [stay, bow]:
            var walk := Records.Walk.new()
            walk.region = "losinj"
            walk.at_level(one[1])
            StepChecks.check(_map, walk, step, "keep up")
            var flagged := walk.problems.any(func(p: String) -> bool: return "top speed" in p)
            if flagged != one[2]:
                _fail(
                    (
                        "%s at %.1f m/s, level %d: %s (%s)"
                        % [
                            step.get_script().get_global_name(),
                            one[0],
                            one[1],
                            "flagged" if flagged else "not flagged",
                            "; ".join(walk.problems),
                        ]
                    )
                )
    spec.cruise = cruise


## The seconds the estimate counts for the leg from one side of the canal to the
## other at `level`: of who swims it, `kind`, at `speed`.
func _leg_seconds(level: int, kind: String, speed: float) -> float:
    var info := _map.region_info("losinj")
    var walk := Records.Walk.new()
    walk.mission = _map.catalog[0]
    walk.region = "losinj"
    walk.at_level(level)
    walk.at = info.region.place(NORTH)
    _map.call("_leg", walk, info.region.place(SOUTH), kind, speed, "through the canal")
    var metre: float = _map.costs["mira_m"]
    return float(walk.features.get("mira_m", 0.0)) * metre + float(walk.features.get("slow_s", 0.0))


func _pace() -> void:
    var cruise := MiraPace.cruise()
    var start := MiraPace.start()
    print("  Mira cruises at %.2f of her top speed, and a start costs %.1f s" % [cruise, start])
    if cruise <= Swimmer.DRIFT or cruise >= CRUISE_ONCE:
        _fail("she cruises at %.2f of her top speed" % cruise)
    if start <= 0.5:
        _fail("she is at her pace at once (%.1f s)" % start)
    # (Set by check_missions.gd from estimate.json: here a cost of its own.)
    _map.costs = {"mira_m": 1.0 / MiraPace.CALIBRATED}
    var region := _map.region_info("losinj").region
    var metres := region.way_length(region.place(NORTH), region.place(SOUTH))
    for level: int in [1, Experience.LEVELS]:
        var top := Swimmer.TOP_SPEED * Experience.speed_at(level)
        var alone := _leg_seconds(level, "mira", 0.0)
        var wanted := metres / (top * cruise) + start
        if absf(alone - wanted) > 0.02 * wanted:
            _fail("level %d: %.0f m in %.0f s, not %.0f" % [level, metres, alone, wanted])
        var led := _leg_seconds(level, "companions", 2.0 * top)
        if led < metres / top:
            _fail("level %d: she leads somebody faster than she swims" % level)
    _map.costs = {}


func _breath() -> void:
    for one: Array in [[10.0, true], [2.0 * Caves.BREATH * Caves.SPEED * Swimmer.TOP_SPEED, false]]:
        for level: int in [1, Experience.LEVELS]:
            if StepChecks.lasts_in_cave(level, one[0]) != one[1]:
                _fail("a find %.0f m inside a cave, level %d: judged wrongly" % [one[0], level])


func _fail(message: String) -> void:
    failures += 1
    print("FAIL: " + message)
