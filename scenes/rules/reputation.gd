class_name Reputation
extends RefCounted

## Reputation: what the pod thinks of Mira (DESIGN.md, section 7), in fifteen
## steps. It opens the story missions. It sinks when the pod must feed her
## and when she leaves a story mission half-done, but never below the step of
## the last story mission she finished. Its step rises no higher than the
## step the next story mission needs (`ceiling_step`), so that the steps come
## with the story: the pod waits to see how she does with Nona's next task.
## Every point she earns still counts: what lies above the ceiling is kept
## (`saved`), shown on the bar, and counts the moment the story goes on.

# i18n: what the pod calls the player at each step of the reputation (a title, as "Wave rider")
const NAMES := [
    "Calf",
    "Little splasher",
    "Fish finder",
    "Wave rider",
    "Swift fin",
    "Brave fin",
    "Cave diver",
    "Helper of the bay",
    "Hunter",
    "Shark chaser",
    "Pathfinder",
    "Friend of the islands",
    "Leader of the hunt",
    "Wise fin",
    "Heart of the pod",
]
## The points at which each step starts.
const STARTS := [0, 20, 45, 75, 110, 150, 195, 245, 300, 360, 425, 495, 570, 650, 735]
## When no story mission is left to open (the next chapter is not there yet),
## reputation rises at most to the top step of the chapter after the last one
## done (by the chapter: 1 to 11, 2 to 12, 3 to 15).
const TOPS_AFTER := {1: 12, 2: 15}
## What it costs when the pod must feed her, and when she drops a story mission.
const FED_BY_POD := 6
const DROPPED := 4

var points := 0
## The step she cannot fall below.
var floor_step := 1
## The step she cannot rise above for now (MissionRunner.reputation_ceiling,
## kept up to date by World.update_reputation_ceiling); the points above it are
## kept, not lost.
var ceiling_step := 15
## Two players play a game of their own (TwoPlayerGame): it neither rises nor sinks.
var locked := false


func step() -> int:
    var result := 1
    for k in STARTS.size():
        if shown() >= int(STARTS[k]):
            result = k + 1
    return result


## The points that count for the step now: all of them, up to the last point
## before the step above the ceiling (there the bar waits full).
func shown() -> int:
    var ceiling := maxi(ceiling_step, floor_step)
    if ceiling >= STARTS.size():
        return points
    return mini(points, int(STARTS[ceiling]) - 1)


## The points kept above the ceiling, to count when the story goes on.
func saved() -> int:
    return points - shown()


func step_name() -> String:
    return NAMES[step() - 1]


## The share of the way from this step to the next, in [0, 1].
func bar() -> float:
    var now := step()
    if now >= STARTS.size() or saved() > 0:
        return 1.0
    var start := int(STARTS[now - 1])
    return clampf(float(shown() - start) / (int(STARTS[now]) - start), 0.0, 1.0)


## Add points, all of them (above the ceiling they are saved); returns the steps gained.
func add(amount: int) -> int:
    if locked:
        return 0
    var before := step()
    points += amount
    return step() - before


## Move the ceiling (the story went on); returns the steps gained, as the
## saved points count at once.
func raise_ceiling(to: int) -> int:
    var before := step()
    ceiling_step = to
    return step() - before


## Lose points (the saved ones first), never below the floor; returns the steps lost.
func lose(amount: int) -> int:
    if locked:
        return 0
    var before := step()
    points = maxi(int(STARTS[floor_step - 1]), points - amount)
    return before - step()


## Raise the floor to the step she has now (after a story mission).
func hold_floor() -> void:
    floor_step = maxi(floor_step, step())
