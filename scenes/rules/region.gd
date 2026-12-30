class_name Region
extends RefCounted

## One region of the sea (DESIGN.md, section 2): its islands, its places, and
## what the rules ask of it: is a point land, how far is the coast, how deep is
## the sea, and the way by water from one point to another.
##
## The coasts come from data/regions/<id>/coast.json (dev/map/make_region.py,
## from OpenStreetMap). The units are metres of the game, x to the east and y
## to the north of the middle of the region.

const DIRECTORY := "res://data/regions"
## The land is rasterized at this many metres per pixel.
const CELL := 4.0
## The distances to the coast and the way by water are kept at this many metres per cell.
const GRID := 16.0
## `coast_distance` is exact this near the coast (metres).
const NEAR_COAST := 8.0
const EDGE_KEY := 1 << 20
## `distance` changes by this much over a metre at most (one along either axis
## of its grid; a little more, for the rounding).
const STEEPEST := 1.4143
## The way by water keeps this far from the coast.
const NAV_CLEARANCE := 14.0
## The sea is this deep at the coast and far out, in metres.
const COAST_DEPTH := 1.5
const OPEN_DEPTH := 40.0
## The sea reaches the open depth this far from the coast.
const SHELF := 260.0
## The islands rise this much by the coast and this much per metre inland, up to the top.
const COAST_HEIGHT := 2.5
const SLOPE := 0.14
const TOP := 55.0
## The squares near a pier (_measure_piers) count a margin up to this.
const PIER_CELL_MARGIN := 8.0
## A pier starts this far inland of the coast, and keeps this far from the
## places (where the characters wait) and from the other piers.
const PIER_IN := 4.0
const PIER_CLEAR := 30.0
const PIER_APART := 45.0


## A kind of stone pier: how long, half as wide, and the head at the end (how
## long, half as wide; a T for pier_6).
class PierKind:
    var length: float
    var half_wide: float
    var head_length: float
    var head_half_wide: float

    func _init(long: float, half: float, head_long: float, head_half: float) -> void:
        length = long
        half_wide = half
        head_length = head_long
        head_half_wide = head_half


## A stone pier laid at a town (_lay_piers): from its root on the coast out
## along `out`, of a kind (an index of pier_kinds, and of the view's models).
class Pier:
    var root: Vector2
    var out: Vector2
    var kind: int

    func _init(from: Vector2, toward: Vector2, of_kind: int) -> void:
        root = from
        out = toward
        kind = of_kind

    func shape() -> PierKind:
        return Region.pier_kinds[kind]


## The stone piers of the harbours are laid at the towns of the region's data
## (RegionData.towns: TownData.piers along its coast within TownData.pier_reach),
## each of one of these kinds (the models pier, pier_2 to pier_6 of the view,
## in this order).
static var pier_kinds: Array[PierKind] = [
    PierKind.new(20.0, 2.6, 0.0, 0.0),
    PierKind.new(20.0, 3.0, 0.0, 0.0),
    PierKind.new(20.0, 3.4, 0.0, 0.0),
    PierKind.new(16.0, 3.35, 0.0, 0.0),
    PierKind.new(24.0, 3.35, 0.0, 0.0),
    PierKind.new(20.0, 2.05, 6.0, 6.05),
]
## Counting the costly questions (dev/missions/profile_step.gd): on, `calls`
## counts how often each is asked.
static var profiling := false
static var calls := {}
## No pier near (on_pier).
static var _no_piers := PackedInt32Array()

## For tools and tests that build many worlds (play_mission.gd --setup-only,
## test_caves, test_guard_and_tag): each region is loaded once and shared. A
## region is read only once loaded (nothing but _load_region writes it, and
## on_pier's cache of the piers), so the worlds play the same as with a region
## of their own.
static var reuse := false
static var _loaded := {}

var id := ""
var half_size := Vector2.ZERO
var attribution := ""
## The coast of each island, counter-clockwise (land on the left).
var islands: Array[PackedVector2Array] = []
var island_names := PackedStringArray()
## The places of the missions: id -> Vector2.
var places: Dictionary = {}
## The piers: where each starts (PIER_IN inland), the direction out to sea,
## and its kind (of pier_kinds). They are land to the swimmers (is_land) but
## not to the distances and the way by water, which go round the coasts only.
var piers: Array[Pier] = []
## The towns whose harbours have piers: [place, how many, within what reach].
var pier_towns: Array[Array] = []

## The land, one byte per CELL (255 on land), north up.
var land := Image.new()
## Signed distances to the coast per GRID cell: positive at sea, negative on land.
var distances := PackedFloat32Array()
var grid_size := Vector2i.ZERO

var _nav := AStarGrid2D.new()
## The edges of the coast near each square of GRID metres (within NEAR_COAST),
## for `coast_distance`: ring index * EDGE_KEY + the index of its first point.
var _edges := {}
## Each ring's way round: 1 if its land is on the left of its edges, -1 if right.
var _windings := PackedFloat32Array()
## The roots and reaches of the piers, for a quick test (_measure_piers).
var _pier_roots := PackedVector2Array()
var _pier_reach := PackedFloat32Array()
var _pier_cells := {}
## The land's bytes and size, read faster than the image (is_land); 255 on land.
var _land_bytes := PackedByteArray()
var _land_width := 0
var _land_height := 0


static func load_region(region_id: String) -> Region:
    if reuse and _loaded.has(region_id):
        return _loaded[region_id]
    LoadingCover.stage("map")
    # (On another thread while the loading screen is shown, so that it moves.)
    var region: Region = LoadingCover.while_ticking(_load_region.bind(region_id))
    if reuse:
        _loaded[region_id] = region
    return region


static func _load_region(region_id: String) -> Region:
    var region := Region.new()
    region.id = region_id
    var text := FileAccess.get_file_as_string("%s/%s/coast.json" % [DIRECTORY, region_id])
    var data: Dictionary = JSON.parse_string(text)
    var half: Array = data["half_size"]
    region.half_size = Vector2(float(half[0]), float(half[1]))
    region.attribution = str(data.get("attribution", ""))
    for island_variant: Variant in data["islands"]:
        var island: Dictionary = island_variant
        var ring := PackedVector2Array()
        for point_variant: Variant in island["points"]:
            var point: Array = point_variant
            ring.append(Vector2(float(point[0]), float(point[1])))
        region.islands.append(ring)
        region.island_names.append(str(island["name"]))
    var places_data: Dictionary = data["places"]
    for place: String in places_data:
        var at: Array = places_data[place]
        region.places[place] = Vector2(float(at[0]), float(at[1]))
    region._rasterize()
    region._file_edges()
    region._fill_thin_land()
    region._fill_dead_end_water()
    region._measure()
    region._build_nav()
    # A place deep in a narrow bay moves out to where the way by water reaches it.
    for place: String in region.places:
        region.places[place] = region.to_sea(region.places[place], NAV_CLEARANCE + GRID * 0.5)
    region.pier_towns = pier_towns_of(region_id)
    region._lay_piers()
    return region


## The towns of a region whose harbours have piers (RegionData.towns), in
## their order: [place, how many piers, within what reach].
static func pier_towns_of(region_id: String) -> Array[Array]:
    var result: Array[Array] = []
    var path := "%s/%s/region.tres" % [DIRECTORY, region_id]
    if not ResourceLoader.exists(path):
        return result
    var data: RegionData = load(path)
    for town in data.towns:
        if town.piers > 0:
            result.append([town.place, town.piers, town.pier_reach])
    return result


func has_place(place: String) -> bool:
    return places.has(place)


func place(place_id: String) -> Vector2:
    assert(places.has(place_id), "the region %s has no place %s" % [id, place_id])
    return places[place_id]


func is_land(point: Vector2) -> bool:
    if profiling:
        calls["is_land"] = int(calls.get("is_land", 0)) + 1
    var pixel := _land_pixel(point)
    if pixel.x < 0 or pixel.y < 0 or pixel.x >= _land_width or pixel.y >= _land_height:
        return false
    # (The land's bytes, not get_pixel: asked hundreds of times a frame.)
    return _land_bytes[pixel.y * _land_width + pixel.x] >= 128 or on_pier(point)


## The nearest point of the coast as drawn, within NEAR_COAST; else INF.
func coast_point(point: Vector2) -> Vector2:
    var square := Vector2i(floori(point.x / GRID), floori(point.y / GRID))
    var nearest := Vector2.INF
    for key: int in _edges.get(square, PackedInt32Array()):
        @warning_ignore("integer_division")
        var ring := islands[key / EDGE_KEY]
        var i := key % EDGE_KEY
        var on := Geometry2D.get_closest_point_to_segment(
            point, ring[i], ring[(i + 1) % ring.size()]
        )
        if nearest == Vector2.INF or point.distance_to(on) < point.distance_to(nearest):
            nearest = on
    return (
        nearest
        if nearest != Vector2.INF and point.distance_to(nearest) <= NEAR_COAST
        else Vector2.INF
    )


## The exact distance to the coast as drawn (the rings of the islands):
## positive at sea, negative on land, in metres; within NEAR_COAST of the
## coast, and NEAR_COAST (or -NEAR_COAST) farther. Finer than `distance`
## (kept on the grid), for what must keep a few metres from the coast.
func coast_distance(point: Vector2) -> float:
    if profiling:
        calls["coast_distance"] = int(calls.get("coast_distance", 0)) + 1
    var square := Vector2i(floori(point.x / GRID), floori(point.y / GRID))
    var nearest := INF
    var signed := 0.0
    for key: int in _edges.get(square, PackedInt32Array()):
        @warning_ignore("integer_division")
        var r := key / EDGE_KEY
        var i := key % EDGE_KEY
        var ring := islands[r]
        var a := ring[i]
        var b := ring[(i + 1) % ring.size()]
        var ab := b - a
        var t := clampf((point - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
        var gap := point.distance_to(a + ab * t)
        if gap < nearest - 1e-6:
            nearest = gap
            signed = _side(r, i, t, point) * gap
    if nearest == INF or nearest > NEAR_COAST:
        # (The land of the islands only: not the piers, which `is_land` adds.)
        var pixel := _land_pixel(point)
        var inside := Rect2i(Vector2i.ZERO, land.get_size()).has_point(pixel)
        return (
            -NEAR_COAST
            if inside and _land_bytes[pixel.y * _land_width + pixel.x] >= 128
            else NEAR_COAST
        )
    return signed


## Which side of the coast a point is, by the edge `i` of ring `r` nearest to
## it (at `t` along it): +1 at sea, -1 on land. At a corner, the edge whose
## line it is farther from decides.
func _side(r: int, i: int, t: float, point: Vector2) -> float:
    var ring := islands[r]
    var n := ring.size()
    var edge := i
    if t <= 0.0 or t >= 1.0:
        var other := (i - 1 + n) % n if t <= 0.0 else (i + 1) % n
        if absf(_across(ring, other, point)) > absf(_across(ring, i, point)):
            edge = other
    # Land on the left (winding 1): a point on the right is at sea.
    return (
        -signf(_across(ring, edge, point)) * _windings[r]
        if _across(ring, edge, point) != 0.0
        else 1.0
    )


## How far `point` is to the left of the line of edge `i` of `ring` (metres).
static func _across(ring: PackedVector2Array, i: int, point: Vector2) -> float:
    var a := ring[i]
    var b := ring[(i + 1) % ring.size()]
    var ab := (b - a).normalized()
    return ab.cross(point - a)


## Files every edge of the coast in the squares of GRID within NEAR_COAST of it.
func _file_edges() -> void:
    for r in islands.size():
        var ring := islands[r]
        var area := 0.0
        for i in ring.size():
            area += ring[i].cross(ring[(i + 1) % ring.size()])
        # Counter-clockwise (area > 0): the inside, the land, on the left.
        _windings.append(1.0 if area > 0.0 else -1.0)
        for i in ring.size():
            var a := ring[i]
            var b := ring[(i + 1) % ring.size()]
            var low := Vector2i(
                floori((minf(a.x, b.x) - NEAR_COAST) / GRID),
                floori((minf(a.y, b.y) - NEAR_COAST) / GRID)
            )
            var high := Vector2i(
                floori((maxf(a.x, b.x) + NEAR_COAST) / GRID),
                floori((maxf(a.y, b.y) + NEAR_COAST) / GRID)
            )
            for x in range(low.x, high.x + 1):
                for y in range(low.y, high.y + 1):
                    var square := Vector2i(x, y)
                    if not _edges.has(square):
                        _edges[square] = PackedInt32Array()
                    var keys: PackedInt32Array = _edges[square]
                    keys.append(r * EDGE_KEY + i)
                    _edges[square] = keys


## Whether the point is on a pier, or within `margin` of one.
func on_pier(point: Vector2, margin: float = 0.0) -> bool:
    if _pier_reach.size() != piers.size():
        _measure_piers()
    var near: PackedInt32Array = _no_piers
    if margin <= PIER_CELL_MARGIN:
        near = _pier_cells.get(Vector2i(floori(point.x / GRID), floori(point.y / GRID)), _no_piers)
    else:
        near = PackedInt32Array(range(piers.size()))
    for k in near:
        # Farther than its far corner from its root: not on it (asked often,
        # by is_land; the test below is the exact one).
        var reach := _pier_reach[k] + margin
        if point.distance_squared_to(_pier_roots[k]) > reach * reach:
            continue
        var pier := piers[k]
        var kind := pier.shape()
        var off := point - pier.root
        var along := off.dot(pier.out)
        if along < -margin or along > kind.length + margin:
            continue
        var across := absf(off.cross(pier.out))
        if across <= kind.half_wide + margin:
            return true
        if (
            along >= kind.length - kind.head_length - margin
            and across <= kind.head_half_wide + margin
        ):
            return true
    return false


## The roots of the piers and how far each reaches from it, at most (on_pier).
## And the squares of GRID near a pier (within its reach and PIER_CELL_MARGIN),
## each with the piers near it, in order: a point is on none of the others.
func _measure_piers() -> void:
    _pier_roots.clear()
    _pier_reach.clear()
    _pier_cells.clear()
    for pier in piers:
        var kind := pier.shape()
        var root := pier.root
        var reach := Vector2(kind.length, maxf(kind.half_wide, kind.head_half_wide)).length()
        _pier_roots.append(root)
        _pier_reach.append(reach)
        var out := reach + PIER_CELL_MARGIN
        for x in range(floori((root.x - out) / GRID), floori((root.x + out) / GRID) + 1):
            for y in range(floori((root.y - out) / GRID), floori((root.y + out) / GRID) + 1):
                var cell := Vector2i(x, y)
                var those: PackedInt32Array = _pier_cells.get(cell, PackedInt32Array())
                those.append(_pier_roots.size() - 1)
                _pier_cells[cell] = those


## Where a body at `from` that would move to `to` really goes, never onto the
## land (checked on the land itself, at 4 metres, not on the coarser
## distances): the move as it is if the body and its nose `reach` ahead are at
## sea; otherwise the move turned along the coast, the nearer the better and
## to the side of the open sea first; otherwise it stays where it is. A body
## that is on land already (an old save, a pier) may move towards the sea.
## However short the move: moves under a millimetre once went unchecked, and two
## creatures pressed together crept onto the land by many such pushes (Crowd).
func move_by_water(from: Vector2, to: Vector2, reach: float) -> Vector2:
    var step := to - from
    if step == Vector2.ZERO:
        return to
    if _is_free(to, step, reach):
        return to
    if is_land(from) and distance(to) > distance(from):
        return to
    for angle: float in [0.5, 1.0, 1.5]:
        var left := from + step.rotated(-angle) * cos(angle)
        var right := from + step.rotated(angle) * cos(angle)
        var first := left if distance(left) > distance(right) else right
        var second := right if first == left else left
        if _is_free(first, first - from, reach):
            return first
        if _is_free(second, second - from, reach):
            return second
    return from


func _is_free(at: Vector2, direction: Vector2, reach: float) -> bool:
    if is_land(at):
        return false
    return not is_land(at + direction.normalized() * reach)


func contains(point: Vector2) -> bool:
    return absf(point.x) <= half_size.x and absf(point.y) <= half_size.y


## The distance to the nearest coast: positive at sea, negative on land (interpolated).
func distance(point: Vector2) -> float:
    if profiling:
        calls["distance"] = int(calls.get("distance", 0)) + 1
    # (_grid_of, written out: this is asked hundreds of times a frame.)
    var g := (
        Vector2((point.x + half_size.x) / GRID, (half_size.y - point.y) / GRID) - Vector2(0.5, 0.5)
    )
    var x0 := clampi(floori(g.x), 0, grid_size.x - 2)
    var y0 := clampi(floori(g.y), 0, grid_size.y - 2)
    var fx := clampf(g.x - x0, 0.0, 1.0)
    var fy := clampf(g.y - y0, 0.0, 1.0)
    var a := distances[y0 * grid_size.x + x0]
    var b := distances[y0 * grid_size.x + x0 + 1]
    var c := distances[(y0 + 1) * grid_size.x + x0]
    var d := distances[(y0 + 1) * grid_size.x + x0 + 1]
    return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## The direction away from the nearest coast (towards deeper water).
func away_from_coast(point: Vector2) -> Vector2:
    var e := GRID
    var gradient := Vector2(
        distance(point + Vector2(e, 0)) - distance(point - Vector2(e, 0)),
        distance(point + Vector2(0, e)) - distance(point - Vector2(0, e))
    )
    if gradient.length_squared() < 0.0001:
        return -point.normalized()
    return gradient.normalized()


## How deep the sea is (positive), or how high the land (negative), in metres.
func depth(point: Vector2) -> float:
    var d := distance(point)
    if d >= 0.0:
        return lerpf(COAST_DEPTH, OPEN_DEPTH, smoothstep(0.0, SHELF, d))
    return -minf(TOP, COAST_HEIGHT - d * SLOPE)


## Whether the straight line by water from a to b keeps `clearance` from the coast.
func clear_line(a: Vector2, b: Vector2, clearance: float = NAV_CLEARANCE * 0.5) -> bool:
    if profiling:
        calls["clear_line"] = int(calls.get("clear_line", 0)) + 1
    var length := a.distance_to(b)
    var steps := maxi(1, ceili(length / (GRID * 0.5)))
    # The ends may lie nearer the coast (Mira by the shore, a place in a bay).
    # (`distance` written out, the same sums in the same order: a line to a
    # far target is a few hundred samples, and this is asked every frame.)
    var width := grid_size.x
    var last_x := grid_size.x - 2
    var last_y := grid_size.y - 2
    # Far from every coast the next samples need no asking: between the middles
    # of two cells the distance changes by GRID at most, so over a metre in any
    # direction by STEEPEST at most. (The same answer as asking them all, for a
    # fraction of the samples: a boat's far target took most of a bot's step.)
    var falls := STEEPEST * length / steps
    var k := 0
    while k + 1 < steps:
        k += 1
        var point := a.lerp(b, float(k) / steps)
        var g := (
            Vector2((point.x + half_size.x) / GRID, (half_size.y - point.y) / GRID)
            - Vector2(0.5, 0.5)
        )
        var x0 := clampi(floori(g.x), 0, last_x)
        var y0 := clampi(floori(g.y), 0, last_y)
        var fx := clampf(g.x - x0, 0.0, 1.0)
        var fy := clampf(g.y - y0, 0.0, 1.0)
        var row := y0 * width + x0
        var d := lerpf(
            lerpf(distances[row], distances[row + 1], fx),
            lerpf(distances[row + width], distances[row + width + 1], fx),
            fy
        )
        if d < clearance:
            return false
        # Near a coast, land narrower than the grid (a thin cape: the
        # distances on either side of it are all at sea) is on the land
        # image; between two samples too.
        if d < clearance + GRID:
            if is_land(point) or is_land(point - (b - a) / (2.0 * steps)):
                return false
        else:
            k += maxi(0, floori((d - clearance - GRID) / falls) - 1)
    return true


## The way by water from a to b, as points (without a), shortened where the line is clear.
func way(a: Vector2, b: Vector2) -> PackedVector2Array:
    if profiling:
        calls["way"] = int(calls.get("way", 0)) + 1
    if clear_line(a, b):
        return PackedVector2Array([b])
    var from := _nearest_open(_cell_of(a))
    var to := _nearest_open(_cell_of(b))
    var cells := _nav.get_id_path(from, to, true)
    var points := PackedVector2Array()
    for cell in cells:
        points.append(_middle_of(cell))
    points.append(b)
    # Pull the string: from the last kept point, go on while the line stays clear.
    var result := PackedVector2Array()
    var last := a
    var k := 0
    while k < points.size():
        var far := k
        while far + 1 < points.size() and clear_line(last, points[far + 1]):
            far += 1
        result.append(points[far])
        last = points[far]
        k = far + 1
    return result


## The length of the way by water from a to b.
func way_length(a: Vector2, b: Vector2) -> float:
    var total := 0.0
    var last := a
    for point in way(a, b):
        total += last.distance_to(point)
        last = point
    return total


## Whether there is a way by water from a to b at all (`way` falls back to a
## partial way, then the straight line, when there is none: a lake, a bay
## closed by a pier). For dev/missions/check_missions.gd.
func reaches(a: Vector2, b: Vector2) -> bool:
    if clear_line(a, b):
        return true
    var from := _nearest_open(_cell_of(a))
    var to := _nearest_open(_cell_of(b))
    return from == to or not _nav.get_id_path(from, to, false).is_empty()


## The nearest point at sea at least `clearance` from the coast. (And not on the
## land as drawn: land narrower than the grid, by Osor, is sea by `distance`.)
func to_sea(point: Vector2, clearance: float = NAV_CLEARANCE) -> Vector2:
    if distance(point) >= clearance and not is_land(point):
        return point
    var at := point
    for k in 40:
        at += away_from_coast(at) * GRID * 0.5
        if distance(at) >= clearance and not is_land(at):
            return at
    return _middle_of(_nearest_open(_cell_of(point)))


## The piers of the towns (pier_towns): square out from the coast near the
## town, where the water is open ahead and beside the whole pier, clear of the
## places and of each other, the nearest to the town first.
func _lay_piers() -> void:
    for pier_town in pier_towns:
        var town: String = pier_town[0]
        if not places.has(town):
            continue
        var count := int(pier_town[1])
        var reach := float(pier_town[2])
        var around: Vector2 = places[town]
        # The coast within reach every 4 metres: the point and out to sea.
        var spots: Array[Array] = []
        for ring in islands:
            var n := ring.size()
            for i in n:
                var p := ring[i]
                var q := ring[(i + 1) % n]
                var edge := p.distance_to(q)
                if edge < 0.01:
                    continue
                for k in ceili(edge / 4.0):
                    var at := p.lerp(q, minf(1.0, k * 4.0 / edge))
                    if at.distance_to(around) > reach:
                        continue
                    # Square to the coast over some 20 metres, not to its
                    # every bend (the land is on the left).
                    var a := ring[(i - 3 + n) % n]
                    var b := ring[(i + 4) % n]
                    var along := (b - a).normalized()
                    spots.append([at, Vector2(along.y, -along.x), at.distance_to(around)])
        spots.sort_custom(func(x: Array, y: Array) -> bool: return x[2] < y[2])
        var laid := 0
        for spot in spots:
            if laid >= count:
                break
            var kind := (absi(hash(town)) + laid) % pier_kinds.size()
            var root: Vector2 = spot[0] - spot[1] * PIER_IN
            if _fits_pier(root, spot[1], kind):
                piers.append(Pier.new(root, spot[1], kind))
                laid += 1


## Whether a pier of `kind` from `root` out along `out` stands in open water
## (none of the land within some metres beside it and beyond its end), clear
## of the places and of the other piers.
func _fits_pier(root: Vector2, out: Vector2, kind: int) -> bool:
    var length := pier_kinds[kind].length
    var wide := maxf(pier_kinds[kind].half_wide, pier_kinds[kind].head_half_wide) + 8.0
    var side := Vector2(-out.y, out.x)
    for pier in piers:
        if pier.root.distance_to(root) < PIER_APART:
            return false
    for place: String in places:
        var p: Vector2 = places[place]
        var along := clampf((p - root).dot(out), 0.0, length)
        if p.distance_to(root + out * along) < PIER_CLEAR:
            return false
    var s := PIER_IN + 4.0
    while s <= length + 16.0:
        for across: float in [-wide, 0.0, wide]:
            var p := root + out * s + side * across
            var pixel := _land_pixel(p)
            if (
                pixel.x < 0
                or pixel.y < 0
                or pixel.x >= land.get_width()
                or pixel.y >= land.get_height()
            ):
                return false
            if land.get_pixel(pixel.x, pixel.y).r > 0.5:
                return false
        s += 2.0
    return true


func _land_pixel(point: Vector2) -> Vector2i:
    return Vector2i(floori((point.x + half_size.x) / CELL), floori((half_size.y - point.y) / CELL))


func _grid_of(point: Vector2) -> Vector2:
    return Vector2((point.x + half_size.x) / GRID, (half_size.y - point.y) / GRID)


func _cell_of(point: Vector2) -> Vector2i:
    var g := _grid_of(point)
    return Vector2i(
        clampi(floori(g.x), 0, grid_size.x - 1), clampi(floori(g.y), 0, grid_size.y - 1)
    )


func _middle_of(cell: Vector2i) -> Vector2:
    return Vector2((cell.x + 0.5) * GRID - half_size.x, half_size.y - (cell.y + 0.5) * GRID)


## Fill the islands into the land image, row by row (even-odd).
func _rasterize() -> void:
    var width := ceili(half_size.x * 2.0 / CELL)
    var height := ceili(half_size.y * 2.0 / CELL)
    land = Image.create_empty(width, height, false, Image.FORMAT_L8)
    var rows: Array[PackedFloat32Array] = []
    rows.resize(height)
    for ring in islands:
        for i in ring.size():
            var a := ring[i]
            var b := ring[(i + 1) % ring.size()]
            # In pixels, north up.
            var ay := (half_size.y - a.y) / CELL
            var by := (half_size.y - b.y) / CELL
            var ax := (a.x + half_size.x) / CELL
            var bx := (b.x + half_size.x) / CELL
            if is_equal_approx(ay, by):
                continue
            var top := clampi(ceili(minf(ay, by) - 0.5), 0, height)
            var bottom := clampi(ceili(maxf(ay, by) - 0.5), 0, height)
            for row in range(top, bottom):
                var y := row + 0.5
                rows[row].append(ax + (y - ay) / (by - ay) * (bx - ax))
    for row in height:
        var crossings := rows[row]
        if crossings.is_empty():
            continue
        crossings.sort()
        for k in range(0, crossings.size() - 1, 2):
            var x0 := clampi(roundi(crossings[k]), 0, width)
            var x1 := clampi(roundi(crossings[k + 1]), 0, width)
            if x1 > x0:
                land.fill_rect(Rect2i(x0, row, x1 - x0, 1), Color.WHITE)
    _land_bytes = land.get_data()
    _land_width = width
    _land_height = height


## Land drawn thinner than a pixel of the land image (a spit, a breakwater:
## no pixel's middle on it) is no land to `is_land`, and Mira would swim
## through what the coast shows (dev/rules/test_coast_holes.gd). Along every
## edge of the coast, where no land is met going in before the land as drawn
## ends, the pixel just inside is made land.
func _fill_thin_land() -> void:
    for ring in islands:
        var area := 0.0
        for i in ring.size():
            area += ring[i].cross(ring[(i + 1) % ring.size()])
        # Counter-clockwise (area > 0): the land on the left.
        var winding := 1.0 if area > 0.0 else -1.0
        for i in ring.size():
            var a := ring[i]
            var b := ring[(i + 1) % ring.size()]
            var length := a.distance_to(b)
            if length < 0.01:
                continue
            var inward := (b - a).orthogonal().normalized() * -winding
            var samples := maxi(1, ceili(length / (CELL * 0.25)))
            for k in samples:
                var at := a.lerp(b, (k + 0.5) / samples)
                var met := false
                for depth in range(1, int(CELL * 1.5) + 1):
                    var point := at + inward * depth
                    if is_land(point):
                        met = true
                        break
                    if coast_distance(point) > 0.0:
                        # (Out of the drawn land again: it is thinner.)
                        break
                if not met:
                    var pixel := _land_pixel(at + inward * 0.5)
                    if (
                        pixel.x >= 0
                        and pixel.y >= 0
                        and pixel.x < _land_width
                        and pixel.y < _land_height
                    ):
                        _land_bytes[pixel.y * _land_width + pixel.x] = 255
    land.set_data(_land_width, _land_height, false, Image.FORMAT_L8, _land_bytes)


## Water a pixel wide that ends in the land (a crack of the coastline, a
## pixel of water with land on three sides) is land to the rules, from its tip
## out to where it widens: Mira slid into such cracks along the coast and
## wedged at their ends (the Kornati, Vis: dev/rules/test_coast.gd). It never
## closes water that goes through, so no sea is cut off.
func _fill_dead_end_water() -> void:
    var w := _land_width
    var h := _land_height
    var queue := PackedInt32Array()
    # (Three sides of land take land on the left or on the right: of the millions
    # of pixels, only those at a change along the row are looked at closer.)
    for y in range(1, h - 1):
        var was_land := _land_bytes[y * w] >= 128
        for at in range(y * w + 1, y * w + w):
            var is_land_here := _land_bytes[at] >= 128
            if is_land_here == was_land:
                continue
            was_land = is_land_here
            # The water at the change: just left of the land, or just right of it.
            var x := (at - 1 if is_land_here else at) - y * w
            if x < 1 or x > w - 2 or _land_sides(x, y) < 3:
                continue
            if queue.is_empty() or queue[-1] != y * w + x:
                queue.append(y * w + x)
    var k := 0
    while k < queue.size():
        var at := queue[k]
        k += 1
        var x := at % w
        var y := at / w
        if _land_bytes[at] >= 128 or _land_sides(x, y) < 3:
            continue
        _land_bytes[at] = 255
        for next: int in [at - 1, at + 1, at - w, at + w]:
            var nx := next % w
            var ny := next / w
            if nx > 0 and ny > 0 and nx < w - 1 and ny < h - 1 and _land_bytes[next] < 128:
                queue.append(next)
    land.set_data(_land_width, _land_height, false, Image.FORMAT_L8, _land_bytes)


## How many of the four sides of a pixel are land.
func _land_sides(x: int, y: int) -> int:
    var w := _land_width
    var at := y * w + x
    var sides := 0
    for next: int in [at - 1, at + 1, at - w, at + w]:
        if _land_bytes[next] >= 128:
            sides += 1
    return sides


## The distances to the coast on the grid: two passes of a chamfer transform,
## once for the sea (to the land) and once for the land (to the sea).
func _measure() -> void:
    grid_size = Vector2i(ceili(half_size.x * 2.0 / GRID), ceili(half_size.y * 2.0 / GRID))
    var count := grid_size.x * grid_size.y
    var to_land := PackedFloat32Array()
    var to_sea := PackedFloat32Array()
    to_land.resize(count)
    to_sea.resize(count)
    var far := 1.0e6
    for y in grid_size.y:
        for x in grid_size.x:
            var on_land := is_land(_middle_of(Vector2i(x, y)))
            to_land[y * grid_size.x + x] = 0.0 if on_land else far
            to_sea[y * grid_size.x + x] = far if on_land else 0.0
    _chamfer(to_land)
    _chamfer(to_sea)
    distances.resize(count)
    for k in count:
        # Half a cell between the middles of a land cell and a sea cell is the coast.
        if to_land[k] > 0.0:
            distances[k] = to_land[k] - GRID * 0.5
        else:
            distances[k] = -(to_sea[k] - GRID * 0.5)


func _chamfer(field: PackedFloat32Array) -> void:
    var w := grid_size.x
    var h := grid_size.y
    var straight := GRID
    var diagonal := GRID * sqrt(2.0)
    for y in h:
        for x in w:
            var k := y * w + x
            var v := field[k]
            if v == 0.0:
                continue
            if x > 0:
                v = minf(v, field[k - 1] + straight)
            if y > 0:
                v = minf(v, field[k - w] + straight)
                if x > 0:
                    v = minf(v, field[k - w - 1] + diagonal)
                if x < w - 1:
                    v = minf(v, field[k - w + 1] + diagonal)
            field[k] = v
    for y in range(h - 1, -1, -1):
        for x in range(w - 1, -1, -1):
            var k := y * w + x
            var v := field[k]
            if v == 0.0:
                continue
            if x < w - 1:
                v = minf(v, field[k + 1] + straight)
            if y < h - 1:
                v = minf(v, field[k + w] + straight)
                if x < w - 1:
                    v = minf(v, field[k + w + 1] + diagonal)
                if x > 0:
                    v = minf(v, field[k + w - 1] + diagonal)
            field[k] = v


func _build_nav() -> void:
    _nav.region = Rect2i(Vector2i.ZERO, grid_size)
    _nav.cell_size = Vector2(GRID, GRID)
    _nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    _nav.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    _nav.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
    _nav.update()
    for y in grid_size.y:
        for x in grid_size.x:
            var d := distances[y * grid_size.x + x]
            if d < NAV_CLEARANCE:
                _nav.set_point_solid(Vector2i(x, y), true)
            elif d < NAV_CLEARANCE * 3.0:
                # Keep a little away from the coast where there is room.
                _nav.set_point_weight_scale(Vector2i(x, y), 2.0)


func _nearest_open(cell: Vector2i) -> Vector2i:
    if not _nav.is_point_solid(cell):
        return cell
    for radius in range(1, 40):
        for dy in range(-radius, radius + 1):
            for dx in range(-radius, radius + 1):
                if maxi(absi(dx), absi(dy)) != radius:
                    continue
                var c := cell + Vector2i(dx, dy)
                if _nav.region.has_point(c) and not _nav.is_point_solid(c):
                    return c
    return cell
