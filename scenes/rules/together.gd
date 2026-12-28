class_name Together
extends RefCounted

## Two dolphins, one pod (DESIGN.md, section 10: "together is better"):
##
## * **The leap together**: when both players stroke within LEAP_WITHIN
##   seconds of each other, both dolphins leap at once (real dolphins do it)
##   and both get a little burst.
## * **Two rams from both sides**: a shark rammed by one dolphin and then by
##   the other from its other side within RAM_WITHIN seconds is chased off at
##   once (Sharks.ram asks `pincer`).
##
## Herding with two (Shoal.step) and the missions' "near"-steps counting
## either dolphin (World.dolphin_distance) are the other halves of it.

## Both strokes within this many seconds: a leap together.
const LEAP_WITHIN := 0.3
## The burst each dolphin gets from it (a share of the top speed).
const BURST := 0.35
## Experience for each, per leap together.
const LEAP_XP := 3
## The second ram must come within this many seconds, from the other side
## (the two dolphins' directions from the shark more than a right angle apart).
const RAM_WITHIN := 2.5

## When each last stroked (the world's time).
var mira_stroke := -100.0
var partner_stroke := -100.0
## How many leaps together, in all.
var leaps := 0


## A stroke by Mira (`by_partner` false) or the partner: a leap together
## if the other stroked a moment ago.
func stroked(world: World, by_partner: bool) -> void:
    if world.partner == null:
        return
    if by_partner:
        partner_stroke = world.time
    else:
        mira_stroke = world.time
    if absf(mira_stroke - partner_stroke) > LEAP_WITHIN:
        return
    # One leap per pair of strokes.
    mira_stroke = -100.0
    partner_stroke = -100.0
    if not can_leap(world):
        return
    for swimmer: Swimmer in world.dolphins():
        swimmer.leap_now()
        swimmer.add_boost(BURST)
    leaps += 1
    world.count("leaps_together")
    world.event("leap_together", {"at": world.swimmer.position})
    world.reward(LEAP_XP, 0, "Together")
    world.partner.experience.add(LEAP_XP)


## Not under a cave's roof, nor down at a wreck, nor while Mira is held.
static func can_leap(world: World) -> bool:
    return (
        world.caves.inside == null
        and world.dives.wreck < 0
        and world.phase == World.Phase.SWIM
        and world.conversation == null
    )


## Whether a ram on `shark` by `by` (Mira or the partner) closes a pincer:
## the other dolphin rammed it a moment ago from the other side. Remembers
## this ram for the next.
static func pincer(world: World, shark: Creature, by: Swimmer) -> bool:
    var side := (by.position - shark.position).normalized()
    var mine := by != world.swimmer
    var result := false
    if shark.has_meta("rammed"):
        var last: Array = shark.get_meta("rammed")
        result = (
            world.time - float(last[0]) < RAM_WITHIN
            and bool(last[2]) != mine
            and side.dot(last[1] as Vector2) < 0.0
        )
    shark.set_meta("rammed", [world.time, side, mine])
    return result
