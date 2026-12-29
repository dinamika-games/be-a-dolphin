class_name TwoPlayerGame
extends RefCounted

## Two players as a game of their own on the same sea (DESIGN.md, section 10;
## TODO.md, item 10.1): not a voyage. There is no experience and no
## reputation (`Experience.locked`, `Reputation.locked`, `World.reward` gives
## nothing), nobody offers a mission (`MissionRunner.closed`), no activity
## starts (`Activities.closed`), nothing is saved, and nobody journeys to
## another region (`Journey.due`). The children chose one of two games on the
## start screen:
##
## * a **race** (RACE): both dolphins start side by side at the start of one of
##   the region's race courses (the rings of `Activities`), a countdown, and
##   each swims through the rings in order; the first through the last ring
##   wins, the other is cheered in too, and after the result the next race
##   starts on the next course of the region, the wins counted;
## * a **mission together** (MISSION): the chosen mission runs from its first
##   step (the story before it taken as done, so that whoever it needs is
##   there), both dolphins count for its steps, and when it is done they did
##   it together.
##
## Both stay in the region of their game: a dolphin at its edge (or at the
## start of a migration route) is turned back, gently, towards the middle of
## the game (`Swimmer.turn_back_to`), and a text says that she should not swim
## too far away from the region.

enum Phase {
    ## The countdown at the start of a race; the dolphins wait side by side.
    READY,
    ## The race is on.
    RACING,
    ## The result of a race shows; the next one comes after it.
    RESULT,
    ## The mission together is under way.
    MISSION,
    ## The mission is done; the children swim on as they like.
    DONE,
}

const RACE := "race"
const MISSION := "mission"
## The race: a countdown of this many seconds, the dolphins side by side this
## far from the middle of the start; the race ends this long after the winner
## is in (if the other is not in yet); the result shows this long, then the
## next race.
const COUNTDOWN := 3.0
const BESIDE := 4.0
const AFTER_WINNER := 60.0
const RESULT := 8.0
## The edge of the game: this far inside where the region's own edge starts
## to steer a dolphin (Swimmer.EDGE), so that she reaches it (and the place
## a mission leads to is always inside it, by this much: AIM_ROOM); and this
## near the start of a migration route (Journey.REACH, where a journey would
## begin). Turned back, a dolphin is let go once she is this far inside again.
const EDGE_IN := 60.0
const AIM_ROOM := 80.0
const ROUTE_KEEP := 30.0
const RELEASE := 50.0
## Turned back, a dolphin swims to a point this much farther in than RELEASE;
## she is let go there (this near), or after this many seconds anyway.
const INWARD := 60.0
const REACHED := 20.0
const TURN_LONGEST := 15.0
## What the text says to the dolphin turned back (`{region}`: the region's title).
# i18n: {region} is the name of a region of the sea
const TOO_FAR := [
    "{mira}, do not swim too far away from {region}! Back you go.",
    "{niko}, do not swim too far away from {region}! Back you go.",
]

var kind := RACE
var region_id := Regions.HOME
## The mission chosen (MISSION), by its id.
var mission_id := ""
var phase := Phase.READY
## Seconds in this phase.
var clock := 0.0

## The courses of the region (RACE): each the start, then its rings.
var courses: Array[PackedVector2Array] = []
## The course raced now.
var course := 0
## Each dolphin's next point of the course (1: the first ring), and when she
## was in (seconds from the start; -1 not yet).
var next: Array[int] = [1, 1]
var finished: Array[float] = [-1.0, -1.0]
## Who won the race just run (0 the first player, 1 the second, -1 nobody:
## a tie, or nobody was in), how many each won, and the races run.
var winner := -1
var wins: Array[int] = [0, 0]
var races := 0

## How often a dolphin was turned back at the edge, and when each was last.
var turned_back := 0
var _turned_at: Array[float] = [0.0, 0.0]


## The game chosen on the start screen (Session.game): {"kind": "race" or
## "mission", "region": a region id, "mission": a mission id}.
func _init(chosen: Dictionary = {}) -> void:
    kind = MISSION if str(chosen.get("kind", RACE)) == MISSION else RACE
    region_id = str(chosen.get("region", Regions.HOME))
    if not Regions.ids().has(region_id):
        region_id = Regions.HOME
    mission_id = str(chosen.get("mission", ""))


## The world of two players playing this game (call `World.begin` next).
static func make_world(chosen: Dictionary, catalog: Array[Mission], seed_value: int) -> World:
    var game := TwoPlayerGame.new(chosen)
    var world := World.new(Regions.data(game.region_id), catalog, seed_value)
    world.game = game
    return world


## Set the sea up for the game (World.begin calls it).
func begin(world: World) -> void:
    world.experience.locked = true
    world.reputation.locked = true
    world.runner.closed = true
    # The day: a race by night would be too dark (a mission brings its weather).
    world.weather.clock = Weather.MORNING
    courses = race_courses(world)
    world.activities.closed = true
    var mission := world.runner.by_id(mission_id) if kind == MISSION else null
    if kind == MISSION and mission == null:
        kind = RACE
    if kind == MISSION:
        set_the_scene(world, mission)
        world.runner.accept(mission, world)
        phase = Phase.MISSION
    else:
        _start_race(world)


## The second player's dolphin joins: no experience for it either, and in a
## race it is never carried back to the first (each swims her own race).
func joined(world: World, partner: Partner) -> void:
    partner.experience.locked = true
    if kind == RACE:
        partner.tether = INF
        _place(world)


func step(world: World, dt: float) -> void:
    clock += dt
    _keep_in(world)
    match phase:
        Phase.READY:
            _place(world)
            var before := ceili(COUNTDOWN - (clock - dt))
            var left := ceili(COUNTDOWN - clock)
            if left < before and left > 0:
                world.event("race_count", {"left": left})
            if clock >= COUNTDOWN:
                phase = Phase.RACING
                clock = 0.0
                world.event("race_go")
        Phase.RACING:
            _race(world)
        Phase.RESULT:
            if clock >= RESULT:
                course = (course + 1) % maxi(1, courses.size())
                _start_race(world)
        Phase.MISSION:
            if world.runner.is_done(mission_id):
                phase = Phase.DONE
                clock = 0.0
                world.event("together_done", {"title": world.runner.by_id(mission_id).title})
                world.remark("", tr("{mira} and {niko} did it together!"), 6.0)


## Where the arrow of a dolphin points: in a race, at her next ring.
func target(world: World, swimmer: Swimmer) -> Vector2:
    if kind != RACE or courses.is_empty() or phase == Phase.RESULT:
        return Vector2.INF
    var points := courses[course]
    var k := 0 if swimmer == world.swimmer else 1
    return points[next[k]] if next[k] < points.size() else Vector2.INF


## The title of the game, for the screen.
func title(world: World) -> String:
    if kind == MISSION:
        return tr(world.runner.by_id(mission_id).title)
    return Grammar.format(tr("Race {number}"), {"number": races})


## The rings to show (ActivityRings): [position, which]: "race" the start
## during the countdown; "next_0" and "next_1" the next ring of each player
## (in the player's colour), "next" a ring next for both, "later" the rings
## after them.
func rings(world: World) -> Array:
    var result := []
    if kind != RACE or courses.is_empty() or phase == Phase.RESULT:
        return result
    var points := courses[course]
    if phase == Phase.READY:
        result.append([points[0], "race"])
    var players := world.dolphins().size()
    var first := points.size()
    var whose := {}
    for k in players:
        first = mini(first, next[k])
        if next[k] < points.size():
            whose[next[k]] = "next" if whose.has(next[k]) else "next_%d" % k
    for i in range(first, points.size()):
        result.append([points[i], whose.get(i, "later")])
    return result


## How far a point is beyond the edge of the game (positive: beyond it).
func outside(world: World, at: Vector2) -> float:
    var inner := world.region.half_size * Swimmer.EDGE - Vector2(EDGE_IN, EDGE_IN)
    # Where the mission leads is always inside.
    var aim := world.runner.target(world) if kind == MISSION else Vector2.INF
    if aim != Vector2.INF:
        inner = inner.max(aim.abs() + Vector2(AIM_ROOM, AIM_ROOM))
    var result := maxf(absf(at.x) - inner.x, absf(at.y) - inner.y)
    # The starts of the migration routes, unless the mission leads there.
    for other: String in world.data.exits:
        var place: String = world.data.exits[other]
        if not world.region.has_place(place):
            continue
        var route := world.region.place(place)
        if aim != Vector2.INF and aim.distance_to(route) < ROUTE_KEEP * 3.0:
            continue
        result = maxf(result, ROUTE_KEEP - at.distance_to(route))
    return result


# --- The courses and the missions, for the start screen and the game ------------------


## The race courses of a region's world: the races of its activities (the
## start, then the rings); a region without one gets a course from its home
## to the first town reached along enough water.
static func race_courses(world: World) -> Array[PackedVector2Array]:
    var result: Array[PackedVector2Array] = []
    for start in world.activities.starts:
        if str(start["kind"]) == Activities.RACE:
            var points := PackedVector2Array([_clear(world, start["at"])])
            points.append_array(start["rings"])
            result.append(points)
    if result.is_empty():
        var home := world.region.to_sea(world.region.place(world.data.home), Activities.OFF_COAST)
        for town in world.data.towns:
            if not world.region.has_place(town.place):
                continue
            var rings := Activities._rings(world, home, world.region.place(town.place))
            if rings.size() >= 3:
                var points := PackedVector2Array([home])
                points.append_array(rings)
                result.append(points)
                break
    return result


## A point at sea near `at`: itself, or the nearest around it that is neither
## land nor a pier (a start of the activities may lie on a pier of its town).
static func _clear(world: World, at: Vector2) -> Vector2:
    var region := world.region
    if not region.is_land(at) and region.distance(at) >= 3.0:
        return at
    for r: float in [8.0, 14.0, 20.0, 28.0, 36.0, 48.0]:
        for k in 16:
            var around := at + Vector2.from_angle(TAU * k / 16.0) * r
            if not region.is_land(around) and region.distance(around) >= 4.0:
                return around
    return region.to_sea(at, Activities.OFF_COAST)


## The missions two players can choose in a region: played there from the
## first step to the last (no step names a place or somebody of another
## region), and not behind the flags of a choice (two players make no
## choices before).
static func missions_of(region: String, catalog: Array[Mission]) -> Array[Mission]:
    var result: Array[Mission] = []
    for mission in catalog:
        if region_of(mission) == region:
            result.append(mission)
    return result


## The region a mission is played in from start to end by two players, or ""
## if none (it journeys, or it waits for a choice's flags).
static func region_of(mission: Mission) -> String:
    if not mission.requires_flags.is_empty() or mission.steps.is_empty():
        return ""
    var candidates := PackedStringArray()
    if mission.region != "":
        candidates.append(mission.region)
    else:
        candidates = Regions.of_character(mission.giver)
    for candidate in candidates:
        if _plays_in(mission, candidate):
            return candidate
    return ""


## Whether every place and everybody a mission's steps name is in this region.
static func _plays_in(mission: Mission, region: String) -> bool:
    for step in mission.steps:
        for name in _names(step):
            var of_place := Regions.of_place(name)
            if of_place != "" and of_place != region:
                return false
            var homes := Regions.of_character(name)
            if of_place == "" and not homes.is_empty() and not homes.has(region):
                return false
    return true


## The ids a step names (as Regions.of_step reads them).
static func _names(step: MissionStep) -> PackedStringArray:
    var result := PackedStringArray()
    for property in step.get_property_list():
        if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
            continue
        var value: Variant = step.get(property["name"])
        var names: Array = []
        if value is String:
            names = [value]
        elif value is Array:
            names = value
        for name: Variant in names:
            if name is String and name != "" and not " " in name:
                result.append(name)
    return result


## The story before the mission taken as done (a story mission: those before
## it; any mission: the one it comes after, and so on), so that whoever it
## needs is in the sea: a visitor it names is there (CharacterData.after done,
## `until` not).
static func set_the_scene(world: World, mission: Mission) -> void:
    var runner := world.runner
    if mission.story:
        for other in runner.catalog:
            if other.story and other.number < mission.number:
                runner.done[other.id] = 1
    var after := mission.after
    while after != "" and not runner.is_done(after):
        runner.done[after] = 1
        var before := runner.by_id(after)
        after = before.after if before != null else ""
    var named := PackedStringArray([mission.giver])
    for step in mission.steps:
        named.append_array(_names(step))
    for spec in world.data.characters:
        if not named.has(spec.id):
            continue
        if spec.after != "" and spec.after != mission.id:
            runner.done[spec.after] = 1
        if spec.until != "":
            runner.done.erase(spec.until)
    Visitors.update(world)


# --- The race ---------------------------------------------------------------------------


func _start_race(world: World) -> void:
    phase = Phase.READY
    clock = 0.0
    winner = -1
    next = [1, 1]
    finished = [-1.0, -1.0]
    races += 1
    for swimmer in world.dolphins():
        swimmer.turn_back_to = Vector2.INF
    _place(world)


## Both dolphins side by side at the start, facing the first ring, still.
func _place(world: World) -> void:
    if courses.is_empty() or phase != Phase.READY:
        return
    var points := courses[course]
    var along := (points[1] - points[0]).normalized()
    var side := Vector2(along.y, -along.x)
    var swimmers := world.dolphins()
    for k in swimmers.size():
        var swimmer := swimmers[k]
        swimmer.position = _clear(world, points[0] + side * BESIDE * (1 - 2 * k))
        swimmer.heading = atan2(along.x, along.y)
        swimmer.speed = 0.0
        swimmer.boost = 0.0


func _race(world: World) -> void:
    if courses.is_empty():
        return
    var points := courses[course]
    var swimmers := world.dolphins()
    for k in swimmers.size():
        if finished[k] >= 0.0:
            continue
        if swimmers[k].position.distance_to(points[next[k]]) < Activities.RING:
            next[k] += 1
            var left := points.size() - next[k]
            world.event("race_ring", {"who": k, "left": left, "at": points[next[k] - 1]})
            if left == 0:
                finished[k] = clock
                _in(world, k)
    var all_in := true
    for k in swimmers.size():
        all_in = all_in and finished[k] >= 0.0
    var first := -1.0
    for time in finished:
        if time >= 0.0 and (first < 0.0 or time < first):
            first = time
    if all_in or (first >= 0.0 and clock - first > AFTER_WINNER):
        _over(world)


## A dolphin is through the last ring: the first wins, the other is cheered in.
func _in(world: World, k: int) -> void:
    var other := 1 - k
    var first := finished[other] < 0.0
    if first:
        winner = k
    elif is_equal_approx(finished[other], finished[k]):
        winner = -1
    world.event("race_finish", {"who": k, "first": first, "time": snappedf(finished[k], 0.1)})


func _over(world: World) -> void:
    phase = Phase.RESULT
    clock = 0.0
    if winner >= 0:
        wins[winner] += 1
    var alone := world.partner == null
    var text := tr("Well swum, both of you!")
    if alone and winner == 0:
        text = tr("{mira} is through every ring!")
    elif winner == 0:
        text = tr("{mira} wins the race! Well swum, {niko}!")
    elif winner == 1:
        text = tr("{niko} wins the race! Well swum, {mira}!")
    elif finished[0] >= 0.0 and finished[1] >= 0.0:
        text = tr("Both at once! A tie!")
    world.remark("", text, RESULT)
    (
        world
        . event(
            "race_over",
            {
                "winner": winner,
                "times": finished.duplicate(),
                "wins": wins.duplicate(),
                "race": races,
            }
        )
    )


# --- The edge of the game -----------------------------------------------------------------


## A dolphin beyond the edge is turned back into the game, with a word; she
## is let go once well inside again, at the point she was turned to, or after
## TURN_LONGEST seconds (the game never holds a player for long).
func _keep_in(world: World) -> void:
    var swimmers := world.dolphins()
    for k in swimmers.size():
        var swimmer := swimmers[k]
        var out := outside(world, swimmer.position)
        if swimmer.turn_back_to == Vector2.INF:
            if out > 0.0:
                swimmer.turn_back_to = _inward(world, k, swimmer.position, out)
                _turned_at[k] = world.time
                turned_back += 1
                world.event("turned_back", {"who": k, "at": swimmer.position})
                world.remark(
                    "",
                    Grammar.format(
                        Grammar.speaking_to(k, TOO_FAR[k]), {"region": tr(world.data.title)}
                    ),
                    5.0
                )
        elif (
            out < -RELEASE
            or swimmer.position.distance_to(swimmer.turn_back_to) < REACHED
            or world.time - _turned_at[k] > TURN_LONGEST
        ):
            swimmer.turn_back_to = Vector2.INF


## Where a dolphin turned back at `at` (`out` metres beyond the edge) swims
## to: her next ring in a race, if it is well inside; else straight back in
## from the edge she crossed, well inside it.
func _inward(world: World, k: int, at: Vector2, out: float) -> Vector2:
    if kind == RACE and not courses.is_empty() and next[k] < courses[course].size():
        var ring := courses[course][next[k]]
        if outside(world, ring) < -RELEASE:
            return ring
    # The way in: away from the nearest route start that she is at, else from
    # the side of the region she crossed.
    var way := Vector2.ZERO
    for other: String in world.data.exits:
        var place: String = world.data.exits[other]
        if world.region.has_place(place):
            var route := world.region.place(place)
            if at.distance_to(route) < ROUTE_KEEP:
                way = (at - route).normalized()
    if way == Vector2.ZERO:
        var share := at / world.region.half_size
        way = (
            Vector2(-signf(at.x), 0.0)
            if absf(share.x) >= absf(share.y)
            else Vector2(0.0, -signf(at.y))
        )
    return world.region.to_sea(at + way * (out + RELEASE + INWARD), Activities.OFF_COAST)
