class_name BirdShadows
extends MultiMeshInstance3D

## The shadows of the birds on the water (bird_shadow.gdshader): one quad
## for each bird in the air, given every frame by the scene (where it is,
## where it heads, how wide its wings), cast by the shader along the sun.

const MOST := 48

var _shown := 0


func _init() -> void:
    var mesh := PlaneMesh.new()
    mesh.size = Vector2.ONE
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = mesh
    multimesh.instance_count = MOST
    multimesh.visible_instance_count = 0
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/sea/view/bird_shadow.gdshader")
    material.render_priority = 2
    material_override = material
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # The shadows move away from their birds in the shader, past any box.
    extra_cull_margin = 16384.0


## Begin the birds of a frame.
func clear() -> void:
    _shown = 0


## A bird at `at` (the world), heading `yaw` (about y, as the views turn),
## its wings `span` metres wide.
func add(at: Vector3, yaw: float, span: float) -> void:
    if _shown >= MOST:
        return
    var basis := Basis(Vector3.UP, yaw).scaled(Vector3(span, 1.0, span * 0.55))
    multimesh.set_instance_transform(_shown, Transform3D(basis, at))
    _shown += 1


## End the birds of a frame.
func show_them() -> void:
    multimesh.visible_instance_count = _shown
