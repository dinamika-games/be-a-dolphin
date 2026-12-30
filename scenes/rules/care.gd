class_name Care
extends RefCounted

## Mira's health and the veterinarians who look after her: a shark's bite and
## a mauve stinger's sting hurt her, and her health comes back slowly (faster
## while she rests). Out of it she faints (World.Phase.FAINT), and wakes in the
## water before the nearest veterinarian, who holds her and treats her
## (World.Phase.TREAT), then lets her swim off out to sea.

const HEALTH := 100.0
## A bite and a sting hurt this much; the health comes back this fast (a
## second) swimming, and resting.
const BITE_HURTS := 40.0
const STING_HURTS := 12.0
## The spines of a weever, and a boat's propeller that cuts her: all of it,
## straight to the veterinarian.
const WEEVER_HURTS := HEALTH
const BOAT_HURTS := HEALTH
const HEALS := 0.4
const HEALS_RESTING := 3.0
## The screen goes dark this long as she faints; the veterinarian treats her this long.
const FAINT_TIME := 1.6
## What hurt her, when she faints of it: the screen goes dark slower, the hurt
## shown and told over it (Hud, FaintCard), and the veterinarian says what to
## do next time.
const FAINT_TOLD_TIME := 4.5
# i18n: what hurt the player's dolphin (shown as she faints), then what to do next time
const CAUSES := {
    "boat": ["A boat's propeller cut {mira}!", "Keep away from boats, or leap over them."],
    "weever":
    [
        "The poisonous spines of a weever (riba pauk), hidden in the sand, stung {mira}!",
        "Leap over the sand of the shallows.",
    ],
    "bite": ["A shark bit {mira} too badly!", "Swim away from the sharks."],
    "sting": ["Too many jellyfish stung {mira}!", "Swim around the jellyfish, or leap over them."],
}
const TREAT_TIME := 9.0
## She floats this far out from the veterinarian's coast.
const VET_OUT := 2.6
## The stairs there reach this far in from the coast (the shortest, the middle
## and the longest of Sights.STAIRS) and this far to each side (the widest), and
## with all of this end they must lie this deep on the land (the shore is cut
## back by 0.4 m for them: Islands._shore_mesh). Looked for within this many metres.
const STAIRS_IN := [0.95, 1.4, 1.9]
const STAIRS_SIDE := 1.35
const ON_LAND := 0.5
const STAIRS_WITHIN := 80
## After the veterinarian, nothing hurts her for this long, so that she can
## swim away (never from the veterinarian straight back to the veterinarian);
## and no weever lies this near where she is let go.
const SAFE_AFTER := 12.0
const NO_WEEVERS := 30.0

var health := HEALTH
## The veterinarians, one at each of the places given: {"place", "coast" (where
## they stand), "out" (the way out to sea), "sea" (where Mira floats to be
## treated)}; and the one treating her (-1 none).
var vets: Array[Dictionary] = []
var vet := -1
## The seconds she is still safe from every hurt (SAFE_AFTER).
var safe_left := 0.0
## What hurt her last (a key of CAUSES, or ""), and how long her faint lasts.
var cause := ""
var faint_time := FAINT_TIME


## The veterinarians on the coasts nearest `places` of `region`.
func _init(region: Region, places: Array[String]) -> void:
    for place in places:
        if not region.has_place(place):
            continue
        var at := region.place(place)
        # Towards the coast, then onto the nearest point of it as drawn (the
        # land of the rules, by its pixels, may turn the way near a spit).
        for k in 40:
            var off := region.coast_distance(at)
            if absf(off) < 0.2:
                break
            var on := region.coast_point(at)
            if on != Vector2.INF:
                at = on
                break
            at -= region.away_from_coast(at) * clampf(off, -3.0, 3.0)
        # Out towards the place (at sea), or away from the land of the rules.
        var out := (region.place(place) - at).normalized()
        if out == Vector2.ZERO or region.coast_distance(at + out) < 0.0:
            out = region.away_from_coast(at)
        var found := _beside(region, at, out)
        at = found[0]
        out = found[1]
        # Out on the water, off the land of the rules too (on its grid).
        var sea := at + out * VET_OUT
        for k in 12:
            if not region.is_land(sea) and region.coast_distance(sea) >= VET_OUT - 0.5:
                break
            sea += out * 0.5
        vets.append({"place": place, "coast": at, "out": out, "sea": sea})


## Where the stairs of a veterinarian (Vets) stand on the coast with all of
## their upper end, and the water before them is free: at `at`, facing `out`,
## or else as near to it as there is such a place: [coast, out].
static func _beside(region: Region, at: Vector2, out: Vector2) -> Array[Vector2]:
    if _holds_stairs(region, at, out):
        return [at, out]
    for away in range(1, STAIRS_WITHIN):
        for k in 16:
            var on := region.coast_point(at + Vector2.from_angle(k * TAU / 16.0) * away)
            if on == Vector2.INF:
                continue
            # Straight out from the coast, by how the distance from it grows.
            var way := (
                Vector2(
                    (
                        region.coast_distance(on + Vector2.RIGHT)
                        - region.coast_distance(on + Vector2.LEFT)
                    ),
                    (
                        region.coast_distance(on + Vector2.DOWN)
                        - region.coast_distance(on + Vector2.UP)
                    )
                )
                . normalized()
            )
            if way != Vector2.ZERO and _holds_stairs(region, on, way):
                return [on, way]
    return [at, out]


static func _holds_stairs(region: Region, at: Vector2, out: Vector2) -> bool:
    var sea := at + out * VET_OUT
    if region.is_land(sea) or region.coast_distance(sea) < VET_OUT - 0.5:
        return false
    for inland: float in STAIRS_IN:
        if not is_on_land(region, at - out * inland, out, STAIRS_SIDE):
            return false
    return true


## Whether the upper end of stairs going down along `out` lies on the land: its
## middle `top` and both its corners, `side` to each side.
static func is_on_land(region: Region, top: Vector2, out: Vector2, side: float) -> bool:
    for by: float in [-side, 0.0, side]:
        if region.coast_distance(top + out.orthogonal() * by) > -ON_LAND:
            return false
    return true


## A bite or a sting hurts her (in `world`): she loses `amount` of her
## health, and faints without it (never where there is no veterinarian).
## `why` is what hurt her (a key of CAUSES), told as she faints.
func hurt(world: World, amount: float, why: String = "") -> void:
    if world.phase == World.Phase.FAINT or world.phase == World.Phase.TREAT or is_safe():
        return
    health = maxf(0.0, health - amount)
    world.events.append({"kind": "hurt", "at": world.swimmer.position, "health": health})
    if health > 0.0 or vets.is_empty():
        health = maxf(health, 1.0)
        if amount >= HEALTH and CAUSES.has(why):
            world.remark("", told(why), 6.0)
        return
    world.phase = World.Phase.FAINT
    cause = why if CAUSES.has(why) else ""
    faint_time = FAINT_TOLD_TIME if cause != "" else FAINT_TIME
    world.rest_left = faint_time
    world.swimmer.autopilot_to = Vector2.INF
    world.counters["faints"] = int(world.counters.get("faints", 0)) + 1
    world.events.append({"kind": "faint", "at": world.swimmer.position, "cause": cause})


## What happened to her by `why` (a key of CAUSES), and what to do next time.
func told(why: String) -> String:
    var lines: Array = CAUSES[why]
    return tr(lines[0]) + " " + tr(lines[1])


## Whether nothing can hurt her now (just after the veterinarian).
func is_safe() -> bool:
    return safe_left > 0.0


## Where the veterinarians let her go.
func spots() -> Array:
    return vets.map(func(v: Dictionary) -> Vector2: return v["sea"])


func heal(dt: float, resting: bool) -> void:
    safe_left = maxf(0.0, safe_left - dt)
    health = minf(HEALTH, health + (HEALS_RESTING if resting else HEALS) * dt)


## While she faints, and is treated (World.step): she wakes in the water before
## the nearest veterinarian, who holds her and heals her, and then lets her
## swim off, turned out to sea.
func step(world: World, dt: float) -> void:
    var swimmer := world.swimmer
    swimmer.boost = 0.0
    world.rest_left -= dt
    if world.phase == World.Phase.TREAT:
        health = minf(HEALTH, health + HEALTH / TREAT_TIME * dt)
    if world.rest_left > 0.0:
        return
    if world.phase == World.Phase.FAINT:
        vet = 0
        for k in vets.size():
            var to: Vector2 = vets[k]["sea"]
            if swimmer.position.distance_to(to) < swimmer.position.distance_to(vets[vet]["sea"]):
                vet = k
        var out: Vector2 = vets[vet]["out"]
        swimmer.position = vets[vet]["sea"]
        # Along the coast, the veterinarian at her side.
        swimmer.heading = atan2(-out.y, out.x)
        swimmer.speed = 0.0
        world.phase = World.Phase.TREAT
        world.rest_left = TREAT_TIME
        world.events.append({"kind": "treat", "vet": vet, "at": swimmer.position})
        if cause != "":
            var advice: String = CAUSES[cause][1]
            world.remark(
                "", tr("The veterinarian looks after {mira}.") + " " + tr(advice), TREAT_TIME
            )
        else:
            world.remark(
                "", tr("{mira} was hurt too badly. The veterinarian looks after {her}."), TREAT_TIME
            )
        return
    health = HEALTH
    safe_left = SAFE_AFTER
    var away: Vector2 = vets[vet]["out"]
    swimmer.heading = atan2(away.x, away.y)
    world.phase = World.Phase.SWIM
    cause = ""
    world.events.append({"kind": "treated", "vet": vet, "at": swimmer.position})
    world.remark("", tr("All better! Swim around the sharks and the jellyfish, {mira}."))


## Where she floats while treated.
func held_at() -> Vector2:
    return vets[vet]["sea"]
