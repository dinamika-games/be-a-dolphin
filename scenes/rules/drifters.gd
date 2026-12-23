class_name Drifters
extends RefCounted

## The small life that is only met (DESIGN.md, sections 2 and 4): the mauve
## stingers, which drift in blooms and make Mira wobble when she bumps one,
## the seahorses, which hold on to the seagrass of the meadows, and the noble
## pen shells standing in the sand there, where it is shallow, and the spiny
## lobsters, which walk slowly on the rocky bottom near the coast and shoot
## backwards with a flip of the tail when Mira comes too near, as real ones
## do. And the colonies of red sea fans on the rocks near the cliffs. And the
## greater weevers (riba pauk), buried in the sand of the shallows with only
## their eyes and their black, venomous first dorsal fin showing: who swims
## over one there gets its spines (Care.WEEVER_HURTS).

## How near a jellyfish stings, how slowly the blooms drift, and how far a
## jellyfish strays from the middle of its bloom.
const STING_REACH := 1.3
const DRIFT := 0.25
const BLOOM_SPREAD := 70.0
## How far a seahorse strays from its blade of grass, and how near Mira sees one.
const SEAHORSE_SPREAD := 25.0
const SEAHORSE_SEEN := 7.0
## The pen shells stand this far around the middle of the meadow, no deeper.
const PEN_SHELL_SPREAD := 45.0
const PEN_SHELL_DEEPEST := 5.0
## The lobsters walk this slowly (metres a second), this far from home, no
## deeper; they flee from Mira this near, this fast, for this long, and take
## this long to calm down. A step of their legs carries them this far.
const LOBSTER_WALK := 0.15
const LOBSTER_ROAMS := 15.0
const LOBSTER_DEEPEST := 6.0
const LOBSTER_SCARED := 5.0
const LOBSTER_FLEES := 2.2
const LOBSTER_FLIP := 0.6
const LOBSTER_CALMS := 4.0
const LOBSTER_STEP := 0.22
## The weevers lie this far around their place, no deeper (where a dolphin's
## belly brushes the sand); their spines reach this far, and Mira is warned
## of one this near.
const WEEVER_SPREAD := 60.0
const WEEVER_DEEPEST := 3.0
const WEEVER_REACH := 1.6
const WEEVER_WARNS := 10.0
## The sea fans stand this far around their place, no deeper.
const GORGONIAN_SPREAD := 40.0
const GORGONIAN_DEEPEST := 7.0

## The jellyfish: where they are, their bloom, and when each beats (in [0, 1)).
var jellies := PackedVector2Array()
var jelly_phases := PackedFloat32Array()
var seahorses := PackedVector2Array()
var seahorse_phases := PackedFloat32Array()
var seen_seahorse := false
var pen_shells := PackedVector2Array()
## How deep each pen shell stands (metres).
var pen_shell_depths := PackedFloat32Array()
var lobsters := PackedVector2Array()
var lobster_headings := PackedFloat32Array()
## Where each is in its gait (a cycle a step), how much it walks (0 to 1),
## and how long its flight lasts yet.
var lobster_gaits := PackedFloat32Array()
var lobster_walking := PackedFloat32Array()
var lobster_fleeing := PackedFloat32Array()
var gorgonians := PackedVector2Array()
var weevers := PackedVector2Array()
var weever_headings := PackedFloat32Array()
var gorgonian_depths := PackedFloat32Array()
## Which way each faces out from the coast (radians, from the north), and
## its place (to draw them by place).
var gorgonian_facings := PackedFloat32Array()
var gorgonian_places := PackedInt32Array()
var _lobster_homes := PackedVector2Array()
var _lobster_goals := PackedVector2Array()
var _lobster_calm := PackedFloat32Array()
var _jelly_blooms := PackedVector2Array()


func _init(region: Region, data: RegionData, rng: RandomNumberGenerator) -> void:
    for place: String in data.blooms:
        var middle := region.place(place)
        for k in int(data.blooms[place]):
            jellies.append(_in_water(region, middle, BLOOM_SPREAD, rng))
            jelly_phases.append(rng.randf())
            _jelly_blooms.append(middle)
    for place: String in data.seahorses:
        var meadow := region.place(place)
        for k in int(data.seahorses[place]):
            seahorses.append(_in_water(region, meadow, SEAHORSE_SPREAD, rng))
            seahorse_phases.append(rng.randf())
    for place: String in data.pen_shells:
        var meadow := region.place(place)
        for k in int(data.pen_shells[place]):
            # The shallowest of a few tries.
            var best := _in_water(region, meadow, PEN_SHELL_SPREAD, rng)
            for attempt in 6:
                if region.depth(best) <= PEN_SHELL_DEEPEST:
                    break
                var other := _in_water(region, meadow, PEN_SHELL_SPREAD, rng)
                if region.depth(other) < region.depth(best):
                    best = other
            pen_shells.append(best)
            pen_shell_depths.append(region.depth(best))
    var place_number := 0
    for place: String in data.gorgonians:
        var rocks := region.place(place)
        for k in int(data.gorgonians[place]):
            var best := _in_water(region, rocks, GORGONIAN_SPREAD, rng)
            for attempt in 6:
                if region.depth(best) <= GORGONIAN_DEEPEST:
                    break
                var other := _in_water(region, rocks, GORGONIAN_SPREAD, rng)
                if region.depth(other) < region.depth(best):
                    best = other
            gorgonians.append(best)
            gorgonian_depths.append(region.depth(best))
            var out := region.away_from_coast(best)
            gorgonian_facings.append(atan2(out.x, out.y) + rng.randf_range(-0.4, 0.4))
            gorgonian_places.append(place_number)
        place_number += 1
    for place: String in data.weevers:
        var sand := region.place(place)
        for k in int(data.weevers[place]):
            # Only where it is shallow: the first of a few tries that is.
            for attempt in 12:
                var at := _in_water(region, sand, WEEVER_SPREAD, rng)
                if region.depth(at) <= WEEVER_DEEPEST:
                    weevers.append(at)
                    weever_headings.append(rng.randf() * TAU)
                    break
    for place: String in data.lobsters:
        var rocks := region.place(place)
        for k in int(data.lobsters[place]):
            var at := _in_water(region, rocks, LOBSTER_ROAMS, rng)
            lobsters.append(at)
            lobster_headings.append(rng.randf() * TAU)
            lobster_gaits.append(rng.randf())
            lobster_walking.append(0.0)
            lobster_fleeing.append(0.0)
            _lobster_homes.append(rocks)
            _lobster_goals.append(at)
            _lobster_calm.append(0.0)


## Drifts the jellyfish; true when Mira bumps one (she wobbles, nothing hurts).
func step(dt: float, time: float, swimmer: Swimmer, region: Region) -> bool:
    var stung := false
    for k in jellies.size():
        var at := jellies[k]
        # A slow current turns through the bloom; the jellyfish beat along it.
        var phase := jelly_phases[k]
        var current := Vector2.from_angle(time * 0.02 + phase * TAU) * DRIFT
        # Back to the middle of the bloom when strayed too far.
        var home := _jelly_blooms[k]
        if at.distance_to(home) > BLOOM_SPREAD:
            current += (home - at).normalized() * DRIFT
        var next := at + current * dt
        if not region.is_land(next):
            jellies[k] = next
        if (
            not swimmer.is_leaping()
            and next.distance_squared_to(swimmer.position) < STING_REACH * STING_REACH
        ):
            stung = true
    return stung


## The lobsters wander slowly from rock to rock near home, stopping now and
## then, and flee backwards from Mira with a flip of the tail.
func step_lobsters(dt: float, swimmer: Swimmer, region: Region, rng: RandomNumberGenerator) -> void:
    for k in lobsters.size():
        var at := lobsters[k]
        var heading := lobster_headings[k]
        var forward := Vector2(sin(heading), cos(heading))
        _lobster_calm[k] = maxf(0.0, _lobster_calm[k] - dt)
        var moved := Vector2.ZERO
        if lobster_fleeing[k] > 0.0:
            lobster_fleeing[k] = maxf(0.0, lobster_fleeing[k] - dt)
            moved = -forward * LOBSTER_FLEES * dt
            lobster_walking[k] = 0.0
        elif _lobster_calm[k] <= 0.0 and at.distance_to(swimmer.position) < LOBSTER_SCARED:
            # It faces the danger and shoots away backwards.
            var to_mira := swimmer.position - at
            lobster_headings[k] = atan2(to_mira.x, to_mira.y)
            lobster_fleeing[k] = LOBSTER_FLIP
            _lobster_calm[k] = LOBSTER_CALMS
        else:
            var to_goal := _lobster_goals[k] - at
            if to_goal.length() < 0.5:
                # A pause, then another rock.
                lobster_walking[k] = move_toward(lobster_walking[k], 0.0, dt * 2.0)
                if rng.randf() < dt * 0.25:
                    _lobster_goals[k] = _in_water(region, _lobster_homes[k], LOBSTER_ROAMS, rng)
            else:
                var wanted := atan2(to_goal.x, to_goal.y)
                lobster_headings[k] = rotate_toward(heading, wanted, dt * 0.8)
                var facing := cos(angle_difference(heading, wanted))
                lobster_walking[k] = move_toward(lobster_walking[k], 1.0, dt * 2.0)
                moved = forward * LOBSTER_WALK * maxf(facing, 0.2) * lobster_walking[k] * dt
        var next := at + moved
        if (
            moved != Vector2.ZERO
            and not region.is_land(next)
            and region.depth(next) <= LOBSTER_DEEPEST
        ):
            lobsters[k] = next
            if lobster_fleeing[k] <= 0.0:
                lobster_gaits[k] = fposmod(lobster_gaits[k] + moved.length() / LOBSTER_STEP, 1.0)
        elif lobster_fleeing[k] <= 0.0:
            _lobster_goals[k] = _in_water(region, _lobster_homes[k], LOBSTER_ROAMS, rng)


## True the first time Mira comes near a seahorse.
func sees_seahorse(swimmer: Swimmer) -> bool:
    if seen_seahorse:
        return false
    for at in seahorses:
        if at.distance_squared_to(swimmer.position) < SEAHORSE_SEEN * SEAHORSE_SEEN:
            seen_seahorse = true
            return true
    return false


func _in_water(
    region: Region, middle: Vector2, spread: float, rng: RandomNumberGenerator
) -> Vector2:
    return region.to_sea(
        middle + Vector2.from_angle(rng.randf() * TAU) * spread * sqrt(rng.randf()), 3.0
    )


## No weever lies within `clear` of these spots (where the veterinarians let
## Mira swim off: she must never wake beside spines that send her back): one
## too near is moved out onto shallow sand just beyond, or taken away if
## there is none.
func clear_weevers_near(region: Region, spots: Array, clear: float) -> void:
    for k in range(weevers.size() - 1, -1, -1):
        var spot := _too_near(weevers[k], spots, clear)
        if spot == Vector2.INF:
            continue
        var away := weevers[k] - spot
        var angle := away.angle() if away.length() > 0.01 else 0.0
        var moved := false
        for turn in 12:
            for out: float in [1.2, 1.6, 2.0]:
                var at: Vector2 = spot + Vector2.from_angle(angle + turn * TAU / 12.0) * clear * out
                if (
                    not region.is_land(at)
                    and region.depth(at) <= WEEVER_DEEPEST
                    and _too_near(at, spots, clear) == Vector2.INF
                ):
                    weevers[k] = at
                    moved = true
                    break
            if moved:
                break
        if not moved:
            weevers.remove_at(k)
            weever_headings.remove_at(k)


func _too_near(at: Vector2, spots: Array, clear: float) -> Vector2:
    for spot: Vector2 in spots:
        if at.distance_to(spot) < clear:
            return spot
    return Vector2.INF


## The nearest weever within `within` of `at`, or -1.
func weever_near(at: Vector2, within: float) -> int:
    var best := -1
    var best_d := within
    for k in weevers.size():
        var d := weevers[k].distance_to(at)
        if d < best_d:
            best = k
            best_d = d
    return best
