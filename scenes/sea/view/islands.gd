class_name Islands
extends Node3D

## The islands of a region in 3D (DESIGN.md, section 15), built from their
## coasts when the sea opens: the land rising from the coast (a triangulation
## of the coast and of points inland, lifted by the distance from the sea),
## a skirt of stone down into the water, the pines and the maquis, and the
## stone houses of the towns with their orange roofs.
##
## The 3D world: x to the east, y up, z to the south (z = -y of the rules).

const LAND_SHADER := preload("res://scenes/sea/view/land.gdshader")
## Inland points of the triangulation, this far apart (metres).
const SPACING := 26.0
## The skirt of the coast reaches this deep into the sea.
const SKIRT := 3.0
## Trees: one per this many square metres of land, and in chunks this big.
const TREE_AREA := 260.0
const CHUNK := 400.0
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

var region: Region = null

var _noise := FastNoiseLite.new()


func build(of: Region) -> void:
    region = of
    _noise.seed = 7
    _noise.frequency = 0.004
    var material := ShaderMaterial.new()
    material.shader = LAND_SHADER
    for ring in region.islands:
        var mesh := _island_mesh(ring)
        if mesh == null:
            continue
        # In tiles, so that only the tiles in view and in reach are drawn.
        for tile in _tiles(mesh):
            var instance := MeshInstance3D.new()
            instance.mesh = tile
            instance.material_override = material
            # The land would be drawn again into the shadows every frame; its
            # trees and houses cast them instead.
            instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            # Past the fog, nothing of it is seen.
            instance.visibility_range_end = DRAWN_TO
            add_child(instance)
    _plant_trees()
    _build_towns()


## The height of the land at a point (metres above the sea).
func height_at(point: Vector2) -> float:
    var inland := -region.distance(point)
    var hills := 0.5 + 0.5 * _noise.get_noise_2d(point.x, point.y)
    var rise := clampf(inland, 0.0, 600.0) * (0.06 + 0.12 * hills)
    var cliff := 1.2 + 5.0 * maxf(0.0, _noise.get_noise_2d(point.x * 3.0, point.y * 3.0))
    return cliff + rise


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


func _island_mesh(ring: PackedVector2Array) -> ArrayMesh:
    var points := PackedVector2Array(ring)
    var coast_count := ring.size()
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
        triangles = Geometry2D.triangulate_polygon(ring)
        points = ring
    if triangles.is_empty():
        return null

    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    var heights := PackedFloat32Array()
    heights.resize(points.size())
    for k in points.size():
        heights[k] = height_at(points[k]) if k >= coast_count else _coast_height(points[k])
    for t in range(0, triangles.size(), 3):
        var a := triangles[t]
        var b := triangles[t + 1]
        var c := triangles[t + 2]
        var middle := (points[a] + points[b] + points[c]) / 3.0
        # Keep the triangles on land: the middle and the middles of the edges.
        if not (
            region.is_land(middle)
            and region.is_land((points[a] + points[b]) * 0.5)
            and region.is_land((points[b] + points[c]) * 0.5)
            and region.is_land((points[c] + points[a]) * 0.5)
        ):
            continue
        var corners: Array[Vector3] = []
        var tints: Array[Color] = []
        for k: int in [a, b, c]:
            var p := points[k]
            var green := clampf(-region.distance(p) / 60.0, 0.0, 1.0)
            tints.append(Color(1.0 if k < coast_count else 0.0, green, 0.0))
            corners.append(Vector3(p.x, heights[k], -p.y))
        _add(tool, corners, tints, Vector3.UP)
    # The skirt of stone from the coast down into the sea.
    for i in coast_count:
        var p := ring[i]
        var q := ring[(i + 1) % coast_count]
        var top_p := Vector3(p.x, heights[i], -p.y)
        var top_q := Vector3(q.x, heights[(i + 1) % coast_count], -q.y)
        # The skirt slopes out under the water, like the rocks of a real coast.
        var out := Vector2(q.y - p.y, p.x - q.x).normalized() * SKIRT * 0.5
        var low_p := Vector3(p.x + out.x, -SKIRT, -(p.y + out.y))
        var low_q := Vector3(q.x + out.x, -SKIRT, -(q.y + out.y))
        # Outwards is to the right of the coast (the land is on its left).
        var outwards := Vector3(q.y - p.y, 0.0, q.x - p.x).normalized()
        var rock: Array[Color] = [Color(1, 0, 0), Color(1, 0, 0), Color(1, 0, 0)]
        _add(tool, [top_p, low_p, low_q] as Array[Vector3], rock, outwards)
        _add(tool, [top_p, low_q, top_q] as Array[Vector3], rock, outwards)
    tool.generate_normals()
    return tool.commit()


## Add a triangle facing `facing` (Godot's front faces wind clockwise).
func _add(tool: SurfaceTool, corners: Array[Vector3], tints: Array[Color], facing: Vector3) -> void:
    var order := [0, 1, 2]
    if (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(facing) > 0.0:
        order = [0, 2, 1]
    for k: int in order:
        tool.set_color(tints[k])
        tool.add_vertex(corners[k])


func _coast_height(point: Vector2) -> float:
    return 1.0 + 4.0 * maxf(0.0, _noise.get_noise_2d(point.x * 3.0, point.y * 3.0))


## The pines and the maquis, as cones, in chunks that hide in the distance.
func _plant_trees() -> void:
    var cone := CylinderMesh.new()
    cone.top_radius = 0.0
    cone.bottom_radius = 1.0
    cone.height = 1.0
    cone.radial_segments = 6
    cone.rings = 1
    cone.cap_bottom = false
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 1.0
    cone.material = material
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    var chunks: Dictionary = {}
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
            if inland < 6.0 or _noise.get_noise_2d(p.x * 2.0, p.y * 2.0) < -0.15:
                continue
            var key := Vector2i(floori(p.x / CHUNK), floori(p.y / CHUNK))
            if not chunks.has(key):
                chunks[key] = []
            (chunks[key] as Array).append(p)
    for key: Vector2i in chunks:
        var spots: Array = chunks[key]
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_colors = true
        multimesh.mesh = cone
        multimesh.instance_count = spots.size()
        for k in spots.size():
            var p: Vector2 = spots[k]
            var size := rng.randf_range(2.5, 6.0)
            var tall := size * rng.randf_range(1.3, 2.4)
            var basis := Basis.from_scale(Vector3(size, tall, size))
            multimesh.set_instance_transform(
                k, Transform3D(basis, Vector3(p.x, height_at(p) + tall * 0.45, -p.y))
            )
            var shade := rng.randf_range(-0.05, 0.05)
            multimesh.set_instance_color(k, Color(0.16 + shade, 0.3 + shade * 2.0, 0.14 + shade))
        var instance := MultiMeshInstance3D.new()
        instance.multimesh = multimesh
        instance.visibility_range_end = 700.0
        instance.visibility_range_end_margin = 200.0
        instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
        add_child(instance)


## The stone houses of the towns, pastel walls and orange roofs.
func _build_towns() -> void:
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
    var walls := [
        Color(0.95, 0.9, 0.78),
        Color(0.93, 0.8, 0.6),
        Color(0.95, 0.75, 0.7),
        Color(0.9, 0.88, 0.85),
        Color(0.97, 0.86, 0.55),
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
        var placed := 0
        for tries in int(town[1]) * 12:
            if placed >= int(town[1]):
                break
            var p := around + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * float(town[2])
            var inland := -region.distance(p)
            # Houses stand along the harbour, then climb the slope behind it.
            if inland < 5.0 or inland > 70.0 + float(town[2]) * 0.2:
                continue
            var size := Vector3(
                rng.randf_range(4, 7), rng.randf_range(4, 6.5), rng.randf_range(4, 6)
            )
            var ground := height_at(p)
            var yaw := rng.randf() * TAU
            var basis := Basis(Vector3.UP, yaw)
            houses.append(
                Transform3D(
                    basis.scaled_local(size), Vector3(p.x, ground + size.y * 0.5 - 1.0, -p.y)
                )
            )
            colours.append(walls[rng.randi_range(0, walls.size() - 1)])
            roofs.append(
                Transform3D(
                    basis.scaled_local(Vector3(size.x * 1.08, size.y * 0.35, size.z * 1.08)),
                    Vector3(p.x, ground + size.y - 1.0 + size.y * 0.17, -p.y)
                )
            )
            placed += 1
    add_child(_multimesh(wall, houses, colours))
    add_child(_multimesh(roof, roofs, []))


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
