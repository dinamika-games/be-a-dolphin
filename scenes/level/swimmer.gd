class_name Swimmer
extends RefCounted

## Mira's rules: how a superman kicks her forward, how she glides, how she
## banks and turns, leaps, and wobbles after a bump (DESIGN.md, section 5).
## No drawing here, so that a bot can swim the levels headless.

## Her full speed, in metres per second.
const TOP_SPEED := 14.0
## A superman raises the speed by this much of the full speed...
const KICK := 0.5
## ...but only by half of it if it came sooner than this after the last (rushing gains nothing).
const QUICK_INTERVAL := 1.5
## The speed halves in this many seconds after a superman (the glide).
const GLIDE_HALF_LIFE := 8.0
## Holding the superman up keeps the speed for up to this many seconds.
const MAX_HOLD := 3.0
## The stream alone carries her at this much of the full speed.
const DRIFT := 0.18
## Outside the stream she is slower.
const OUTSIDE := 0.7
## How fast the speed follows the kicks, in seconds.
const SPEED_TAU := 0.3
## A full bank moves her across by this much per metre forward (a turn of about 30 degrees).
const TURN := 0.55
## How quickly her bank follows the player's, in seconds.
const BANK_TAU := 0.2
## A superman leaps from this much of the full speed on.
const LEAP_FROM := 0.55
## How long a leap lasts, and how much longer when held at the top.
const LEAP_TIME := 0.8
const LEAP_HOLD_EXTRA := 0.5
## How high she leaps, in metres.
const LEAP_HEIGHT := 1.6
## A bump slows her to this much, and she wobbles for this long.
const BUMP_SLOW := 0.55
const WOBBLE_TIME := 1.0
## Uphill slows her, downhill speeds her up: the change of the speed per unit of rise.
const HILL := 0.25

var z := 0.0
var x := 0.0
## The speed she heads to after the kicks, in [0, 1] of TOP_SPEED (the boosters add to it).
var boost := 0.0
## Her speed now, in [0, 1] of TOP_SPEED.
var speed := 0.0
## Her bank now, in [-1, 1].
var bank := 0.0
## How far across she moves per metre forward, now.
var heading := 0.0
## The tail beat, in [-1, 1], for the drawing.
var beat := 0.0
## The time since the leap started; negative when she is in the water.
var leap_time := -1.0
var leap_length := LEAP_TIME
## How high she is above the water, in metres.
var height := 0.0
var wobble := 0.0
var in_stream := true
var supermans := 0
var leaps := 0

var _last_kick := -100.0
var _time := 0.0
var _beat_phase := 0.0


## A superman of the player: a kick, and a leap when she is fast enough or at a leap arc.
func kick(force_leap: bool = false) -> void:
    supermans += 1
    var quick := _time - _last_kick < QUICK_INTERVAL
    _last_kick = _time
    boost = minf(1.0, boost + KICK * (0.5 if quick else 1.0))
    _beat_phase = 0.0
    if leap_time < 0.0 and (speed >= LEAP_FROM or force_leap):
        leap_time = 0.0
        leap_length = LEAP_TIME
        leaps += 1


## Add speed from a booster (e.g., a warm streamlet), in [0, 1] of TOP_SPEED.
func add_boost(amount: float) -> void:
    boost = minf(1.0, boost + amount)


func is_leaping() -> bool:
    return leap_time >= 0.0


## Bumped into something: slow down and wobble (nothing hurts her).
func bump() -> void:
    if wobble > 0.0:
        return
    boost *= BUMP_SLOW
    speed *= BUMP_SLOW
    wobble = WOBBLE_TIME


## Step the rules by dt seconds with the player's bank (in [-1, 1]) and whether
## they hold a superman up; `pull` draws her towards the middle of the stream
## (world 1 only, while the player learns).
func step(dt: float, track: Track, player_bank: float, holding: bool, pull: float) -> void:
    _time += dt
    var segment := track.segment_at(z)
    var middle := track.middle_at(z)
    in_stream = absf(x - middle) <= segment.half_width

    # The glide: the speed of the kicks fades, but not while she holds at the top.
    if not (holding and _time - _last_kick <= MAX_HOLD):
        boost *= pow(0.5, dt / GLIDE_HALF_LIFE)
    var floor_speed := DRIFT * segment.stream if in_stream else DRIFT * 0.6
    var target := maxf(boost, floor_speed)
    if not in_stream:
        target *= OUTSIDE
    target = clampf(target - track.rise_at(z) * HILL * 10.0, 0.0, 1.0)
    speed += (target - speed) * (1.0 - exp(-dt / SPEED_TAU))

    # The bank and the turn; the stream pulls a learner towards its middle.
    bank += (player_bank - bank) * (1.0 - exp(-dt / BANK_TAU))
    if wobble > 0.0:
        wobble = maxf(0.0, wobble - dt)
    heading = bank * TURN
    if pull > 0.0:
        heading += segment.slope * pull + clampf((middle - x) * 0.15, -0.3, 0.3) * pull
    var forward := speed * TOP_SPEED * dt
    z = minf(z + forward, track.end - Track.SEGMENT * 2.0)
    x += heading * forward

    # The leap.
    if leap_time >= 0.0:
        if holding and leap_time > LEAP_TIME * 0.4 and leap_length < LEAP_TIME + LEAP_HOLD_EXTRA:
            leap_length = minf(LEAP_TIME + LEAP_HOLD_EXTRA, leap_length + dt)
        leap_time += dt
        var u := clampf(leap_time / leap_length, 0.0, 1.0)
        height = LEAP_HEIGHT * 4.0 * u * (1.0 - u)
        if leap_time >= leap_length:
            leap_time = -1.0
            height = 0.0

    # The tail beats once after each kick, then slowly with the speed.
    _beat_phase += dt * (6.0 if _time - _last_kick < 0.6 else 1.5 + 3.0 * speed)
    beat = sin(_beat_phase)
