extends "res://dev/rules/rule_test.gd"

## The coast of every region has no hole for Mira to swim through into the
## land (and out under the world), checked from the map alone,
## in seconds:
##
## * The rings of the islands are whole: no ring crosses itself or another
##   (a crossing fills the land wrongly, with water inside it).
## * Across every stretch of coast, the land as the rules hold it (the land
##   image, Region.is_land) blocks the way: going in from the coast, square to
##   it, to the coast on the other side, some land is met, and no long run of
##   water lies inside the land. Mira moves under half a metre a frame; land
##   too thin for the image of 4 m would let her through.
## * Every place is inside the region and at sea.
## * A long straight edge of a ring (the cut along the box) lies exactly on
##   the box, not a little askew: the land's mesh cuts it into 2 m pieces, and
##   thousands of points almost but not exactly in line make Godot's Delaunay
##   degenerate (Dubrovnik's mainland, 2.3 m askew over 5 km: 60 triangles per
##   point, and its scenes took over 15 minutes to build).
## * Water sealed off from the open sea (a pocket she could only reach through
##   a hole) is counted, for a look.
##
## In the fast tier (`quick`), a region found whole is not looked at again until
## its files, this test or the code of Region change (Passed); and the pockets,
## which fail nothing and take ten times as long as all the rest, are not
## counted.
##
## Run with `godot --headless --path . --script dev/rules/test_coast_holes.gd`
## (`-- --region=<id>` for one region).

const KeptRegions := preload("res://dev/fast/kept_regions.gd")
const Passed := preload("res://dev/fast/passed.gd")
const CELL := 16.0
## The land is sampled this often across it, and this far at most.
const STEP := 0.5
const LONGEST_CHORD := 80.0
## A run of water this long inside the land, along a line across it, is a hole.
const WATER_RUN := 8.0
## Land narrower than this across is left to the drawing (a spit of a metre).
const THINNEST := 1.5
## Water counts as inside the land this far in from the drawn coast.
const INSIDE := 0.5
## An edge this long with both ends this near one side of the box is the cut
## along it, and must lie on it exactly (dev/map/make_region.py, onto_border).
const BORDER_EDGE := 100.0
const BORDER_NEAR := 8.0
const ON_BORDER := 0.01


func _initialize() -> void:
    var only := ""
    for arg in arguments:
        if arg.begins_with("--region="):
            only = arg.trim_prefix("--region=")
    var started := Time.get_ticks_msec()
    var ids: Array[String] = []
    for id in DirAccess.get_directories_at(Region.DIRECTORY):
        if FileAccess.file_exists("%s/%s/coast.json" % [Region.DIRECTORY, id]):
            if only == "" or id == only:
                ids.append(id)
    var shard := shard_of_arguments()
    for k in ids.size():
        if k % shard[1] == shard[0]:
            _check_once(ids[k])
    print("%d regions in %.1f s" % [ids.size(), (Time.get_ticks_msec() - started) / 1000.0])
    if failures == 0:
        print("PASS test_coast_holes")
    finish()


## A region, unless it was found whole before and is the same (in the fast tier).
func _check_once(id: String) -> void:
    var own := PackedStringArray(["res://dev/rules/test_coast_holes.gd"])
    var passed := Passed.new("coast_" + id, KeptRegions.key_of(id) + Passed.key_of(own))
    if quick and passed.has("whole"):
        print("%-8s the same as when it was found whole" % id)
        return
    var before := failures
    _check_region(Region.load_region(id))
    if quick and failures == before:
        passed.add("whole")
        passed.save()


func _check_region(region: Region) -> void:
    var segments: Array[PackedVector2Array] = []
    var ring_of: PackedInt32Array = []
    var index_in_ring: PackedInt32Array = []
    for r in region.islands.size():
        var ring := region.islands[r]
        for i in ring.size():
            segments.append(PackedVector2Array([ring[i], ring[(i + 1) % ring.size()]]))
            ring_of.append(r)
            index_in_ring.append(i)
    var cells := {}
    for s in segments.size():
        for cell in _cells_of(segments[s][0], segments[s][1]):
            var here: PackedInt32Array = cells.get(cell, PackedInt32Array())
            here.append(s)
            cells[cell] = here
    var crossings := _crossings(region, segments, ring_of, index_in_ring, cells)
    var holes := _holes(region, segments, ring_of, cells)
    var places := _places(region)
    var pockets := -1 if quick else _pockets(region)
    var askew := _askew_cuts(region)
    print(
        (
            (
                "%-8s %d rings, %d stretches of coast: %d crossings, %d holes, %d places off,"
                % [region.id, region.islands.size(), segments.size(), crossings, holes, places]
            )
            + " %d cuts askew, %d sealed pockets of water" % [askew, pockets]
        )
    )


## The long edges along a side of the box that are not exactly on it.
func _askew_cuts(region: Region) -> int:
    var count := 0
    for r in region.islands.size():
        var ring := region.islands[r]
        for i in ring.size():
            var a := ring[i]
            var b := ring[(i + 1) % ring.size()]
            if a.distance_to(b) < BORDER_EDGE:
                continue
            for axis in 2:
                var half := region.half_size[axis]
                for side: float in [-half, half]:
                    var off_a := absf(a[axis] - side)
                    var off_b := absf(b[axis] - side)
                    if (
                        off_a < BORDER_NEAR
                        and off_b < BORDER_NEAR
                        and maxf(off_a, off_b) > ON_BORDER
                    ):
                        count += 1
                        _fail(
                            (
                                "%s: ring %d, the cut along the box from %s to %s is %.2f m off it"
                                % [region.id, r, _fmt(a), _fmt(b), maxf(off_a, off_b)]
                            )
                        )
    return count


## Where a ring crosses itself or another.
func _crossings(
    region: Region,
    segments: Array[PackedVector2Array],
    ring_of: PackedInt32Array,
    index_in_ring: PackedInt32Array,
    cells: Dictionary
) -> int:
    var seen := {}
    var count := 0
    for cell: Vector2i in cells:
        var here: PackedInt32Array = cells[cell]
        for a in here.size():
            for b in range(a + 1, here.size()):
                var s := mini(here[a], here[b])
                var t := maxi(here[a], here[b])
                if seen.has(Vector2i(s, t)):
                    continue
                seen[Vector2i(s, t)] = true
                if ring_of[s] == ring_of[t]:
                    var n := region.islands[ring_of[s]].size()
                    var apart := absi(index_in_ring[s] - index_in_ring[t])
                    if apart <= 1 or apart == n - 1:
                        continue
                var at: Variant = Geometry2D.segment_intersects_segment(
                    segments[s][0], segments[s][1], segments[t][0], segments[t][1]
                )
                if at != null:
                    var point: Vector2 = at
                    if _on_box_edge(region, point):
                        # Where make_region.py closes a coast cut by the box
                        # (out of reach, at the edge of the world): a note.
                        print(
                            (
                                "  note: %s: the coast crosses itself on the edge of the box at %s"
                                % [region.id, _fmt(point)]
                            )
                        )
                        continue
                    count += 1
                    if count <= 5:
                        _fail(
                            (
                                "%s: the coast of %s crosses %s at %s"
                                % [
                                    region.id,
                                    region.island_names[ring_of[s]],
                                    region.island_names[ring_of[t]],
                                    _fmt(at as Vector2)
                                ]
                            )
                        )
    return count


func _on_box_edge(region: Region, point: Vector2) -> bool:
    return (
        absf(absf(point.x) - region.half_size.x) < 1.0
        or absf(absf(point.y) - region.half_size.y) < 1.0
    )


## Lines across the land, in from the middle of each stretch of coast, square
## to it, to the coast on the other side: land must be met, with no long run
## of water inside.
func _holes(
    region: Region,
    segments: Array[PackedVector2Array],
    ring_of: PackedInt32Array,
    cells: Dictionary
) -> int:
    var count := 0
    for s in segments.size():
        var a := segments[s][0]
        var b := segments[s][1]
        if a.distance_to(b) < 1.0:
            continue
        var middle := (a + b) * 0.5
        var normal := (b - a).normalized().orthogonal()
        var ring := region.islands[ring_of[s]]
        if not Geometry2D.is_point_in_polygon(middle + normal * 0.3, ring):
            normal = -normal
            if not Geometry2D.is_point_in_polygon(middle + normal * 0.3, ring):
                continue
        var across := _to_other_side(segments, cells, s, middle, normal)
        if across < THINNEST:
            continue
        var land := 0
        var run := 0.0
        var longest := 0.0
        var t := STEP * 0.5
        var deep_water := false
        while t < across - STEP * 0.5:
            var point := middle + normal * t
            if region.is_land(point):
                land += 1
                run = 0.0
            elif _inside_land(region, ring, point):
                # (Water only where the drawn land is, not in a slit of it.)
                run += STEP
                longest = maxf(longest, run)
                deep_water = true
            else:
                run = 0.0
            t += STEP
        if (land == 0 and deep_water) or longest >= WATER_RUN:
            count += 1
            if count <= 8:
                var what := (
                    "no land at all" if land == 0 else "%.0f m of water inside the land" % longest
                )
                _fail(
                    (
                        "%s: a hole in %s at %s: across %.1f m of land, %s"
                        % [region.id, region.island_names[ring_of[s]], _fmt(middle), across, what]
                    )
                )
    return count


## Whether the drawn coast has land at the point, more than a little way in
## (a ring drawn back over itself, a slit, holds no land).
func _inside_land(region: Region, ring: PackedVector2Array, point: Vector2) -> bool:
    return region.coast_distance(point) < -INSIDE and Geometry2D.is_point_in_polygon(point, ring)


## How far from `from` along `direction` the line meets the coast again.
func _to_other_side(
    segments: Array[PackedVector2Array],
    cells: Dictionary,
    own: int,
    from: Vector2,
    direction: Vector2
) -> float:
    var to := from + direction * LONGEST_CHORD
    var nearest := LONGEST_CHORD
    var tried := {}
    for cell in _cells_of(from, to):
        for s: int in cells.get(cell, PackedInt32Array()):
            if s == own or tried.has(s):
                continue
            tried[s] = true
            var at: Variant = Geometry2D.segment_intersects_segment(
                from + direction * 0.05, to, segments[s][0], segments[s][1]
            )
            if at != null:
                nearest = minf(nearest, from.distance_to(at as Vector2))
    return nearest


## Every place inside the region's box and at sea.
func _places(region: Region) -> int:
    var count := 0
    for place: String in region.places:
        var at: Vector2 = region.places[place]
        var inside := absf(at.x) < region.half_size.x and absf(at.y) < region.half_size.y
        if not inside or region.is_land(at):
            count += 1
            _fail(
                (
                    "%s: the place %s at %s is %s"
                    % [
                        region.id,
                        place,
                        _fmt(at),
                        "outside the region" if not inside else "on land"
                    ]
                )
            )
    return count


## Water of the land image sealed off from the edge of the region (the open
## sea): counted, not failed (a lagoon may be drawn so).
func _pockets(region: Region) -> int:
    var step := 4.0
    var width := int(region.half_size.x * 2.0 / step)
    var height := int(region.half_size.y * 2.0 / step)
    var seen := PackedByteArray()
    seen.resize(width * height)
    var pockets := 0
    for start in width * height:
        if seen[start] != 0:
            continue
        if region.is_land(_at(region, start, width, step)):
            seen[start] = 1
            continue
        var queue: PackedInt32Array = [start]
        seen[start] = 1
        var open := false
        var size := 0
        while not queue.is_empty():
            var k: int = queue[queue.size() - 1]
            queue.remove_at(queue.size() - 1)
            size += 1
            var x := k % width
            @warning_ignore("integer_division")
            var y := k / width
            if x == 0 or y == 0 or x == width - 1 or y == height - 1:
                open = true
            for next: int in [k - 1, k + 1, k - width, k + width]:
                if next < 0 or next >= width * height or seen[next] != 0:
                    continue
                if absi(next % width - x) > 1:
                    continue
                seen[next] = 1
                if not region.is_land(_at(region, next, width, step)):
                    queue.append(next)
        if not open:
            pockets += 1
    return pockets


func _at(region: Region, k: int, width: int, step: float) -> Vector2:
    @warning_ignore("integer_division")
    return Vector2(
        -region.half_size.x + (k % width + 0.5) * step,
        -region.half_size.y + (k / width + 0.5) * step
    )


func _cells_of(a: Vector2, b: Vector2) -> Array[Vector2i]:
    var result: Array[Vector2i] = []
    var low := Vector2i(floori(minf(a.x, b.x) / CELL), floori(minf(a.y, b.y) / CELL))
    var high := Vector2i(floori(maxf(a.x, b.x) / CELL), floori(maxf(a.y, b.y) / CELL))
    for x in range(low.x, high.x + 1):
        for y in range(low.y, high.y + 1):
            result.append(Vector2i(x, y))
    return result


func _fmt(point: Vector2) -> String:
    return "(%.0f, %.0f)" % [point.x, point.y]


func _fail(message: String) -> void:
    print("FAIL: " + message)
    failures += 1
