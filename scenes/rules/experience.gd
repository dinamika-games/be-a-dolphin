class_name Experience
extends RefCounted

## Experience: Mira's body (DESIGN.md, section 6). Everything she does earns
## points; each full bar is a level (twenty in all), and each level makes her
## a little faster and more agile, and lets the player pick one more step of
## glide, leap, breath or lunge.

const LEVELS := 20
## The steps to pick, and who teaches each.
const STEPS := ["glide", "leap", "breath", "lunge"]
const TEACHERS := {"glide": "Luna", "leap": "Iva", "breath": "Jegi", "lunge": "Brko"}
## Her speed (Swimmer.speed_scale): slow at first, so that a new player finds
## the way (TODO.md, item 11.5): SPEED_FIRST at the first level, SPEED_EARLY
## more with each level, until SPEED_PER_LEVEL from full speed at the first
## level is reached (at level 6); from there on SPEED_PER_LEVEL a level.
const SPEED_FIRST := 0.6
const SPEED_EARLY := 0.1
const SPEED_PER_LEVEL := 0.02
## Each level adds this much agility.
const AGILITY_PER_LEVEL := 0.03
## Two players (`locked`) swim as at this level, the same for both, so that a
## race is fair: at full speed (Swimmer.TOP_SPEED), as a player's Mira swims
## by the end of the first chapter.
const TWO_PLAYERS_LEVEL := 5
## Each pick of a step adds this much.
const GLIDE_PER_STEP := 0.12
const LEAP_PER_STEP := 0.15
const BREATH_PER_STEP := 0.2
const LUNGE_PER_STEP := 1.0

var points := 0
var level := 1
## How often each step was picked.
var picks := {"glide": 0, "leap": 0, "breath": 0, "lunge": 0}
## The levels gained whose step is not picked yet.
var to_pick := 0
## Two players play a game of their own (TwoPlayerGame): no points at all.
var locked := false


## The points from the start of `at_level` to the next level.
static func needed(at_level: int) -> int:
    return int(round(40.0 * pow(float(at_level), 1.35)))


## Add points; returns the levels gained.
func add(amount: int) -> int:
    if locked:
        return 0
    points += amount
    var gained := 0
    while level < LEVELS and points >= needed(level):
        points -= needed(level)
        level += 1
        to_pick += 1
        gained += 1
    if level == LEVELS:
        points = mini(points, needed(level))
    return gained


## The share of the bar filled, in [0, 1].
func bar() -> float:
    return clampf(float(points) / needed(level), 0.0, 1.0)


func pick(step_name: String) -> void:
    assert(STEPS.has(step_name), "no step %s" % step_name)
    if to_pick <= 0:
        return
    picks[step_name] = int(picks[step_name]) + 1
    to_pick -= 1


func speed_scale() -> float:
    return speed_at(TWO_PLAYERS_LEVEL if locked else level)


## Mira's speed scale at `at_level`.
static func speed_at(at_level: int) -> float:
    var above := clampi(at_level, 1, LEVELS) - 1
    return minf(SPEED_FIRST + SPEED_EARLY * above, 1.0 + SPEED_PER_LEVEL * above)


func agility() -> float:
    return 1.0 + AGILITY_PER_LEVEL * (level - 1)


func glide_scale() -> float:
    return 1.0 + GLIDE_PER_STEP * int(picks["glide"])


func leap_scale() -> float:
    return 1.0 + LEAP_PER_STEP * int(picks["leap"])


func breath_scale() -> float:
    return 1.0 + BREATH_PER_STEP * int(picks["breath"])


## How much farther a lunge reaches, in metres.
func lunge_reach() -> float:
    return LUNGE_PER_STEP * int(picks["lunge"])


## Calf, young or grown, for her size (DESIGN.md, section 6).
func growth() -> float:
    return lerpf(0.85, 1.15, float(level - 1) / (LEVELS - 1))
