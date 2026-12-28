class_name BoostViews
extends Node3D

## The boosts (Boosts, TODO.md item 9), drawn to be seen and told apart from
## afar: each a glowing bubble bobbing on the water in its colour (swift gold,
## sonar violet), its sign turning inside (two chevrons; three rings of
## echoes), a column of light rising out of it and little bubbles streaming
## up. One taken is gone until it comes back.
##
## While a boost is on, the players' dolphins show it: swift, a trail of gold
## sparks behind each; sonar, violet rings running out over the water around
## Mira, and a violet beam over every secret in the sonar's reach.

const SHADER := preload("res://scenes/sea/view/boost.gdshader")
## Seen this far (the column a little farther than the bubble).
const SEEN := 600.0
const COLUMN_SEEN := 900.0
## The bubble's radius, the column's height.
const RADIUS := 1.4
const COLUMN := 14.0
## A sonar ring runs out this far in this many seconds.
const RING_REACH := 40.0
const RING_TIME := 1.6
## Beams over the secrets the sonar hears, at most.
const BEAMS := 12

## Each spot's id -> its view.
var _views := {}
var _sparks: Array[CPUParticles3D] = []
var _rings: Array[MeshInstance3D] = []
var _beams: Array[MeshInstance3D] = []


func build(world: World) -> void:
    for spot in world.boosts.spots:
        var view := _boost(str(spot["kind"]))
        var at: Vector2 = spot["at"]
        view.position = Vector3(at.x, 0.0, -at.y)
        add_child(view)
        _views[spot["id"]] = view
    for k in 3:
        var ring := MeshInstance3D.new()
        var torus := TorusMesh.new()
        torus.inner_radius = 0.96
        torus.outer_radius = 1.0
        torus.rings = 64
        torus.ring_segments = 4
        ring.mesh = torus
        ring.material_override = _material(HudBoosts.SONAR, 3)
        ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        ring.visible = false
        add_child(ring)
        _rings.append(ring)
    for k in BEAMS:
        var beam := _column(HudBoosts.SONAR, 0.5, 30.0)
        beam.visible = false
        add_child(beam)
        _beams.append(beam)


func draw(world: World) -> void:
    for spot in world.boosts.spots:
        var view := _views.get(spot["id"]) as Node3D
        if view == null:
            continue
        view.visible = Boosts.is_there(spot)
        if view.visible:
            var at: Vector2 = spot["at"]
            var bob := sin(world.time * 2.0 + at.x * 0.1) * 0.15
            (view.get_node("Bubble") as Node3D).position.y = 0.6 + bob
            (view.get_node("Sign") as Node3D).rotation.y = world.time * 1.2
            (view.get_node("Sign") as Node3D).position.y = 0.6 + bob
    _draw_swift(world)
    _draw_sonar(world)


func _draw_swift(world: World) -> void:
    var dolphins := world.dolphins()
    while _sparks.size() < dolphins.size():
        var sparks := _spark_trail()
        add_child(sparks)
        _sparks.append(sparks)
    for k in _sparks.size():
        _sparks[k].emitting = world.boosts.has("swift") and k < dolphins.size()
        if k < dolphins.size():
            var swimmer := dolphins[k]
            var at := swimmer.position - swimmer.forward() * 1.2
            _sparks[k].position = Vector3(at.x, 0.3 + swimmer.height, -at.y)


func _draw_sonar(world: World) -> void:
    var on := world.boosts.has("sonar")
    var mira := world.swimmer.position
    for k in _rings.size():
        var ring := _rings[k]
        ring.visible = on
        if not on:
            continue
        var u := fmod(world.time / RING_TIME + k / float(_rings.size()), 1.0)
        var r := maxf(0.5, u * RING_REACH)
        ring.position = Vector3(mira.x, 0.12, -mira.y)
        ring.scale = Vector3(r, 1.0, r)
        (ring.material_override as ShaderMaterial).set_shader_parameter("strength", 1.0 - u)
    var reach := world.boosts.seen_from(Secrets.SEEN)
    var k := 0
    if on:
        for secret in world.secrets.hidden:
            var at: Vector2 = secret["at"]
            if k >= BEAMS or at.distance_to(mira) > reach:
                continue
            _beams[k].visible = true
            _beams[k].position = Vector3(at.x, 15.0, -at.y)
            k += 1
    for rest in range(k, BEAMS):
        _beams[rest].visible = false


func _boost(kind: String) -> Node3D:
    var colour: Color = HudBoosts.COLOURS[kind]
    var root := Node3D.new()
    var bubble := MeshInstance3D.new()
    bubble.name = "Bubble"
    var sphere := SphereMesh.new()
    sphere.radius = RADIUS
    sphere.height = RADIUS * 2.0
    bubble.mesh = sphere
    bubble.material_override = _material(colour, 0)
    bubble.visibility_range_end = SEEN
    bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    root.add_child(bubble)
    var sign := Node3D.new()
    sign.name = "Sign"
    root.add_child(sign)
    if kind == "swift":
        for k in 2:
            for s: float in [-1.0, 1.0]:
                var bar := MeshInstance3D.new()
                var box := BoxMesh.new()
                box.size = Vector3(0.18, 0.75, 0.18)
                bar.mesh = box
                bar.material_override = _material(colour.lightened(0.4), 2)
                bar.position = Vector3(s * 0.26, -0.25 + k * 0.5, 0.0)
                bar.rotation.z = s * 0.85
                sign.add_child(bar)
    else:
        for k in 3:
            var ring := MeshInstance3D.new()
            var torus := TorusMesh.new()
            torus.inner_radius = 0.2 + k * 0.28
            torus.outer_radius = 0.28 + k * 0.28
            torus.rings = 24
            torus.ring_segments = 6
            ring.mesh = torus
            ring.rotation.x = PI * 0.5
            ring.material_override = _material(colour.lightened(0.4), 2)
            sign.add_child(ring)
    root.add_child(_column(colour, 0.9, COLUMN))
    root.add_child(_rising(colour))
    return root


func _column(colour: Color, radius: float, height: float) -> MeshInstance3D:
    var column := MeshInstance3D.new()
    var cylinder := CylinderMesh.new()
    cylinder.top_radius = radius * 0.6
    cylinder.bottom_radius = radius
    cylinder.height = height
    cylinder.cap_top = false
    cylinder.cap_bottom = false
    column.mesh = cylinder
    column.position.y = height * 0.5
    column.material_override = _material(colour, 1)
    column.visibility_range_end = COLUMN_SEEN
    column.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return column


func _rising(colour: Color) -> CPUParticles3D:
    var bubbles := CPUParticles3D.new()
    bubbles.amount = 16
    bubbles.lifetime = 2.5
    bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    bubbles.emission_sphere_radius = RADIUS
    bubbles.direction = Vector3.UP
    bubbles.spread = 10.0
    bubbles.gravity = Vector3.ZERO
    bubbles.initial_velocity_min = 1.0
    bubbles.initial_velocity_max = 2.0
    bubbles.mesh = _dot(colour, 0.12)
    bubbles.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 10, 6))
    return bubbles


func _spark_trail() -> CPUParticles3D:
    var sparks := CPUParticles3D.new()
    sparks.amount = 50
    sparks.lifetime = 1.0
    sparks.emitting = false
    sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    sparks.emission_sphere_radius = 0.4
    sparks.direction = Vector3.UP
    sparks.spread = 70.0
    sparks.gravity = Vector3(0.0, -1.0, 0.0)
    sparks.initial_velocity_min = 0.3
    sparks.initial_velocity_max = 1.0
    sparks.scale_amount_min = 0.5
    sparks.scale_amount_max = 1.2
    sparks.mesh = _dot(HudBoosts.SWIFT, 0.1)
    return sparks


func _dot(colour: Color, radius: float) -> SphereMesh:
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    mesh.radial_segments = 6
    mesh.rings = 3
    mesh.material = _material(colour, 2)
    return mesh


static func _material(colour: Color, look: int) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = SHADER
    material.set_shader_parameter("colour", colour)
    material.set_shader_parameter("look", look)
    # Over the water (which is drawn transparent, at priority 0).
    material.render_priority = 2
    return material
