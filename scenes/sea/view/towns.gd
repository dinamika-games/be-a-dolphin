class_name Towns
extends Node3D

## The towns of the region as OpenStreetMap has them (Islands builds them):
## data/regions/<region>/towns.json, made by dev/map/make_towns.py, says where
## each landmark (assets/models/landmarks/: the real churches and towers) and
## each house of the kit (assets/models/towns/) stands. The houses of a model
## in a town are one multimesh, each house painted in its own colour over the
## plaster of its atlas (house.gdshader, the model's *_plaster_mask.png), the
## detail of the walls and the roofs from the textures of DETAILS.

const HOUSE_SHADER := preload("res://scenes/sea/view/house.gdshader")
const LANDMARKS := "res://assets/models/landmarks"
const HOUSES := "res://assets/models/towns"
## A house stands on the lowest ground under its corners, its walls this far
## down into it (the models' walls reach 0.5 m below their floor).
const SINK := 0.35
## A house is left out if a corner is this near the coast (metres; the plan
## keeps them farther, this is for a coast changed since).
const COAST_ROOM := 2.0
## The towns are drawn this far (see Islands.DRAWN_TO).
const DRAWN_TO := 950.0
## The houses are drawn in cells this wide (metres; _draw).
const CELL := 100.0
## The textures of the detail (assets/textures/towns/): for each, the parameter
## of house.gdshader, the texture made for it (seamless, photographic: see
## CONTRIBUTING.md) if there is one, the one cut from the older models
## otherwise, and how many metres of a wall or a roof each covers.
const DETAILS := [
    ["plaster", "plaster_albedo.png", "plaster_kit.jpg", Vector2(2.0, 2.0), Vector2(2.5, 2.5)],
    ["stone", "limestone_albedo.png", "limestone_kit.jpg", Vector2(2.0, 2.0), Vector2(2.2, 2.2)],
    ["roof", "roof_tiles_albedo.png", "roof_tiles_kit.jpg", Vector2(2.0, 2.0), Vector2(5.2, 2.3)],
]
const DETAIL_FOLDER := "res://assets/textures/towns"
## The models whose box is not the shape of their walls (L-shaped, in rows,
## built onto others), which get no quoins (house.gdshader).
const NOT_BOXES := ["corner", "pair", "row", "attached", "stair", "shed"]
## The models whose atlas is painted as it is, not the grid of swatches of
## Lošinj's (house.gdshader, `swatches`): the kits of Istria, Dalmatia and
## Korčula and their landmarks.
const PAINTED := ["istrian_", "dalmatian_", "korcula_"]
## The map of the towns seen from above (ground_map): metres a pixel, the
## room left around the houses of a town (metres), how wide the atlas of the
## towns may grow (pixels), and the height that fills its green channel.
const MAP_METRE := 1.0
const MAP_ROOM := 24.0
const MAP_WIDTH := 2048
const MAP_HEIGHT := 16.0
## The map's mipmaps are blocks of 2^MAP_LODS pixels at most; each town starts
## on such a block, so that no town bleeds into the next one.
const MAP_LODS := 4
## Most towns the shaders look up (land.gdshader, house.gdshader).
const MAP_TOWNS := 8
## The height of the ground is kept this far around each house (metres), for
## house.gdshader to know where its walls meet the ground.
const GROUND_ROOM := 3.0

## The parameters of the detail, shared by every material (see DETAILS).
static var _details := {}

## Where the trees must not grow: [point, radius] (rules metres).
var clear: Array[Array] = []
## Each town: [its middle, how far it reaches] (rules metres), as built.
var reaches: Dictionary = {}
## The towns with a landmark of their own.
var with_landmarks: Dictionary = {}

var _islands: Islands
## The merged mesh of each model, by its file.
var _meshes := {}
## The footprints of each town, for the map: [where, its basis, its box].
var _footprints := {}
## The map of the towns (ground_map), once made.
var _map := {}
## The material of each model of the houses, shared by its cells.
var _house_materials := {}
## The materials of the houses and the landmarks, which get the map.
var _materials: Array[ShaderMaterial] = []


## The plan of the towns of a region, or an empty one.
static func plan_of(region_id: String) -> Dictionary:
    var path := "res://data/regions/%s/towns.json" % region_id
    if not FileAccess.file_exists(path):
        return {}
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    return (parsed as Dictionary).get("towns", {}) if parsed is Dictionary else {}


func build(islands: Islands) -> void:
    _islands = islands
    var towns := plan_of(islands.region.id)
    for town: String in towns:
        var plan: Dictionary = towns[town]
        var spots: Array[Vector2] = []
        for landmark: Dictionary in plan.get("landmarks", []):
            var at := _build_landmark(landmark)
            if at != Vector2.INF:
                spots.append(at)
                with_landmarks[town] = true
                var mesh := _mesh(LANDMARKS, str(landmark["model"]))
                _add_footprint(
                    town, Vector2(at.x, -at.y), Basis(Vector3.UP, float(landmark["yaw"])), mesh
                )
        var by_model := {}
        for house: Dictionary in plan.get("houses", []):
            var model := str(house["model"])
            if not by_model.has(model):
                by_model[model] = [[] as Array[Transform3D], [] as Array[Color]]
            var placed := _place_house(house)
            if placed.is_empty():
                continue
            (by_model[model][0] as Array[Transform3D]).append(placed[0])
            (by_model[model][1] as Array[Color]).append(placed[1])
            var placed_at: Transform3D = placed[0]
            _add_footprint(
                town,
                Vector2(placed_at.origin.x, placed_at.origin.z),
                placed_at.basis,
                _mesh(HOUSES, model)
            )
            spots.append(Vector2(float(house["x"]), float(house["y"])))
        for model: String in by_model:
            _draw(model, by_model[model][0], by_model[model][1])
        _reach(town, spots)
    ground_map()
    for material in _materials:
        apply_map(material)


## A house or a landmark on the map of the towns, at a point of the world's
## plane (x, z).
func _add_footprint(town: String, at: Vector2, basis: Basis, mesh: Mesh) -> void:
    if not _footprints.has(town):
        _footprints[town] = []
    (_footprints[town] as Array).append([at, basis, mesh.get_aabb()])


## The map of the towns seen from above, for the shaders that darken and dirty
## the ground around the houses (land.gdshader) and the foot of their walls
## (house.gdshader): one atlas, each town in its own rectangle, red where a
## house stands and green as tall as it is (of MAP_HEIGHT). Its mipmaps are
## the blur: the shaders read it a few levels down. A second map of the same
## atlas has the height of the ground around the houses. Returns {"texture",
## "ground", "rects"
## (the world's x, z of each rectangle: min x, min z, max x, max z), "uvs"
## (where each is in the atlas: offset, size)}; the towns past MAP_TOWNS are
## left out, the largest kept.
func ground_map() -> Dictionary:
    if not _map.is_empty():
        return _map
    var block := 1 << MAP_LODS
    var towns: Array = _footprints.keys()
    towns.sort_custom(
        func(a: String, b: String) -> bool: return _footprints[a].size() > _footprints[b].size()
    )
    towns = towns.slice(0, MAP_TOWNS)
    # Each town's rectangle in the world, in whole blocks of pixels.
    var boxes: Array[Rect2] = []
    for town: String in towns:
        var box := Rect2()
        var first := true
        for footprint: Array in _footprints[town]:
            for corner in _plan_corners(footprint):
                if first:
                    box = Rect2(corner, Vector2.ZERO)
                    first = false
                else:
                    box = box.expand(corner)
        box = box.grow(MAP_ROOM)
        var pixels := (box.size / MAP_METRE / block).ceil() * block
        boxes.append(Rect2(box.position, pixels * MAP_METRE))
    # Shelves: the tallest first, left to right, a new shelf when one is full.
    var order := range(towns.size())
    order.sort_custom(func(a: int, b: int) -> bool: return boxes[a].size.y > boxes[b].size.y)
    var places: Array[Vector2i] = []
    places.resize(towns.size())
    var x := 0
    var y := 0
    var shelf := 0
    var width := 0
    for k: int in order:
        var pixels := Vector2i(boxes[k].size / MAP_METRE)
        if x > 0 and x + pixels.x > MAP_WIDTH:
            x = 0
            y += shelf
            shelf = 0
        places[k] = Vector2i(x, y)
        x += pixels.x
        shelf = maxi(shelf, pixels.y)
        width = maxi(width, x)
    var size := Vector2i(width, y + shelf)
    if towns.is_empty():
        size = Vector2i(block, block)
    var data := PackedByteArray()
    data.resize(size.x * size.y * 2)
    var ground := Image.create(size.x, size.y, false, Image.FORMAT_RH)
    var rects := PackedVector4Array()
    var uvs := PackedVector4Array()
    for k in towns.size():
        var box := boxes[k]
        var place := places[k]
        for footprint: Array in _footprints[towns[k]]:
            _stamp(data, size, footprint, box.position, place)
            _stamp_ground(ground, footprint, box.position, place)
        rects.append(Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
        uvs.append(
            Vector4(
                float(place.x) / size.x,
                float(place.y) / size.y,
                box.size.x / MAP_METRE / size.x,
                box.size.y / MAP_METRE / size.y
            )
        )
    var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RG8, data)
    image.generate_mipmaps()
    _map = {
        "texture": ImageTexture.create_from_image(image),
        "ground": ImageTexture.create_from_image(ground),
        "rects": rects,
        "uvs": uvs,
    }
    return _map


## The corners of a footprint on the world's plane (x, z).
static func _plan_corners(footprint: Array) -> Array[Vector2]:
    var at: Vector2 = footprint[0]
    var basis: Basis = footprint[1]
    var box: AABB = footprint[2]
    var corners: Array[Vector2] = []
    for cx: float in [box.position.x, box.end.x]:
        for cz: float in [box.position.z, box.end.z]:
            var turned := basis * Vector3(cx, 0.0, cz)
            corners.append(at + Vector2(turned.x, turned.z))
    return corners


## A footprint drawn into the map: each pixel whose middle is inside it.
static func _stamp(
    data: PackedByteArray, size: Vector2i, footprint: Array, origin: Vector2, place: Vector2i
) -> void:
    var at: Vector2 = footprint[0]
    var basis: Basis = footprint[1]
    var box: AABB = footprint[2]
    var inverse := basis.inverse()
    var height := int(clampf(box.end.y / MAP_HEIGHT, 0.0, 1.0) * 255.0)
    var low := Vector2.INF
    var high := -Vector2.INF
    for corner in _plan_corners(footprint):
        low = low.min(corner)
        high = high.max(corner)
    var from := ((low - origin) / MAP_METRE).floor()
    var to := ((high - origin) / MAP_METRE).ceil()
    for py in range(int(from.y), int(to.y)):
        for px in range(int(from.x), int(to.x)):
            var world := origin + (Vector2(px, py) + Vector2(0.5, 0.5)) * MAP_METRE
            var local := inverse * Vector3(world.x - at.x, 0.0, world.y - at.y)
            if (
                local.x < box.position.x
                or local.x > box.end.x
                or local.z < box.position.z
                or local.z > box.end.z
            ):
                continue
            var index := ((place.y + py) * size.x + place.x + px) * 2
            data[index] = 255
            data[index + 1] = maxi(data[index + 1], height)


## The height of the ground around a footprint drawn into the map of the
## ground (world metres).
func _stamp_ground(ground: Image, footprint: Array, origin: Vector2, place: Vector2i) -> void:
    var low := Vector2.INF
    var high := -Vector2.INF
    for corner in _plan_corners(footprint):
        low = low.min(corner)
        high = high.max(corner)
    var from := ((low - origin) / MAP_METRE - Vector2.ONE * GROUND_ROOM / MAP_METRE).floor()
    var to := ((high - origin) / MAP_METRE + Vector2.ONE * GROUND_ROOM / MAP_METRE).ceil()
    for py in range(int(from.y), int(to.y)):
        for px in range(int(from.x), int(to.x)):
            var world := origin + (Vector2(px, py) + Vector2(0.5, 0.5)) * MAP_METRE
            var height := _islands.height_at(Vector2(world.x, -world.y))
            ground.set_pixel(place.x + px, place.y + py, Color(height, 0.0, 0.0))


## The map of the towns given to a material whose shader reads it (see
## land.gdshader for the parameters).
func apply_map(material: ShaderMaterial) -> void:
    var map := ground_map()
    var rects: PackedVector4Array = map["rects"]
    var uvs: PackedVector4Array = map["uvs"]
    var padded_rects: Array[Vector4] = []
    var padded_uvs: Array[Vector4] = []
    for k in MAP_TOWNS:
        padded_rects.append(rects[k] if k < rects.size() else Vector4(1e9, 1e9, -1e9, -1e9))
        padded_uvs.append(uvs[k] if k < uvs.size() else Vector4.ZERO)
    material.set_shader_parameter("town_map", map["texture"])
    material.set_shader_parameter("town_ground", map["ground"])
    material.set_shader_parameter("town_count", rects.size())
    material.set_shader_parameter("town_rect", padded_rects)
    material.set_shader_parameter("town_uv", padded_uvs)


## Only how far each town reaches (`reaches`), as `build` finds it, nothing built.
func measure(islands: Islands) -> void:
    _islands = islands
    var towns := plan_of(islands.region.id)
    for town: String in towns:
        var plan: Dictionary = towns[town]
        var spots: Array[Vector2] = []
        for landmark: Dictionary in plan.get("landmarks", []):
            if _mesh(LANDMARKS, str(landmark["model"])) != null:
                spots.append(Vector2(float(landmark["x"]), float(landmark["y"])))
        for house: Dictionary in plan.get("houses", []):
            if _stands(house):
                spots.append(Vector2(float(house["x"]), float(house["y"])))
        _reach(town, spots)


## The town reaches around the middle of the `spots` of its buildings.
func _reach(town: String, spots: Array[Vector2]) -> void:
    if spots.is_empty():
        return
    var middle := Vector2.ZERO
    for spot in spots:
        middle += spot
    middle /= spots.size()
    var reach := 0.0
    for spot in spots:
        reach = maxf(reach, middle.distance_to(spot))
    reaches[town] = [middle, reach + 10.0]


## A landmark of the plan, standing where it says; where it stands, or
## Vector2.INF if its model is missing.
func _build_landmark(landmark: Dictionary) -> Vector2:
    var model := str(landmark["model"])
    var mesh := _mesh(LANDMARKS, model)
    if mesh == null:
        return Vector2.INF
    var at := Vector2(float(landmark["x"]), float(landmark["y"]))
    var yaw := float(landmark["yaw"])
    var basis := Basis(Vector3.UP, yaw)
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = _material(model, mesh)
    # The churches and the towers are no boxes.
    (instance.material_override as ShaderMaterial).set_shader_parameter("quoined", 0.0)
    _materials.append(instance.material_override)
    instance.transform = Transform3D(basis, Vector3(at.x, _ground(mesh, basis, at), -at.y))
    instance.visibility_range_end = DRAWN_TO
    add_child(instance)
    var box := mesh.get_aabb()
    clear.append([at, maxf(box.size.x, box.size.z) * 0.6 + 2.0])
    return at


## A house of the plan: [its transform, its colour], or [] if it would stand
## in the sea or its model is missing.
func _place_house(house: Dictionary) -> Array:
    if not _stands(house):
        return []
    var mesh := _mesh(HOUSES, str(house["model"]))
    var at := Vector2(float(house["x"]), float(house["y"]))
    var basis := _basis_of(house)
    var colour := Color.from_string(str(house.get("colour", "#ffffff")), Color.WHITE)
    colour = colour.srgb_to_linear()
    colour.a = 1.0
    var box := mesh.get_aabb()
    clear.append([at, maxf(box.size.x, box.size.z) * 0.6 + 1.0])
    return [Transform3D(basis, Vector3(at.x, _ground(mesh, basis, at), -at.y)), colour]


static func _basis_of(house: Dictionary) -> Basis:
    return Basis(Vector3.UP, float(house["yaw"])).scaled_local(
        Vector3(float(house.get("scale", 1.0)), 1.0, 1.0)
    )


## Whether a house of the plan has its model and stands on the land.
func _stands(house: Dictionary) -> bool:
    var mesh := _mesh(HOUSES, str(house["model"]))
    if mesh == null:
        return false
    var at := Vector2(float(house["x"]), float(house["y"]))
    for corner in _corners(mesh, _basis_of(house), at):
        if _islands.region.coast_distance(corner) > -COAST_ROOM:
            return false
    return true


## The corners of a mesh's footprint, turned and placed (rules metres).
static func _corners(mesh: Mesh, basis: Basis, at: Vector2) -> Array[Vector2]:
    var box := mesh.get_aabb()
    var corners: Array[Vector2] = []
    for x: float in [box.position.x, box.end.x]:
        for z: float in [box.position.z, box.end.z]:
            var turned := basis * Vector3(x, 0.0, z)
            corners.append(at + Vector2(turned.x, -turned.z))
    return corners


## The height to stand a model on: the lowest ground under its footprint.
func _ground(mesh: Mesh, basis: Basis, at: Vector2) -> float:
    var low := _islands.height_at(at)
    for corner in _corners(mesh, basis, at):
        low = minf(low, _islands.height_at(corner))
    return low - SINK


## The houses of a model, one multimesh to each CELL of the town: the
## renderer picks one level of detail for a whole multimesh, by its nearest
## point, so one multimesh to a town would draw every house in full.
func _draw(model: String, transforms: Array[Transform3D], colours: Array[Color]) -> void:
    var cells := {}
    for k in transforms.size():
        var at := transforms[k].origin
        var cell := Vector2i(floori(at.x / CELL), floori(at.z / CELL))
        if not cells.has(cell):
            cells[cell] = [[] as Array[Transform3D], [] as Array[Color]]
        (cells[cell][0] as Array[Transform3D]).append(transforms[k])
        (cells[cell][1] as Array[Color]).append(colours[k])
    for cell: Vector2i in cells:
        _draw_cell(model, cells[cell][0], cells[cell][1])


func _draw_cell(model: String, transforms: Array[Transform3D], colours: Array[Color]) -> void:
    if transforms.is_empty():
        return
    var mesh := _mesh(HOUSES, model)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_colors = true
    multimesh.mesh = mesh
    multimesh.instance_count = transforms.size()
    for k in transforms.size():
        multimesh.set_instance_transform(k, transforms[k])
        multimesh.set_instance_color(k, colours[k])
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.visibility_range_end = DRAWN_TO
    # The houses stand back from the water, mostly beyond the reach of the
    # shadows (Sea: 35 m around Mira); their shadows cost the weak card 1.6 ms.
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if not _house_materials.has(model):
        _house_materials[model] = _material(model, mesh)
        _materials.append(_house_materials[model])
    view.material_override = _house_materials[model]
    add_child(view)


## The material of a model: its atlas, and the mask of its plaster if it has one.
static func _material(model: String, mesh: Mesh) -> ShaderMaterial:
    var made := mesh.surface_get_material(0) as BaseMaterial3D
    var material := ShaderMaterial.new()
    material.shader = HOUSE_SHADER
    if made != null:
        material.set_shader_parameter("atlas", made.albedo_texture)
    var mask := "%s/%s_plaster_mask.png" % [HOUSES, model]
    if ResourceLoader.exists(mask):
        material.set_shader_parameter("plaster", load(mask))
    if PAINTED.any(func(kit: String) -> bool: return model.begins_with(kit)):
        material.set_shader_parameter("swatches", false)
    var box := mesh.get_aabb()
    material.set_shader_parameter("low", box.position)
    material.set_shader_parameter("high", box.end)
    material.set_shader_parameter("eave", _eave(mesh))
    # Quoins go up the corners of the box: only where the box is the house.
    if NOT_BOXES.any(func(part: String) -> bool: return part in model):
        material.set_shader_parameter("quoined", 0.0)
    if _details.is_empty():
        _details = _load_details()
    for parameter: String in _details:
        material.set_shader_parameter(parameter, _details[parameter])
    return material


## How high the roof of a model comes down (its own metres): the lowest
## corner of the roof's swatch in the atlas (house.gdshader: kind 10), or far
## above the model if it has no roof.
static func _eave(mesh: Mesh) -> float:
    var arrays := mesh.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
    var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
    if indices.is_empty():
        indices = PackedInt32Array(range(vertices.size()))
    var low := INF
    # By the middle of each triangle: its corners may lie on the edge of the
    # swatch, shared with the next one.
    for k in range(0, indices.size() - 2, 3):
        var a := indices[k]
        var b := indices[k + 1]
        var c := indices[k + 2]
        var uv := (uvs[a] + uvs[b] + uvs[c]) / 3.0
        if uv.x > 0.0 and uv.x < 0.2 and uv.y > 0.4 and uv.y < 0.6:
            low = minf(low, minf(vertices[a].y, minf(vertices[b].y, vertices[c].y)))
    return low if low < INF else mesh.get_aabb().end.y + 100.0


## The textures of the detail, their mean colours and sizes (see DETAILS).
static func _load_details() -> Dictionary:
    var found := {}
    for detail: Array in DETAILS:
        var made := "%s/%s" % [DETAIL_FOLDER, detail[1]]
        var size: Vector2 = detail[3]
        if not ResourceLoader.exists(made):
            made = "%s/%s" % [DETAIL_FOLDER, detail[2]]
            size = detail[4]
        if not ResourceLoader.exists(made):
            continue
        var texture: Texture2D = load(made)
        found["%s_detail" % detail[0]] = texture
        found["%s_size" % detail[0]] = size
        found["%s_mean" % detail[0]] = _mean(texture)
    return found


## The mean colour of a texture (in linear light, as the shader sees it).
static func _mean(texture: Texture2D) -> Vector3:
    var image := texture.get_image()
    if image.is_compressed():
        image.decompress()
    image.resize(4, 4, Image.INTERPOLATE_BILINEAR)
    var sum := Color(0, 0, 0)
    for y: int in 4:
        for x: int in 4:
            var pixel := image.get_pixel(x, y).srgb_to_linear()
            sum = Color(sum.r + pixel.r, sum.g + pixel.g, sum.b + pixel.b)
    return Vector3(sum.r, sum.g, sum.b) / 16.0


## The parts of a model merged into one mesh (they share one material), or
## null if there is no such model.
func _mesh(folder: String, model: String) -> ArrayMesh:
    if _meshes.has(model):
        return _meshes[model]
    var path := "%s/%s.glb" % [folder, model]
    var mesh: ArrayMesh = null
    if ResourceLoader.exists(path):
        var scene: Node3D = (load(path) as PackedScene).instantiate()
        var tool := SurfaceTool.new()
        var material: Material = null
        for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
            var to_root := Transform3D.IDENTITY
            var node: Node = part
            while node != scene:
                to_root = (node as Node3D).transform * to_root
                node = node.get_parent()
            for surface in part.mesh.get_surface_count():
                tool.append_from(part.mesh, surface, to_root)
                if material == null:
                    material = part.mesh.surface_get_material(surface)
        mesh = Models.with_lods(tool.commit_to_arrays(), material)
        scene.free()
    _meshes[model] = mesh
    LoadingCover.settle()
    return mesh
