extends RefCounted

## A mini-bot: just enough of a player for one special case (a tight strait, a
## child to tow, the bow of a ferry), set right before it by a test. It swims by
## the way by water to a goal the test gives, with a child's strokes. It knows
## nothing of the game: no missions, no hunger, no talk. A case lasts seconds of
## the game, and `World.step` is the test's to call; so a case takes no more than
## a few seconds of the computer.

const MiraPace := preload("res://dev/missions/mira_pace.gd")
## A point of the way is passed this near (metres).
const PASSED := 10.0
## The way is looked for anew once the goal moved this far.
const MOVED := 15.0

## What the player does in this step, for World.step.
var strokes := 0
var bank := 0.0

var _way := PackedVector2Array()
var _way_to := Vector2.INF


## Decides the next step towards `goal`.
func aim_at(swimmer: Swimmer, region: Region, goal: Vector2) -> void:
    var at := swimmer.position
    if region.clear_line(at, goal, 4.0):
        _way.clear()
        _way_to = Vector2.INF
        bank = swimmer.steer_towards(goal)
    else:
        if _way.is_empty() or _way_to.distance_to(goal) > MOVED:
            _way = region.way(at, goal)
            _way_to = goal
        while _way.size() > 1 and at.distance_to(_way[0]) < PASSED:
            _way.remove_at(0)
        bank = swimmer.steer_towards(_way[0] if not _way.is_empty() else goal)
    strokes = 0
    if (
        swimmer.speed < float(MiraPace.SLOWER_THAN["typical"])
        and swimmer.since_kick > float(MiraPace.NOT_SOONER["typical"])
    ):
        strokes = 1


## Swims a bare swimmer (no world) to within `near` metres of `goal`; the
## seconds it took, or INF if it was not there after `longest`.
func swim(swimmer: Swimmer, region: Region, goal: Vector2, near: float, longest: float) -> float:
    const DT := 1.0 / 15.0
    var time := 0.0
    while time < longest:
        if swimmer.position.distance_to(goal) < near:
            return time
        aim_at(swimmer, region, goal)
        if strokes > 0:
            swimmer.kick()
        swimmer.step(DT, region, bank, false)
        time += DT
    return INF
