extends Node3D

## The boulders of the coasts close up (CoastRocks and rock.gdshader): every
## shape, half in a calm sea, in the sun of the game, the camera slowly going
## round them. Left and Right turn faster; Esc quits.

const RADIUS := 17.0
const HEIGHT := 5.5
const TURN := 0.12

var _angle := 0.0
var _camera := Camera3D.new()


func _ready() -> void:
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.6, 0.78, 0.92)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.65, 0.75, 0.85)
    environment.ambient_light_energy = 0.55
    var world := WorldEnvironment.new()
    world.environment = environment
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(-40.0), deg_to_rad(140.0), 0.0)
    sun.light_energy = 1.15
    add_child(sun)
    var material := CoastRocks.stone_material()
    for shape in CoastRocks.SHAPES:
        var rock := MeshInstance3D.new()
        rock.mesh = CoastRocks.boulder(shape)
        rock.material_override = material
        rock.scale = Vector3(3.6, 2.6, 3.0)
        var around := TAU * shape / CoastRocks.SHAPES
        rock.position = Vector3(cos(around), 0.0, sin(around)) * 5.5 + Vector3(0, 0.15, 0)
        rock.rotation.y = shape * 1.1
        add_child(rock)
    var sea := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(200, 200)
    sea.mesh = plane
    var water := StandardMaterial3D.new()
    water.albedo_color = Color(0.1, 0.5, 0.55, 0.7)
    water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    sea.material_override = water
    add_child(sea)
    _camera.fov = 45.0
    add_child(_camera)
    _place_camera()


func _process(delta: float) -> void:
    var speed := TURN
    if Input.is_action_pressed("ui_left"):
        speed = -TURN * 5.0
    elif Input.is_action_pressed("ui_right"):
        speed = TURN * 5.0
    _angle += speed * delta
    _place_camera()


func _unhandled_input(event: InputEvent) -> void:
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()


func _place_camera() -> void:
    var at := Vector3(cos(_angle) * RADIUS, HEIGHT, sin(_angle) * RADIUS)
    _camera.look_at_from_position(at, Vector3(0, 0.3, 0))
