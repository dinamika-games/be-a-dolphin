class_name NightLights
extends Node3D

## The lights of the night (DESIGN.md, section 2: "at night the glowing
## plankton in Mira's wake"), as the old top-down games lit their towns at
## night: the lamps along the waterfronts of the towns, each with its
## wavering streak on the water; the lighthouses with their lanterns and the
## beams sweeping round; the lights of the boats (red to port, green to
## starboard, white on the mast, and a pool of light ahead of those with an
## engine); and the plankton glowing where Mira swims. The windows light up
## in house.gdshader. Everything here is added to the picture (no lights of
## the renderer: a weak card pays for every one), and it is hidden by day.

const GLOW_SHADER := preload("res://scenes/sea/view/night_glow.gdshader")
const WATER_SHADER := preload("res://scenes/sea/view/night_water.gdshader")
const BEAM_SHADER := preload("res://scenes/sea/view/night_beam.gdshader")
const PLANKTON_SHADER := preload("res://scenes/sea/view/plankton.gdshader")
## A lamp stands on the quay in front of the houses of the front row, this
## far back from the water, this high, and at least this far from the next.
const LAMP_BACK := 2.0
const LAMP_HEIGHT := 4.2
const LAMP_APART := 14.0
const LAMP_COLOUR := Color(1.0, 0.74, 0.42)
## The lamps and their streaks are drawn this near (the glows farther).
const STREAKS_TO := 420.0
## A lighthouse's beam: how long, how wide at its end, how fast it turns
## (radians per second).
const BEAM_LENGTH := 170.0
const BEAM_WIDTH := 16.0
const BEAM_TURN := 0.9
## The plankton: this many sparks at most, each glowing this long (seconds),
## one dropped every this many metres of the way, and a burst on each stroke.
const SPARKS := 240
const SPARK_LIFE := 2.6
const SPARK_EVERY := 0.8
const BURST := 14

var _lamps: Array[Vector3] = []
var _beams: Array[Node3D] = []
var _plankton := MultiMeshInstance3D.new()
## Each spark: where (the world), its size, when it was born, its seed.
var _sparks: Array[Array] = []
var _next_spark := 0
## Where each swimmer last dropped a spark.
var _dropped := {}
var _shown := true
var _recheck := 0.0


## The lamps of the towns' waterfronts and the lighthouses of the islands.
func build(islands: Islands) -> void:
    _build_lamps(islands)
    _build_lighthouses(islands)
    _build_plankton()


## The lights of a boat, added to its view (Sea._make_view): the view faces
## -z, its length `length`.
static func add_to_boat(view: Node3D, length: float, has_engine: bool) -> void:
    var lights := Node3D.new()
    lights.name = "NightLights"
    lights.add_to_group("night_lights")
    lights.visible = false
    var bow := -length * 0.4
    var high := 1.2 + length * 0.08
    for side: Array in [[-1.0, Color(1.0, 0.15, 0.1)], [1.0, Color(0.15, 1.0, 0.35)]]:
        lights.add_child(
            _glow(Vector3(float(side[0]) * length * 0.11, high, bow), 1.1, side[1], 0.6)
        )
    lights.add_child(_glow(Vector3(0.0, high + length * 0.25, 0.0), 1.8, Color(1, 0.95, 0.85), 0.8))
    if has_engine:
        var pool := MeshInstance3D.new()
        var mesh := PlaneMesh.new()
        mesh.size = Vector2.ONE
        pool.mesh = mesh
        var material := ShaderMaterial.new()
        material.shader = WATER_SHADER
        material.set_shader_parameter("pool", true)
        material.set_shader_parameter("colour", Color(1.0, 0.9, 0.7))
        material.set_shader_parameter("strength", 0.35)
        pool.material_override = material
        pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        pool.position = Vector3(0.0, 0.0, bow - length * 0.9)
        pool.scale = Vector3(length * 1.1, 1.0, length * 1.6)
        lights.add_child(pool)
    view.add_child(lights)


## A soft glow at `at`, `size` metres across.
static func _glow(at: Vector3, size: float, colour: Color, strength: float) -> MeshInstance3D:
    var glow := MeshInstance3D.new()
    var mesh := QuadMesh.new()
    mesh.size = Vector2.ONE
    glow.mesh = mesh
    var material := ShaderMaterial.new()
    material.shader = GLOW_SHADER
    material.set_shader_parameter("colour", colour)
    material.set_shader_parameter("strength", strength)
    glow.material_override = material
    glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    glow.position = at
    glow.scale = Vector3.ONE * size
    return glow


## Shows the lights only when it gets dark (`night` from WeatherView.darkness),
## turns the beams, and lets the plankton glow behind the swimmers.
func draw(night: float, swimmers: Array[Swimmer], dt: float) -> void:
    var shown := night > 0.02
    # Again now and then, for the boats that came into sight since.
    _recheck -= dt
    if shown != _shown or _recheck <= 0.0:
        _shown = shown
        _recheck = 0.5
        for node in get_tree().get_nodes_in_group("night_lights"):
            (node as Node3D).visible = shown
    for beam in _beams:
        beam.rotation.y += BEAM_TURN * dt
    if shown:
        for swimmer in swimmers:
            _drop_sparks(swimmer)
    _draw_sparks(dt)


## A burst of sparks where a swimmer stroke (the event "stroke").
func burst(at: Vector2) -> void:
    if not _shown:
        return
    for k in BURST:
        var off := Vector2.from_angle(TAU * k / BURST) * randf_range(0.4, 1.6)
        _spark(at + off, randf_range(1.0, 1.8))


func _build_lamps(islands: Islands) -> void:
    var region := islands.region
    var towns := Towns.plan_of(region.id)
    for town: String in towns:
        for house: Dictionary in (towns[town] as Dictionary).get("houses", []):
            if str(house.get("row", "")) != "front":
                continue
            var at := Vector2(float(house["x"]), float(house["y"]))
            var inland := -region.distance(at)
            if inland < LAMP_BACK or inland > 40.0:
                continue
            var lamp := at + region.away_from_coast(at) * (inland - LAMP_BACK)
            if region.distance(lamp) > -0.5:
                continue
            var near := false
            for other in _lamps:
                if Vector2(other.x, -other.z).distance_to(lamp) < LAMP_APART:
                    near = true
                    break
            if near:
                continue
            var ground := maxf(islands.coast_height(lamp), 0.8)
            _lamps.append(Vector3(lamp.x, ground + LAMP_HEIGHT, -lamp.y))
    if _lamps.is_empty():
        return
    var glows := _multimesh(QuadMesh.new(), _lamps.size())
    var streaks := _multimesh(PlaneMesh.new(), _lamps.size())
    for k in _lamps.size():
        var at := _lamps[k]
        glows.multimesh.set_instance_transform(
            k, Transform3D(Basis.from_scale(Vector3.ONE * 3.2), at)
        )
        # The streak starts on the water in front of the lamp.
        var lamp := Vector2(at.x, -at.z)
        var foot := lamp + region.away_from_coast(lamp) * (LAMP_BACK + 1.0)
        streaks.multimesh.set_instance_transform(
            k,
            Transform3D(Basis.from_scale(Vector3(2.2, 1.0, 34.0)), Vector3(foot.x, 0.07, -foot.y))
        )
    var glow := ShaderMaterial.new()
    glow.shader = GLOW_SHADER
    glow.set_shader_parameter("colour", LAMP_COLOUR)
    glow.set_shader_parameter("strength", 0.75)
    glows.material_override = glow
    var water := ShaderMaterial.new()
    water.shader = WATER_SHADER
    water.set_shader_parameter("colour", LAMP_COLOUR)
    water.set_shader_parameter("strength", 0.55)
    streaks.material_override = water
    streaks.visibility_range_end = STREAKS_TO
    # The streaks are turned to the camera in their shader, beyond their box.
    streaks.extra_cull_margin = 40.0


func _build_lighthouses(islands: Islands) -> void:
    for k in islands.lighthouses.size():
        var at := islands.lighthouses[k]
        var top := islands.lighthouse_tops[k] if k < islands.lighthouse_tops.size() else 12.0
        var lantern := Vector3(at.x, top - 1.2, -at.y)
        var light := Node3D.new()
        light.add_to_group("night_lights")
        light.position = lantern
        add_child(light)
        var glow := _glow(Vector3.ZERO, 7.0, Color(1.0, 0.92, 0.7), 1.0)
        (glow.material_override as ShaderMaterial).set_shader_parameter("early", 0.35)
        (glow.material_override as ShaderMaterial).set_shader_parameter("flicker", 0.0)
        light.add_child(glow)
        var beams := Node3D.new()
        beams.rotation.y = TAU * k / 7.0
        light.add_child(beams)
        for half: float in [0.0, PI]:
            for upright: bool in [false, true]:
                beams.add_child(_beam(half, upright, lantern.y))
        _beams.append(beams)


## One half of a lighthouse's beam: a quad from the lantern out along -z
## (turned by `turn`), flat or upright, sloping down from the lantern (this
## high) to meet the sea towards its end, where the camera, high above the
## water but below the lantern, sees it sweep over the waves.
func _beam(turn: float, upright: bool, high: float) -> MeshInstance3D:
    var beam := MeshInstance3D.new()
    var mesh := PlaneMesh.new()
    mesh.size = Vector2(BEAM_WIDTH, BEAM_LENGTH)
    mesh.center_offset = Vector3(0.0, 0.0, -BEAM_LENGTH * 0.5)
    beam.mesh = mesh
    var material := ShaderMaterial.new()
    material.shader = BEAM_SHADER
    material.set_shader_parameter("strength", 0.22 if upright else 0.3)
    beam.material_override = material
    beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Turned round, sloped down, then rolled upright about its own length.
    beam.basis = (
        Basis(Vector3.UP, turn)
        * Basis(Vector3.RIGHT, -atan2(high, BEAM_LENGTH * 0.85))
        * Basis(Vector3.BACK, PI * 0.5 if upright else 0.0)
    )
    return beam


func _build_plankton() -> void:
    var mesh := PlaneMesh.new()
    mesh.size = Vector2.ONE
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = mesh
    multimesh.instance_count = SPARKS
    multimesh.visible_instance_count = 0
    _plankton.multimesh = multimesh
    var material := ShaderMaterial.new()
    material.shader = PLANKTON_SHADER
    _plankton.material_override = material
    _plankton.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Never culled as it moves: its box is wherever the swimmers are.
    _plankton.extra_cull_margin = 16384.0
    _plankton.add_to_group("night_lights")
    add_child(_plankton)


func _drop_sparks(swimmer: Swimmer) -> void:
    if swimmer.height > 0.2:
        return
    var tail := swimmer.position - swimmer.forward() * Swimmer.LENGTH * 0.45
    var last: Vector2 = _dropped.get(swimmer, Vector2.INF)
    if last == Vector2.INF or last.distance_to(tail) > 30.0:
        _dropped[swimmer] = tail
        return
    var gone := last.distance_to(tail)
    if gone < SPARK_EVERY:
        return
    var steps := mini(int(gone / SPARK_EVERY), 6)
    for k in steps:
        var at := last.lerp(tail, float(k + 1) / steps)
        var aside := Vector2(-swimmer.forward().y, swimmer.forward().x) * randf_range(-0.6, 0.6)
        _spark(at + aside, randf_range(0.9, 1.5) * (0.8 + swimmer.speed * 0.6))
    _dropped[swimmer] = tail


func _spark(at: Vector2, size: float) -> void:
    var spark := [Vector3(at.x, 0.08, -at.y), size, Time.get_ticks_msec() / 1000.0, randf()]
    if _sparks.size() < SPARKS:
        _sparks.append(spark)
    else:
        _sparks[_next_spark] = spark
        _next_spark = (_next_spark + 1) % SPARKS


func _draw_sparks(_dt: float) -> void:
    var now := Time.get_ticks_msec() / 1000.0
    var multimesh := _plankton.multimesh
    var shown := 0
    for spark in _sparks:
        var life := 1.0 - (now - float(spark[2])) / SPARK_LIFE
        if life <= 0.0:
            continue
        var size := float(spark[1]) * (1.0 + (1.0 - life) * 0.6)
        multimesh.set_instance_transform(
            shown, Transform3D(Basis.from_scale(Vector3(size, 1.0, size)), spark[0])
        )
        multimesh.set_instance_custom_data(shown, Color(life, float(spark[3]), 0.0, 0.0))
        shown += 1
    multimesh.visible_instance_count = shown


func _multimesh(mesh: Mesh, count: int) -> MultiMeshInstance3D:
    if mesh is QuadMesh:
        (mesh as QuadMesh).size = Vector2.ONE
    elif mesh is PlaneMesh:
        (mesh as PlaneMesh).size = Vector2.ONE
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.mesh = mesh
    multimesh.instance_count = count
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    view.add_to_group("night_lights")
    add_child(view)
    return view
