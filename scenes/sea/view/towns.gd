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
            spots.append(Vector2(float(house["x"]), float(house["y"])))
        for model: String in by_model:
            _draw(model, by_model[model][0], by_model[model][1])
        if not spots.is_empty():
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
    instance.transform = Transform3D(basis, Vector3(at.x, _ground(mesh, basis, at), -at.y))
    instance.visibility_range_end = DRAWN_TO
    add_child(instance)
    var box := mesh.get_aabb()
    clear.append([at, maxf(box.size.x, box.size.z) * 0.6 + 2.0])
    return at


## A house of the plan: [its transform, its colour], or [] if it would stand
## in the sea or its model is missing.
func _place_house(house: Dictionary) -> Array:
    var mesh := _mesh(HOUSES, str(house["model"]))
    if mesh == null:
        return []
    var at := Vector2(float(house["x"]), float(house["y"]))
    var basis := Basis(Vector3.UP, float(house["yaw"])).scaled_local(
        Vector3(float(house.get("scale", 1.0)), 1.0, 1.0)
    )
    for corner in _corners(mesh, basis, at):
        if _islands.region.coast_distance(corner) > -COAST_ROOM:
            return []
    var colour := Color.from_string(str(house.get("colour", "#ffffff")), Color.WHITE)
    colour = colour.srgb_to_linear()
    colour.a = 1.0
    var box := mesh.get_aabb()
    clear.append([at, maxf(box.size.x, box.size.z) * 0.6 + 1.0])
    return [Transform3D(basis, Vector3(at.x, _ground(mesh, basis, at), -at.y)), colour]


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


func _draw(model: String, transforms: Array[Transform3D], colours: Array[Color]) -> void:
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
    view.material_override = _material(model, mesh)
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
    var box := mesh.get_aabb()
    material.set_shader_parameter("low", box.position)
    material.set_shader_parameter("high", box.end)
    if _details.is_empty():
        _details = _load_details()
    for parameter: String in _details:
        material.set_shader_parameter(parameter, _details[parameter])
    return material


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
        mesh = tool.commit()
        if material != null and mesh.get_surface_count() > 0:
            mesh.surface_set_material(0, material)
        scene.free()
    _meshes[model] = mesh
    return mesh
