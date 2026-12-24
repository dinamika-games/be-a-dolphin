class_name BedShadows
extends MultiMeshInstance3D

## The shadows of Mira and of what swims near her on the sea bed
## (bed_shadow.gdshader): a soft oval each, given every frame by the scene.
## Not real shadows (the shadow map is far too dear for the GPUs the game
## aims at, and does not reach through the water): enough to set the
## swimmers in the water, over the sand and the rock.

const MOST := 64

var _shown := 0


func _init() -> void:
    var mesh := PlaneMesh.new()
    mesh.size = Vector2.ONE
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = mesh
    multimesh.instance_count = MOST
    multimesh.visible_instance_count = 0
    var material := ShaderMaterial.new()
    material.shader = preload("res://scenes/sea/view/bed_shadow.gdshader")
    material.render_priority = -1
    material_override = material
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # The shadows lie on the bed, away from their swimmers, past any box.
    extra_cull_margin = 16384.0


## Begin the swimmers of a frame.
func clear() -> void:
    _shown = 0


## A swimmer at `at` (the world), heading `yaw` (about y, as the views turn),
## `length` metres long, over a bed `bed` metres high (below the sea: negative).
func add(at: Vector3, yaw: float, length: float, bed: float) -> void:
    if _shown >= MOST or at.y < bed:
        return
    var basis := Basis(Vector3.UP, yaw).scaled(Vector3(length * 0.45, 1.0, length * 1.1))
    multimesh.set_instance_transform(_shown, Transform3D(basis, at))
    multimesh.set_instance_custom_data(_shown, Color(bed, 0.0, 0.0, 0.0))
    _shown += 1


## End the swimmers of a frame.
func show_them() -> void:
    multimesh.visible_instance_count = _shown
