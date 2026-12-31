class_name Swimmer
extends RefCounted

## Mira's rules (DESIGN.md, section 11): how a superman kicks her forward, how
## she glides, how she banks and turns, lunges, leaps, wobbles after a bump,
## and keeps off the coast. No drawing here, so that a test can swim headless.
##
## The heading is in radians from the north, clockwise (0 north, PI/2 east).

## Her full speed, in metres per second, at speed_scale 1 (by the end of the
## first chapter; slower before it, faster after it: Experience.speed_at).
## (14 m/s once, then 11.2 since a new player was overwhelmed; 30 % more since
## swimming the long ways with real supermans was exhausting. The turns do not
## depend on it: TURN_RATE.)
const TOP_SPEED := 14.56
## The hard part pays: up to half of the full effort (half of the ring round
## the player's head) she swims at only this much of her share of the full
## speed, as at 11.2 m/s; above it, all of it comes by and by (pace_at).
const EASY_PACE := 11.2 / TOP_SPEED
## She speeds up slowly, as hard as the player swims (`effort`; the camera reads
## it from how fast the head goes up and down): by this much of the full speed
## in a second, so from drifting to full speed in about eight seconds...
const BUILD := 0.12
## ...and each superman gives a small push at once, to be felt.
const KICK := 0.04
## Without the camera (the keyboard, a test), the supermans tell the effort: this
## many a second are the full one, and the first after a rest counts as at the
## least rate.
const FULL_RATE := 0.4
const LEAST_RATE := 0.1
## The speed halves in this many seconds after a superman (the glide), before experience.
const GLIDE_HALF_LIFE := 8.0
## Holding the superman up keeps the speed for up to this many seconds.
const MAX_HOLD := 3.0
## Without strokes she still drifts at this much of the full speed (never stuck).
const DRIFT := 0.07
## How fast the speed follows the kicks, in seconds.
const SPEED_TAU := 0.3
## A full bank turns her this fast (radians per second), before experience; slower when fast.
const TURN_RATE := deg_to_rad(75.0)
const TURN_AT_TOP := 0.6
## How quickly her bank follows the player's, in seconds.
const BANK_TAU := 0.2
## A superman leaps from this much of the full speed on, before experience.
const LEAP_FROM := 0.55
## How long a leap lasts, and how much longer when held at the top.
const LEAP_TIME := 0.8
const LEAP_HOLD_EXTRA := 0.5
## How high she leaps, in metres.
const LEAP_HEIGHT := 1.6
## A lunge is a short dash: this long, this much faster.
const LUNGE_TIME := 0.45
const LUNGE_SPEED := 0.15
## A bump slows her to this much, and she wobbles for this long.
const BUMP_SLOW := 0.55
const WOBBLE_TIME := 1.0
## How far ahead of her middle her nose is: it, too, must stay off the land.
const NOSE := 1.4
## She turns away from the coast within this distance.
## She keeps her middle and her nose this far out from the coast as drawn
## (Region.coast_distance, exact), besides off the land of the rules (on its
## coarser grid): so that she does not swim into the rocky shore.
const SHORE_ROOM := 1.0
const COAST_TURN := 18.0
## Past this share of the half size of the region, the pod calls her back.
const EDGE := 0.94
## Mira's length, in metres (she grows with experience).
const LENGTH := 2.4

var position := Vector2.ZERO
var heading := 0.0
## How hard the player swims now, in [0, 1], as the camera sees it (0 without).
var effort := 0.0
## The supermans a second lately (`FULL_RATE`), without the camera.
var rate := 0.0
## Whether a superman at speed is a leap (without the camera: there the jump
## line leaps).
var leaps_when_fast := true
## The speed she heads to, in [0, 1] of the full speed: it follows the effort slowly.
var boost := 0.0
## Her speed now, in [0, 1] of the full speed (a lunge adds to it).
var speed := 0.0
## Her bank now, in [-1, 1], positive to the right.
var bank := 0.0
## The time since the leap started; negative when she is in the water.
var leap_time := -1.0
var leap_length := LEAP_TIME
## How high she is above the water, in metres.
var height := 0.0
var wobble := 0.0
## The time left of a lunge.
var lunge := 0.0
var supermans := 0
var leaps := 0
## Metres swum, in all.
var swum := 0.0
## The time since the last superman.
var since_kick := 100.0
## What experience and hunger make of her (DESIGN.md, sections 4 and 6).
var speed_scale := 1.0
## The water pushes her this way (m/s): the bura (Weather.push).
var drift := Vector2.ZERO
var agility := 1.0
var glide_scale := 1.0
var leap_scale := 1.0
var hunger_scale := 1.0
## Steered by the game, not by the player (after a bite, she swims to a cove by herself).
var autopilot_to := Vector2.INF
## The next point of the way by water to it (the game sets it; INF: straight).
var autopilot_via := Vector2.INF
## Turned back towards this point, whatever the player banks (two players at
## the edge of their game's region: TwoPlayerGame), or Vector2.INF.
var turn_back_to := Vector2.INF
## The side to which she slid along the coast last (1 right, -1 left).
var _slide_side := 1.0

var _holding := false
## How far out from the coast she must keep in this step: SHORE_ROOM, or less
## where she already is nearer (she may then only swim farther out).
var _room := SHORE_ROOM


## The direction she swims in.
func forward() -> Vector2:
    return Vector2(sin(heading), cos(heading))


## Her speed now, in metres per second.
func metres_per_second() -> float:
    return pace_at(speed) * TOP_SPEED * speed_scale * hunger_scale


## How fast she swims, as a share of the full speed in metres, when her `speed`
## is this.
static func pace_at(share: float) -> float:
    return share * lerpf(EASY_PACE, 1.0, clampf(2.0 * share - 1.0, 0.0, 1.0))


## The `speed` at which she swims at this share of the full speed in metres
## (the other way round than pace_at).
static func share_at(pace: float) -> float:
    if pace <= 0.5 * EASY_PACE:
        return pace / EASY_PACE
    # pace = share * (EASY_PACE + (1 - EASY_PACE) * (2 * share - 1))
    var a := 2.0 * (1.0 - EASY_PACE)
    var b := 2.0 * EASY_PACE - 1.0
    return (-b + sqrt(b * b + 4.0 * a * pace)) / (2.0 * a)


## A superman of the player: a push, a lunge, and (`leaps_when_fast`) a leap.
func kick() -> void:
    supermans += 1
    var now := clampf(1.0 / maxf(since_kick, 0.01), LEAST_RATE, FULL_RATE)
    rate = now if rate <= LEAST_RATE else lerpf(rate, now, 0.5)
    since_kick = 0.0
    boost = minf(1.0, boost + KICK)
    lunge = LUNGE_TIME
    if leaps_when_fast and would_leap():
        leap_time = 0.0
        leap_length = LEAP_TIME * leap_scale
        leaps += 1


## The effort by the rate of the supermans: it falls when the next one does not
## come. (More supermans gain ever less.)
func effort_of_kicks() -> float:
    if rate <= 0.0:
        return 0.0
    var lately := minf(rate, 1.0 / maxf(since_kick, 0.01))
    if since_kick > 1.0 / LEAST_RATE:
        return 0.0
    return pow(clampf(lately / FULL_RATE, 0.0, 1.0), 0.7)


## Whether a superman now would be a leap (she is fast enough, not leaping).
func would_leap() -> bool:
    return leap_time < 0.0 and speed >= LEAP_FROM / leap_scale


## A leap however fast she swims (the leap together: Together), unless she
## is in the air already.
func leap_now() -> void:
    if leap_time >= 0.0:
        return
    leap_time = 0.0
    leap_length = LEAP_TIME * leap_scale
    leaps += 1


func add_boost(amount: float) -> void:
    boost = minf(1.0, boost + amount)


func is_leaping() -> bool:
    return leap_time >= 0.0


func is_lunging() -> bool:
    return lunge > 0.0


## Bumped into something: slow down and wobble (nothing hurts her).
func bump() -> void:
    if wobble > 0.0:
        return
    boost *= BUMP_SLOW
    speed *= BUMP_SLOW
    wobble = WOBBLE_TIME


## Step the rules by dt seconds with the player's bank (in [-1, 1], positive
## right) and whether they hold a superman up.
func step(dt: float, region: Region, player_bank: float, holding: bool) -> void:
    since_kick += dt
    _holding = holding
    _room = minf(
        SHORE_ROOM,
        minf(region.coast_distance(position), region.coast_distance(position + forward() * NOSE))
    )

    # She speeds up slowly to what the player swims; above it she glides: the
    # speed fades, but not while the player holds at the top.
    var wanted := maxf(effort, effort_of_kicks())
    if boost < wanted:
        boost = minf(wanted, boost + BUILD * dt)
    elif not (holding and since_kick <= MAX_HOLD):
        boost = maxf(wanted, boost * pow(0.5, dt / (GLIDE_HALF_LIFE * glide_scale)))
    lunge = maxf(0.0, lunge - dt)
    var target := maxf(boost, DRIFT) + (LUNGE_SPEED if lunge > 0.0 else 0.0)
    if autopilot_to != Vector2.INF or turn_back_to != Vector2.INF:
        target = maxf(target, 0.45)
    speed += (target - speed) * (1.0 - exp(-dt / SPEED_TAU))

    # The bank and the turn; the coast and the edge of the region turn her too.
    var wanted_bank := player_bank
    if turn_back_to != Vector2.INF:
        wanted_bank = steer_towards(turn_back_to)
    if autopilot_to != Vector2.INF:
        wanted_bank = steer_towards(autopilot_via if autopilot_via != Vector2.INF else autopilot_to)
    wanted_bank = clampf(wanted_bank + _avoidance(region), -1.0, 1.0)
    bank += (wanted_bank - bank) * (1.0 - exp(-dt / (BANK_TAU / agility)))
    if wobble > 0.0:
        wobble = maxf(0.0, wobble - dt)
    var rate := TURN_RATE * agility * lerpf(1.0, TURN_AT_TOP, clampf(speed, 0.0, 1.0))
    _turn_to(region, heading + bank * rate * dt)

    var step_length := metres_per_second() * dt
    var next := position + forward() * step_length
    if not _is_free(region, next, forward()):
        next = _slide(region, step_length, player_bank, dt)
    swum += position.distance_to(next)
    # The wind pushes her only where she would still be free of the coast.
    if drift != Vector2.ZERO:
        var pushed := next + drift * dt
        if _is_free(region, pushed, forward()):
            next = pushed
    position = next

    _leap(dt)


## The bank that turns her towards a point (for bots and the game's own steering).
func steer_towards(point: Vector2) -> float:
    var to := point - position
    if to.length_squared() < 0.01:
        return 0.0
    var wanted := atan2(to.x, to.y)
    var turn := wrapf(wanted - heading, -PI, PI)
    return clampf(turn * 2.5, -1.0, 1.0)


## The bank that the coast ahead and the edge of the region add.
func _avoidance(region: Region) -> float:
    var result := 0.0
    var ahead := position + forward() * COAST_TURN
    var room := region.distance(ahead)
    if room < COAST_TURN * 0.5:
        var away := region.away_from_coast(ahead)
        # Turn to the side where the water opens.
        var side := signf(forward().cross(away))
        if side == 0.0:
            side = 1.0
        result -= side * clampf(1.0 - room / (COAST_TURN * 0.5), 0.0, 1.0)
    var edge := Vector2(
        absf(position.x) / region.half_size.x, absf(position.y) / region.half_size.y
    )
    if maxf(edge.x, edge.y) > EDGE:
        result += steer_towards(Vector2.ZERO) * clampf((maxf(edge.x, edge.y) - EDGE) * 20.0, 0, 1)
    return result


## Whether Mira's body at `at`, swimming along `direction`, and her nose are at
## sea: on the land itself (4 metres), not on the coarser distances.
func _is_free(region: Region, at: Vector2, direction: Vector2) -> bool:
    return not _ashore(region, at) and not _ashore(region, at + direction * NOSE)


## Whether `point` is on the land of the rules or nearer the coast as drawn
## than she must keep in this step.
func _ashore(region: Region, point: Vector2) -> bool:
    return region.is_land(point) or region.coast_distance(point) < _room - 0.01


## Mira swims onto the coast: she slides along it instead of
## stopping, so that a young player keeps most of the way, as the boats of
## Bird Dog do (DESIGN.md, section 3: the coasts never hurt). She takes the free
## direction closest to her heading, keeps the speed which goes along the coast,
## and turns gently along it. The side to try first is the side to which the
## player banks, otherwise the side of the last slide, so that in a pocket of
## the coast she keeps turning one way until she is out. Only head-on she stays,
## with some way on, to swim off at once when she turns from the coast.
func _slide(region: Region, step_length: float, player_bank: float, dt: float) -> Vector2:
    var first := signf(player_bank) if absf(player_bank) > 0.1 else _slide_side
    for degrees: float in [15.0, 30.0, 45.0, 60.0, 75.0]:
        for side: float in [first, -first]:
            var angle := deg_to_rad(degrees) * side
            var along := Vector2(sin(heading + angle), cos(heading + angle))
            var keep := cos(angle)
            var candidate := position + along * step_length * keep
            if not _is_free(region, candidate, along):
                continue
            # She turns gently along the coast; where even her old heading
            # would put her nose ashore, she turns as far as she slides.
            var gentle := heading + angle * minf(1.0, dt * 1.5)
            var turned := gentle
            if _ashore(region, candidate + Vector2(sin(gentle), cos(gentle)) * NOSE):
                turned = heading + angle
            _slide_side = side
            speed *= lerpf(1.0, keep, minf(1.0, dt * 4.0))
            heading = wrapf(turned, -PI, PI)
            return candidate
    # Head-on: she bumps back a little and turns to the side of the last slide,
    # so that she is never stuck even when the player does not bank, nor in a
    # corner of the coast.
    if region.is_land(position):
        # On land already (an old save): out to the sea.
        return position + region.away_from_coast(position) * step_length
    speed = minf(speed, 0.4)
    var turn := deg_to_rad(40.0) * dt
    if not _turn_to(region, heading + _slide_side * turn):
        _slide_side = -_slide_side
        _turn_to(region, heading + _slide_side * turn)
    var back := position - forward() * clampf(step_length, 0.05, 0.3)
    if _is_free(region, back, forward()):
        return back
    return position


## Turns her to `to` unless that would swing her nose into the land (with her
## middle at `at`, by default where she is now); returns whether she turned.
func _turn_to(region: Region, to: float, at: Vector2 = Vector2.INF) -> bool:
    var middle := position if at == Vector2.INF else at
    var nose := middle + Vector2(sin(to), cos(to)) * NOSE
    if _ashore(region, nose) and not _ashore(region, middle + forward() * NOSE):
        return false
    heading = wrapf(to, -PI, PI)
    return true


func _leap(dt: float) -> void:
    if leap_time < 0.0:
        return
    var longest := (LEAP_TIME + LEAP_HOLD_EXTRA) * leap_scale
    if _holding and leap_time > leap_length * 0.4 and leap_length < longest:
        leap_length = minf(longest, leap_length + dt)
    leap_time += dt
    var u := clampf(leap_time / leap_length, 0.0, 1.0)
    height = LEAP_HEIGHT * leap_scale * 4.0 * u * (1.0 - u)
    if leap_time >= leap_length:
        leap_time = -1.0
        height = 0.0
