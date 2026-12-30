class_name CurrentViews
extends Node3D

## The currents on the water (Currents, TODO.md item 9): each lane a ribbon
## just above the water, streaming with chevrons and streaks the way its water
## flows, foam at its edges (current.gdshader); and bubbles rising under it,
## carried along. A dolphin riding one trails a stream of bright foam
## (`draw`, by the riders).

const SHADER := preload("res://scenes/sea/view/current.gdshader")
## Seen this far (the haze hides the rest).
const SEEN := 700.0
## The ribbon lies this high over the still water.
const HEIGHT := 0.09
## Points along each segment of a lane (a smooth ribbon).
const PER_SEGMENT := 12

var _trails: Array[CPUParticles3D] = []


func build(world: World) -> void:
    for lane in world.currents.lanes:
        add_child(_ribbon(lane))
        add_child(_bubbles(lane))


## The foam trailing the players' dolphins who ride a current now.
func draw(world: World) -> void:
    var dolphins := world.dolphins()
    while _trails.size() < dolphins.size():
        var trail := _trail()
        add_child(trail)
        _trails.append(trail)
    for k in _trails.size():
        var riding := k < dolphins.size() and world.currents.is_riding(k)
        _trails[k].emitting = riding
        if k < dolphins.size():
            var at := dolphins[k].position
            _trails[k].position = Vector3(at.x, 0.15, -at.y)


func _ribbon(lane: PackedVector2Array) -> MeshInstance3D:
    var smooth := _smoothed(lane)
    var mesh := ImmediateMesh.new()
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
    var along := 0.0
    for p in smooth.size():
        if p > 0:
            along += smooth[p].distance_to(smooth[p - 1])
        var way := (smooth[mini(p + 1, smooth.size() - 1)] - smooth[maxi(p - 1, 0)]).normalized()
        var side := Vector2(-way.y, way.x) * Currents.HALF_WIDTH
        for s: float in [-1.0, 1.0]:
            var at := smooth[p] + side * s
            mesh.surface_set_uv(Vector2((s + 1.0) * 0.5, along))
            mesh.surface_add_vertex(Vector3(at.x, HEIGHT, -at.y))
    mesh.surface_end()
    var view := MeshInstance3D.new()
    view.mesh = mesh
    var material := ShaderMaterial.new()
    material.shader = SHADER
    material.set_shader_parameter("length_", along)
    material.set_shader_parameter("speed", Currents.FLOW)
    # Over the water (which is drawn transparent, at priority 0).
    material.render_priority = 1
    view.material_override = material
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    view.visibility_range_end = SEEN
    return view


## A lane through a Catmull-Rom spline of its points.
static func _smoothed(lane: PackedVector2Array) -> PackedVector2Array:
    var result := PackedVector2Array()
    for p in lane.size() - 1:
        var p0 := lane[maxi(p - 1, 0)]
        var p1 := lane[p]
        var p2 := lane[p + 1]
        var p3 := lane[mini(p + 2, lane.size() - 1)]
        for s in PER_SEGMENT:
            var t := float(s) / PER_SEGMENT
            result.append(
                (
                    0.5
                    * (
                        2.0 * p1
                        + (p2 - p0) * t
                        + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t * t
                        + (3.0 * p1 - p0 - 3.0 * p2 + p3) * t * t * t
                    )
                )
            )
    result.append(lane[lane.size() - 1])
    return result


## Bubbles rising under the lane, drifting downstream.
func _bubbles(lane: PackedVector2Array) -> CPUParticles3D:
    var start := lane[0]
    var end := lane[lane.size() - 1]
    var middle := (start + end) * 0.5
    var way := (end - start).normalized()
    var bubbles := CPUParticles3D.new()
    bubbles.amount = 90
    bubbles.lifetime = 4.0
    bubbles.position = Vector3(middle.x, -2.5, -middle.y)
    bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
    var half := start.distance_to(end) * 0.5
    bubbles.rotation.y = atan2(way.y, way.x)
    bubbles.emission_box_extents = Vector3(half, 1.5, Currents.HALF_WIDTH * 0.6)
    bubbles.direction = Vector3(1.0, 0.5, 0.0)
    bubbles.spread = 15.0
    bubbles.gravity = Vector3(0.0, 0.6, 0.0)
    bubbles.initial_velocity_min = Currents.FLOW * 0.6
    bubbles.initial_velocity_max = Currents.FLOW
    bubbles.local_coords = true
    bubbles.mesh = _bubble_mesh()
    bubbles.visibility_aabb = AABB(Vector3(-half, -4, -12), Vector3(half * 2.0, 8, 24))
    return bubbles


func _trail() -> CPUParticles3D:
    var trail := CPUParticles3D.new()
    trail.amount = 60
    trail.lifetime = 1.6
    trail.emitting = false
    trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
    trail.emission_sphere_radius = 0.6
    trail.direction = Vector3(0.0, 1.0, 0.0)
    trail.spread = 60.0
    trail.initial_velocity_min = 0.3
    trail.initial_velocity_max = 1.2
    trail.gravity = Vector3(0.0, -0.8, 0.0)
    # (Small: larger ones hid the dolphin.)
    trail.scale_amount_min = 0.25
    trail.scale_amount_max = 0.6
    var mesh := _bubble_mesh()
    (mesh.material as StandardMaterial3D).albedo_color = Color(0.85, 0.98, 1.0, 0.8)
    trail.mesh = mesh
    return trail


static func _bubble_mesh() -> SphereMesh:
    var mesh := SphereMesh.new()
    mesh.radius = 0.12
    mesh.height = 0.24
    mesh.radial_segments = 6
    mesh.rings = 3
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.albedo_color = Color(0.8, 0.95, 1.0, 0.5)
    mesh.material = material
    return mesh
