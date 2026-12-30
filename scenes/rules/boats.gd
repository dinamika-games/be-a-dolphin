class_name Boats
extends RefCounted

## What the boats bring Mira (DESIGN.md, sections 3 and 4): the bow wave of a
## moving boat, which carries her at its speed without strokes; from a
## reputation step on, a child who falls off a sailing boat every so often,
## for her to bring back while the boat waits; and the danger of them: a boat
## under way that hits her (its hull, unless she leaps over the water) hurts
## her so badly that she goes to the veterinarian (Care). She is warned when
## one comes at her.

## A boat is under way, and hurts Mira if it hits her, from this speed on
## (metres per second): moored or waiting, she only bumps it.
const UNDER_WAY := 1.0
## She is warned of a boat coming at her this many seconds before it would
## hit her, at most once in this many seconds.
const WARN_AHEAD := 4.0
const WARN_EVERY := 45.0

## The bow wave reaches this far ahead of the bow, and this far to each side
## of the keel's line; a boat makes one from this speed on (metres per second).
const BOW_WAVE := 8.0
const BOW_WAVE_WIDE := 4.0
const BOW_WAVE_FROM := 2.0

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
    # The boats Mira is sent to she pushes aside, as the others (Crowd).
    for creature in world.creatures:
        if creature.kind == "boat":
            creature.set_meta("sought", is_under_way(creature) and is_sought(world, creature))
    _ride(world)
    _collide(world)
    _rescue(world, dt)


static func is_under_way(creature: Creature) -> bool:
    return creature.kind == "boat" and creature.speed >= UNDER_WAY


## How far inside a boat's hull `point` lies: below 1 inside the ellipse of
## its waterline (its length along its heading, its beam across), grown by
## `margin` metres on every side.
static func in_hull(boat: Creature, point: Vector2, margin: float = 0.0) -> float:
    var to := point - boat.position
    var along := boat.forward().dot(to) / (boat.length * 0.45 + margin)
    var across := boat.forward().cross(to) / (boat.beam * 0.5 + margin)
    return along * along + across * across


## Whether Mira is sent to `boat`: the arrow points at it, it has a shell
## over it (to talk to), a step of a mission she is on names it, or it waits
## for the child she brings back. Such a boat does not hurt her: she must
## come close to it.
static func is_sought(world: World, boat: Creature) -> bool:
    if boat.shell != "" or boat == world.boats.castaway_boat or boat.has_meta("bow_ridden"):
        return true
    var target := world.target()
    if target != Vector2.INF and target.distance_to(boat.position) < boat.length + 10.0:
        return true
    for run in world.runner.runs():
        var step := run.current()
        if step == null:
            continue
        for field: String in ["character", "to_character"]:
            if field in step and step.get(field) == boat.id:
                return true
    return false


## The boat under way whose hull (grown by `margin`) holds `point`, or null.
static func boat_at(world: World, point: Vector2, margin: float = 0.0) -> Creature:
    for creature in world.creatures:
        if (
            is_under_way(creature)
            and creature.present
            and absf(creature.position.x - point.x) < creature.length + margin
            and absf(creature.position.y - point.y) < creature.length + margin
            and in_hull(creature, point, margin) < 1.0
            and not is_sought(world, creature)
        ):
            return creature
    return null


## The boat under way that would hit Mira within `seconds` if neither turned,
## or null.
static func boat_coming(world: World, seconds: float) -> Creature:
    var at := world.swimmer.position
    var mira := world.swimmer.forward() * world.swimmer.speed
    for creature in world.creatures:
        if not is_under_way(creature) or not creature.present:
            continue
        if creature.position.distance_to(at) > creature.length + creature.speed * seconds + 20.0:
            continue
        if is_sought(world, creature):
            continue
        var velocity := creature.forward() * creature.speed - mira
        for k in 5:
            var t := seconds * (k + 1) / 5.0
            if in_hull(creature, at - velocity * t, Swimmer.LENGTH * 0.5) < 1.0:
                return creature
    return null


## A boat under way runs into Mira: she is hurt badly, and goes to the
## veterinarian; she is warned before.
func _collide(world: World) -> void:
    # Not while she listens to somebody (she cannot swim away then), nor
    # deep under the keels at a wreck (Dives).
    if (
        world.phase != World.Phase.SWIM
        or world.swimmer.is_leaping()
        or world.dives.depth > Dives.DEPTH * 0.5
        or world.conversation != null
        or world.care.is_safe()
    ):
        return
    var at := world.swimmer.position
    var boat := boat_at(world, at, Swimmer.LENGTH * 0.25)
    if boat != null:
        world.count("boat_hits")
        world.event("boat_hit", {"at": at, "boat": boat.id})
        world.care.hurt(world, Care.BOAT_HURTS, "boat")
        return
    var talked := world.talk.talked_to
    if world.time - float(talked.get("boat", -1000.0)) > WARN_EVERY:
        if boat_coming(world, WARN_AHEAD) != null:
            talked["boat"] = world.time
            world.event("boat_near", {"at": at})
            world.remark("", tr("Watch out, a boat! Swim out of its way, or leap."))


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


## Whether `point` is in the bow wave of a boat under way: just in front of
## its bow.
static func in_bow_wave(boat: Creature, point: Vector2) -> bool:
    if boat.kind != "boat" or boat.speed < BOW_WAVE_FROM:
        return false
    var to := point - boat.position
    var ahead := boat.forward().dot(to)
    var aside := absf(boat.forward().cross(to))
    return (
        ahead > boat.length * 0.5 and ahead < boat.length * 0.5 + BOW_WAVE and aside < BOW_WAVE_WIDE
    )


## The bow wave of a moving boat carries Mira at its speed, without strokes.
func _ride(world: World) -> void:
    var swimmer := world.swimmer
    for creature in world.creatures:
        if in_bow_wave(creature, swimmer.position):
            var share := Swimmer.share_at(
                creature.speed / (Swimmer.TOP_SPEED * swimmer.speed_scale)
            )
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
        var beside := 10.0 + castaway_boat.length * 0.5
        if held and castaway.position.distance_to(castaway_boat.position) < beside:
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
