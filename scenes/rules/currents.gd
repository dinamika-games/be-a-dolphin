class_name Currents
extends RefCounted

## Currents to ride (TODO.md, item 9), as GTA2's fast roads: lanes of
## quick water in the open sea of every region, a few hundred metres long.
## A dolphin who swims into one along its flow is carried, fast; across it,
## less; against it, hardly at all, so that a current never holds a child
## who steers anyhow ("never stuck", DESIGN.md, section 12). The view draws
## each lane as streaks and chevrons streaming on the water, foam at its
## edges and bubbles under it (CurrentViews), and the map shows its arrows.
##
## They are laid by the rules from the region's coasts, the same every time:
## straight lanes, far enough from every coast, never across a place of the
## missions, and apart from each other.

## How many a region has (fewer where the sea is small).
const COUNT := 5
## The first of them pass within this far of the pod's home, on the map from
## there (Hud.MAP_SPAN): else a player might never meet one.
const NEAR_HOME := 2
const HOME_WITHIN := 600.0
## The lanes' length, their half-width and their points (corners of a gentle
## S, so that a lane looks like a stream and not a road).
const LENGTH := Vector2(320.0, 700.0)
const HALF_WIDTH := 9.0
const POINTS := 7
const BEND := 14.0
## Along the flow a dolphin is carried this fast (metres per second; Mira
## cruises at about 7, swims at 14); across or against it, a share of it.
const FLOW := 4.5
const AGAINST := 0.09
## Every point of a lane lies this far from the coast, this far from every
## place of the missions, and each lane this far from the others.
const FROM_COAST := 45.0
const FROM_PLACES := 60.0
const APART := 260.0
## The candidates tried when laying them.
const TRIES := 3000
## A ride counts after this many metres.
const RIDE := 80.0

## The lanes laid so far, by region (`lay`).
static var _laid := {}

## The lanes of this region: each the points of its middle line, upstream first.
var lanes: Array[PackedVector2Array] = []
## The lane each of the players' dolphins rides now (-1 none), by index of
## World.dolphins.
var riding := PackedInt32Array([-1, -1])
## How many rides in all (counted when one is left after RIDE metres).
var rides := 0
## How far each dolphin has ridden its lane so far.
var _ridden := PackedFloat32Array([0.0, 0.0])
## The boxes around the lanes (to ask only the lanes near a point).
var _boxes: Array[Rect2] = []


func populate(world: World) -> void:
    lanes = lay(world.region, world.data.id, world.region.place(world.data.home))
    _boxes.clear()
    for lane in lanes:
        var box := Rect2(lane[0], Vector2.ZERO)
        for point in lane:
            box = box.expand(point)
        _boxes.append(box.grow(HALF_WIDTH + 1.0))


## The lanes of a region: random, but the same every time (the luck seeded by
## the region's id), the first of them near `home`.
static func lay(region: Region, id: String, home: Vector2) -> Array[PackedVector2Array]:
    if not _laid.has(id):
        _laid[id] = _lay(region, id, home)
    var result: Array[PackedVector2Array] = []
    for lane: PackedVector2Array in _laid[id]:
        result.append(lane.duplicate())
    return result


static func _lay(region: Region, id: String, home: Vector2) -> Array[PackedVector2Array]:
    var luck := RandomNumberGenerator.new()
    luck.seed = hash("currents:" + id)
    var result: Array[PackedVector2Array] = []
    for k in TRIES * 2:
        if result.size() >= COUNT:
            break
        # The first half of the tries looks near home, until enough lie there.
        var near := k < TRIES
        if near and result.size() >= NEAR_HOME:
            continue
        var span := Vector2.ONE * (HOME_WITHIN + LENGTH.y) if near else region.half_size
        var start := (
            (home if near else Vector2.ZERO)
            + Vector2(luck.randf_range(-span.x, span.x), luck.randf_range(-span.y, span.y))
        )
        var way := Vector2.from_angle(luck.randf() * TAU)
        var length := luck.randf_range(LENGTH.x, LENGTH.y)
        var lane := PackedVector2Array()
        var side := way.orthogonal()
        var phase := luck.randf() * TAU
        for p in POINTS:
            var u := float(p) / float(POINTS - 1)
            lane.append(start + way * length * u + side * BEND * sin(u * TAU + phase))
        if near and _distance_to(lane, home) > HOME_WITHIN:
            continue
        if _fits(region, lane, result):
            result.append(lane)
    return result


static func _fits(
    region: Region, lane: PackedVector2Array, taken: Array[PackedVector2Array]
) -> bool:
    for p in lane.size() - 1:
        var a := lane[p]
        var b := lane[p + 1]
        for s in 5:
            var at := a.lerp(b, s / 4.0)
            if not region.contains(at) or region.distance(at) < FROM_COAST:
                return false
    for place: String in region.places:
        var at := region.place(place)
        if _distance_to(lane, at) < FROM_PLACES:
            return false
    for other in taken:
        for point in other:
            if _distance_to(lane, point) < APART:
                return false
    return true


## How far a point lies from a lane's middle line.
static func _distance_to(lane: PackedVector2Array, at: Vector2) -> float:
    var best := INF
    for p in lane.size() - 1:
        var closest := Geometry2D.get_closest_point_to_segment(at, lane[p], lane[p + 1])
        best = minf(best, at.distance_to(closest))
    return best


## The lane at a point and the way its water flows there: [lane index, flow
## direction, share of the full flow (1 in the middle, 0 at the edge)], or
## [-1, ZERO, 0] outside every lane.
func at(point: Vector2) -> Array:
    for k in lanes.size():
        if not _boxes[k].has_point(point):
            continue
        var lane := lanes[k]
        for p in lane.size() - 1:
            var closest := Geometry2D.get_closest_point_to_segment(point, lane[p], lane[p + 1])
            var d := point.distance_to(closest)
            if d < HALF_WIDTH:
                var share := 1.0 - (d / HALF_WIDTH) * (d / HALF_WIDTH)
                return [k, (lane[p + 1] - lane[p]).normalized(), share]
    return [-1, Vector2.ZERO, 0.0]


## How the water carries a dolphin at `point` swimming along `forward`
## (metres per second): along the flow fully, across or against it little.
func push(point: Vector2, forward: Vector2) -> Vector2:
    if lanes.is_empty():
        return Vector2.ZERO
    var here := at(point)
    if int(here[0]) < 0:
        return Vector2.ZERO
    var flow: Vector2 = here[1]
    var along := lerpf(AGAINST, 1.0, smoothstep(-0.2, 0.7, forward.dot(flow)))
    return flow * FLOW * along * float(here[2])


## Whether a dolphin is being carried by a current now (for the view: a
## streaming wake; and for the HUD).
func is_riding(k: int) -> bool:
    return k < riding.size() and riding[k] >= 0


## Notices the players' dolphins coming into and leaving the lanes.
func step(world: World, dt: float) -> void:
    var dolphins := world.dolphins()
    for k in mini(dolphins.size(), riding.size()):
        var swimmer := dolphins[k]
        var lane := int(at(swimmer.position)[0])
        if lane >= 0 and riding[k] < 0:
            _ridden[k] = 0.0
            world.event("current", {"at": swimmer.position, "partner": k > 0})
            if not world.talk.talked_to.has("current"):
                world.talk.talked_to["current"] = world.time
                world.remark(
                    "", tr("A current! Swim along the streaks and it carries you, fast."), 6.0
                )
        if lane >= 0:
            _ridden[k] += swimmer.metres_per_second() * dt
        elif riding[k] >= 0 and _ridden[k] >= RIDE:
            rides += 1
            world.count("currents")
            world.reward_dolphin(swimmer, 3, 0, "Current")
        riding[k] = lane
