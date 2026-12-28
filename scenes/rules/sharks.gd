class_name Sharks
extends RefCounted

## The blue sharks (DESIGN.md, section 4): from a reputation step on, one comes
## in from the open sea every so often (not during a story mission, nor while
## Mira leads anyone) and circles the calves at home; a
## mission sends others. One bites when Mira is right in front of its jaws, and
## turns back after enough rams from the side. A bite hurts her (Care), and
## she flees to the nearest quiet cove to rest.

## A shark comes every so often, from this reputation step on.
const FROM_STEP := 6
const EVERY := Vector2(360.0, 540.0)
## A shark bites this near, in front of it; it turns back after this many hits.
const BITE_NEAR := 4.5
const HITS := 3
## A shark circles this far from what it circles (the keep of Creature.CIRCLE),
## and is this long.
const CIRCLE := 28.0
const LENGTH := 2.6

## The seconds until the next free shark, and the free shark there is.
var next := 0.0
var free: Creature = null


func _init(rng: RandomNumberGenerator) -> void:
    next = rng.randf_range(EVERY.x, EVERY.y)


## Where a shark sent to `around` circles: the nearest point at sea from which
## its whole circle is at sea. Round a place by the coast, the circle ran into
## the land, and a shark could stick in a corner of it where Mira cannot come
## beside it (the second shark of the_kornati_calves at Levrnaka): the step
## then never ended.
static func circle_centre(region: Region, around: Vector2) -> Vector2:
    return region.to_sea(around, CIRCLE + LENGTH)


## A shark comes from the open sea and circles the place.
func send(world: World, around: Vector2) -> Creature:
    var shark := Creature.new()
    shark.kind = "shark"
    shark.name = tr("Blue shark")
    var from := world.region.place(world.data.open_sea)
    # It appears out of sight, on the way from the open sea.
    var way := world.region.way(around, from)
    var at := around
    var walked := 0.0
    for point in way:
        walked += at.distance_to(point)
        at = point
        if walked > 160.0:
            break
    shark.position = at
    shark.heading = atan2(around.x - at.x, around.y - at.y)
    shark.length = LENGTH
    shark.cruise = 4.5
    shark.top = 8.0
    shark.turn_rate = deg_to_rad(45.0)
    shark.goal = circle_centre(world.region, around)
    shark.keep = CIRCLE
    shark.mode = Creature.Mode.CIRCLE
    shark.temporary = true
    world.creatures.append(shark)
    world.event("shark", {"at": at})
    return shark


func step(world: World, dt: float) -> void:
    if (
        world.reputation.step() >= FROM_STEP
        and free == null
        and world.runner.story == null
        and not is_leading(world)
    ):
        next -= dt
        if next <= 0.0:
            next = world.rng.randf_range(EVERY.x, EVERY.y)
            free = send(world, world.region.place(world.data.home))
            world.remark("brko", tr("A shark near the calves! Ram it from the side!"))
    for shark: Creature in world.creatures.duplicate():
        if shark.kind != "shark":
            continue
        if shark.has_meta("chased"):
            if shark.has_arrived() or shark.position.distance_to(world.swimmer.position) > 250.0:
                world.creatures.erase(shark)
                if shark == free:
                    free = null
            continue
        # Its jaws are in front.
        var to_mira := world.swimmer.position - shark.position
        if (
            to_mira.length() < BITE_NEAR
            and shark.forward().dot(to_mira.normalized()) > 0.8
            and world.phase == World.Phase.SWIM
        ):
            bite(world, shark)


## Whether Mira is leading someone (a guide step of an errand under way): then
## no free shark comes, as none comes during a story mission. The calves she
## leads are with her, and a shark "near the calves" would be one at their
## empty home, or one after the little ones she has in her care.
static func is_leading(world: World) -> bool:
    for run in world.runner.runs():
        if run.current() is GuideStep:
            return true
    return false


## Mira rams a shark: from the side it is stunned and, after enough, turns
## back to the open sea; from the front it bites.
## A ram by one of the players' dolphins (`by`: Mira's swimmer or the
## partner's). Rammed head-on, the shark bites Mira (and only bumps the
## partner, who has no health of their own). Enough rams, or two from both
## sides at once (Together.pincer), chase it off.
func ram(world: World, shark: Creature, by: Swimmer = null) -> void:
    if by == null:
        by = world.swimmer
    var to_dolphin := (by.position - shark.position).normalized()
    if shark.forward().dot(to_dolphin) > 0.7:
        if by == world.swimmer:
            bite(world, shark)
        else:
            shark.heading += PI * 0.5
            by.bump()
            world.event("bumped", {"at": by.position, "partner": true})
        return
    shark.hits += 1
    # Stunned for a moment, it turns away slowly.
    shark.speed = 1.0
    shark.heading += 0.6 * signf(shark.forward().cross(to_dolphin))
    var pincer := Together.pincer(world, shark, by)
    world.event("ram", {"at": shark.position, "hits": shark.hits, "pincer": pincer})
    var skill := world.experience
    if world.partner != null and by == world.partner.swimmer:
        skill = world.partner.experience
    if pincer or shark.hits >= maxi(2, HITS - int(skill.picks["lunge"]) / 2):
        shark.go_to(world.region.place(world.data.open_sea))
        shark.set_meta("chased", true)
        shark.top = 10.0
        shark.cruise = 10.0
        world.count("sharks")
        if pincer:
            world.count("sharks_together")
        world.event("chased", {"at": shark.position, "together": pincer})
        world.reward_dolphin(by, 20, 5, "Shark")
        if pincer:
            # The other one rammed too.
            for other: Swimmer in world.dolphins():
                if other != by:
                    world.reward_dolphin(other, 20, 0, "Shark")


func bite(world: World, shark: Creature) -> void:
    if world.phase != World.Phase.SWIM or world.care.is_safe():
        return
    shark.heading += PI * 0.5
    world.care.hurt(world, Care.BITE_HURTS, "bite")
    if world.phase == World.Phase.FAINT:
        world.count("bites")
        world.event("bite", {"at": world.swimmer.position})
        return
    world.phase = World.Phase.FLEE
    world.flee_time = 0.0
    world.swimmer.bump()
    var swimmer := world.swimmer
    var nearest := world.region.place(world.data.coves[0])
    for cove in world.data.coves:
        var at := world.region.place(cove)
        if (
            world.region.way_length(swimmer.position, at)
            < world.region.way_length(swimmer.position, nearest)
        ):
            nearest = at
    swimmer.autopilot_to = nearest
    world.count("bites")
    world.event("bite", {"at": swimmer.position})
    world.remark("", tr("Ouch! {mira} flees to a quiet cove."), 6.0)
