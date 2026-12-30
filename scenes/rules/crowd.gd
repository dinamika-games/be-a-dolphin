class_name Crowd
extends RefCounted

## Keeps the creatures from swimming through each other and through Mira.
##
## Each step, every creature looks a few seconds ahead at everyone near: where
## two of them would come closer than their sizes allow, it turns away from that
## point, the harder the sooner it would come, and slows down when somebody is
## right ahead (`steering`). After they have moved, any two that still overlap
## are pushed apart (`separate`), so nobody ever passes through anybody.
##
## A shark going for Mira and the "it" of tag do not avoid her: touching her is
## their point. Gulls fly above it all. A net does not move, but the others
## steer around it.

## How far ahead in time a creature looks.
const HORIZON := 3.0
## The room it keeps besides the sizes of the two, in metres.
const MARGIN := 1.2
## Nobody farther than this is considered.
const LOOK := 40.0


## The radius of a creature: half its length and a little.
static func radius(creature: Creature) -> float:
    match creature.kind:
        "boat":
            return creature.length * 0.5
        "net":
            return maxf(creature.length * 0.5, 3.0)
    return creature.length * 0.5 + 0.3


static func velocity(creature: Creature) -> Vector2:
    return creature.forward() * creature.speed


## Whether `creature` steers at all among the others.
static func takes_part(creature: Creature) -> bool:
    return creature.present and creature.kind != "gull"


## (A boat under way is not pushed aside by Mira: it hits her, unless she is
## sent to it: Boats.is_sought.)
## Whether `creature` steers clear of Mira: not a boat that stays where it is
## (one waiting for a child fallen overboard would steer away from Mira
## bringing it back), nor a boat whose bow wave a mission has her ride
## (BowRideStep: she is just in front of it).
static func avoids_mira(creature: Creature) -> bool:
    return not (
        creature.kind == "shark"
        or creature.it
        or _anchored(creature)
        or creature.has_meta("bow_ridden")
    )


## Sets `avoid` (a direction to add to the aim, with its weight as its length)
## and `brake` (the share of the wanted speed to keep) of every creature.
## The positions, sizes and speeds are gathered once, and the far pairs are
## left out by one comparison, since GDScript is slow at many small calls.
static func steering(creatures: Array[Creature], swimmer: Swimmer) -> void:
    var n := creatures.size()
    var positions := PackedVector2Array()
    var velocities := PackedVector2Array()
    var radii := PackedFloat32Array()
    var part := PackedByteArray()
    positions.resize(n)
    velocities.resize(n)
    radii.resize(n)
    part.resize(n)
    for i in n:
        var c := creatures[i]
        positions[i] = c.position
        velocities[i] = velocity(c)
        radii[i] = radius(c)
        part[i] = 1 if takes_part(c) else 0
        c.avoid = Vector2.ZERO
        c.brake = 1.0
    var mira_velocity := swimmer.forward() * swimmer.speed
    var mira_radius := Swimmer.LENGTH * 0.5 + 0.3
    var look := LOOK * LOOK
    for i in n:
        var creature := creatures[i]
        if part[i] == 0 or creature.kind == "net":
            continue
        var at := positions[i]
        for j in n:
            if j == i or part[j] == 0 or at.distance_squared_to(positions[j]) > look:
                continue
            _avoid(creature, radii[i], velocities[i], positions[j], radii[j], velocities[j])
        if at.distance_squared_to(swimmer.position) < look and avoids_mira(creature):
            _avoid(creature, radii[i], velocities[i], swimmer.position, mira_radius, mira_velocity)


static func _avoid(
    creature: Creature, r: float, v: Vector2, at: Vector2, other_r: float, other_v: Vector2
) -> void:
    var d := at - creature.position
    var distance := d.length()
    if distance > LOOK:
        return
    var room := r + other_r + MARGIN
    # When the two will be closest, within the horizon.
    var relative := other_v - v
    var t := 0.0
    if relative.length_squared() > 0.01:
        t = clampf(-d.dot(relative) / relative.length_squared(), 0.0, HORIZON)
    var closest := d + relative * t
    var gap := closest.length()
    if gap >= room:
        return
    # Away from the closest point; straight ahead, to the right, like boats do.
    var away := (
        -closest / gap if gap > 0.01 else Vector2(creature.forward().y, -creature.forward().x)
    )
    var urgency := (1.0 - gap / room) / (1.0 + t)
    creature.avoid += away * urgency * 3.0
    # Slow down for somebody close right ahead.
    if distance < room * 2.0 and creature.forward().dot(d / maxf(distance, 0.01)) > 0.7:
        creature.brake = minf(creature.brake, clampf((distance - room * 0.5) / room, 0.0, 1.0))


## Pushes apart any two that overlap after they moved, the lighter one more;
## nobody pushes Mira, and nobody pushes a net or a boat at anchor around.
static func separate(creatures: Array[Creature], swimmer: Swimmer, region: Region) -> void:
    var n := creatures.size()
    var radii := PackedFloat32Array()
    radii.resize(n)
    # The positions, read once (a property of an object is slow to read in
    # the inner loop), and kept up to date where somebody is pushed.
    var at := PackedVector2Array()
    at.resize(n)
    var largest := 0.0
    for i in n:
        radii[i] = radius(creatures[i]) if takes_part(creatures[i]) else -1.0
        largest = maxf(largest, radii[i])
        at[i] = creatures[i].position
    for i in n:
        if radii[i] < 0.0:
            continue
        var a := creatures[i]
        var reach := radii[i] + largest
        var x := at[i].x
        for j in range(i + 1, n):
            # (Most are too far along x alone: left out by the one comparison.)
            if absf(at[j].x - x) > reach or radii[j] < 0.0:
                continue
            var d := at[j] - at[i]
            if absf(d.y) > reach:
                continue
            var room := radii[i] + radii[j]
            var distance := d.length()
            if distance >= room:
                continue
            var b := creatures[j]
            var push := d / distance if distance > 0.01 else Vector2.RIGHT
            var share := _share(a, b)
            _move(a, -push * (room - distance) * share, region)
            _move(b, push * (room - distance) * (1.0 - share), region)
            at[i] = a.position
            at[j] = b.position
            x = at[i].x
        var from_mira := at[i] - swimmer.position
        var mira_room := radii[i] + Swimmer.LENGTH * 0.5
        if (
            absf(from_mira.x) < mira_room
            and absf(from_mira.y) < mira_room
            and avoids_mira(a)
            and (not Boats.is_under_way(a) or a.get_meta("sought", false))
        ):
            var distance := from_mira.length()
            if distance < mira_room:
                _move(
                    a,
                    (
                        (from_mira / distance if distance > 0.01 else Vector2.RIGHT)
                        * (mira_room - distance)
                    ),
                    region
                )
                at[i] = a.position


## How much of the push `a` takes: a net or a boat at anchor none, a boat
## little, the smaller more.
static func _share(a: Creature, b: Creature) -> float:
    if _anchored(a):
        return 0.0
    if _anchored(b):
        return 1.0
    var weight_a := radius(a) * (4.0 if a.kind == "boat" else 1.0)
    var weight_b := radius(b) * (4.0 if b.kind == "boat" else 1.0)
    return weight_b / (weight_a + weight_b)


## A net, or a boat that stays where it is: one that never leaves its place
## (the divers), or one stopped to wait (for a child fallen overboard).
static func _anchored(creature: Creature) -> bool:
    if creature.kind == "net":
        return true
    return (
        creature.kind == "boat" and (creature.cruise <= 0.0 or creature.mode == Creature.Mode.IDLE)
    )


static func _move(creature: Creature, by: Vector2, region: Region) -> void:
    # Never pushed onto land.
    creature.position = region.move_by_water(creature.position, creature.position + by, 0.0)
