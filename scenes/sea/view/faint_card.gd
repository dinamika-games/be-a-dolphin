class_name FaintCard
extends TextureRect

## What hurt Mira, shown as the screen goes dark before the veterinarian
## (Care.cause, Hud._draw_faint): the boat's propeller spinning down, the
## weever (riba pauk) with its poisonous black spines, the shark, the jellyfish,
## turning slowly in a little world of its own in the middle of the screen,
## while what happened is told above it.

## Where it stands on the screen of 1920 × 1080 (under the remark), and how big
## the thing is drawn in it (metres of its little world across).
const AT := Rect2(960.0 - 300.0, 340.0, 600.0, 420.0)
const SPAN := 1.6
## The made models of the hurts (assets/models/), and how they are turned
## to the camera; the propeller is built here.
const MODELS := {
    "weever": "weevers/weever_02",
    "bite": "blue_shark",
    "sting": "jellyfish",
}
const BRONZE := Color(0.78, 0.55, 0.28)
## The made propeller (assets/models/missions/), when it exists.
const PROPELLER := "missions/propeller"

var _viewport := SubViewport.new()
var _stage := Node3D.new()
var _thing: Node3D = null
var _cause := ""
var _spin := 0.0


func _ready() -> void:
    position = AT.position
    size = AT.size
    expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    visible = false
    _viewport.size = Vector2i(int(AT.size.x), int(AT.size.y))
    _viewport.own_world_3d = true
    _viewport.transparent_bg = true
    _viewport.msaa_3d = Viewport.MSAA_4X
    _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
    add_child(_viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.55, 0.7, 0.8)
    environment.ambient_light_energy = 0.7
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    _viewport.add_child(world_environment)
    var sun := DirectionalLight3D.new()
    sun.light_energy = 1.6
    sun.rotation = Vector3(-0.9, 0.6, 0.0)
    _viewport.add_child(sun)
    var rim := DirectionalLight3D.new()
    rim.light_energy = 0.8
    rim.light_color = Color(0.6, 0.85, 1.0)
    rim.rotation = Vector3(-0.3, PI + 0.4, 0.0)
    _viewport.add_child(rim)
    var camera := Camera3D.new()
    camera.fov = 40.0
    _viewport.add_child(camera)
    camera.look_at_from_position(Vector3(0.0, 0.55, 2.6), Vector3.ZERO)
    _viewport.add_child(_stage)
    texture = _viewport.get_texture()


## Shown while she faints of a cause (with `light` 0..1, how far it has faded
## in), hidden otherwise.
func show_cause(cause: String, light: float, delta: float) -> void:
    if cause == "" or light <= 0.0:
        if visible:
            visible = false
            _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
        return
    if cause != _cause:
        _build(cause)
    visible = true
    _viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    modulate = Color(1, 1, 1, clampf(light * 1.6, 0.0, 1.0))
    _stage.rotation.y += delta * 0.6
    if cause == "boat" and _thing != null:
        # The propeller spins, and slows down as the screen goes dark.
        _spin += delta * lerpf(18.0, 3.0, clampf(light, 0.0, 1.0))
        _thing.rotation.z = _spin
        _stage.rotation.y = 0.5 + 0.25 * sin(_spin * 0.05)


func _build(cause: String) -> void:
    _cause = cause
    _spin = 0.0
    _stage.rotation = Vector3.ZERO
    if _thing != null:
        _thing.queue_free()
        _thing = null
    if cause == "boat":
        _thing = _propeller()
    elif MODELS.has(cause):
        var path := "%s/%s.glb" % [Models.DIRECTORY, MODELS[cause]]
        if ResourceLoader.exists(path):
            var model := (load(path) as PackedScene).instantiate() as Node3D
            _thing = Node3D.new()
            _thing.add_child(model)
            _fit(model)
            # From the side and a little above: the weever's spines, the shark's fins.
            _thing.rotation = Vector3(0.25, PI * 0.5, 0.0)
    if _thing != null:
        _stage.add_child(_thing)


## The model centred, its longest side SPAN.
func _fit(model: Node3D) -> void:
    var box := AABB()
    var first := true
    for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
        var to_model := Transform3D.IDENTITY
        var node: Node = part
        while node != model and node is Node3D:
            to_model = (node as Node3D).transform * to_model
            node = node.get_parent()
        var part_box := to_model * part.get_aabb()
        box = part_box if first else box.merge(part_box)
        first = false
    var longest := maxf(box.size[box.get_longest_axis_index()], 0.001)
    model.scale = Vector3.ONE * (SPAN / longest)
    model.position = -box.get_center() * model.scale


## A boat's three-bladed bronze propeller on its shaft, facing the camera:
## the made one (its shaft along Z, its hub on the axis), else one built here.
func _propeller() -> Node3D:
    var holder := Node3D.new()
    var path := "%s/%s.glb" % [Models.DIRECTORY, PROPELLER]
    if ResourceLoader.exists(path):
        var model := (load(path) as PackedScene).instantiate() as Node3D
        holder.add_child(model)
        _fit(model)
        # It spins about the hub: only centred along the shaft.
        model.position.x = 0.0
        model.position.y = 0.0
        return holder
    var metal := StandardMaterial3D.new()
    metal.albedo_color = BRONZE
    metal.metallic = 0.85
    metal.roughness = 0.3
    var hub := MeshInstance3D.new()
    var hub_mesh := CylinderMesh.new()
    hub_mesh.top_radius = 0.1
    hub_mesh.bottom_radius = 0.14
    hub_mesh.height = 0.3
    hub_mesh.material = metal
    hub.mesh = hub_mesh
    hub.rotation.x = PI * 0.5
    holder.add_child(hub)
    var cap := MeshInstance3D.new()
    var cap_mesh := SphereMesh.new()
    cap_mesh.radius = 0.1
    cap_mesh.height = 0.2
    cap_mesh.material = metal
    cap.mesh = cap_mesh
    cap.position.z = 0.15
    holder.add_child(cap)
    var shaft := MeshInstance3D.new()
    var shaft_mesh := CylinderMesh.new()
    shaft_mesh.top_radius = 0.04
    shaft_mesh.bottom_radius = 0.04
    shaft_mesh.height = 1.2
    var steel := StandardMaterial3D.new()
    steel.albedo_color = Color(0.6, 0.62, 0.65)
    steel.metallic = 0.9
    steel.roughness = 0.35
    shaft_mesh.material = steel
    shaft.mesh = shaft_mesh
    shaft.rotation.x = PI * 0.5
    shaft.position.z = -0.7
    holder.add_child(shaft)
    for k in 3:
        var arm := Node3D.new()
        arm.rotation.z = TAU * k / 3.0
        holder.add_child(arm)
        var blade := MeshInstance3D.new()
        var blade_mesh := SphereMesh.new()
        blade_mesh.radius = 0.5
        blade_mesh.height = 1.0
        blade_mesh.radial_segments = 24
        blade_mesh.rings = 12
        blade_mesh.material = metal
        blade.mesh = blade_mesh
        # A broad, thin, pitched blade out from the hub.
        blade.scale = Vector3(0.36, 0.62, 0.05)
        blade.position = Vector3(0.0, 0.4, 0.0)
        blade.rotation = Vector3(0.0, 0.55, 0.12)
        arm.add_child(blade)
    return holder
