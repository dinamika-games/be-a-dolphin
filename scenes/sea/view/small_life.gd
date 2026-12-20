class_name SmallLife
extends Node3D

## The small life of the sea, drawn: the jellyfish (their tentacles moved by
## the water, JellyRig), the seahorses, the pen shells, the lobsters (on
## rigged legs, LobsterRig) and the colonies of sea fans. Each kind is one or a
## few MultiMeshes of its made model, with a shader of its own; the rules are
## in Drifters.

## The jellyfish and the seahorses are drawn this near, this many times their
## real size (they would be specks), at these depths.
const DRIFTERS_DRAWN_TO := 150.0
const JELLY_SIZE := 5.0
const JELLY_DEPTH := -0.45
const SEAHORSE_SIZE := 5.0
const SEAHORSE_DEPTH := -0.6
## The pen shells are drawn bigger too (they are 0.8 m), sunk this deep in
## the sand, veiled by the sea above them as if this deep were all of it.
const PEN_SHELL_SIZE := 1.6
const PEN_SHELL_SUNK := 0.35
const PEN_SHELL_HIDDEN_AT := 9.0
## The lobsters are drawn bigger too (they are 0.4 m, and 0.6 m with the
## antennae); their feet are this far below the model's middle.
const LOBSTER_SIZE := 2.2
const LOBSTER_FEET := 0.144
## The sea fans: drawn twice their size, as high as this (in metres, before),
## with their colour forms as often as these, nearer than this.
const GORGONIAN_SIZE := 2.4
## A colony grows this many fans from one foot, turned every way, each
## leaning out of upright this much at most (radians); the first is the
## biggest, the others smaller by up to this share.
const GORGONIAN_FANS := Vector2i(3, 5)
const GORGONIAN_LEAN := 0.4
const GORGONIAN_SMALLER := 0.45
const GORGONIAN_HEIGHT := Vector2(0.5, 1.0)
const GORGONIAN_FORMS := {0.1: 0.4, 0.65: 0.35, 0.35: 0.15, 0.9: 0.1}
const GORGONIANS_DRAWN_TO := 140.0

var world: World
## The camera of the 3D view (sea.gd), to size the tentacles on the screen.
var camera: Camera3D
var _jelly_view: MultiMeshInstance3D
var _seahorse_view: MultiMeshInstance3D
var _pen_shell_view: MultiMeshInstance3D
var _lobster_view: MultiMeshInstance3D
var _jelly_rig: JellyRig
var _mira_was := Vector2.INF


func build(of: World) -> void:
    world = of
    _jelly_view = _drifter_view("jellyfish", "jellyfish", world.drifters.jellies.size(), 1)
    _build_pen_shells()
    _build_lobsters()
    _build_gorgonians()
    if _jelly_view != null:
        # The tentacles hang on a rig, moved by the water (JellyRig).
        _jelly_rig = JellyRig.new(_jelly_view.multimesh.mesh)
        _jelly_view.multimesh.mesh = _jelly_rig.mesh
        var material := _jelly_view.material_override as ShaderMaterial
        material.set_shader_parameter("sim", _jelly_rig.texture)
        material.set_shader_parameter("chain_length", _jelly_rig.chain_length)
    _seahorse_view = _drifter_view("seahorse", "seahorse", world.drifters.seahorses.size(), 1)


func draw(dt: float) -> void:
    _draw_drifters(dt)


## A view of many jellyfish or seahorses: their made model, moved by a shader
## of its own (a phase for each in its custom data); null if not made.
func _drifter_view(file: String, shader: String, count: int, priority: int) -> MultiMeshInstance3D:
    var mesh := Models.made_mesh(file)
    if mesh == null or count == 0:
        return null
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/%s.gdshader" % shader)
    material.set_shader_parameter("atlas", Models.made_texture(mesh))
    material.render_priority = priority
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = mesh
    multimesh.instance_count = count
    multimesh.visible_instance_count = 0
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.material_override = material
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # The shader moves the tentacles out of the model's box.
    view.extra_cull_margin = 1.0
    add_child(view)
    return view


## The jellyfish drift and rise and sink slowly, tilting; the seahorses hang
## in the grass, turning a little.
func _draw_drifters(dt: float) -> void:
    var at := world.swimmer.position
    var time := world.time
    var drifters := world.drifters
    if _jelly_view != null:
        _draw_jellies(dt)
    if _lobster_view != null:
        _draw_lobsters()
    if _seahorse_view != null:
        var count := 0
        for k in drifters.seahorses.size():
            var seahorse := drifters.seahorses[k]
            if seahorse.distance_to(at) > DRIFTERS_DRAWN_TO:
                continue
            var phase := drifters.seahorse_phases[k]
            var turn := phase * TAU + sin(time * 0.2 + phase * 5.0) * 0.6
            var basis := Basis(Vector3.UP, turn).scaled_local(Vector3.ONE * SEAHORSE_SIZE)
            var depth := SEAHORSE_DEPTH + 0.08 * sin(time * 0.8 + phase * 6.0)
            _seahorse_view.multimesh.set_instance_transform(
                count, Transform3D(basis, Vector3(seahorse.x, depth, -seahorse.y))
            )
            _seahorse_view.multimesh.set_instance_custom_data(count, Color(phase, 0, 0, 0))
            count += 1
        _seahorse_view.multimesh.visible_instance_count = count


## The sea fans stand still, a view for each place (so that the far ones are
## not drawn); each has its own seed, size, shape and colour form.
func _build_gorgonians() -> void:
    var drifters := world.drifters
    var mesh := Models.made_mesh("gorgonian")
    if mesh == null or drifters.gorgonians.is_empty():
        return
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/gorgonian.gdshader")
    material.set_shader_parameter("atlas", Models.made_texture(mesh))
    material.set_shader_parameter("height", mesh.get_aabb().size.y)
    material.render_priority = 1
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    var places := {}
    for k in drifters.gorgonians.size():
        var place := drifters.gorgonian_places[k]
        if not places.has(place):
            places[place] = []
        (places[place] as Array).append(k)
    for place: int in places:
        var members: Array = places[place]
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_custom_data = true
        multimesh.mesh = mesh
        var fans: Array[Transform3D] = []
        var looks: Array[Color] = []
        for k: int in members:
            var at := drifters.gorgonians[k]
            var depth := drifters.gorgonian_depths[k]
            var foot := Vector3(at.x, -depth - 0.05, -at.y)
            var size := (
                rng.randf_range(GORGONIAN_HEIGHT.x, GORGONIAN_HEIGHT.y)
                * GORGONIAN_SIZE
                / mesh.get_aabb().size.y
            )
            # A colony is of one colour form.
            var form := _pick_form(rng)
            var veil := clampf(depth / PEN_SHELL_HIDDEN_AT, 0.25, 0.85)
            var count := rng.randi_range(GORGONIAN_FANS.x, GORGONIAN_FANS.y)
            var turn := drifters.gorgonian_facings[k]
            for f in count:
                # Turned every way round the foot, each leaning a little.
                var yaw := turn + PI * (float(f) + rng.randf_range(-0.25, 0.25)) / count
                var lean := Basis(Vector3.BACK, rng.randf_range(-GORGONIAN_LEAN, GORGONIAN_LEAN))
                var own := size * (1.0 if f == 0 else rng.randf_range(1.0 - GORGONIAN_SMALLER, 0.9))
                var wide := rng.randf_range(0.8, 1.2) * (1.0 if rng.randf() < 0.5 else -1.0)
                var basis := (Basis(Vector3.UP, yaw) * lean).scaled_local(
                    Vector3(own, own, own * wide)
                )
                fans.append(Transform3D(basis, foot))
                looks.append(Color(rng.randf(), form, veil, 0.0))
        multimesh.instance_count = fans.size()
        for n in fans.size():
            multimesh.set_instance_transform(n, fans[n])
            multimesh.set_instance_custom_data(n, looks[n])
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.material_override = material
        view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        view.extra_cull_margin = 1.0
        view.visibility_range_end = GORGONIANS_DRAWN_TO
        add_child(view)


func _pick_form(rng: RandomNumberGenerator) -> float:
    var roll := rng.randf()
    for form: float in GORGONIAN_FORMS:
        roll -= float(GORGONIAN_FORMS[form])
        if roll <= 0.0:
            return form
    return 0.1


## The lobsters walk on rigged legs (LobsterRig).
func _build_lobsters() -> void:
    _lobster_view = _drifter_view("lobster", "lobster", world.drifters.lobsters.size(), 1)
    if _lobster_view == null:
        return
    var rig := LobsterRig.new(_lobster_view.multimesh.mesh)
    _lobster_view.multimesh.mesh = rig.mesh
    var material := _lobster_view.material_override as ShaderMaterial
    material.set_shader_parameter("roots", rig.roots)
    material.set_shader_parameter("tips", rig.tips)
    material.set_shader_parameter("steps", rig.steps)
    material.set_shader_parameter("abdomen_from", LobsterRig.ABDOMEN_FROM)
    material.set_shader_parameter("knee", LobsterRig.KNEE)


## Each lobster stands on the bottom where it is; in a flight its tail
## curls under at once and opens again.
func _draw_lobsters() -> void:
    var at := world.swimmer.position
    var drifters := world.drifters
    var multimesh := _lobster_view.multimesh
    var count := 0
    for k in drifters.lobsters.size():
        var lobster := drifters.lobsters[k]
        if lobster.distance_to(at) > DRIFTERS_DRAWN_TO:
            continue
        # A made model faces +Z, ours -Z.
        var basis := Basis(Vector3.UP, PI - drifters.lobster_headings[k]).scaled_local(
            Vector3.ONE * LOBSTER_SIZE
        )
        var y := -world.region.depth(lobster) + LOBSTER_FEET * LOBSTER_SIZE
        multimesh.set_instance_transform(
            count, Transform3D(basis, Vector3(lobster.x, y, -lobster.y))
        )
        var fleeing := drifters.lobster_fleeing[k]
        var flip := sin((1.0 - fleeing / Drifters.LOBSTER_FLIP) * PI) if fleeing > 0.0 else 0.0
        multimesh.set_instance_custom_data(
            count,
            Color(drifters.lobster_gaits[k], drifters.lobster_walking[k], flip, float(k) * 0.37)
        )
        count += 1
    multimesh.visible_instance_count = count


## The pen shells stand still: placed once, each leaning a little.
func _build_pen_shells() -> void:
    var drifters := world.drifters
    _pen_shell_view = _drifter_view("pen_shell", "pen_shell", drifters.pen_shells.size(), 1)
    if _pen_shell_view == null:
        return
    var multimesh := _pen_shell_view.multimesh
    var height := multimesh.mesh.get_aabb().size.y
    for k in drifters.pen_shells.size():
        var at := drifters.pen_shells[k]
        var depth := drifters.pen_shell_depths[k]
        var lean := (
            Basis(Vector3.RIGHT, 0.12 * sin(k * 2.3)) * Basis(Vector3.FORWARD, 0.1 * cos(k * 1.7))
        )
        var basis := (Basis(Vector3.UP, k * 2.1) * lean).scaled_local(Vector3.ONE * PEN_SHELL_SIZE)
        var y := -depth + (0.5 - PEN_SHELL_SUNK) * height * PEN_SHELL_SIZE
        multimesh.set_instance_transform(k, Transform3D(basis, Vector3(at.x, y, -at.y)))
        multimesh.set_instance_custom_data(
            k, Color(clampf(depth / PEN_SHELL_HIDDEN_AT, 0.3, 0.9), 0, 0, 0)
        )
    # Few, so all are drawn (a range would judge the box of all of them).
    multimesh.visible_instance_count = drifters.pen_shells.size()


## The jellyfish drift and rise and sink slowly, tilting; the nearest have
## their tentacles moved by the water (JellyRig), the others by the shader.
func _draw_jellies(dt: float) -> void:
    var at := world.swimmer.position
    var time := world.time
    var drifters := world.drifters
    var wake := Vector2.ZERO if _mira_was == Vector2.INF else (at - _mira_was) / maxf(dt, 0.001)
    _mira_was = at
    # The height of the 3D picture in pixels (it may be drawn smaller).
    var screen := float(camera.get_viewport().get_visible_rect().size.y)
    var near: Array[int] = []
    for k in drifters.jellies.size():
        if drifters.jellies[k].distance_to(at) < JellyRig.SIMULATED_WITHIN:
            near.append(k)
    near.sort_custom(
        func(a: int, b: int) -> bool:
            return (
                drifters.jellies[a].distance_squared_to(at)
                < drifters.jellies[b].distance_squared_to(at)
            )
    )
    near = near.slice(0, JellyRig.SIMULATED)
    var simulated: Array[Dictionary] = []
    var count := 0
    for k in drifters.jellies.size():
        var jelly := drifters.jellies[k]
        if jelly.distance_to(at) > DRIFTERS_DRAWN_TO:
            continue
        var phase := drifters.jelly_phases[k]
        var yaw := phase * TAU
        var tilt := Basis(Vector3.RIGHT, sin(time * 0.3 + phase * 6.0) * 0.15)
        var basis := (Basis(Vector3.UP, yaw) * tilt).scaled_local(Vector3.ONE * JELLY_SIZE)
        var depth := JELLY_DEPTH - 0.35 * sin(time * 0.12 + phase * TAU)
        var row := near.find(k)
        if row >= 0:
            simulated.append({"index": k, "phase": phase, "row": row, "yaw": yaw, "at": jelly})
        var multimesh := _jelly_view.multimesh
        multimesh.set_instance_transform(
            count, Transform3D(basis, Vector3(jelly.x, depth, -jelly.y))
        )
        # How wide a pixel of the screen is there, in the model's units (the
        # shader draws the thin tentacles at least a pixel and a half wide).
        var pixel := 0.0
        if camera != null:
            var distance := camera.global_position.distance_to(Vector3(jelly.x, depth, -jelly.y))
            pixel = distance * 2.0 * tan(deg_to_rad(camera.fov) * 0.5) / screen / JELLY_SIZE
        multimesh.set_instance_custom_data(
            count, Color(phase, maxf(row, 0), 1.0 if row >= 0 else 0.0, pixel)
        )
        count += 1
    _jelly_view.multimesh.visible_instance_count = count
    _jelly_rig.simulate(simulated, dt, time, at, wake, JELLY_SIZE)
    (_jelly_view.material_override as ShaderMaterial).set_shader_parameter("now", time)
