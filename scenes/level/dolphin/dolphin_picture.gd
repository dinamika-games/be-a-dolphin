class_name DolphinPicture
extends SubViewport

## A rigged dolphin model rendered in its own small 3D world, for the sea
## that is drawn in 2D (SeaView): the camera of this world stands where the
## camera of the sea stands, and its frustum is cut to the rectangle of the
## screen around the dolphin, so the picture lands exactly where the
## projection of the sea puts it. SeaView draws the picture in its order,
## between the things on the surface, far to near.
##
## Two models of the same rig: the close one for Mira and anyone near, the
## light one (far) for the dolphins in the distance.

## The models are this long, in their own units (the snout at -X, the flukes at +X).
const MODEL_LENGTH := 5.81
## Below this many pixels of length on the screen, the far model is used.
const FAR_BELOW := 140.0
## The rectangle around the dolphin reaches this far from its middle, in body lengths.
const REACH := 0.75

const CLOSE_SCENE := preload("res://scenes/level/dolphin/dolphin.glb")
const FAR_SCENE := preload("res://scenes/level/dolphin/dolphin_far.glb")
const SKIN_SHADER := preload("res://scenes/level/dolphin/dolphin.gdshader")

## Where to draw the picture on the screen; empty when the dolphin is out of sight.
var screen_rect := Rect2()

var _camera := Camera3D.new()
var _close: Node3D = null
var _far: Node3D = null
var _close_skeleton: Skeleton3D = null
var _far_skeleton: Skeleton3D = null
var _materials: Array[ShaderMaterial] = []


## A picture of `pixels` × `pixels`; `with_close` loads the close model too
## (the dolphins that never come near need only the far one).
func _init(pixels: int, with_close: bool) -> void:
    size = Vector2i(pixels, pixels)
    own_world_3d = true
    transparent_bg = true
    msaa_3d = Viewport.MSAA_4X
    render_target_update_mode = SubViewport.UPDATE_ALWAYS

    _camera.keep_aspect = Camera3D.KEEP_HEIGHT
    _camera.projection = Camera3D.PROJECTION_FRUSTUM
    add_child(_camera)

    # The sun high ahead, as over the sea of the game (its glitter is far ahead):
    # it glints on her wet back. A soft fill from behind us, and the sky all around.
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(50.0 - 180.0), deg_to_rad(20.0), 0.0)
    sun.light_energy = 1.25
    add_child(sun)
    var fill := DirectionalLight3D.new()
    fill.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(-30.0), 0.0)
    fill.light_energy = 0.45
    fill.light_specular = 0.0
    add_child(fill)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.78, 0.9)
    environment.ambient_light_energy = 0.55
    var world := WorldEnvironment.new()
    world.environment = environment
    add_child(world)

    _far = _load(FAR_SCENE)
    _far_skeleton = _skeleton_of(_far)
    if with_close:
        _close = _load(CLOSE_SCENE)
        _close_skeleton = _skeleton_of(_close)


## Pose the dolphin and aim the camera. `camera` is the eye of the sea (x across,
## y up, z forward, as in SeaView), `at` the middle of the dolphin, `length` her
## length in metres; `yaw` turns her to the right, `pitch` lifts her snout, `roll`
## lifts her left side, all in radians. `water_level` is the height of the
## surface at her and `water` its colour. Returns false when she is out of sight.
func show_dolphin(
    camera: Vector3,
    at: Vector3,
    length: float,
    yaw: float,
    pitch: float,
    roll: float,
    body: DolphinBody,
    water_level: float,
    water: Color
) -> bool:
    var dz := at.z - camera.z
    if dz < SeaView.NEAR:
        screen_rect = Rect2()
        return false
    var scale := SeaView.FOCAL / dz
    var middle := Vector2(
        SeaView.WIDTH * 0.5 + (at.x - camera.x) * scale, SeaView.HORIZON + (camera.y - at.y) * scale
    )
    var half := REACH * length * scale
    screen_rect = Rect2(middle - Vector2(half, half), Vector2(half, half) * 2.0)
    if not Rect2(0, 0, SeaView.WIDTH, 1080).intersects(screen_rect):
        screen_rect = Rect2()
        return false

    # The model in the world of the picture: Godot looks down -Z, the sea along +z.
    var use_far := _close == null or length * scale < FAR_BELOW
    var model := _far if use_far else _close
    var other := _close if use_far else _far
    model.visible = true
    if other != null:
        other.visible = false
    var basis := (
        Basis(Vector3.UP, -yaw)
        * Basis(Vector3.RIGHT, pitch)
        * Basis(Vector3.BACK, -roll)
        * Basis(Vector3.UP, -PI * 0.5)
    )
    model.transform = Transform3D(
        basis.scaled(Vector3.ONE * (length / MODEL_LENGTH)), Vector3(at.x, at.y, -at.z)
    )
    body.apply(_far_skeleton if use_far else _close_skeleton)
    for material in _materials:
        material.set_shader_parameter("water_level", water_level)
        material.set_shader_parameter("water_colour", water)

    # The camera of the sea, its frustum cut to the rectangle around her.
    var near := 0.5
    _camera.position = Vector3(camera.x, camera.y, -camera.z)
    _camera.set_frustum(
        screen_rect.size.y / SeaView.FOCAL * near,
        Vector2(
            (middle.x - SeaView.WIDTH * 0.5) / SeaView.FOCAL * near,
            -(middle.y - SeaView.HORIZON) / SeaView.FOCAL * near
        ),
        near,
        dz + 2.0 * length
    )
    return true


func _load(scene: PackedScene) -> Node3D:
    var model: Node3D = scene.instantiate()
    add_child(model)
    # The painted skin, veiled by the water below the surface.
    for mesh_instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        for surface in mesh_instance.mesh.get_surface_count():
            var imported := mesh_instance.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = SKIN_SHADER
            if imported != null:
                material.set_shader_parameter("albedo_texture", imported.albedo_texture)
            mesh_instance.set_surface_override_material(surface, material)
            _materials.append(material)
    return model


func _skeleton_of(model: Node3D) -> Skeleton3D:
    var found := model.find_children("*", "Skeleton3D", true, false)
    assert(found.size() == 1, "the dolphin model must have one skeleton")
    return found[0]
