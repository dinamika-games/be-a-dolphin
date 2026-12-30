class_name Shoal
extends RefCounted

## A shoal of fish around a place (DESIGN.md, section 4). A herded shoal moves:
## it drifts away from Mira when she comes near it.
##
## Near Mira the fish school (simply, after the boids of Reynolds and the
## alarm waves of real schools): each keeps a little apart from its
## neighbours, swims the way they swim and keeps near their middle, and all
## follow a leader that roams round the place of the shoal. Each fish has a
## fright, which spreads to its neighbours like heat (it diffuses) and fades:
## a fish that sees Mira is frightened through, and the fright runs through
## the school as a wave, quicker than Mira swims. A frightened fish flees
## from her and to the side of her way, so the school splits round her and
## closes again behind (the fountain of real schools). A little randomness
## keeps it breathing.

## A herded shoal drifts this fast (metres per second) away from Mira within this distance.
const HERD_SPEED := 3.2
const HERD_REACH := 30.0
## Two dolphins herd much better than one (DESIGN.md, section 10): pushed by
## both, the shoal goes this much faster.
const HERD_BY_TWO := 1.6
## The fish school this near Mira; farther, each swims its own circle.
const SCHOOLS_WITHIN := 170.0
## The reach of a fish's neighbours: it keeps apart within the first, swims
## with them within the second, keeps to their middle within the third.
const APART := 1.0
const ALONG := 4.0
const TOGETHER := 9.0
## How fast the fright spreads to the neighbours, and fades (seconds).
const FRIGHT_SPREADS := 3.0
const FRIGHT_FADES := 1.5
## Frightened from this much on; and the share of the escape to the side.
const FRIGHTENED := 0.2
const FOUNTAIN := 0.8
const RANDOMNESS := 0.35

var kind := "sardine"
var anchor := Vector2.ZERO
var radius := 18.0
var fish: Array[Fish] = []
var herded := false
## Where the leader is in its roaming round the anchor.
var leader_phase := 0.0


## Steers the fish of the shoal (sets their `flock` and `fright`): see above.
## `mira_forward` is the way Mira swims.
func school(dt: float, mira: Vector2, mira_forward: Vector2, rng: RandomNumberGenerator) -> void:
    if anchor.distance_to(mira) > SCHOOLS_WITHIN + radius:
        for one in fish:
            one.flock = Vector2.INF
            one.fright = 0.0
        return
    leader_phase += dt * 0.12
    var leader := anchor + Vector2(cos(leader_phase), sin(leader_phase * 1.37)) * radius * 0.7
    var count := fish.size()
    var positions := PackedVector2Array()
    var velocities := PackedVector2Array()
    var frights := PackedFloat32Array()
    positions.resize(count)
    velocities.resize(count)
    frights.resize(count)
    for i in count:
        var one := fish[i]
        positions[i] = one.position
        velocities[i] = Vector2(sin(one.heading), cos(one.heading)) * one.speed
        frights[i] = one.fright
    for i in count:
        var one := fish[i]
        if not one.alive:
            continue
        var at := positions[i]
        var apart := Vector2.ZERO
        var along := Vector2.ZERO
        var middle := Vector2.ZERO
        var near_along := 0
        var near_middle := 0
        var spread := 0.0
        for j in count:
            if j == i or not fish[j].alive:
                continue
            var d := positions[j] - at
            var d2 := d.length_squared()
            if d2 > TOGETHER * TOGETHER:
                continue
            middle += positions[j]
            near_middle += 1
            if d2 < ALONG * ALONG:
                along += velocities[j]
                spread += frights[j] - frights[i]
                near_along += 1
                if d2 < APART * APART and d2 > 1e-6:
                    apart -= d / d2
        var fast := Fish.kind_of(one.kind).speed
        var cruise := fast * 0.3
        var wanted := (leader - at).limit_length(radius) / maxf(radius, 1.0) * cruise
        if near_middle > 0:
            wanted += (middle / near_middle - at) * 0.25
        if near_along > 0:
            wanted += (along / near_along - velocities[i]) * 0.5
        wanted += apart * 1.2
        wanted += Vector2.from_angle(rng.randf() * TAU) * cruise * RANDOMNESS
        # The fright: spread from the neighbours, faded, or full on seeing her.
        var fright := frights[i]
        if near_along > 0:
            fright += dt * FRIGHT_SPREADS * spread / near_along
        fright -= dt * fright / FRIGHT_FADES
        var from_mira := at - mira
        if from_mira.length() < Fish.NOTICE:
            fright = 1.0
        fright = clampf(fright, 0.0, 1.0)
        if fright > FRIGHTENED:
            var away := from_mira.normalized()
            # To the side of her way, the side it is on.
            var side := Vector2(mira_forward.y, -mira_forward.x)
            if side.dot(from_mira) < 0.0:
                side = -side
            var escape := (away + side * FOUNTAIN).normalized() * fast * fright
            wanted = wanted.lerp(escape, minf(1.0, fright * 1.5))
        one.flock = wanted
        one.fright = fright


## Moves a herded shoal away from Mira (and from the partner at `other`: INF
## without one).
func step(dt: float, region: Region, mira: Vector2, other := Vector2.INF) -> void:
    if not herded:
        return
    var before := anchor
    var flee := Vector2.ZERO
    var pushers := 0
    for from: Vector2 in [mira, other]:
        var away := anchor - from
        if from != Vector2.INF and away.length() < HERD_REACH and away.length() > 0.1:
            flee += away.normalized()
            pushers += 1
    if pushers > 0:
        if flee.length() < 0.1:
            # Pushed from opposite sides: squeezed, it slips out sideways.
            flee = (anchor - mira).orthogonal()
        # Away from her; pressed against a coast it flees along it, as fast
        # (pushed from the sea side, the shoal crept a metre in twenty seconds
        # along the Srakane and the hunt there never ended).
        flee = flee.normalized()
        if region.distance(anchor) < radius:
            var seaward := region.away_from_coast(anchor)
            if flee.dot(seaward) < 0.0:
                var along := flee - seaward * flee.dot(seaward)
                if along.length() > 0.05:
                    flee = along.normalized()
        # Else against a coast it slides along it (as Mira does), or a shoal
        # pressed against a cape would never move again.
        var step := flee * HERD_SPEED * (HERD_BY_TWO if pushers > 1 else 1.0) * dt
        for angle: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.4, -1.4]:
            var next := anchor + step.rotated(angle) * cos(angle)
            if region.distance(next) > radius * 0.5:
                anchor = next
                break
    # The shoal drifts faster than some fish swim: those left behind go along with
    # it, or Mira would herd a place without fish. (Those in it flee by themselves.)
    var moved := anchor - before
    for one in fish:
        one.anchor = anchor
        if one.alive and one.position.distance_to(anchor) > radius:
            if region.distance(one.position + moved) > 1.5:
                one.position += moved
