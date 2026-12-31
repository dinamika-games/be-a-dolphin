extends "res://dev/rules/rule_test.gd"

## How fast Mira swims and turns, by itself, in an open sea without land
## (Swimmer; DESIGN.md, section 11):
##
## * up to half of the full effort she swims as fast as at 11.2 m/s at the full
##   one, above it faster and faster up to the full speed, 14.56 m/s, without a
##   jump; and share_at undoes pace_at;
## * the full effort, held, brings her to the full speed in about eight seconds,
##   and without strokes she glides down to a drift, never to a stop;
## * a full bank turns her 75 degrees a second when slow and 60 % of it at the
##   full speed, however fast that is in metres, to either side alike;
## * a superman at speed leaps, one when slow does not; a bump slows her.
##
## Run with `godot --headless --path . --script dev/rules/test_swimmer.gd`.

const DT := 1.0 / 30.0
## As the developer set them (2026-12-30): a change of the rules must be meant.
const FULL := 14.56
const FULL_BEFORE := 11.2
const TURN := 75.0
const TURN_WHEN_FAST := 0.6

var _sea := Region.new()


func _initialize() -> void:
    _sea.half_size = Vector2(256.0, 256.0)
    _sea._rasterize()
    _sea._file_edges()
    _sea._measure()
    _check_pace()
    _check_speeding_up()
    _check_turns()
    _check_leaps()
    if failures == 0:
        print("PASS test_swimmer")
    finish()


func _check_pace() -> void:
    _near(Swimmer.pace_at(1.0) * Swimmer.TOP_SPEED, FULL, 0.001, "her full speed")
    var before := -1.0
    for k in 151:
        var share := k / 100.0
        var pace := Swimmer.pace_at(share)
        _check(pace > before, "at %.2f of the effort she is no faster than below it" % share)
        _check(pace - before < 0.02 or k == 0, "her pace jumps at %.2f of the effort" % share)
        before = pace
        if share <= 0.5:
            _near(pace * Swimmer.TOP_SPEED, share * FULL_BEFORE, 0.001, "her speed at %.2f" % share)
        if share <= 1.0:
            _near(Swimmer.share_at(pace), share, 0.0001, "share_at(pace_at(%.2f))" % share)


func _check_speeding_up() -> void:
    var mira := _mira(0.0)
    mira.effort = 1.0
    var seconds := 0.0
    while mira.speed < 0.95 and seconds < 30.0:
        _step(mira, 0.0)
        seconds += DT
    _check(seconds > 6.0 and seconds < 11.0, "she is at full speed after %.1f s" % seconds)
    for k in 90:
        _step(mira, 0.0)
    var from := mira.swum
    for k in 30:
        _step(mira, 0.0)
    _near(mira.swum - from, FULL, 0.1, "the metres of a second at the full effort")
    mira.effort = 0.0
    for k in 30 * 8:
        _step(mira, 0.0)
    _near(mira.speed, 0.5, 0.05, "her speed after gliding for a half-life")
    for k in 30 * 60:
        _step(mira, 0.0)
    _near(mira.speed, Swimmer.DRIFT, 0.001, "her speed when she only drifts")


func _check_turns() -> void:
    for speed: float in [0.0, 0.5, 1.0]:
        var turns := PackedFloat64Array()
        for bank: float in [1.0, -1.0]:
            var mira := _mira(speed)
            for k in 60:
                mira.speed = speed
                mira.boost = speed
                _step(mira, bank)
            var from := mira.heading
            for k in 30:
                mira.speed = speed
                mira.boost = speed
                _step(mira, bank)
            turns.append(rad_to_deg(angle_difference(from, mira.heading)))
        var wanted := TURN * lerpf(1.0, TURN_WHEN_FAST, speed)
        _near(turns[0], wanted, 1.5, "the degrees she turns in a second at %.1f" % speed)
        _near(turns[0], -turns[1], 0.01, "a turn to the right against one to the left")


func _check_leaps() -> void:
    for speed: float in [0.2, 0.9]:
        var mira := _mira(speed)
        mira.kick()
        _step(mira, 0.0)
        var leaping := mira.is_leaping()
        _check(leaping == (speed > 0.5), "a superman at %.1f: leaping %s" % [speed, leaping])
    var held := _mira(0.9)
    held.leaps_when_fast = false
    held.kick()
    _step(held, 0.0)
    _check(not held.is_leaping(), "with the camera, a superman leaps")
    held.leap_now()
    _step(held, 0.0)
    _check(held.is_leaping(), "the jump line does not leap")
    var highest := 0.0
    for k in 60:
        _step(held, 0.0)
        highest = maxf(highest, held.height)
    _near(highest, Swimmer.LEAP_HEIGHT, 0.2, "how high she leaps")
    _check(not held.is_leaping() and held.height == 0.0, "she does not come down")


func _mira(speed: float) -> Swimmer:
    var mira := Swimmer.new()
    mira.speed = speed
    mira.boost = speed
    return mira


## A step in the middle of the sea (it is small).
func _step(mira: Swimmer, bank: float) -> void:
    mira.position = Vector2.ZERO
    mira.step(DT, _sea, bank, false)


func _near(value: float, wanted: float, by: float, what: String) -> void:
    _check(absf(value - wanted) <= by, "%s: %.3f, not %.3f" % [what, value, wanted])


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
