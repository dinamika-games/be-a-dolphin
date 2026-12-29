class_name FishGrounds
extends RefCounted

## Where the fish are, for a dolphin who has to catch some: the grounds are
## the shoals of the world (Shoal), each around its place.


## Whether fish of `kind` ("" for any) are there to catch now.
static func has_fish(shoal: Shoal, kind: String) -> bool:
    if kind != "" and shoal.kind != kind:
        return false
    for one in shoal.fish:
        if one.alive:
            return true
    return false


## The shoal of `kind` ("" for any) with fish to catch that is nearest to
## `from` by the way through the water (over an island the nearest may be a
## long swim), or null if there is none.
static func nearest(world: World, kind: String, from: Vector2) -> Shoal:
    var found: Array[Shoal] = []
    for shoal in world.shoals:
        if has_fish(shoal, kind):
            found.append(shoal)
    # The straight line is never longer than the way: once it is as long as
    # the best way, no farther shoal can be nearer.
    found.sort_custom(
        func(a: Shoal, b: Shoal) -> bool:
            return a.anchor.distance_squared_to(from) < b.anchor.distance_squared_to(from)
    )
    var best: Shoal = null
    var shortest := INF
    for shoal in found:
        if shoal.anchor.distance_to(from) >= shortest:
            break
        var length := world.region.way_length(from, shoal.anchor)
        if length < shortest:
            shortest = length
            best = shoal
    return best
