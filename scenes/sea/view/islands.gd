class_name Islands
extends Node3D

## The islands of a region in 3D (DESIGN.md, section 15), built from their
## coasts when the sea opens: the land rising from the coast (a triangulation
## of the coast and of points inland, lifted by the distance from the sea),
## a skirt of stone down into the water, the trees and the maquis (Trees), and the
## stone houses of the towns with their orange roofs.
##
## The 3D world: x to the east, y up, z to the south (z = -y of the rules).

const LAND_SHADER := preload("res://scenes/sea/view/land.gdshader")
## Inland points of the triangulation, this far apart (metres).
const SPACING := 26.0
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
## The towns: a place, how many houses, and how far around.
const TOWNS := [
    ["veli_losinj", 55, 140.0],
    ["mali_losinj", 90, 220.0],
    ["nerezine", 30, 120.0],
    ["osor", 22, 90.0],
    ["susak", 25, 90.0],
    ["ilovik", 18, 90.0],
    ["unije", 18, 90.0],
]

## The reed fences: on the shore of this place, how many, and how far around.
const REED_FENCES := ["susak", 14, 260.0]
## The models of the houses of the towns: on the slopes, and along the quay
## of the harbour (side by side, facing the sea; house_row is five in one).
const HOUSES := ["stone_house", "stone_house_2", "stone_house_3", "stone_house_4"]
const HARBOUR := [
    "harbour_house_1",
    "harbour_house_2",
    "harbour_house_3",
    "harbour_house_4",
    "harbour_house_5",
    "house_row",
]
## The quay: the houses along it stand this far in from the coast, along this
## share of the town's reach, this far apart.
const QUAY_IN := 9.0
const QUAY_SHARE := 0.6
const QUAY_GAP := 0.3
## The bell towers (19 to 30 m), one to every town, by its name; this far in
## from the coast behind the middle of its harbour.
const BELL_TOWERS := ["bell_tower", "bell_tower_2", "bell_tower_3", "bell_tower_4"]
const TOWER_IN := 32.0
## The piers of the harbours, where the rules lay them (Region.piers), in the
## order of Region.PIER_KINDS: the model and the height of its deck. The deck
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
## The lighthouses: the model, and near where (metres of the rules). On a
## small rock (an islet) it stands in its middle; on an island, on the coast
## nearest the point, its foot of rock just inside it.
const LIGHTHOUSES := [
    ["lighthouse_3", Vector2(1191, -2837)],  # The south cape of Lošinj.
    ["lighthouse_5", Vector2(343, -1378)],  # A rock off the west of Lošinj.
    ["lighthouse_6", Vector2(-1000, -2480)],  # The west point of Susak.
    ["lighthouse_4", Vector2(-1600, -540)],  # The west point of Unije.
    ["lighthouse_2", Vector2(382, -1937)],  # A rock off Mali Lošinj.
    ["lighthouse_2", Vector2(1564, -2956)],  # A rock off Ilovik.
    ["lighthouse_6", Vector2(-356, 1199)],  # A rock off Cres.
]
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
## Where each lighthouse stands (LIGHTHOUSES).
var lighthouses: Array[Vector2] = []

var _noise := FastNoiseLite.new()
var _cliff_noise := FastNoiseLite.new()
var _edge_noise := FastNoiseLite.new()


func build(of: Region) -> void:
    region = of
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
    for kind: String in scans:
        var scan: String = scans[kind]
        material.set_shader_parameter(
            kind + "_colour", load("res://assets/textures/%s_diff_1k.jpg" % scan)
        )
        material.set_shader_parameter(
            kind + "_normal", load("res://assets/textures/%s_nor_1k.jpg" % scan)
        )
    material.set_shader_parameter("noise_map", noise_map())
    var stone := CoastRocks.stone_material()
    for ring in region.islands:
        # In tiles, so that only the tiles in view and in reach are drawn. (A
        # small rock in the sea has a cliff but no land on top.)
        var tiles: Array[Array] = []
        var inner := _shrunk(ring)
        var shrink := SHRINK if inner.size() >= 3 else 0.0
        if shrink == 0.0:
            inner = ring
        var mesh := _island_mesh(inner, shrink)
        if mesh != null and mesh.get_surface_count() > 0:
            for tile in _tiles(mesh):
                tiles.append([tile, material])
        var cliff := _shore_mesh(inner, shrink)
        if cliff != null and cliff.get_surface_count() > 0:
            for tile in _tiles(cliff):
                tiles.append([tile, stone])
        for pair in tiles:
            var instance := MeshInstance3D.new()
            instance.mesh = pair[0]
            instance.material_override = pair[1]
            # The land would be drawn again into the shadows every frame; its
            # trees and houses cast them instead.
            instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            # Past the fog, nothing of it is seen.
            instance.visibility_range_end = DRAWN_TO
            add_child(instance)
    add_child(cliffs)
    cliffs.build()
    _build_towns()
    _build_reed_fences()
    _build_piers()
    _build_lighthouses()
    _build_swing_bridge()
    add_child(sights)
    sights.build(self)
    _plant_trees()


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


## Splits a mesh of an island into tiles of TILE metres, by where the middle
## of each triangle lies. (The packed arrays of GDScript are values: each tile
## is gathered in variables of its own, not inside a container.)
func _tiles(mesh: ArrayMesh) -> Array[ArrayMesh]:
    var arrays := mesh.surface_get_arrays(0)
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
    var tiles: Array[ArrayMesh] = []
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
        var tile_mesh := ArrayMesh.new()
        tile_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tile_arrays)
        tiles.append(tile_mesh)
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


## The land inside `ring` (the coast moved `shrink` inland).
func _island_mesh(ring: PackedVector2Array, shrink: float) -> ArrayMesh:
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
    if triangles.is_empty():
        return null

    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var heights := PackedFloat32Array()
    heights.resize(points.size())
    for k in points.size():
        heights[k] = height_at(points[k]) if k >= coast_count else coast_heights[k]
    for t in range(0, triangles.size(), 3):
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
    tool.generate_normals()
    return tool.commit()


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
    if distance > 4.0:
        return false
    return Geometry2D.is_point_in_polygon(point, ring)


## The rocky shore from the edge of the land (`ring`, the coast moved `shrink`
## inland) out to a ragged edge, and the cliff from there down into the sea:
## rows of points pushed out and in by noise (a cove here, a point of rock
## there, an overhang, a ledge), sloping out under the water, with smooth
## normals. Its first row is the edge of the land itself, so that it meets
## the land without a gap.
func _shore_mesh(ring: PackedVector2Array, shrink: float) -> ArrayMesh:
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
        return null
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
        var wander := _edge_noise.get_noise_1d(along[k]) * 2.2
        wander += _cliff_noise.get_noise_2d(along[k] * 1.7, 40.0) * 1.2
        edges[k] = shrink + clampf(wander * 1.4, -minf(RAGGED_IN, shrink - 0.5), RAGGED_OUT)
        # Pulled back at the mouth of a cave of the cliffs, so as not to close it.
        if cliffs.at_cave(Vector2(tops[k].x, -tops[k].z)):
            edges[k] = minf(edges[k], 0.5)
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
            var next := (k + 1) % n
            # Out to sea and up: the shore faces up, the cliff out.
            var facing := Vector3(smooth[k].x, 1.0, -smooth[k].y)
            _add(tool, [upper[k], lower[k], lower[next]] as Array[Vector3], _ROCK, facing)
            _add(tool, [upper[k], lower[next], upper[next]] as Array[Vector3], _ROCK, facing)
    # Shared corners, for smooth normals; then apart again for the tiles.
    tool.index()
    tool.generate_normals()
    tool.deindex()
    return tool.commit()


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
    var towns: Array[Vector2] = []
    for town: Array in TOWNS:
        if region.has_place(str(town[0])):
            towns.append(region.place(str(town[0])))
    # Where the sights stand, by squares of 50 m, to keep the trees off them.
    var cleared := {}
    for spot: Array in sights.clear:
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
            for town in towns:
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


## The stone houses of the towns, pastel walls and orange roofs.
func _build_towns() -> void:
    # The houses: the stone houses (limestone and clay tiles, HOUSES), each
    # house one of them, or simple shapes until they exist.
    var kinds: Array[Mesh] = []
    var hillside: Array[int] = []
    var quayside: Array[int] = []
    for file: String in HOUSES + HARBOUR:
        var made := Models.made_mesh(file)
        if made != null:
            (hillside if HOUSES.has(file) else quayside).append(kinds.size())
            kinds.append(made)
    var house: Mesh = kinds[0] if not kinds.is_empty() else null
    var by_kind: Array[Array] = []
    for kind in kinds:
        by_kind.append([[] as Array[Transform3D], [] as Array[Color]])
    var walls := [
        Color(0.95, 0.9, 0.78),
        Color(0.93, 0.8, 0.6),
        Color(0.95, 0.75, 0.7),
        Color(0.9, 0.88, 0.85),
        Color(0.97, 0.86, 0.55),
    ]
    if house != null:
        # Tinted a little each, so that a street is not one house repeated.
        walls = [
            Color(1.0, 1.0, 1.0),
            Color(1.0, 0.95, 0.88),
            Color(0.95, 0.95, 0.97),
            Color(1.0, 0.92, 0.85),
            Color(0.92, 0.9, 0.86),
        ]
    var rng := RandomNumberGenerator.new()
    rng.seed = 5
    var houses: Array[Transform3D] = []
    var colours: Array[Color] = []
    var roofs: Array[Transform3D] = []
    for town: Array in TOWNS:
        var place := str(town[0])
        if not region.has_place(place):
            continue
        var around := region.place(place)
        var tower := _build_bell_tower(place, around)
        if not quayside.is_empty():
            _build_quay(around, float(town[2]) * QUAY_SHARE, kinds, quayside, by_kind, rng)
        var placed := 0
        for tries in int(town[1]) * 12:
            if placed >= int(town[1]):
                break
            var p := around + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(town[2])
            var inland := -region.distance(p)
            # Houses stand along the harbour, then climb the slope behind it.
            if inland < 5.0 or inland > 70.0 + float(town[2]) * 0.2:
                continue
            # Behind the houses of the quay, and clear of the bell tower.
            if not quayside.is_empty() and inland < QUAY_IN + 12.0:
                continue
            if p.distance_to(tower) < 9.0:
                continue
            var size := Vector3(
                rng.randf_range(4, 7), rng.randf_range(4, 6.5), rng.randf_range(4, 6)
            )
            var ground := height_at(p)
            var yaw := rng.randf() * TAU
            colours.append(walls[rng.randi_range(0, walls.size() - 1)])
            placed += 1
            if house != null:
                # Facing the sea, more or less, as the houses of a harbour do.
                var out := region.away_from_coast(p)
                yaw = atan2(out.x, -out.y) + rng.randf_range(-0.35, 0.35)
                var scale := Vector3.ONE * rng.randf_range(0.9, 1.1)
                var kind := hillside[rng.randi_range(0, hillside.size() - 1)]
                (by_kind[kind][0] as Array[Transform3D]).append(
                    Transform3D(
                        Basis(Vector3.UP, yaw).scaled_local(scale), Vector3(p.x, ground - 1.0, -p.y)
                    )
                )
                (by_kind[kind][1] as Array[Color]).append(colours.pop_back())
                continue
            var basis := Basis(Vector3.UP, yaw)
            houses.append(
                Transform3D(
                    basis.scaled_local(size), Vector3(p.x, ground + size.y * 0.5 - 1.0, -p.y)
                )
            )
            roofs.append(
                Transform3D(
                    basis.scaled_local(Vector3(size.x * 1.08, size.y * 0.35, size.z * 1.08)),
                    Vector3(p.x, ground + size.y - 1.0 + size.y * 0.17, -p.y)
                )
            )
    if house != null:
        for k in kinds.size():
            var made := kinds[k].surface_get_material(0) as BaseMaterial3D
            var stone := (
                made.duplicate() as BaseMaterial3D if made != null else StandardMaterial3D.new()
            )
            stone.vertex_color_use_as_albedo = true
            var view := _multimesh(kinds[k], by_kind[k][0], by_kind[k][1])
            view.material_override = stone
            add_child(view)
        return
    var wall := BoxMesh.new()
    var wall_material := StandardMaterial3D.new()
    wall_material.vertex_color_use_as_albedo = true
    wall_material.roughness = 0.9
    wall.material = wall_material
    var roof := PrismMesh.new()
    var roof_material := StandardMaterial3D.new()
    roof_material.albedo_color = Color(0.78, 0.36, 0.2)
    roof_material.roughness = 0.8
    roof.material = roof_material
    add_child(_multimesh(wall, houses, colours))
    add_child(_multimesh(roof, roofs, []))


## The piers, where the rules lay them: the model's land end (-X) at the root,
## its length out to sea, the deck DECK_UP above the water.
func _build_piers() -> void:
    for pier in region.piers:
        var made: Array = PIERS[pier["kind"]]
        var path := "%s/%s.glb" % [Models.DIRECTORY, made[0]]
        if not ResourceLoader.exists(path):
            continue
        var model: Node3D = (load(path) as PackedScene).instantiate()
        var deck := float(made[1])
        var stretch := clampf((DECK_UP + PIER_DOWN) / deck, 1.0, PIER_STRETCH)
        var length := float(Region.PIER_KINDS[pier["kind"]][0])
        var out: Vector2 = pier["out"]
        var middle: Vector2 = pier["root"] + out * length * 0.5
        model.basis = Basis(Vector3.UP, atan2(out.y, out.x)).scaled_local(
            Vector3(1.0, stretch, 1.0)
        )
        model.position = Vector3(middle.x, DECK_UP - deck * stretch, -middle.y)
        add_child(model)


## The lighthouses (LIGHTHOUSES): in the middle of an islet, or on the coast
## of an island, facing the sea.
func _build_lighthouses() -> void:
    for entry: Array in LIGHTHOUSES:
        var path := "%s/%s.glb" % [Models.DIRECTORY, entry[0]]
        if not ResourceLoader.exists(path):
            continue
        var near: Vector2 = entry[1]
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
        add_child(model)
        lighthouses.append(at)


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


## The houses of the harbour of a town at `around`, side by side along its
## coast within `reach`, facing the sea: each of `quayside` (of `kinds`), at
## random, as wide as it is made. They go into `by_kind`.
func _build_quay(
    around: Vector2,
    reach: float,
    kinds: Array[Mesh],
    quayside: Array[int],
    by_kind: Array[Array],
    rng: RandomNumberGenerator
) -> void:
    # The coast within reach every half metre, in runs along it.
    var runs: Array[PackedVector2Array] = []
    for ring in region.islands:
        var run := PackedVector2Array()
        for i in ring.size():
            var p := ring[i]
            var q := ring[(i + 1) % ring.size()]
            var pieces := maxi(1, ceili(p.distance_to(q) / 0.5))
            for k in pieces:
                var at := p.lerp(q, float(k) / pieces)
                if at.distance_to(around) <= reach:
                    run.append(at)
                elif run.size() > 0:
                    runs.append(run)
                    run = PackedVector2Array()
        if run.size() > 0:
            runs.append(run)
    for run in runs:
        var i := 0
        while true:
            var kind := quayside[rng.randi_range(0, quayside.size() - 1)]
            var wide := kinds[kind].get_aabb().size.x
            var j := i + ceili((wide + QUAY_GAP) / 0.5)
            if j >= run.size():
                break
            var middle := run[(i + j) / 2]
            # Square to the line of the quay, not to each bend of the coast.
            var along := (run[j] - run[i]).normalized()
            var out := Vector2(along.y, -along.x)
            if out.dot(region.away_from_coast(middle)) < 0.0:
                out = -out
            var p := middle - out * QUAY_IN
            i = j
            if region.distance(p) > -QUAY_IN * 0.5:
                continue
            (by_kind[kind][0] as Array[Transform3D]).append(
                Transform3D(
                    Basis(Vector3.UP, atan2(out.x, -out.y)), Vector3(p.x, height_at(p) - 0.8, -p.y)
                )
            )
            (by_kind[kind][1] as Array[Color]).append(Color(1, 1, 1))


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
