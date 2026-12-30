extends DolphinStage

## Mira for dev/vision/try_controls.gd, seen from behind as in the game: she
## banks and turns as the player steers, beats her tail as hard as the player
## swims, and leaps when the head goes above the jump line.

## How far she turns to the side at the full bank (radians), and how quickly.
const ASIDE := 0.7
const QUICK := 5.0
const FASTEST := 7.0
## A leap: how high (metres) and how long (seconds).
const LEAP := 0.9
const LEAP_TIME := 1.1

var bank := 0.0
var effort := 0.0

var _shown_bank := 0.0
var _shown_effort := 0.0
var _leaping := -1.0
var _clock := 0.0


func leap() -> void:
    if _leaping < 0.0:
        _leaping = 0.0


func stroke() -> void:
    for dolphin in _dolphins:
        dolphin.stroke()


func _process(delta: float) -> void:
    _clock += delta
    var quick := 1.0 - exp(-delta * QUICK)
    _shown_bank = lerpf(_shown_bank, bank, quick)
    _shown_effort = lerpf(_shown_effort, effort, quick)
    var height := 0.0
    if _leaping >= 0.0:
        _leaping += delta / LEAP_TIME
        height = sin(minf(_leaping, 1.0) * PI) * LEAP
        if _leaping >= 1.0:
            _leaping = -1.0
    for dolphin in _dolphins:
        dolphin.pose(
            Vector2.ZERO, 0.0, _shown_bank, height, lerpf(1.2, FASTEST, _shown_effort), delta
        )
        var sway := sin(_clock * 1.1) * 0.04
        dolphin.position = Vector3(_shown_bank * 0.45, DRY + sway + height * 0.6, 0.0)
        dolphin.rotation = Vector3(
            dolphin.rotation.x * 0.5 + cos(maxf(_leaping, 0.0) * PI) * height * 0.8,
            -_shown_bank * ASIDE,
            -_shown_bank * 0.75
        )
