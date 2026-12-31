extends RefCounted

## How fast Mira swims on a long way, for the static checker
## (check_missions.gd): the body of the game itself (Swimmer.step) swims
## straight ahead in an open sea without land, with the strokes of a typical
## child, so that the checker follows every change of how she speeds up. (No
## world, no mission: a few thousand steps of one Swimmer.)

## Metres a second on a long way in the plays the costs of the estimate were
## fitted to (estimate.json, 2026-12-24): the speed scale 1.06 (the mean over
## them, at 2 % a level from full speed then), of 14 m/s, at 0.68 of
## it. (The body and the strokes of then, swum as here, give 0.68, and the cost
## of a metre fitted then, 0.0991 s, gives it as well.)
const CALIBRATED := 1.06 * 14.0 * 0.68
const DT := 1.0 / 30.0
## She strokes again when slower than this, for each pace, and not sooner than
## this after the last stroke: as children were seen to play.
const SLOWER_THAN := {"few": 0.3, "typical": 0.45, "many": 0.65}
const NOT_SOONER := {"few": 5.0, "typical": 3.0, "many": 1.6}
## The way to speed up is left out of the mean, which is over the rest (seconds).
const SETTLES := 60.0
const LASTS := 360.0

## Whose strokes: "typical", as the costs were fitted; `--pace=few` of
## check_missions.gd asks how long the slowest child would take.
static var pace := "typical"
## Kept once swum: below zero before.
static var _cruise := -1.0
static var _start := -1.0


## Her mean speed on a long way, as a share of her top speed.
static func cruise() -> float:
    if _cruise < 0.0:
        var swimmer := Swimmer.new()
        _swim(swimmer, SETTLES, true)
        _cruise = _swim(swimmer, LASTS - SETTLES, true) / (LASTS - SETTLES)
    return _cruise


## The seconds she loses whenever she starts from rest: a child whose effort is
## even gets to the cruise only slowly (Swimmer.BUILD).
static func start() -> float:
    if _start < 0.0:
        var swimmer := Swimmer.new()
        swimmer.effort = Swimmer.share_at(cruise())
        _start = maxf(0.0, SETTLES - _swim(swimmer, SETTLES, false) / cruise())
    return _start


## Her speed on a long way at a speed scale (Experience.speed_at), as a share of
## that of the plays the costs were fitted to.
static func of(speed_scale: float) -> float:
    return speed_scale * Swimmer.TOP_SPEED * cruise() / CALIBRATED


## Swims `seconds` in the open sea; returns the sum of her share of the top
## speed (in metres: Swimmer.pace_at) over the seconds.
static func _swim(swimmer: Swimmer, seconds: float, strokes: bool, whose: String = pace) -> float:
    var sea := _open_sea()
    var sum := 0.0
    for k in roundi(seconds / DT):
        if (
            strokes
            and swimmer.speed < float(SLOWER_THAN[whose])
            and swimmer.since_kick > float(NOT_SOONER[whose])
        ):
            swimmer.kick()
        # (Always in the middle, so that the sea may be small.)
        swimmer.position = Vector2.ZERO
        swimmer.step(DT, sea, 0.0, false)
        sum += Swimmer.pace_at(swimmer.speed) * DT
    return sum


## A small region without any land.
static func _open_sea() -> Region:
    var region := Region.new()
    region.half_size = Vector2(256.0, 256.0)
    region._rasterize()
    region._file_edges()
    region._measure()
    return region
