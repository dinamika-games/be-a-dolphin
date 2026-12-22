class_name DolphinStage
extends SubViewportContainer

## The players' dolphins shown live on the start screen: one or two (side by
## side), each wearing its body, its look and the nick in its fin
## (DolphinLook), swimming slowly on the spot and turning round, so that the
## child sees them from every side, the fin too, in the light of a summer
## morning.

## How fast they turn round (radians a second) and how fast they swim.
const TURN := 0.45
const SPEED := 2.5
## Where the camera looks from and at.
const EYE := Vector3(0.0, 1.3, 3.8)
const TARGET := Vector3(0.0, 0.0, 0.0)
## Two dolphins stand this far apart.
const APART := 1.3
## Above the water of the shader, so that no water veils them.
const DRY := 10.0

var _viewport := SubViewport.new()
var _stage := Node3D.new()
var _dolphins: Array[DolphinModel] = []
var _turn := 0.0
## Shown from the side for a moment (to show the fin), then turning on.
var _show_side := 0.0


func _init(size_in_pixels: Vector2i) -> void:
    stretch = true
    custom_minimum_size = size_in_pixels
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _viewport.size = size_in_pixels
    _viewport.own_world_3d = true
    _viewport.transparent_bg = true
    _viewport.msaa_3d = Viewport.MSAA_4X
    add_child(_viewport)
    _viewport.add_child(_stage)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.66, 0.8, 0.92)
    environment.ambient_light_energy = 0.55
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    _stage.add_child(world_environment)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.85, 0.5, 0.0)
    sun.light_energy = 1.0
    sun.light_color = Color(1.0, 0.97, 0.9)
    _stage.add_child(sun)
    var fill := DirectionalLight3D.new()
    fill.rotation = Vector3(-0.2, PI + 0.4, 0.0)
    fill.light_energy = 0.35
    fill.light_color = Color(0.7, 0.85, 1.0)
    _stage.add_child(fill)
    var camera := Camera3D.new()
    camera.fov = 34.0
    _stage.add_child(camera)
    camera.look_at_from_position(EYE + Vector3.UP * DRY, TARGET + Vector3.UP * DRY)


## Show these players' dolphins (Session players), as long as the stage
## shows; `side` turns them side on for a moment (to see the fin).
func show_players(players: Array[Dictionary], side := false) -> void:
    for dolphin in _dolphins:
        dolphin.queue_free()
    _dolphins.clear()
    for player in players:
        var dolphin := DolphinLook.model(player, Swimmer.LENGTH)
        _stage.add_child(dolphin)
        _dolphins.append(dolphin)
    if side:
        _show_side = 2.5
        _turn = PI * 0.5


## Show the same dolphins with their looks and nicks changed (no new bodies).
func restyle(players: Array[Dictionary], side := false) -> void:
    for k in mini(players.size(), _dolphins.size()):
        var look: Dictionary = players[k]["look"]
        var traits := DolphinLook.traits(look)
        for trait_name: String in traits:
            _dolphins[k].set_skin(trait_name, traits[trait_name])
        DolphinLook.cut_nick(_dolphins[k], DolphinLook.body(look), int(players[k]["nick"]))
    if side:
        _show_side = 2.5
        _turn = PI * 0.5


func _process(delta: float) -> void:
    if _show_side > 0.0:
        _show_side -= delta
    else:
        _turn += delta * TURN
    var count := _dolphins.size()
    # Two dolphins are farther: the camera sees both.
    var scale_down := 1.0 if count < 2 else 0.55
    for k in count:
        var dolphin := _dolphins[k]
        dolphin.pose(Vector2.ZERO, 0.0, 0.0, 0.0, SPEED, delta)
        var x := (k - (count - 1) * 0.5) * APART
        dolphin.position = Vector3(x, DRY + sin(Time.get_ticks_msec() / 900.0 + k) * 0.04, 0.0)
        dolphin.scale = Vector3.ONE * scale_down
        dolphin.rotation = Vector3(dolphin.rotation.x * 0.3, _turn + k * 0.6, 0.0)
