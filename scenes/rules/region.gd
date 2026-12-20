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

var id := ""
var half_size := Vector2.ZERO
var attribution := ""
## The coast of each island, counter-clockwise (land on the left).
var islands: Array[PackedVector2Array] = []
var island_names := PackedStringArray()
## The places of the missions: id -> Vector2.
var places: Dictionary = {}

## The land, one byte per CELL (255 on land), north up.
var land := Image.new()
## Signed distances to the coast per GRID cell: positive at sea, negative on land.
var distances := PackedFloat32Array()
var grid_size := Vector2i.ZERO

var _nav := AStarGrid2D.new()


static func load_region(region_id: String) -> Region:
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
    region._measure()
    region._build_nav()
    # A place deep in a narrow bay moves out to where the way by water reaches it.
    for place: String in region.places:
        region.places[place] = region.to_sea(region.places[place], NAV_CLEARANCE + GRID * 0.5)
    return region


func has_place(place: String) -> bool:
    return places.has(place)


func place(place_id: String) -> Vector2:
    assert(places.has(place_id), "the region %s has no place %s" % [id, place_id])
    return places[place_id]


func is_land(point: Vector2) -> bool:
    var pixel := _land_pixel(point)
    if pixel.x < 0 or pixel.y < 0 or pixel.x >= land.get_width() or pixel.y >= land.get_height():
        return false
    return land.get_pixel(pixel.x, pixel.y).r > 0.5


## Where a body at `from` that would move to `to` really goes, never onto the
## land (checked on the land itself, at 4 metres, not on the coarser
## distances): the move as it is if the body and its nose `reach` ahead are at
## sea; otherwise the move turned along the coast, the nearer the better and
## to the side of the open sea first; otherwise it stays where it is. A body
## that is on land already (an old save, a push) may move towards the sea.
func move_by_water(from: Vector2, to: Vector2, reach: float) -> Vector2:
    var step := to - from
    if step.length_squared() < 0.000001:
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
    var g := _grid_of(point) - Vector2(0.5, 0.5)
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
    var length := a.distance_to(b)
    var steps := maxi(1, ceili(length / (GRID * 0.5)))
    # The ends may lie nearer the coast (Mira by the shore, a place in a bay).
    for k in range(1, steps):
        if distance(a.lerp(b, float(k) / steps)) < clearance:
            return false
    return true


## The way by water from a to b, as points (without a), shortened where the line is clear.
func way(a: Vector2, b: Vector2) -> PackedVector2Array:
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


## The nearest point at sea at least `clearance` from the coast.
func to_sea(point: Vector2, clearance: float = NAV_CLEARANCE) -> Vector2:
    if distance(point) >= clearance:
        return point
    var at := point
    for k in 40:
        at += away_from_coast(at) * GRID * 0.5
        if distance(at) >= clearance:
            return at
    return _middle_of(_nearest_open(_cell_of(point)))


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
