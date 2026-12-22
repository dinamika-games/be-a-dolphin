class_name DolphinModel
extends Node3D

## A rigged dolphin in the sea (DESIGN.md, section 15): the model of the rig
## (the detailed one for Mira and anyone near, the light one for the distance),
## its painted skin veiled by the water below the surface, and its gait
## (DolphinBody) put on the skeleton every frame.
##
## The models lie with the snout at -X and the flukes at +X, MODEL_LENGTH long.

const MODEL_LENGTH := 5.81
const CLOSE_SCENE := preload("res://scenes/sea/dolphin/dolphin.glb")
const FAR_SCENE := preload("res://scenes/sea/dolphin/dolphin_far.glb")
const SKIN_SHADER := preload("res://scenes/sea/dolphin/dolphin.gdshader")
const POD_SHADER := preload("res://scenes/sea/dolphin/pod_dolphin.gdshader")
## How deep the middle of the body swims at the surface, in body lengths.
const AWASH := 0.06

var body := DolphinBody.new()
var length := 2.5

var _model: Node3D = null
var _skeleton: Skeleton3D = null
var _materials: Array[ShaderMaterial] = []


## A dolphin `length` metres long, the close model or the far one, with its grey;
## or, near, the body of a dolphin of the pods (`body_name`, PodLooks) with its traits.
func _init(
    metres: float = 2.5,
    close: bool = true,
    grey: Color = Color(0.42, 0.5, 0.58),
    body_name: String = "",
    traits: Dictionary = {}
) -> void:
    length = metres
    if close and body_name != "":
        _wear(body_name, traits)
        return
    _model = (CLOSE_SCENE if close else FAR_SCENE).instantiate()
    # The snout from -X to -Z, the forward of this node.
    _model.rotation = Vector3(0.0, -PI * 0.5, 0.0)
    _model.scale = Vector3.ONE * (length / MODEL_LENGTH)
    add_child(_model)
    for mesh_instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh_instance.mesh.get_surface_count():
            var imported := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = SKIN_SHADER
            if imported != null:
                material.set_shader_parameter("albedo_texture", imported.albedo_texture)
            # The grey of each dolphin: its cape and its flanks.
            material.set_shader_parameter("cape", grey.darkened(0.42))
            material.set_shader_parameter("flank", grey.lightened(0.2))
            mesh_instance.set_surface_override_material(surface, material)
            _materials.append(material)
    var found := _model.find_children("*", "Skeleton3D", true, false)
    assert(found.size() == 1, "the dolphin model must have one skeleton")
    _skeleton = found[0]


func _wear(body_name: String, traits: Dictionary) -> void:
    var scene: PackedScene = load("%s/%s.glb" % [PodLooks.DIRECTORY, body_name])
    _model = scene.instantiate()
    _model.rotation = Vector3(0.0, -PI * 0.5, 0.0)
    _model.scale = Vector3.ONE * (length / MODEL_LENGTH)
    add_child(_model)
    for mesh_instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh_instance.mesh.get_surface_count():
            var imported := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
            # The eyes keep their own dark, wet look.
            if imported == null or imported.albedo_texture == null:
                continue
            var material := ShaderMaterial.new()
            material.shader = POD_SHADER
            material.set_shader_parameter("albedo_texture", imported.albedo_texture)
            for trait_name: String in traits:
                material.set_shader_parameter(trait_name, traits[trait_name])
            mesh_instance.set_surface_override_material(surface, material)
            _materials.append(material)
    _skeleton = _model.find_children("*", "Skeleton3D", true, false)[0]


## Set a uniform of its skin (the traits of pod_dolphin.gdshader, the nicks).
func set_skin(parameter: String, value: Variant) -> void:
    for material in _materials:
        material.set_shader_parameter(parameter, value)


## The meshes of its skin (to measure the body, e.g. where its fin is).
func skin_meshes() -> Array[Mesh]:
    var result: Array[Mesh] = []
    for mesh_instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
        result.append(mesh_instance.mesh)
    return result


## Place it: `at` on the sea (x east, y north of the rules), its heading (from
## the north, clockwise), its bank (positive: to the right), its height above
## the water (in the air when leaping), its speed in metres per second.
func pose(
    at: Vector2, heading: float, bank: float, height: float, speed: float, delta: float
) -> void:
    body.lengths_per_second = speed / length
    body.turn = bank
    body.in_air = height > 0.05
    body.arch = clampf(height, 0.0, 1.0) * 0.6
    body.step(delta)
    var breath := body.surfacing()
    var y := -AWASH * length + height + breath.x * length
    position = Vector3(at.x, y, -at.y)
    # Facing the heading: the model looks along -Z of this node.
    var pitch := breath.y + (0.25 if height > 0.05 and body.arch > 0.0 else 0.0)
    rotation = Vector3(pitch, -heading, -bank * 0.45)
    body.apply(_skeleton)


func stroke() -> void:
    body.stroke(2.0, 1.2)
