extends RefCounted

## Mira's hunger through a mission, for check_missions.gd: mission_walk.gd
## records every leg and every timed part on a Tape (walk["hunger"]), and
## `finish` plays it. Fish never roam: each lives within 2.5 radii of its
## fishing ground (RegionData.grounds, Fish.step) and a caught one comes back
## there after Fish.KINDS["back"] seconds. So the food is known exactly: a
## few places with a stock each, like stations for fuel.
##
## A play carries how full she is from the offer to the end, draining it by
## the rule of the game (Hunger.step: faster the faster she swims), and lets
## her eat as the bot does: below Bot.HUNT_BELOW she hunts the fish within
## Bot.HUNT_ON_THE_WAY of where she is (a player with a companion in tow does
## not swim back a kilometre), detours there and back by water, and eats
## until she is well fed (0.8) or the shoal is out of fish.
##
## How full she is offered the mission is not known: the bot hunts until 0.8
## while no mission points anywhere, so no hungrier than Bot.HUNT_BELOW. Nor
## is the hungriest start the worst: hungry, she eats at the first grounds
## and leaves full; well fed, she passes them by and may run empty where
## there are none (the_ghost_net: offered at 0.89, empty by Ilovik). So the
## tape is played from each of STARTS, and the worst is reported.
##
## Only the grounds count, not the shoals a mission herds or scatters: what
## passes has food enough. It reports:
## * an error where she runs empty (the pod feeds her, and her reputation
##   sinks), with the stretch without fish and the nearest ground;
## * a warning where she is hungry (slower, Hunger.HUNGRY_SCALE) long.
## It adds the metres of the detours and the fish eaten (of the worst start)
## to the features of the estimate (mira_m, catches).

## How full she may be offered the mission. Offered hungrier than WELL_FED,
## she runs empty where no fish are near the giver whatever the mission
## (kirnjas_cave at 40 %): that is a warning; from WELL_FED, an error.
const STARTS := [0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const WELL_FED := 0.6
## The bot hunts below this (Bot._goal) and stops this full.
const HUNT := Bot.HUNT_BELOW
const FED := 0.8
## How far she looks for fish while a mission points on (Bot.HUNT_ON_THE_WAY).
const REACH := Bot.HUNT_ON_THE_WAY
## She is looked at every this many metres of a way.
const SAMPLE := 20.0
## Her speed on a detour to the fish and in a lunge, as a share of the top speed.
const HUNT_SHARE := 0.75
const LUNGE_SHARE := 0.9
## Her pace while she spends time at a place.
const ABOUT_SHARE := 0.5
## Hungry this many seconds in all on a mission is a warning.
const HUNGRY_WARN := 90.0


## A way swum: its points (from where she was), at `speed` metres a second.
class Swim:
    var points: PackedVector2Array
    var region: String
    var speed: float
    var what: String


## Seconds spent at a place (talk, a timed part, catches, a cave).
class Stay:
    var at: Vector2
    var region: String
    var seconds: float
    var may_hunt: bool
    var what: String


## Food a step gives her (a hunt step's catches).
class Meal:
    var amount: float


## What Mira does in a mission, as far as her hunger goes: Swim, Stay, Meal.
class Tape:
    var entries: Array[RefCounted] = []

    func swim(region: String, points: PackedVector2Array, speed: float, what: String) -> void:
        var entry := Swim.new()
        entry.points = points
        entry.region = region
        entry.speed = speed
        entry.what = what
        entries.append(entry)

    ## She swims about there at an even pace, and may hunt near (not in tag,
    ## not in a cave).
    func stay(region: String, at: Vector2, seconds: float, may_hunt: bool, what: String) -> void:
        if at == Vector2.INF or seconds <= 0.0:
            return
        var entry := Stay.new()
        entry.at = at
        entry.region = region
        entry.seconds = seconds
        entry.may_hunt = may_hunt
        entry.what = what
        entries.append(entry)

    func eat(amount: float) -> void:
        var entry := Meal.new()
        entry.amount = amount
        entries.append(entry)


## One play of a tape from a start.
class Run:
    var start: float
    var full: float
    var hunting: bool
    ## Seconds since the offer.
    var clock := 0.0
    var hungry_s := 0.0
    ## Where she ran empty, as errors.
    var empty: Array[String] = []
    var detour_m := 0.0
    var eaten := 0
    ## region id -> ground index -> the times its caught fish come back.
    var caught := {}

    func _init(from: float) -> void:
        start = from
        full = from
        hunting = from < HUNT

    ## Drains `dt` seconds at `share` of the top speed; true when she ran
    ## empty (and the pod fed her: full again).
    func drain(dt: float, share: float) -> bool:
        if full < Hunger.HUNGRY:
            hungry_s += dt
        clock += dt
        full -= dt / Hunger.LASTS * (0.6 + 0.6 * share)
        if full <= 0.0:
            full = 1.0
            hunting = false
            return true
        return false

    ## Whether she is worse off than `other`: more times empty, else longer hungry.
    func worse_than(other: Run) -> bool:
        if other == null or empty.size() != other.empty.size():
            return other == null or empty.size() > other.empty.size()
        return hungry_s > other.hungry_s


## Plays the tape of a walk from each start and reports the worst.
static func finish(map: RefCounted, walk: Dictionary) -> void:
    var tape: Tape = walk["hunger"]
    var worst: Run = null
    var hungry_worst: Run = null
    for from: float in STARTS:
        var run := _play(map, tape, from)
        if from >= WELL_FED and run.worse_than(worst):
            worst = run
        if from < WELL_FED and run.worse_than(hungry_worst):
            hungry_worst = run
    if map.get("legs"):
        for run: Run in [hungry_worst, worst]:
            print("      hunger, offered %.0f %% full:" % (run.start * 100.0))
            _play(map, tape, run.start, true)
    for problem in worst.empty:
        (walk["problems"] as Array[String]).append(problem)
    if worst.empty.is_empty():
        for problem in hungry_worst.empty:
            (walk["notes"] as Array[String]).append(
                "offered %.0f %% full, %s" % [hungry_worst.start * 100.0, problem]
            )
    if worst.hungry_s > HUNGRY_WARN:
        (walk["notes"] as Array[String]).append(
            (
                "hunger: Mira is hungry (%.0f %% slower) %.0f s of the mission"
                % [(1.0 - Hunger.HUNGRY_SCALE) * 100.0, worst.hungry_s]
            )
        )
    var features: Dictionary = walk["features"]
    features["mira_m"] = float(features.get("mira_m", 0.0)) + worst.detour_m
    features["catches"] = float(features.get("catches", 0.0)) + worst.eaten


static func _play(map: RefCounted, tape: Tape, from: float, trace := false) -> Run:
    var run := Run.new(from)
    for entry in tape.entries:
        var eaten := run.eaten
        var empty := run.empty.size()
        if entry is Meal:
            run.full = minf(1.0, run.full + (entry as Meal).amount)
        elif entry is Swim:
            _swim(map, run, entry as Swim)
        else:
            _stay(map, run, entry as Stay)
        if trace:
            print(
                (
                    "        %5.0f s  full %.2f  %s%s%s"
                    % [
                        run.clock,
                        run.full,
                        _describe(entry),
                        "  ate %d" % (run.eaten - eaten) if run.eaten > eaten else "",
                        "  EMPTY" if run.empty.size() > empty else "",
                    ]
                )
            )
    return run


static func _describe(entry: RefCounted) -> String:
    if entry is Meal:
        return "a meal of %.2f" % (entry as Meal).amount
    if entry is Swim:
        var swim := entry as Swim
        var length := 0.0
        for j in range(1, swim.points.size()):
            length += swim.points[j - 1].distance_to(swim.points[j])
        return "%s: %.0f m at %.1f m/s" % [swim.what, length, swim.speed]
    var stay := entry as Stay
    return "%s: %.0f s there%s" % [stay.what, stay.seconds, "" if stay.may_hunt else ", no hunting"]


static func _swim(map: RefCounted, run: Run, entry: Swim) -> void:
    var share := clampf(entry.speed / Swimmer.TOP_SPEED, 0.0, 1.0)
    var since_food := 0.0
    for j in range(1, entry.points.size()):
        var a := entry.points[j - 1]
        var b := entry.points[j]
        var length := a.distance_to(b)
        var parts := maxi(1, ceili(length / SAMPLE))
        var ds := length / parts
        for p in parts:
            var at := a.lerp(b, (p + 1.0) / parts)
            if run.drain(ds / maxf(0.5, entry.speed), share):
                _empty(map, run, entry.region, at, since_food + ds, entry.what)
            since_food += ds
            if _hunt(map, run, entry.region, at):
                since_food = 0.0


static func _stay(map: RefCounted, run: Run, entry: Stay) -> void:
    var left := entry.seconds
    while left > 0.0:
        var dt := minf(left, 10.0)
        left -= dt
        if run.drain(dt, ABOUT_SHARE):
            _empty(map, run, entry.region, entry.at, 0.0, entry.what)
        if entry.may_hunt:
            _hunt(map, run, entry.region, entry.at)


static func _empty(
    map: RefCounted, run: Run, region_id: String, at: Vector2, without: float, what: String
) -> void:
    var info: Dictionary = map.call("region_info", region_id)
    var region: Region = info["region"]
    var data: RegionData = info["data"]
    var nearest := "none"
    var best := INF
    for ground in data.grounds:
        if region.has_place(ground.place):
            var d := region.place(ground.place).distance_to(at)
            if d < best:
                best = d
                nearest = "%s (%s) %.0f m away" % [ground.place, ground.fish, d]
    var stretch := (
        " after %.0f m without fish within %.0f m" % [without, REACH] if without > 0.0 else ""
    )
    run.empty.append(
        (
            "%s: Mira runs empty at %s%s, and the pod feeds her; nearest ground %s"
            % [what, map.call("_fmt", at), stretch, nearest]
        )
    )


## If she hunts now and fish are within reach in the same water, she goes
## there by water, eats and comes back; true if she ate (or ran empty on
## the way, and the pod fed her).
static func _hunt(map: RefCounted, run: Run, region_id: String, at: Vector2) -> bool:
    if run.full < HUNT:
        run.hunting = true
    elif run.full > FED:
        run.hunting = false
    if not run.hunting:
        return false
    var info: Dictionary = map.call("region_info", region_id)
    var region: Region = info["region"]
    var data: RegionData = info["data"]
    if not run.caught.has(region_id):
        run.caught[region_id] = {}
    var by_ground: Dictionary = run.caught[region_id]
    var pick := -1
    var pick_way := INF
    var water := -2
    for k in data.grounds.size():
        var ground: Ground = data.grounds[k]
        if not region.has_place(ground.place):
            continue
        # (The whole shoal within reach: at the edge, the bot sees its fish
        # only now and then, as they swim round. By water: a shoal near
        # across a cape is a kilometre round it, and nobody swims there.)
        var there := region.place(ground.place)
        if there.distance_to(at) + ground.radius > REACH:
            continue
        if _left(by_ground.get(k, []), run.clock, ground.count) == 0:
            continue
        # (In other water, round an island: by the labels of the water, cheap.)
        if water == -2:
            water = map.call("_water_of", info, at)
        if water != map.call("_water_of", info, there):
            continue
        var way_there := region.way_length(at, there)
        if way_there + ground.radius > REACH or way_there >= pick_way:
            continue
        pick = k
        pick_way = way_there
    if pick < 0:
        return false
    var ground: Ground = data.grounds[pick]
    var way := maxf(0.0, pick_way - ground.radius)
    var speed := HUNT_SHARE * Swimmer.TOP_SPEED
    var costs: Dictionary = map.get("costs")
    var catch_s := float(costs.get("catches", 6.0))
    var kind: Dictionary = Fish.KINDS[ground.fish]
    run.detour_m += way
    # (Too hungry to get there and catch one: she runs empty on the way, or
    # in the first lunges, and the pod feeds her.)
    if run.drain(way / speed, HUNT_SHARE) or run.drain(catch_s, LUNGE_SHARE):
        var what := "on the way to the %s at %s" % [ground.fish, ground.place]
        _empty(map, run, region_id, at, 0.0, what)
        return true
    var back: Array = by_ground.get(pick, [])
    var first := true
    while run.full <= FED and _left(back, run.clock, ground.count) > 0:
        if not first:
            run.drain(catch_s, LUNGE_SHARE)
        first = false
        back.append(run.clock + float(kind["back"]))
        run.full = minf(1.0, run.full + float(kind["food"]))
        run.eaten += 1
    by_ground[pick] = back
    run.drain(way / speed, HUNT_SHARE)
    run.detour_m += way
    run.hunting = run.full <= FED
    return true


## How many fish of a ground of `count` are there at `clock` (the others caught, not back yet).
static func _left(back: Array, clock: float, count: int) -> int:
    var away := 0
    for time: float in back:
        if time > clock:
            away += 1
    return count - away
