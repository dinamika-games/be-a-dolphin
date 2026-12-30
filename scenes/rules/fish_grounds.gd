class_name FishGrounds
extends RefCounted

## A dolphin snaps up fish at most this often (seconds), so that each is seen
## and heard; and so many sardines at once.
const SNAP_EVERY := 0.6
const SARDINES := 3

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


## The fish a dolphin snaps up by itself, only by being so close (`reach`), on
## whichever side: the nearest one, or a few of a shoal of sardines. A shoal to
## be herded is left alone: it has to arrive.
static func close_to(world: World, at: Vector2, reach: float) -> Array[Fish]:
    var near: Array[Fish] = []
    for one in world.fish:
        if one.alive and one.position.distance_squared_to(at) < reach * reach:
            near.append(one)
    if near.is_empty():
        return near
    for shoal in world.shoals:
        if shoal.herded:
            near = near.filter(func(f: Fish) -> bool: return not shoal.fish.has(f))
    near.sort_custom(
        func(a: Fish, b: Fish) -> bool:
            return a.position.distance_squared_to(at) < b.position.distance_squared_to(at)
    )
    if near.is_empty() or near[0].kind != "sardine":
        return near.slice(0, 1)
    return near.filter(func(f: Fish) -> bool: return f.kind == "sardine").slice(0, SARDINES)
