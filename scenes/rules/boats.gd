class_name Boats
extends RefCounted

## What the boats bring Mira (DESIGN.md, sections 3 and 4): the bow wave of a
## moving boat, which carries her at its speed without strokes; and, from a
## reputation step on, a child who falls off a sailing boat every so often,
## for her to bring back while the boat waits.

## A person falls off a sailing boat every so often, from this reputation step
## on, and waits this long before another boat picks them up.
const RESCUE_FROM_STEP := 5
const RESCUE_EVERY := Vector2(200.0, 360.0)
const RESCUE_WAIT := 240.0

## The seconds until somebody falls off next; who is in the water, and their boat.
var next_rescue := 0.0
var castaway: Creature = null
var castaway_boat: Creature = null


func _init(rng: RandomNumberGenerator) -> void:
    next_rescue = rng.randf_range(RESCUE_EVERY.x, RESCUE_EVERY.y)


func step(world: World, dt: float) -> void:
    _ride(world)
    _rescue(world, dt)


## Where the arrow points while somebody is in the water (Vector2.INF: nobody).
func target() -> Vector2:
    if castaway == null:
        return Vector2.INF
    return castaway_boat.position if castaway.has_meta("follows_mira") else castaway.position


## A child falls off `boat` (a sailing boat), which stops and waits for them.
func fall_overboard(world: World, boat: Creature) -> Creature:
    castaway_boat = boat
    boat.mode = Creature.Mode.IDLE
    boat.home = boat.position
    castaway = Creature.new()
    castaway.kind = "person"
    castaway.name = tr("A child in the water")
    castaway.length = 1.2
    castaway.position = world.region.to_sea(boat.position - boat.forward() * 12.0, 3.0)
    castaway.home = castaway.position
    castaway.mode = Creature.Mode.IDLE
    castaway.cruise = 0.0
    castaway.temporary = true
    world.creatures.append(castaway)
    world.event("cry", {"at": castaway.position})
    world.remark("", tr("A cry and a splash! Somebody fell off a boat."))
    return castaway


## The bow wave of a moving boat carries Mira at its speed, without strokes.
func _ride(world: World) -> void:
    var swimmer := world.swimmer
    for creature in world.creatures:
        if creature.kind != "boat" or creature.speed < 2.0:
            continue
        var to := swimmer.position - creature.position
        var ahead := creature.forward().dot(to)
        var aside := absf(creature.forward().cross(to))
        if ahead > creature.length * 0.4 and ahead < creature.length * 0.4 + 8.0 and aside < 4.0:
            var share := creature.speed / (Swimmer.TOP_SPEED * swimmer.speed_scale)
            if swimmer.boost < share:
                swimmer.boost = minf(1.0, share + 0.1)
                if not creature.has_meta("ridden"):
                    creature.set_meta("ridden", true)
                    world.count("bow_rides")
                    world.event("bow_ride", {"at": swimmer.position})
                    world.reward(5, 1, "Bow wave")


func _rescue(world: World, dt: float) -> void:
    var swimmer := world.swimmer
    if castaway != null:
        castaway.timer += dt
        var held := castaway.has_meta("follows_mira")
        if not held and castaway.position.distance_to(swimmer.position) < 5.0:
            world.follow_mira(castaway, 2.0, 7.0)
            castaway.present = true
            world.remark("", tr("Hold on! Now take them back to their boat."))
        if held and castaway.position.distance_to(castaway_boat.position) < 10.0:
            world.count("rescues")
            world.reward(30, 12, "Rescue")
            world.remark("", tr("They're waving at you!"))
            world.event("rescued", {"at": castaway.position})
            _end(world)
        elif not held and castaway.timer > RESCUE_WAIT:
            world.remark("", tr("Another boat picked them up. Nobody was hurt."))
            _end(world)
        return
    if world.reputation.step() < RESCUE_FROM_STEP or world.runner.story != null:
        return
    next_rescue -= dt
    if next_rescue > 0.0:
        return
    next_rescue = world.rng.randf_range(RESCUE_EVERY.x, RESCUE_EVERY.y)
    for creature in world.creatures:
        var d := creature.position.distance_to(swimmer.position)
        if (
            creature.kind == "boat"
            and creature.id.begins_with("sailing")
            and d > 80.0
            and d < 700.0
        ):
            fall_overboard(world, creature)
            return


func _end(world: World) -> void:
    world.creatures.erase(castaway)
    world.send_home(castaway_boat)
    castaway = null
    castaway_boat = null
