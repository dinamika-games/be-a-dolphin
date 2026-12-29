class_name Activities
extends RefCounted

## Repeatable scored activities (TODO.md, item 3), as the races and the
## rampages of GTA2: rings on the water to swim into, played again and again,
## every run rewarded and put on the leaderboards (Leaderboards).
##
## * A race (`race`): through rings laid along the way by water from a town to
##   the next, against the clock; the faster the better.
## * Herding (`herd`): push a shoal into a quiet cove before the time runs
##   out; the closer and the quicker, the more points.
## * A frenzy (`frenzy`): at a fishing ground, as many fish as possible in a
##   minute, each catch soon after the last worth more (a combo).
## * Wave riding (`wave_ride`): no ring; the longest ride on a bow wave, in
##   seconds, whenever she rides one.
##
## An activity starts when Mira stays in its start ring for START_HOLD seconds
## (a countdown on the screen), so swimming through one by chance starts
## nothing. The starts lie in every region, laid from its data: by its towns,
## its coves and its fishing grounds, never near a place of the missions.

const RACE := "race"
const HERD := "herd"
const FRENZY := "frenzy"
const WAVE_RIDE := "wave_ride"
## The titles, for the screen.
# i18n: the name of a scored game at sea (a race is shown as "Race from {town}")
const TITLES := {
    RACE: "Race",
    HERD: "Herding",
    FRENZY: "Frenzy",
    WAVE_RIDE: "Wave riding",
}
## Inside a ring this near its middle; a start begins after this many seconds
## in it, and after a run its ring waits until she has left it.
const RING := 9.0
const START_HOLD := 2.0
## The rings of a race: this far apart along the way, at most this many, the
## way at least this long; it is given up when she is this far from the next
## ring or after this many seconds.
const RACE_GAP := 80.0
const RACE_RINGS := 8
const RACE_LEAST := 300.0
const RACE_STRAYS := 400.0
const RACE_LONGEST := 300.0
## Herding: the shoal starts this far out from the cove, this many fish, and
## counts as in the cove this near it; this many seconds.
const HERD_OUT := 110.0
const HERD_FISH := 8
const HERD_GOAL := 28.0
const HERD_TIME := 120.0
## A frenzy: this many seconds; a catch within FRENZY_COMBO seconds of the
## last raises the combo.
const FRENZY_TIME := 60.0
const FRENZY_COMBO := 4.0
const FRENZY_POINTS := 10
## Wave riding counts from this many seconds on.
const WAVE_LEAST := 3.0
## The starts keep this far from every place of the region (the missions'),
## from each other, and from the coast.
const AWAY_FROM_PLACES := 50.0
const APART := 120.0
const OFF_COAST := 12.0
## How many starts of each kind a region has at most.
const MOST := {RACE: 2, HERD: 1, FRENZY: 2}
## Every run gives this much experience, a record (the best on its board)
## RECORD_XP more.
const RUN_XP := 6
const RECORD_XP := 10

## The starts: {"key", "kind", "at", "title"} and, for a race, "rings" and "town"; for
## herding, "goal".
var starts: Array[Dictionary] = []
## The run under way ({} none): its start, its time, its score, its next
## ring, its combo...
var run := {}
## The countdown in a start ring: the start's index and the seconds so far.
var holding := -1
var held := 0.0
## The best of each activity in this session (for the book): key -> score.
var best := {}
## The ride on a bow wave going on (seconds).
var riding := 0.0
## No activity starts, and none is shown (two players play a game of their
## own, TwoPlayerGame, which takes the races' courses from `starts`).
var closed := false
## A start whose ring waits until she has left it.
var _left := -1
var _region := ""


## Lay the starts of the region.
func populate(world: World) -> void:
    _region = world.data.id
    starts.clear()
    var region := world.region
    var towns: Array[String] = []
    for town in world.data.towns:
        if region.has_place(town.place):
            towns.append(town.place)
    # Races: from a town to the next (the last to the pod's home).
    for k in towns.size():
        if _count(RACE) >= MOST[RACE]:
            break
        var from := _start_near(world, region.place(towns[k]))
        var to_place := towns[k + 1] if k + 1 < towns.size() else world.data.home
        if from == Vector2.INF or not region.has_place(to_place):
            continue
        var rings := _rings(world, from, region.place(to_place))
        if rings.size() < 3:
            continue
        _add(RACE, from, {"rings": rings, "title": TITLES[RACE], "town": towns[k]})
    # Herding: out from a cove.
    for cove in world.data.coves:
        if _count(HERD) >= MOST[HERD] or not region.has_place(cove):
            continue
        var goal := region.to_sea(region.place(cove), OFF_COAST)
        var out := region.to_sea(goal + region.away_from_coast(goal) * HERD_OUT, OFF_COAST * 2.0)
        if not region.clear_line(out, goal, 6.0):
            continue
        var from := _start_near(world, out)
        if from == Vector2.INF:
            continue
        _add(HERD, from, {"goal": goal, "shoal_at": out, "title": TITLES[HERD]})
    # Frenzies: by the fishing grounds.
    for ground in world.data.grounds:
        if _count(FRENZY) >= MOST[FRENZY] or not region.has_place(ground.place):
            continue
        var from := _start_near(world, region.place(ground.place))
        if from == Vector2.INF:
            continue
        _add(FRENZY, from, {"title": TITLES[FRENZY]})


func is_running() -> bool:
    return not run.is_empty()


## The start whose ring holds `at`, or -1.
func start_at(at: Vector2) -> int:
    for k in starts.size():
        if (starts[k]["at"] as Vector2).distance_to(at) < RING:
            return k
    return -1


func step(world: World, dt: float) -> void:
    if closed:
        return
    _ride(world, dt)
    if is_running():
        run["time"] = float(run["time"]) + dt
        match str(run["kind"]):
            RACE:
                _race(world)
            HERD:
                _herd(world)
            FRENZY:
                if float(run["time"]) >= FRENZY_TIME:
                    _finish(world, float(run["score"]))
        return
    var at := world.swimmer.position
    var inside := start_at(at)
    if _left >= 0 and inside != _left:
        _left = -1
    if (
        inside < 0
        or inside == _left
        or world.phase != World.Phase.SWIM
        or world.conversation != null
    ):
        holding = -1
        held = 0.0
        return
    if holding != inside:
        holding = inside
        held = 0.0
        world.event(
            "activity_ready",
            {"title": starts[inside]["title"], "town": starts[inside].get("town", "")}
        )
    held += dt
    if held >= START_HOLD:
        _begin(world, inside)


func notice(world: World, happened: Dictionary) -> void:
    if not is_running() or str(run["kind"]) != FRENZY:
        return
    if str(happened.get("kind", "")) != "caught":
        return
    var now := float(run["time"])
    run["combo"] = int(run["combo"]) + 1 if now - float(run["last"]) < FRENZY_COMBO else 1
    run["last"] = now
    run["score"] = float(run["score"]) + FRENZY_POINTS * int(run["combo"])
    world.event("frenzy_catch", {"combo": run["combo"], "score": run["score"]})


## The seconds left of a run with a time limit (or -1), for the screen.
func time_left() -> float:
    if not is_running():
        return -1.0
    match str(run["kind"]):
        HERD:
            return maxf(0.0, HERD_TIME - float(run["time"]))
        FRENZY:
            return maxf(0.0, FRENZY_TIME - float(run["time"]))
    return -1.0


## The rings to show: [position, which] ("start", "next", "later", "goal").
func rings() -> Array:
    var result := []
    if closed:
        return result
    if is_running():
        var start: Dictionary = starts[int(run["start"])]
        if str(run["kind"]) == RACE:
            var course: PackedVector2Array = start["rings"]
            for k in range(int(run["next"]), mini(int(run["next"]) + 2, course.size())):
                result.append([course[k], "next" if k == int(run["next"]) else "later"])
        elif str(run["kind"]) == HERD:
            result.append([start["goal"], "goal"])
        return result
    for start in starts:
        result.append([start["at"], str(start["kind"])])
    return result


func to_dict() -> Dictionary:
    return {"best": best.duplicate()}


func from_dict(saved: Dictionary) -> void:
    var had: Dictionary = saved.get("best", {})
    for key: String in had:
        best[key] = float(had[key])


# --- The runs -----------------------------------------------------------------------


func _begin(world: World, index: int) -> void:
    var start: Dictionary = starts[index]
    holding = -1
    held = 0.0
    run = {
        "start": index,
        "kind": start["kind"],
        "key": start["key"],
        "title": start["title"],
        "town": start.get("town", ""),
        "time": 0.0,
        "score": 0.0,
        "next": 0,
        "combo": 0,
        "last": -1000.0,
    }
    if str(start["kind"]) == HERD:
        var shoal := world.spawn_shoal("mullet", start["shoal_at"], HERD_FISH, true, 8.0)
        for one in shoal.fish:
            # They are the activity's: eaten, they do not come back.
            one.back = 1.0e9
        world.pod_shoals += 1
        run["shoal"] = shoal
    world.count("activities")
    world.event(
        "activity_start",
        {"title": start["title"], "town": start.get("town", ""), "activity": start["kind"]}
    )


func _race(world: World) -> void:
    var course: PackedVector2Array = starts[int(run["start"])]["rings"]
    var next := int(run["next"])
    var at := world.swimmer.position
    if at.distance_to(course[next]) < RING:
        next += 1
        run["next"] = next
        world.event("ring", {"at": course[next - 1], "left": course.size() - next})
        if next >= course.size():
            _finish(world, float(run["time"]))
            return
    if at.distance_to(course[next]) > RACE_STRAYS or float(run["time"]) > RACE_LONGEST:
        _give_up(world)


func _herd(world: World) -> void:
    var start: Dictionary = starts[int(run["start"])]
    var shoal: Shoal = run["shoal"]
    var goal: Vector2 = start["goal"]
    var left := shoal.anchor.distance_to(goal)
    if left < HERD_GOAL:
        # In: a hundred, and five for every second to spare.
        _finish(world, 100.0 + 5.0 * floorf(HERD_TIME - float(run["time"])))
    elif float(run["time"]) >= HERD_TIME:
        # Out of time: points for how close she brought it.
        var from: Vector2 = start["shoal_at"]
        var share := clampf(1.0 - left / maxf(1.0, from.distance_to(goal)), 0.0, 1.0)
        _finish(world, maxf(5.0, roundf(share * 90.0)))


## The run is over: rewarded, on the leaderboard, the best kept.
func _finish(world: World, score: float) -> void:
    var key := str(run["key"])
    var kind := str(run["kind"])
    var lower := kind == RACE
    if kind == RACE:
        score = snappedf(score, 0.1)
    var name := _player_name()
    var place := Leaderboards.add(key, name, score, lower)
    var record := place == 1
    var was: float = best.get(key, INF if lower else -INF)
    best[key] = minf(was, score) if lower else maxf(was, score)
    world.reward(RUN_XP + (RECORD_XP if record else 0), 0, str(run["title"]))
    world.count("activity_runs")
    (
        world
        . event(
            "activity_over",
            {
                "key": key,
                "activity": kind,
                "title": run["title"],
                "town": run.get("town", ""),
                "score": score,
                "place": place,
                "record": record,
                "board": Leaderboards.board(key),
                "at": world.swimmer.position,
            }
        )
    )
    _end(world)


func _give_up(world: World) -> void:
    world.event("activity_given_up", {"title": run["title"]})
    _end(world)


func _end(world: World) -> void:
    if run.has("shoal"):
        var shoal: Shoal = run["shoal"]
        for one in shoal.fish:
            world.fish.erase(one)
        world.shoals.erase(shoal)
        world.pod_shoals = maxi(0, world.pod_shoals - 1)
    _left = int(run["start"])
    run = {}


## A ride on a bow wave, counted from its first second to its last.
func _ride(world: World, dt: float) -> void:
    var on := false
    var at := world.swimmer.position
    for creature in world.creatures:
        # (A bow wave reaches a boat's length and BOW_WAVE ahead at most.)
        if (
            creature.kind == "boat"
            and absf(creature.position.x - at.x) < 60.0
            and absf(creature.position.y - at.y) < 60.0
            and Boats.in_bow_wave(creature, at)
        ):
            on = true
            break
    if on:
        riding += dt
        return
    if riding >= WAVE_LEAST:
        var key := WAVE_RIDE
        var score := snappedf(riding, 0.1)
        var place := Leaderboards.add(key, _player_name(), score, false)
        best[key] = maxf(float(best.get(key, 0.0)), score)
        world.reward(RUN_XP / 2 + (RECORD_XP if place == 1 else 0), 0, TITLES[WAVE_RIDE])
        (
            world
            . event(
                "activity_over",
                {
                    "key": key,
                    "activity": WAVE_RIDE,
                    "title": TITLES[WAVE_RIDE],
                    "score": score,
                    "place": place,
                    "record": place == 1,
                    "board": Leaderboards.board(key),
                    "at": world.swimmer.position,
                }
            )
        )
    riding = 0.0


## The title of a start, a run or one of their events for the screen, in the
## language of the game (`title`, and a race's `town`: "Race from Pula").
static func shown_title(details: Dictionary) -> String:
    var town := str(details.get("town", ""))
    if town != "":
        return Grammar.format(
            TranslationServer.translate("Race from {town}"), {"town": Townsfolk.title_of(town)}
        )
    return TranslationServer.translate(str(details.get("title", "")))


static func _player_name() -> String:
    if Session.current != null and not Session.current.players.is_empty():
        return str(Session.current.players[0].get("name", "Mira"))
    return Session.DEFAULT_NAMES[0]


# --- Laying the starts ------------------------------------------------------------


func _count(kind: String) -> int:
    return starts.filter(func(s: Dictionary) -> bool: return s["kind"] == kind).size()


func _add(kind: String, at: Vector2, more: Dictionary) -> void:
    var start := {"key": "%s:%s:%d" % [kind, _region, _count(kind)], "kind": kind, "at": at}
    start.merge(more)
    starts.append(start)


## A point at sea near `around` that keeps clear of the places, the coast and
## the other starts; Vector2.INF if there is none within 150 m.
func _start_near(world: World, around: Vector2) -> Vector2:
    for r: float in [60.0, 90.0, 120.0, 150.0]:
        for k in 12:
            var at := world.region.to_sea(
                around + Vector2.from_angle(TAU * k / 12.0) * r, OFF_COAST
            )
            if _is_free(world, at):
                return at
    return Vector2.INF


func _is_free(world: World, at: Vector2) -> bool:
    if world.region.distance(at) < OFF_COAST or not world.region.contains(at):
        return false
    for place: String in world.region.places:
        if world.region.place(place).distance_to(at) < AWAY_FROM_PLACES:
            return false
    for start in starts:
        if (start["at"] as Vector2).distance_to(at) < APART:
            return false
    return true


## The rings of a race from `from` to `to`: along the way by water, RACE_GAP
## apart, at most RACE_RINGS; none if the way is shorter than RACE_LEAST.
static func _rings(world: World, from: Vector2, to: Vector2) -> PackedVector2Array:
    if not world.region.reaches(from, to):
        return PackedVector2Array()
    var way := world.region.way(from, to)
    var points := PackedVector2Array([from])
    points.append_array(way)
    var result := PackedVector2Array()
    var gone := 0.0
    var next_at := RACE_GAP
    for k in range(1, points.size()):
        var a := points[k - 1]
        var b := points[k]
        var leg := a.distance_to(b)
        while gone + leg >= next_at and result.size() < RACE_RINGS:
            var ring := a.lerp(b, (next_at - gone) / maxf(leg, 0.001))
            result.append(world.region.to_sea(ring, OFF_COAST * 0.5))
            next_at += RACE_GAP
        gone += leg
    if gone < RACE_LEAST:
        return PackedVector2Array()
    # Every ring at sea, and each reached by water from the one before.
    var before := from
    for ring in result:
        if world.region.is_land(ring) or not world.region.reaches(before, ring):
            return PackedVector2Array()
        before = ring
    return result
