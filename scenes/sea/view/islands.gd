class_name Islands
extends Node3D

## The islands of a region in 3D (DESIGN.md, section 15), built from their
## coasts when the sea opens: the land rising from the coast (a triangulation
## of the coast and of points inland, lifted by the distance from the sea),
## a skirt of stone down into the water, the trees and the maquis (Trees), and the
## towns as OpenStreetMap has them (Towns).
##
## The 3D world: x to the east, y up, z to the south (z = -y of the rules).

const LAND_SHADER := preload("res://scenes/sea/view/land.gdshader")
## Inland points of the triangulation, this far apart (metres).
const SPACING := 26.0
## The triangles of the land are made this many at a time, on all the cores.
const PIECE := 1000
## The code the land is made by (LandStore: changed, the land is made anew).
const MADE_BY: Array[String] = [
    "res://scenes/sea/view/islands.gd", "res://scenes/sea/view/cliffs.gd"
]
## The coast is not drawn where the rules have it (a line straight for tens of
## metres) but as a rocky shore with a ragged edge: the land is drawn inside a
## coast moved this far inland, and the shore of stone from there out to an
## edge which wanders this far in and out of the coast of the rules. (The
## rules keep Mira a metre out from that coast, Swimmer.SHORE_ROOM: only the
## farthest of the ragged edge reaches her.)
const SHRINK := 3.0
const RAGGED_IN := 2.5
const RAGGED_OUT := 3.0
## The cliff of the coast reaches this deep into the sea ...
const SKIRT := 3.0
## ... in pieces this long along the coast, and this many rows down ...
const CLIFF_PIECE := 2.0
const CLIFF_ROWS := 5
## ... pushed in and out by up to this much (metres).
const CLIFF_ROUGH := 1.1
## Trees: one per this many square metres of land (drawn by Trees).
const TREE_AREA := 260.0
## The land is drawn in tiles this big (metres) ...
const TILE := 300.0
## ... and only this far, where the fog has hidden it (see Sea.FOG_END).
const DRAWN_TO := 950.0
## The reed fences: on the shore of this place, how many, and how far around.
const REED_FENCES := ["susak", 14, 260.0]
## The quay of a town (its stairs: Sights) along this share of its reach.
const QUAY_SHARE := 0.6
## The bell towers (19 to 30 m), one to every town without a landmark of its
## own (Towns), by its name; this far in from the coast behind the middle of
## its harbour.
const BELL_TOWERS := ["bell_tower", "bell_tower_2", "bell_tower_3", "bell_tower_4"]
const TOWER_IN := 32.0
## The piers of the harbours, where the rules lay them (Region.piers), in the
## order of Region.pier_kinds: the model and the height of its deck. The deck
## stands this high above the water, and the pier reaches this deep under it
## (to the sea bed; a low pier is stretched up to this much).
const PIERS := [
    ["pier", 3.3],
    ["pier_2", 4.0],
    ["pier_3", 3.55],
    ["pier_4", 2.9],
    ["pier_5", 2.2],
    ["pier_6", 3.1],
]
const DECK_UP := 1.0
const PIER_DOWN := 2.6
const PIER_STRETCH := 1.3
## A rock this small (square metres) is an islet.
const ISLET := 4000.0
## The swing bridge of Osor (closed), over the narrowest water between two
## islands within this reach of the town; its abutments stand in the water,
## sunk this much.
const SWING_BRIDGE := ["swing_bridge", "osor", 300.0]
const BRIDGE_SINK := 0.6

const _ROCK: Array[Color] = [Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0)]

var region: Region = null
## The trees and the shrubs of the islands (_plant_trees).
var trees := Trees.new()
## The high cliffs, and the land raised behind them.
var cliffs := Cliffs.new()
## The chapels, the ruins, the bunkers, the beaches, the stairs and the moored boats.
var sights := Sights.new()
## The landmarks and the houses of the towns.
var towns := Towns.new()
## Where each lighthouse stands (RegionData.lighthouses).
var lighthouses: Array[Vector2] = []
## The towns and the lighthouses of the region (RegionData.towns and
## RegionData.lighthouses): their houses stand as
## data/regions/<region>/towns.json says (Towns).
var town_list: Array[TownData] = []
var lighthouse_list: Array[LighthouseData] = []
## How high the top of each lighthouse is (metres above the sea), for its lantern.
var lighthouse_tops: Array[float] = []
## Stairs down into the water besides those of the sights (the veterinarians'
## stairs, Vets.stairs_of): [foot, out, width], set before `build`. The ragged
## edge of the shore is pulled back where any stairs come down (_carved).
var more_stairs: Array[Array] = []
## The steel ladders of the piers and the quays.
var ladders := Ladders.new()
## Where else the trees must not grow: [point, radius] (the sights of the
## region, RegionSights.clear_of), set before `build`.
var more_clear: Array[Array] = []

var _noise := FastNoiseLite.new()
var _cliff_noise := FastNoiseLite.new()
var _edge_noise := FastNoiseLite.new()


func build(of: Region) -> void:
    LoadingCover.stage("islands")
    region = of
    var data_path := "res://data/regions/%s/region.tres" % region.id
    if ResourceLoader.exists(data_path):
        var data: RegionData = load(data_path)
        town_list = data.towns
        lighthouse_list = data.lighthouses
    cliffs.find(region)
    _noise.seed = 7
    _noise.frequency = 0.004
    _cliff_noise.seed = 3
    _cliff_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    _cliff_noise.fractal_octaves = 4
    _cliff_noise.frequency = 0.12
    _edge_noise.seed = 5
    _edge_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    _edge_noise.fractal_octaves = 5
    _edge_noise.fractal_gain = 0.6
    _edge_noise.frequency = 0.035
    var material := ShaderMaterial.new()
    material.shader = LAND_SHADER
    var scans := {
        "ground": "aerial_ground_rock",
        "green": "aerial_grass_rock",
        "stone": "marble_cliff_05",
    }
    var parts := {"_colour": "diff", "_normal": "nor"}
    for kind: String in scans:
        for part: String in parts:
            var picture := "res://assets/textures/%s_%s_1k.jpg" % [scans[kind], parts[part]]
            material.set_shader_parameter(kind + part, load(picture))
            LoadingCover.settle()
    material.set_shader_parameter("noise_map", noise_map())
    LoadingCover.settle()
    var stone := CoastRocks.stone_material()
    LoadingCover.settle()
    # The land of every island, on all the cores at once (_land_of), then its
    # tiles as meshes here. The shores are made last, once the stairs are known
    # (_carved). Made once, the land is kept on the disk (LandStore).
    var made_from := [region.islands, region.distances, region.half_size, cliffs.stretches()]
    var key: String = LoadingCover.while_ticking(LandStore.key_of.bind(made_from, MADE_BY))
    var lands: Array[Dictionary] = []
    var kept: Array = LoadingCover.while_ticking(LandStore.read.bind(region.id, key))
    if kept.is_empty():
        for ring in region.islands:
            lands.append({"ring": ring})
        # First the triangles of each island, then all of them in pieces (one
        # island is larger than all the others together), then its tiles.
        LoadingCover.all_while_ticking(_triangles_of.bind(lands), lands.size())
        var pieces: Array[Dictionary] = []
        for land in lands:
            var count := (land["triangles"] as PackedInt32Array).size()
            for from in range(0, count, PIECE * 3):
                pieces.append({"land": land, "from": from, "to": mini(count, from + PIECE * 3)})
        LoadingCover.all_while_ticking(_piece_of.bind(pieces), pieces.size())
        for piece in pieces:
            (piece["land"]["pieces"] as Array).append(piece["arrays"])
        LoadingCover.all_while_ticking(_land_of.bind(lands), lands.size())
        LoadingCover.while_ticking(LandStore.write.bind(region.id, key, lands))
    else:
        lands.assign(kept)
    for land in lands:
        _add_tiles(land["tiles"], material)
    add_child(cliffs)
    cliffs.build()
    LoadingCover.stage("towns")
    _build_towns()
    # The ground darker and trodden around the houses.
    towns.apply_map(material)
    _build_reed_fences()
    _build_piers()
    _build_lighthouses()
    _build_swing_bridge()
    add_child(sights)
    sights.build(self)
    add_child(ladders)
    ladders.build(region, sights.ladders)
    var stairs := sights.stairs + more_stairs
    LoadingCover.stage("shores")
    LoadingCover.all_while_ticking(_shore_of.bind(lands, stairs), lands.size())
    for land in lands:
        _add_tiles(land["shore"], stone)
    LoadingCover.stage("trees")
    _plant_trees()


## The land of the island `k` of `lands`, in three steps (each on a thread of
## its own, so it touches only its own entry). First the edge of the land
## ("inner"), how far it is from the coast ("shrink"), and the triangles over
## it, to be cut to it. (A small rock in the sea has a cliff but no land on top.)
func _triangles_of(k: int, lands: Array[Dictionary]) -> void:
    var land := lands[k]
    var ring: PackedVector2Array = land["ring"]
    var inner := _shrunk(ring)
    var shrink := SHRINK if inner.size() >= 3 else 0.0
    if shrink == 0.0:
        inner = ring
    land["inner"] = inner
    land["shrink"] = shrink
    land["pieces"] = []
    _triangulate(land)


## Then the piece `k` of `pieces` of the triangles ("from" to "to") of its "land".
func _piece_of(k: int, pieces: Array[Dictionary]) -> void:
    var piece := pieces[k]
    piece["arrays"] = _island_piece(piece["land"], piece["from"], piece["to"])


## Last the smooth mesh of all the pieces, in tiles, so that only the tiles in
## view and in reach are drawn; what was needed on the way is let go.
func _land_of(k: int, lands: Array[Dictionary]) -> void:
    var land := lands[k]
    land["tiles"] = _tiles(_joined(land["pieces"]))
    for passing: String in ["pieces", "triangles", "points", "heights", "coast_count"]:
        land.erase(passing)


## The tiles of the shore of the island `k` of `lands`, as `_land_of`.
func _shore_of(k: int, lands: Array[Dictionary], stairs: Array[Array]) -> void:
    var land := lands[k]
    land["shore"] = _tiles(_shore_mesh(land["inner"], land["shrink"], stairs))


## Meshes of the tiles of the land or the shore (their arrays), in `material`.
func _add_tiles(tiles: Array[Array], material: Material) -> void:
    for arrays in tiles:
        LoadingCover.tick()
        var mesh := ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
        var instance := MeshInstance3D.new()
        instance.mesh = mesh
        instance.material_override = material
        # The land would be drawn again into the shadows every frame; its
        # trees and houses cast them instead.
        instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        # Past the fog, nothing of it is seen.
        instance.visibility_range_end = DRAWN_TO
        add_child(instance)


## Whether the coast at `point` is where stairs come down (`stairs`:
## [foot, out, width]): the shore must not cover them.
static func _carved(point: Vector2, stairs: Array[Array]) -> bool:
    for one: Array in stairs:
        var foot: Vector2 = one[0]
        if point.distance_squared_to(foot) > 225.0:
            continue
        var out: Vector2 = one[1]
        var from_foot := point - foot
        var along := from_foot.dot(out)
        var across := absf(from_foot.dot(Vector2(-out.y, out.x)))
        if across < float(one[2]) * 0.5 + 1.0 and along > -10.0 and along < 4.0:
            return true
    return false


## A seamless texture of smooth noise, for the shaders to look up instead of
## computing it.
static func noise_map() -> ImageTexture:
    var noise := FastNoiseLite.new()
    noise.seed = 17
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_octaves = 4
    noise.frequency = 5.0 / 256.0
    var image := noise.get_seamless_image(256, 256)
    image.generate_mipmaps()
    return ImageTexture.create_from_image(image)


## The height of the land at a point (metres above the sea).
func height_at(point: Vector2) -> float:
    var inland := -region.distance(point)
    var hills := 0.5 + 0.5 * _noise.get_noise_2d(point.x, point.y)
    var rise := clampf(inland, 0.0, 600.0) * (0.06 + 0.12 * hills)
    var cliff := 1.2 + 5.0 * maxf(0.0, _noise.get_noise_2d(point.x * 3.0, point.y * 3.0))
    return cliff + maxf(rise, cliffs.lift(point, inland))


## Splits a mesh of an island (its arrays) into tiles of TILE metres, by where the middle
## of each triangle lies. (The packed arrays of GDScript are values: each tile
## is gathered in variables of its own, not inside a container.)
func _tiles(arrays: Array) -> Array[Array]:
    var tiles: Array[Array] = []
    if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
        return tiles
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
    var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
    # The tile of each triangle (the mesh is not indexed: three corners each).
    var tile_of := PackedInt32Array()
    var keys := {}
    for k in range(0, vertices.size(), 3):
        var middle := (vertices[k] + vertices[k + 1] + vertices[k + 2]) / 3.0
        var key := Vector2i(floori(middle.x / TILE), floori(middle.z / TILE))
        if not keys.has(key):
            keys[key] = keys.size()
        tile_of.append(keys[key])
    # The triangles in the order of their tiles (a counting sort), so that
    # each tile reads only its own.
    var starts := PackedInt32Array()
    starts.resize(keys.size() + 1)
    for tile in tile_of:
        starts[tile + 1] += 1
    for tile in keys.size():
        starts[tile + 1] += starts[tile]
    var filled := starts.duplicate()
    var ordered := PackedInt32Array()
    ordered.resize(tile_of.size())
    for triangle in tile_of.size():
        ordered[filled[tile_of[triangle]]] = triangle
        filled[tile_of[triangle]] += 1
    for tile in keys.size():
        var tile_vertices := PackedVector3Array()
        var tile_normals := PackedVector3Array()
        var tile_colours := PackedColorArray()
        for slot in range(starts[tile], starts[tile + 1]):
            var triangle := ordered[slot]
            for k in range(triangle * 3, triangle * 3 + 3):
                tile_vertices.append(vertices[k])
                tile_normals.append(normals[k])
                tile_colours.append(colours[k])
        var tile_arrays := []
        tile_arrays.resize(Mesh.ARRAY_MAX)
        tile_arrays[Mesh.ARRAY_VERTEX] = tile_vertices
        tile_arrays[Mesh.ARRAY_NORMAL] = tile_normals
        tile_arrays[Mesh.ARRAY_COLOR] = tile_colours
        tiles.append(tile_arrays)
    return tiles


## The coast moved SHRINK inland, turning the same way as the coast; empty
## for a rock too small for it.
func _shrunk(ring: PackedVector2Array) -> PackedVector2Array:
    var shapes := Geometry2D.offset_polygon(ring, -SHRINK, Geometry2D.JOIN_ROUND)
    var best := PackedVector2Array()
    for shape: PackedVector2Array in shapes:
        if shape.size() > best.size():
            best = shape
    if (
        best.size() >= 3
        and Geometry2D.is_polygon_clockwise(best) != Geometry2D.is_polygon_clockwise(ring)
    ):
        best.reverse()
    return best


## The triangles over the land inside its "inner" (the coast moved inland):
## their "points" (the first "coast_count" on the coast) and "heights".
func _triangulate(land: Dictionary) -> void:
    var ring: PackedVector2Array = land["inner"]
    # The coast every CLIFF_PIECE metres, as the shore has it (so that the two
    # meet point for point), with its height between the points of the coast.
    # So dense, the triangulation follows the coast even into narrow coves
    # (with the points of the coast far apart, its triangles would cut across
    # them and leave holes where they are left out).
    var points := PackedVector2Array()
    var coast_heights := PackedFloat32Array()
    for i in ring.size():
        var p := ring[i]
        var q := ring[(i + 1) % ring.size()]
        if p.distance_to(q) < 0.01:
            continue
        var pieces := maxi(1, ceili(p.distance_to(q) / CLIFF_PIECE))
        var height_p := coast_height(p)
        var height_q := coast_height(q)
        for k in pieces:
            var f := float(k) / pieces
            points.append(p.lerp(q, f))
            coast_heights.append(lerpf(height_p, height_q, f))
    var coast_count := points.size()
    var box := Rect2(ring[0], Vector2.ZERO)
    for point in ring:
        box = box.expand(point)
    var x := box.position.x + SPACING * 0.5
    while x < box.end.x:
        var y := box.position.y + SPACING * 0.5
        while y < box.end.y:
            var jitter := (
                Vector2(_noise.get_noise_2d(x, y), _noise.get_noise_2d(y, x)) * SPACING * 0.4
            )
            var point := Vector2(x, y) + jitter
            if (
                region.distance(point) < -SPACING * 0.35
                and Geometry2D.is_point_in_polygon(point, ring)
            ):
                points.append(point)
            y += SPACING
        x += SPACING
    var triangles := Geometry2D.triangulate_delaunay(points)
    if triangles.is_empty():
        points = points.slice(0, coast_count)
        triangles = Geometry2D.triangulate_polygon(points)
    var heights := PackedFloat32Array()
    heights.resize(points.size())
    for k in points.size():
        heights[k] = height_at(points[k]) if k >= coast_count else coast_heights[k]
    land["points"] = points
    land["coast_count"] = coast_count
    land["heights"] = heights
    land["triangles"] = triangles


## The triangles `from` to `to` of a land (_triangulate), cut to its "inner".
func _island_piece(land: Dictionary, from: int, to: int) -> Array:
    var ring: PackedVector2Array = land["inner"]
    var shrink: float = land["shrink"]
    var points: PackedVector2Array = land["points"]
    var heights: PackedFloat32Array = land["heights"]
    var triangles: PackedInt32Array = land["triangles"]
    var coast_count: int = land["coast_count"]
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    for t in range(from, to, 3):
        var a := triangles[t]
        var b := triangles[t + 1]
        var c := triangles[t + 2]
        var middle := (points[a] + points[b] + points[c]) / 3.0
        var corners: Array[Vector3] = []
        var tints: Array[Color] = []
        for k: int in [a, b, c]:
            var p := points[k]
            var green := clampf(-region.distance(p) / 60.0, 0.0, 1.0)
            tints.append(Color(1.0 if k < coast_count else 0.0, green, 0.0))
            corners.append(Vector3(p.x, heights[k], -p.y))
        # Keep the triangles on the land inside the ring (the middle and the
        # middles of the edges); cut those partly on it to the ring.
        var tests := [
            _inside(middle, ring, shrink),
            _inside((points[a] + points[b]) * 0.5, ring, shrink),
            _inside((points[b] + points[c]) * 0.5, ring, shrink),
            _inside((points[c] + points[a]) * 0.5, ring, shrink),
        ]
        if not tests.has(false):
            _add(tool, corners, tints, Vector3.UP)
        elif tests.has(true):
            _add_cut(tool, corners, tints, ring)
    return tool.commit_to_arrays()


## The pieces of a land as one mesh with smooth normals (its arrays).
static func _joined(pieces: Array) -> Array:
    var vertices := PackedVector3Array()
    var colours := PackedColorArray()
    for arrays: Array in pieces:
        if not arrays.is_empty() and arrays[Mesh.ARRAY_VERTEX] != null:
            vertices.append_array(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
            colours.append_array(arrays[Mesh.ARRAY_COLOR] as PackedColorArray)
    if vertices.is_empty():
        return []
    var joined := []
    joined.resize(Mesh.ARRAY_MAX)
    joined[Mesh.ARRAY_VERTEX] = vertices
    joined[Mesh.ARRAY_COLOR] = colours
    var tool := SurfaceTool.new()
    tool.create_from_arrays(joined)
    tool.generate_normals()
    return tool.commit_to_arrays()


## Adds the part of a triangle of the land inside `ring`, its heights and
## tints between those of the corners.
func _add_cut(
    tool: SurfaceTool, corners: Array[Vector3], tints: Array[Color], ring: PackedVector2Array
) -> void:
    var a := Vector2(corners[0].x, -corners[0].z)
    var b := Vector2(corners[1].x, -corners[1].z)
    var c := Vector2(corners[2].x, -corners[2].z)
    var area := (b - a).cross(c - a)
    if absf(area) < 0.001:
        return
    for piece in Geometry2D.intersect_polygons(PackedVector2Array([a, b, c]), ring):
        var triangles := Geometry2D.triangulate_polygon(piece)
        for t in range(0, triangles.size(), 3):
            var cut_corners: Array[Vector3] = []
            var cut_tints: Array[Color] = []
            for k in 3:
                var p := piece[triangles[t + k]]
                var u := (c - b).cross(p - b) / area
                var v := (a - c).cross(p - c) / area
                var w := 1.0 - u - v
                var y := corners[0].y * u + corners[1].y * v + corners[2].y * w
                cut_corners.append(Vector3(p.x, y, -p.y))
                cut_tints.append(tints[0] * u + tints[1] * v + tints[2] * w)
            _add(tool, cut_corners, cut_tints, Vector3.UP)


## Whether a point is inside `ring` (the coast moved `shrink` inland): far
## inland by the distance to the coast, near it exactly.
func _inside(point: Vector2, ring: PackedVector2Array, shrink: float) -> bool:
    var distance := region.distance(point)
    if distance < -shrink - 12.0:
        return true
    # (The distances are kept on a grid of Region.GRID: on a strip of land
    # narrower than two of its cells they read as sea.)
    if distance > 4.0 + Region.GRID:
        return false
    return Geometry2D.is_point_in_polygon(point, ring)


## The rocky shore from the edge of the land (`ring`, the coast moved `shrink`
## inland) out to a ragged edge, and the cliff from there down into the sea:
## rows of points pushed out and in by noise (a cove here, a point of rock
## there, an overhang, a ledge), sloping out under the water, with smooth
## normals. Its first row is the edge of the land itself, so that it meets
## the land without a gap.
func _shore_mesh(ring: PackedVector2Array, shrink: float, stairs: Array[Array]) -> Array:
    var count := ring.size()
    # The points of the coast every CLIFF_PIECE metres, with their height (the
    # land between two points of the coast is straight, so is its top) and
    # the direction out to sea.
    var tops := PackedVector3Array()
    var outs := PackedVector2Array()
    var along := PackedFloat32Array()
    var walked := 0.0
    for i in count:
        var p := ring[i]
        var q := ring[(i + 1) % count]
        var edge := p.distance_to(q)
        if edge < 0.01:
            continue
        # Outwards is to the right of the coast (the land is on its left).
        var out := Vector2(q.y - p.y, p.x - q.x) / edge
        var pieces := maxi(1, ceili(edge / CLIFF_PIECE))
        var height_p := coast_height(p)
        var height_q := coast_height(q)
        for k in pieces:
            var f := float(k) / pieces
            var point := p.lerp(q, f)
            tops.append(Vector3(point.x, lerpf(height_p, height_q, f), -point.y))
            outs.append(out)
            along.append(walked + edge * f)
        walked += edge
    var n := tops.size()
    if n < 3:
        return []
    # Smooth the directions out to sea over the corners of the coast.
    var smooth := PackedVector2Array()
    smooth.resize(n)
    for k in n:
        smooth[k] = (outs[(k - 1 + n) % n] + outs[k] * 2.0 + outs[(k + 1) % n]).normalized()
    # The ragged edge: how far out from the edge of the land, and how high.
    var edges := PackedFloat32Array()
    var rims := PackedFloat32Array()
    edges.resize(n)
    rims.resize(n)
    for k in n:
        LoadingCover.tick()
        var wander := _edge_noise.get_noise_1d(along[k]) * 2.2
        wander += _cliff_noise.get_noise_2d(along[k] * 1.7, 40.0) * 1.2
        edges[k] = shrink + clampf(wander * 1.4, -minf(RAGGED_IN, shrink - 0.5), RAGGED_OUT)
        # Pulled back at the mouth of a cave of the cliffs, so as not to close it.
        if cliffs.at_cave(Vector2(tops[k].x, -tops[k].z)):
            edges[k] = minf(edges[k], 0.5)
        # Pulled back behind the coast of the rules where stairs come down
        # into the water, so that they reach it.
        elif _carved(Vector2(tops[k].x, -tops[k].z), stairs):
            edges[k] = minf(edges[k], maxf(shrink - 0.4, 0.3))
        rims[k] = tops[k].y * (0.55 + 0.3 * _cliff_noise.get_noise_2d(along[k], 70.0)) + 0.4
    var rows: Array[PackedVector3Array] = []
    # The shore: from the edge of the land out to the ragged edge, rough.
    for step in 3:
        var g := (step + 1) / 3.0
        var points := PackedVector3Array()
        for k in n:
            var top := tops[k]
            if step == 0:
                points.append(top)
                continue
            var out_by := edges[k] * g
            var bump := _cliff_noise.get_noise_2d(along[k] * 2.0, g * 13.0) * 0.45
            var y := lerpf(top.y, rims[k], g * g) + bump * (1.0 - g)
            points.append(Vector3(top.x + smooth[k].x * out_by, y, top.z - smooth[k].y * out_by))
        rows.append(points)
    # The cliff, from the ragged edge down.
    for row in range(1, CLIFF_ROWS + 1):
        var f := float(row) / CLIFF_ROWS
        var points := PackedVector3Array()
        for k in n:
            var top := Vector3(
                tops[k].x + smooth[k].x * edges[k], rims[k], tops[k].z - smooth[k].y * edges[k]
            )
            var depth := lerpf(top.y, -SKIRT, f)
            # The face: in and out by noise, more in the middle rows; the
            # foot slopes out under the water.
            var rough := _cliff_noise.get_noise_2d(along[k], f * 9.0) * CLIFF_ROUGH
            var push := rough * sin(f * PI) + f * f * SKIRT * 0.4
            var lift := (
                _cliff_noise.get_noise_2d(along[k] * 0.7 + 100.0, f * 5.0) * 0.5 * sin(f * PI)
            )
            points.append(
                Vector3(top.x + smooth[k].x * push, depth + lift, top.z - smooth[k].y * push)
            )
        rows.append(points)
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    tool.set_color(Color(1, 0, 0))
    for row in rows.size() - 1:
        var upper := rows[row]
        var lower := rows[row + 1]
        for k in n:
            LoadingCover.tick()
            var next := (k + 1) % n
            # Out to sea and up: the shore faces up, the cliff out.
            var facing := Vector3(smooth[k].x, 1.0, -smooth[k].y)
            _add(tool, [upper[k], lower[k], lower[next]] as Array[Vector3], _ROCK, facing)
            _add(tool, [upper[k], lower[next], upper[next]] as Array[Vector3], _ROCK, facing)
    # Shared corners, for smooth normals; then apart again for the tiles.
    tool.index()
    tool.generate_normals()
    tool.deindex()
    return tool.commit_to_arrays()


## Add a triangle facing `facing` (Godot's front faces wind clockwise).
func _add(tool: SurfaceTool, corners: Array[Vector3], tints: Array[Color], facing: Vector3) -> void:
    var order := [0, 1, 2]
    if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(facing) > 0.0:
        order = [0, 2, 1]
    for k: int in order:
        tool.set_color(tints[k])
        tool.add_vertex(corners[k])


## The height of the land right at the coast (metres above the sea).
func coast_height(point: Vector2) -> float:
    var low := 1.0 + 4.0 * maxf(0.0, _noise.get_noise_2d(point.x * 3.0, point.y * 3.0))
    return maxf(low, cliffs.lift(point, 0.0))


## The trees and the shrubs (Trees): the maquis on the stony slopes by the
## sea, the Aleppo pines everywhere, the holm oaks thick in the green valleys,
## the cypresses and the olive groves by the towns.
func _plant_trees() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    var places := PackedVector3Array()
    var kinds := PackedInt32Array()
    var sizes := PackedFloat32Array()
    var turns := PackedFloat32Array()
    var middles: Array[Vector2] = []
    for town in town_list:
        if region.has_place(town.place):
            middles.append(region.place(town.place))
    # Where the sights stand, by squares of 50 m, to keep the trees off them.
    var cleared := {}
    for spot: Array in sights.clear + towns.clear + more_clear:
        var at: Vector2 = spot[0]
        var square := Vector2i(floori(at.x / 50.0), floori(at.y / 50.0))
        if not cleared.has(square):
            cleared[square] = []
        cleared[square].append(spot)
    for ring in region.islands:
        var box := Rect2(ring[0], Vector2.ZERO)
        for point in ring:
            box = box.expand(point)
        var count := int(box.get_area() / TREE_AREA)
        for k in count:
            var p := Vector2(
                rng.randf_range(box.position.x, box.end.x),
                rng.randf_range(box.position.y, box.end.y)
            )
            var inland := -region.distance(p)
            # Thicker in the valleys and on the green side, none on the bare stone by the sea.
            var green := _noise.get_noise_2d(p.x * 2.0, p.y * 2.0)
            if inland < 6.0 or green < -0.15:
                continue
            if _on_sight(p, cleared):
                continue
            var kind := Trees.PINE
            var pick := rng.randf()
            var by_town := false
            for town in middles:
                by_town = by_town or town.distance_to(p) < 260.0
            if by_town and pick < 0.12:
                kind = Trees.CYPRESS
            elif by_town and pick < 0.4:
                kind = Trees.OLIVE
            elif pick < (0.55 if inland < 40.0 else 0.3):
                kind = Trees.MAQUIS
            elif green > 0.2 and pick < 0.75:
                kind = Trees.OAK
            places.append(Vector3(p.x, height_at(p) - 0.2, -p.y))
            kinds.append(kind)
            var size := rng.randf_range(0.7, 1.15)
            if kind == Trees.MAQUIS:
                size = rng.randf_range(0.9, 1.8)
            sizes.append(size)
            turns.append(rng.randf() * TAU)
    add_child(trees)
    trees.plant(places, kinds, sizes, turns)


## Whether `p` is on one of the sights (`cleared`: by squares of 50 m).
static func _on_sight(p: Vector2, cleared: Dictionary) -> bool:
    var square := Vector2i(floori(p.x / 50.0), floori(p.y / 50.0))
    for dx in range(-1, 2):
        for dy in range(-1, 2):
            for spot: Array in cleared.get(square + Vector2i(dx, dy), []):
                if p.distance_to(spot[0]) < float(spot[1]):
                    return true
    return false


## The reed fences of Susak (assets/models/reed_fence.glb), on the sand above
## its beaches, along the coast, where the island grows its reeds.
func _build_reed_fences() -> void:
    var path := "%s/reed_fence.glb" % Models.DIRECTORY
    if not region.has_place(REED_FENCES[0]) or not ResourceLoader.exists(path):
        return
    var mesh := Models.made_mesh("reed_fence")
    var around := region.place(REED_FENCES[0])
    var rng := RandomNumberGenerator.new()
    rng.seed = 23
    var fences: Array[Transform3D] = []
    for tries in int(REED_FENCES[1]) * 20:
        if fences.size() >= int(REED_FENCES[1]):
            break
        var p := (
            around + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(REED_FENCES[2])
        )
        var inland := -region.distance(p)
        if inland < 5.0 or inland > 14.0:
            continue
        var out := region.away_from_coast(p)
        # Its length along the coast (it faces the sea), a little askew.
        var turn := atan2(out.x, -out.y) + rng.randf_range(-0.15, 0.15)
        var basis := Basis(Vector3.UP, turn).scaled(Vector3.ONE * rng.randf_range(0.85, 1.1))
        fences.append(Transform3D(basis, Vector3(p.x, height_at(p) - 0.3, -p.y)))
    var view := _multimesh(mesh, fences, [])
    view.visibility_range_end = 500.0
    add_child(view)


## The towns (Towns), and a bell tower behind the harbour of each town
## without a landmark of its own.
func _build_towns() -> void:
    add_child(towns)
    towns.build(self)
    for town in town_list:
        var place := town.place
        if region.has_place(place) and not towns.with_landmarks.has(place):
            _build_bell_tower(place, region.place(place))


## Each town: [its middle, how far it reaches] (rules metres), as built.
func town_reaches() -> Array[Array]:
    var reaches: Array[Array] = []
    for town in town_list:
        var place := town.place
        if towns.reaches.has(place):
            reaches.append(towns.reaches[place])
        elif region.has_place(place):
            reaches.append([region.place(place), town.reach])
    return reaches


## The piers, where the rules lay them: the model's land end (-X) at the root,
## its length out to sea, the deck DECK_UP above the water.
func _build_piers() -> void:
    for pier in region.piers:
        var made: Array = PIERS[pier.kind]
        var path := "%s/%s.glb" % [Models.DIRECTORY, made[0]]
        if not ResourceLoader.exists(path):
            continue
        var model: Node3D = (load(path) as PackedScene).instantiate()
        var deck := float(made[1])
        var stretch := clampf((DECK_UP + PIER_DOWN) / deck, 1.0, PIER_STRETCH)
        var length := pier.shape().length
        var out := pier.out
        var middle := pier.root + out * length * 0.5
        model.basis = Basis(Vector3.UP, atan2(out.y, out.x)).scaled_local(
            Vector3(1.0, stretch, 1.0)
        )
        model.position = Vector3(middle.x, DECK_UP - deck * stretch, -middle.y)
        add_child(model)
        LoadingCover.settle()


## The lighthouses (RegionData.lighthouses): in the middle of an islet, or on
## the coast of an island, facing the sea.
func _build_lighthouses() -> void:
    for entry in lighthouse_list:
        var path := "%s/%s.glb" % [Models.DIRECTORY, entry.model]
        if not ResourceLoader.exists(path):
            continue
        var near: Vector2 = entry.near
        var model: Node3D = (load(path) as PackedScene).instantiate()
        var foot := 0.0
        for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
            var box := mesh.get_aabb()
            foot = maxf(foot, maxf(box.size.x, box.size.z) * 0.5)
        var spot := lighthouse_spot(region, near, foot)
        var at: Vector2 = spot[0]
        var out: Vector2 = spot[1]
        var ground := coast_height(at) - 0.6 if spot[2] else height_at(at) - 0.8
        model.position = Vector3(at.x, ground, -at.y)
        model.rotation.y = atan2(out.x, -out.y)
        # (Measured within the model: the islands may be made outside of the tree.)
        add_child(model)
        lighthouses.append(at)
        var top := ground
        for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
            var within := mesh.transform
            var above := mesh.get_parent() as Node3D
            while above != null and above != self:
                within = above.transform * within
                above = above.get_parent() as Node3D
            top = maxf(top, (within * mesh.get_aabb()).end.y)
        lighthouse_tops.append(top)


## The swing bridge (SWING_BRIDGE) across the canal: the narrowest water
## between the coasts of two islands near the town, the span across it.
func _build_swing_bridge() -> void:
    var path := "%s/%s.glb" % [Models.DIRECTORY, SWING_BRIDGE[0]]
    if not region.has_place(SWING_BRIDGE[1]) or not ResourceLoader.exists(path):
        return
    var around := region.place(SWING_BRIDGE[1])
    var reach := float(SWING_BRIDGE[2])
    var near: Array[PackedVector2Array] = []
    for ring in region.islands:
        var points := PackedVector2Array()
        for p in ring:
            if p.distance_to(around) <= reach:
                points.append(p)
        near.append(points)
    var best := INF
    var a := Vector2.ZERO
    var b := Vector2.ZERO
    for i in near.size():
        for j in range(i + 1, near.size()):
            for p in near[i]:
                for q in near[j]:
                    if p.distance_to(q) < best:
                        best = p.distance_to(q)
                        a = p
                        b = q
    if best == INF:
        return
    var bridge: Node3D = (load(path) as PackedScene).instantiate()
    # The middle of the span (between the abutments) over the middle of the canal.
    var box := AABB()
    for mesh: MeshInstance3D in bridge.find_children("*", "MeshInstance3D"):
        box = box.merge(mesh.transform * mesh.get_aabb())
    var across := (b - a).normalized()
    var turn := atan2(across.y, across.x)
    var middle := (a + b) * 0.5 - across * box.get_center().x
    bridge.rotation.y = turn
    bridge.position = Vector3(middle.x, -BRIDGE_SINK, -middle.y)
    add_child(bridge)


## Where a lighthouse with a foot this wide (its radius) stands near a point,
## which way it faces, and whether on an islet: [where, out, on an islet].
static func lighthouse_spot(of: Region, near: Vector2, foot: float) -> Array:
    # The nearest coast, and its island.
    var best := INF
    var at := near
    var out := Vector2.UP
    var islet := PackedVector2Array()
    for ring in of.islands:
        for i in ring.size():
            var p := ring[i]
            var q := ring[(i + 1) % ring.size()]
            var t := clampf((near - p).dot(q - p) / maxf(p.distance_squared_to(q), 0.0001), 0, 1)
            var c := p.lerp(q, t)
            if c.distance_to(near) < best:
                best = c.distance_to(near)
                at = c
                var along := (q - p).normalized()
                out = Vector2(along.y, -along.x)
                islet = ring
    if absf(_area(islet)) < ISLET:
        var middle := Vector2.ZERO
        for p in islet:
            middle += p
        return [middle / islet.size(), out, true]
    return [at - out * (foot + 1.0), out, false]


static func _area(ring: PackedVector2Array) -> float:
    var twice := 0.0
    for i in ring.size():
        twice += ring[i].cross(ring[(i + 1) % ring.size()])
    return twice * 0.5


## The bell tower of the town `place` at `around`, behind its harbour; where
## it stands (or far away when there is no model).
func _build_bell_tower(place: String, around: Vector2) -> Vector2:
    var file := "res://assets/models/%s.glb" % BELL_TOWERS[absi(hash(place)) % BELL_TOWERS.size()]
    if not ResourceLoader.exists(file):
        return Vector2.INF
    var at := around
    # Onto the coast, then in.
    for step in 30:
        var off := region.distance(at)
        if absf(off) < 0.5:
            break
        at -= region.away_from_coast(at) * off
    var out := region.away_from_coast(at)
    at -= out * TOWER_IN
    var tower: Node3D = (load(file) as PackedScene).instantiate()
    tower.position = Vector3(at.x, height_at(at) - 1.0, -at.y)
    tower.rotation.y = atan2(out.x, -out.y)
    add_child(tower)
    return at


func _multimesh(
    mesh: Mesh, transforms: Array[Transform3D], colours: Array[Color]
) -> MultiMeshInstance3D:
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_colors = not colours.is_empty()
    multimesh.mesh = mesh
    multimesh.instance_count = transforms.size()
    for k in transforms.size():
        multimesh.set_instance_transform(k, transforms[k])
        if not colours.is_empty():
            multimesh.set_instance_color(k, colours[k])
    var instance := MultiMeshInstance3D.new()
    instance.multimesh = multimesh
    return instance
