extends RefCounted

## The legs of a gather (GatherStep: whistle the pod together from several
## bays), for mission_walk.gd, as the game sends Mira: always to the nearest
## group she has not called, in a straight line from where she is *now*
## (GatherStep.target). On the way round a cape another group may become the
## nearest, and the arrow turns to it; so she does not swim every way from one
## group to the next to its end. (Once walked as if she did: the fuzzing then
## set her before a narrow passage which the game never sends her through.)

const Records := preload("res://dev/missions/walk_records.gd")
## A group is called this near (GatherStep.update).
const CALLED := 30.0
## Which group is the nearest is asked this often along the way (metres).
const ASK_EVERY := 10.0
## She is taken to turn once another group is this much nearer (metres), not at
## the very point where both are as near: there a few metres to the side decide,
## and the fuzzing starts side by side before a spot of the new leg.
const CLEARLY := 20.0
## The arrow turns this often at most before a group is called; more is an
## error: she would go back and forth between two bays.
const MOST_TURNS := 6


## Where Mira swims next.
class Leg:
    extends RefCounted

    ## The group she sets off to (its number in the list of those left).
    var group := 0
    ## Where the leg ends: at the group, or where the arrow turns away from it.
    var to := Vector2.INF
    var turned := false
    ## The whole way to the group, from where she sets off.
    var way := PackedVector2Array()


## The leg from `at`, with the groups `left` not called yet.
static func next(region: Region, at: Vector2, left: Array[Vector2]) -> Leg:
    var leg := Leg.new()
    leg.group = _nearest(at, left)
    var goal := left[leg.group]
    leg.to = goal
    leg.way = PackedVector2Array([at])
    leg.way.append_array(region.way(at, goal))
    for j in range(1, leg.way.size()):
        var a := leg.way[j - 1]
        var b := leg.way[j]
        var samples := maxi(1, ceili(a.distance_to(b) / ASK_EVERY))
        for k in range(1, samples + 1):
            var here := a.lerp(b, float(k) / samples)
            if here.distance_to(goal) < CALLED:
                return leg
            var nearer := left[_nearest(here, left)].distance_to(here) + CLEARLY
            if nearer < goal.distance_to(here):
                leg.to = here
                leg.turned = true
                return leg
    return leg


## Walks to every group: `swim` (mission_walk.gd's _leg) is called with where
## each leg ends and its kind. A tight spot found on a leg she turns away from
## keeps the whole way to the group in `spots`, for the fuzzing sets her on it
## before the spot, where the arrow still points to that group.
static func walk(
    region: Region, mira: Records.Walk, step: GatherStep, spots: Array[Records.Spot], swim: Callable
) -> void:
    var left: Array[Vector2] = []
    for place in step.places:
        if region.has_place(place):
            left.append(GatherStep.member_at(region, place, 0, step.group))
    var kind := "mira"
    var turns := 0
    while not left.is_empty():
        var leg := next(region, mira.at, left)
        var before := spots.size()
        swim.call(leg.to, kind)
        if not leg.turned:
            left.remove_at(leg.group)
            kind = "gathered"
            turns = 0
            continue
        for k in range(before, spots.size()):
            spots[k].way = leg.way
        turns += 1
        if turns > MOST_TURNS:
            mira.problems.append(
                (
                    "gathering: the arrow turns back and forth between the groups at (%.0f, %.0f)"
                    % [leg.to.x, leg.to.y]
                )
            )
            return


static func _nearest(at: Vector2, left: Array[Vector2]) -> int:
    var best := 0
    for j in left.size():
        if left[j].distance_to(at) < left[best].distance_to(at):
            best = j
    return best
