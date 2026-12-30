class_name DiverBubbles
extends RefCounted

## The bubbles of the scuba divers (Divers): every few seconds a diver
## breathes out, and a burst of bubbles rises from the regulator, widening, to
## the surface (real divers breathe 12 to 20 times a minute).

const SHADER := preload("res://scenes/sea/view/bubble.gdshader")
## A breath of a diver (seconds) and the share of it breathing out.
const BREATH := 4.5
const EXHALE := 0.35


## The bubbles a diver breathes out, from the regulator (the pack's
## `bubble_emitter`): they rise, widening, to the surface.
static func make(model: Node3D) -> CPUParticles3D:
    var emitter := model.find_child("bubble_emitter", true, false) as Node3D
    var particles := CPUParticles3D.new()
    particles.amount = 24
    particles.lifetime = 6.0
    particles.local_coords = false
    particles.emitting = false
    particles.direction = Vector3.UP
    particles.spread = 25.0
    particles.initial_velocity_min = 0.25
    particles.initial_velocity_max = 0.5
    # Bubbles rise at about 0.3 to 1 m/s, the bigger the faster.
    particles.gravity = Vector3(0.0, 0.9, 0.0)
    particles.damping_min = 0.6
    particles.damping_max = 1.0
    particles.scale_amount_min = 0.5
    particles.scale_amount_max = 1.4
    var curve := Curve.new()
    curve.add_point(Vector2(0.0, 0.6))
    curve.add_point(Vector2(1.0, 1.6))
    particles.scale_amount_curve = curve
    var mesh := SphereMesh.new()
    mesh.radius = 0.035
    mesh.height = 0.07
    mesh.radial_segments = 6
    mesh.rings = 3
    var material := ShaderMaterial.new()
    material.shader = SHADER
    material.render_priority = 2
    material.set_shader_parameter("seen_to", Divers.DRAWN_TO * 0.95)
    mesh.material = material
    particles.mesh = mesh
    particles.visibility_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 14.0, 4.0))
    if emitter != null:
        emitter.add_child(particles)
    else:
        model.add_child(particles)
    return particles


## A diver breathes out every few seconds: bubbles, and the chest sinks a little.
static func breathe(person: Divers.Person, dt: float) -> void:
    if person.bubbles == null:
        return
    person.breath = fmod(person.breath + dt * (1.0 + person.threat * 0.8), BREATH)
    person.bubbles.emitting = person.breath < BREATH * EXHALE
    # They rise until they reach the surface (a new lifetime restarts them:
    # only when the depth has changed much).
    var lifetime := clampf(-person.at.y / 0.9, 1.0, 10.0)
    if absf(lifetime - person.bubbles.lifetime) > 1.0 and not person.bubbles.emitting:
        person.bubbles.lifetime = lifetime
