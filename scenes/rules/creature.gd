class_name Creature
extends RefCounted

## Anybody in the sea but Mira and the fish (DESIGN.md, sections 3 and 4): a
## dolphin of the pod, Kora the turtle, Jegi the eel, a shark, a boat, a person
## in the water. Each has a simple brain, one mode at a time, and steers like
## Mira does: towards a point, turning at its own rate, keeping off the coast.

## What it does now.
enum Mode {
    ## Stays where it is, drifting slowly.
    IDLE,
    ## Swims around its home, from one spot to the next.
    WANDER,
    ## Swims to `goal` by the way by water, then stays.
    GO,
    ## Keeps near `target` (set by the game every step), `keep` metres from it.
    FOLLOW,
    ## Swims away from `target`.
    FLEE,
    ## Swims around `goal`, `keep` metres from it.
    CIRCLE,
    ## Swims along `route` (places), around and around.
    ROUTE,
}

## How far around its home a creature wanders.
const WANDER_RADIUS := 60.0
## A point counts as reached this near.
const REACHED := 4.0
## A boat on its route goes on to the next place when it has come no nearer
## to this one for this long (seconds).
const ROUTE_GIVES_UP := 60.0
## It turns from the coast within this distance.
const COAST_TURN := 14.0
## How often it asks again whether the line to where it swims is clear (seconds).
const LINE_CHECK := 0.5
## Fleeing with the coast behind, it holds its way this long (seconds): enough
## to turn about. A turn away from "away" beyond this (radians) is held.
const FLEE_HOLD := 1.5
const FLEE_SHARP := 1.2

var id := ""
var name := ""
## dolphin, turtle, eel, octopus, shark, boat, person, gull
var kind := "dolphin"
var position := Vector2.ZERO
var heading := 0.0
## Its speed now, its cruise and its top, in metres per second.
var speed := 0.0
var cruise := 5.0
var top := 9.0
## How fast it turns, in radians per second.
var turn_rate := deg_to_rad(80.0)
## The width of a boat's hull, in metres.
var beam := 0.0
## Its length in metres, and how it looks (its grey, the nick in its fin).
var length := 2.6
var colour := Color(0.42, 0.5, 0.58)
var nick := 0
var calf := false
## The pod of a dolphin ("island": Mira's, "cliff", "far"), and what draws it
## as its own (a number; the same number, the same dolphin).
var pod := "island"
var looks := 0
var leads := false

var mode := Mode.WANDER
var home := Vector2.ZERO
var goal := Vector2.ZERO
var target := Vector2.ZERO
var keep := 6.0
## The places of a route, as points, and the next one.
var route := PackedVector2Array()
var route_next := 0
## Waits (swims slowly on the spot) while true: a leader waiting for Mira.
var waiting := false
## A shell above it: "story" (gold: the story, or what it waits for), "errand" (white) or "" (none).
var shell := ""
## Whether it is in the sea now (a hidden calf is not, until found).
var present := true
## Things of the games: "it" in tag, the hits of a shark, the time a person waits.
var it := false
var hits := 0
var timer := 0.0
## For the drawing: its bank in [-1, 1], and a counter of its strokes.
var bank := 0.0
var strokes := 0
## Spawned for a while (a shark, a person in the water, calves of a mission).
var temporary := false
## A shy one (the octopus) hides this many seconds more: it is pale as the
## rock, and does not talk.
var hiding := 0.0
## Set by `Crowd` every step: where to turn to keep clear of the others (its
## length is how urgent it is), and the share of its speed to keep.
var avoid := Vector2.ZERO
var brake := 1.0

var _way := PackedVector2Array()
var _way_to := Vector2.INF
var _way_age := 0
var _stroke_wait := 0.0
var _line_clear := false
var _line_to := Vector2.INF
var _line_wait := 0.0
## Fleeing along the coast or past the one it flees: that way, and how much
## longer it holds it (seconds).
var _flee_way := Vector2.ZERO
var _flee_wait := 0.0
## On a route: the nearest it came to its next place, and since when.
var _route_nearest := INF
var _route_since := 0.0


func forward() -> Vector2:
    return Vector2(sin(heading), cos(heading))


## The nearest water around `at` (a pier or a rock is land the distances to
## the coast do not know).
static func _off_the_land(at: Vector2, region: Region) -> Vector2:
    for r: float in [2.0, 4.0, 8.0, 12.0, 16.0, 24.0, 32.0]:
        for k in 16:
            var point := at + Vector2.from_angle(TAU * k / 16.0) * r
            if not region.is_land(point):
                return point
    return region.to_sea(at, 3.0)


func has_arrived() -> bool:
    return position.distance_to(goal) < REACHED * 2.0


func go_to(point: Vector2) -> void:
    goal = point
    mode = Mode.GO


func step(dt: float, region: Region, rng: RandomNumberGenerator) -> void:
    _line_wait -= dt
    _flee_wait -= dt
    # On the land (home by a pier, which the distances to the coast do not
    # know), a dolphin or somebody on the way first slips back into the sea.
    if (
        (mode in [Mode.GO, Mode.ROUTE, Mode.FOLLOW] or kind in ["dolphin", "shark"])
        and region.is_land(position)
    ):
        position = _off_the_land(position, region)
    var aim := position
    var wanted_speed := 0.0
    match mode:
        Mode.IDLE:
            wanted_speed = 0.3
            aim = position + forward() * 10.0
            if position.distance_to(home) > WANDER_RADIUS * 0.5:
                aim = home
        Mode.WANDER:
            if position.distance_to(goal) < REACHED * 2.0 or goal == Vector2.ZERO:
                goal = region.to_sea(
                    home + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * WANDER_RADIUS
                )
            aim = _next_on_way(region, goal)
            wanted_speed = cruise * 0.45
        Mode.GO:
            aim = _next_on_way(region, goal)
            var left := position.distance_to(goal)
            wanted_speed = cruise if left > 15.0 else cruise * left / 15.0
        Mode.FOLLOW:
            var gap := position.distance_to(target)
            aim = _next_on_way(region, target) if gap > 40.0 else target
            # Faster when far behind, slow when close.
            wanted_speed = clampf((gap - keep) * 0.6, 0.0, top)
        Mode.FLEE:
            aim = _flee_aim(region)
            wanted_speed = top
        Mode.CIRCLE:
            var around := (position - goal).normalized()
            if around == Vector2.ZERO:
                around = Vector2.UP
            var side := Vector2(around.y, -around.x)
            aim = goal + around * keep + side * keep * 0.8
            wanted_speed = cruise
        Mode.ROUTE:
            if route.is_empty():
                mode = Mode.IDLE
            else:
                # A place by the shore counts as reached as near as a big
                # ship gets to it; and one it comes no nearer to for a while
                # (the coast in the way), as passed.
                var to_next := position.distance_to(route[route_next])
                _route_since += dt
                if to_next < _route_nearest - 5.0:
                    _route_nearest = to_next
                    _route_since = 0.0
                if to_next < REACHED * 4.0 + length or _route_since > ROUTE_GIVES_UP:
                    route_next = (route_next + 1) % route.size()
                    _route_nearest = INF
                    _route_since = 0.0
                aim = _next_on_way(region, route[route_next])
                wanted_speed = cruise
    if waiting:
        wanted_speed = minf(wanted_speed, 0.4)
    _steer(dt, region, aim, wanted_speed)


## Away from the target; with the coast behind, the way nearest to away
## that leads on through water (along the coast, or, cornered, past the one
## it flees), rather than into it. It holds a sharp turn for a while: turning
## to and fro between two ways as near, it would stay pressed to the rock. In
## an inlet too narrow for any such way, it first gets off the coast.
func _flee_aim(region: Region) -> Vector2:
    if _flee_wait > 0.0:
        return position + _flee_way * 30.0
    var away := (position - target).normalized()
    if away == Vector2.ZERO:
        away = forward()
    for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0, 2.5, -2.5, 2.9, -2.9]:
        var way := away.rotated(turn)
        if (
            region.distance(position + way * 20.0) > 4.0
            and region.clear_line(position, position + way * 20.0, 2.0)
        ):
            if absf(turn) > FLEE_SHARP:
                _flee_way = way
                _flee_wait = FLEE_HOLD
            return position + way * 30.0
    return position + region.away_from_coast(position) * 30.0


func _next_on_way(region: Region, to: Vector2) -> Vector2:
    # Whether the line is clear is asked again only now and then: it samples
    # the whole line, and a target may be kilometres away.
    if _line_wait <= 0.0 or _line_to.distance_to(to) > 20.0:
        # A big ship keeps more water on either side of its line.
        _line_clear = region.clear_line(position, to, maxf(4.0, length * 0.25))
        _line_to = to
        _line_wait = LINE_CHECK
    if _line_clear:
        _way = PackedVector2Array()
        return to
    # A moving target (Mira) is followed by the old way for a while.
    _way_age += 1
    if _way.is_empty() or (_way_to.distance_to(to) > 40.0 and _way_age > 30):
        _way = region.way(position, to)
        _way_to = to
        _way_age = 0
    while _way.size() > 1 and position.distance_to(_way[0]) < REACHED * 3.0:
        _way.remove_at(0)
    return _way[0] if not _way.is_empty() else to


func _steer(dt: float, region: Region, aim: Vector2, wanted_speed: float) -> void:
    var to := aim - position
    # Keeping clear of the others bends the aim.
    if avoid != Vector2.ZERO:
        var along := to.normalized() if to.length_squared() > 0.25 else forward()
        to = (along + avoid) * maxf(to.length(), 5.0)
        wanted_speed *= brake
    var turn := 0.0
    if to.length_squared() > 0.25:
        turn = wrapf(atan2(to.x, to.y) - heading, -PI, PI)
    # Turn away from the coast ahead (a big ship looks a length ahead).
    var look := maxf(COAST_TURN, length)
    var ahead := position + forward() * look
    var room := region.distance(ahead)
    # (Not one that flees: its aim keeps off the coast by itself, and the two
    # turns, to opposite sides, would hold it against the rock.)
    if room < look * 0.5 and mode != Mode.FLEE:
        var away := region.away_from_coast(ahead)
        var side := -signf(forward().cross(away))
        turn += (side if side != 0.0 else 1.0) * 1.5
    var wanted_bank := clampf(turn * 1.5, -1.0, 1.0)
    bank += (wanted_bank - bank) * (1.0 - exp(-dt / 0.3))
    heading = wrapf(heading + clampf(turn, -1.0, 1.0) * turn_rate * dt, -PI, PI)
    # Speeding up takes strokes; the body beats them.
    if wanted_speed > speed + 0.3:
        _stroke_wait -= dt
        if _stroke_wait <= 0.0:
            strokes += 1
            _stroke_wait = 1.2
    speed += (wanted_speed - speed) * (1.0 - exp(-dt / 0.8))
    var next := position + forward() * speed * dt
    if kind != "gull":
        # Never onto the land: along the coast, or it stays.
        next = region.move_by_water(position, next, length * 0.5)
    position = next


## Somebody of the region's data (a character), at home.
static func from_data(
    spec: CharacterData, region: Region, home_place: String, rng: RandomNumberGenerator
) -> Creature:
    var creature := Creature.new()
    creature.id = spec.id
    creature.name = spec.name
    creature.kind = spec.kind
    creature.length = spec.length
    creature.beam = spec.beam if spec.beam > 0.0 else spec.length / 3.0
    creature.colour = spec.colour
    creature.nick = spec.nick
    creature.calf = spec.calf
    creature.pod = spec.pod
    creature.leads = spec.leads
    creature.looks = spec.looks if spec.looks >= 0 else absi(hash(spec.id))
    creature.cruise = spec.cruise
    creature.top = spec.top
    creature.home = region.place(spec.home) if spec.home != "" else region.place(home_place)
    # A big ship (the ferry) starts well clear of the coast, all of its hull.
    creature.position = region.to_sea(
        creature.home + Vector2.from_angle(rng.randf() * TAU) * 15.0, maxf(5.0, spec.length * 0.6)
    )
    creature.heading = rng.randf() * TAU
    if spec.kind == "boat":
        # A big ship (the ferry) turns slowly, in a wide arc.
        creature.turn_rate = deg_to_rad(25.0 if spec.length < 20.0 else 10.0)
    if not spec.route.is_empty():
        for place in spec.route:
            creature.route.append(region.place(place))
        creature.mode = Creature.Mode.ROUTE
    elif spec.kind in ["eel", "octopus", "net", "boat"]:
        creature.mode = Creature.Mode.IDLE
        creature.position = creature.home
        creature.cruise = 0.0
    return creature
