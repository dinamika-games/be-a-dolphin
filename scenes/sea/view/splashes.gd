class_name Splashes
extends Node3D

## The splashes in the sea: a crown of water, spray and mist flung up
## (splash.gdshader, all of it moved by the shader) over a patch of foam with
## ragged rings (splash_foam.gdshader). A few are made once and used again in
## turn, the oldest first, so that a splash in the game makes nothing new.

const WATER := preload("res://scenes/sea/view/splash.gdshader")
const FOAM := preload("res://scenes/sea/view/splash_foam.gdshader")
const MOST := 8
## The pieces of water (the crown, the spray and the mist of splash.gdshader).
const PIECES := 14 * 9 + 110 + 12
## How long the foam lasts (seconds), and half the size of its quad (metres).
const LIFE := 2.2
const FOAM_REACH := 2.6


## One splash: its nodes, their materials and its age.
class Splash:
    var node := Node3D.new()
    var materials: Array[ShaderMaterial] = []
    var foam := MeshInstance3D.new()
    var age := INF


var _splashes: Array[Splash] = []
var _next := 0


## `noise`: a seamless noise, for the foam.
func build(noise: Texture2D) -> void:
    var square := QuadMesh.new()
    var pieces := MultiMesh.new()
    pieces.transform_format = MultiMesh.TRANSFORM_3D
    pieces.mesh = square
    pieces.instance_count = PIECES
    for k in PIECES:
        pieces.set_instance_transform(k, Transform3D())
    # (Their places are known only to the shader.)
    pieces.custom_aabb = AABB(Vector3(-6.0, -1.0, -6.0), Vector3(12.0, 8.0, 12.0))
    var flat := PlaneMesh.new()
    flat.size = Vector2.ONE * 2.0
    for k in MOST:
        var splash := Splash.new()
        var water := MultiMeshInstance3D.new()
        water.multimesh = pieces
        var flung := _material(WATER, 3, splash)
        flung.set_shader_parameter("noise_map", noise)
        water.material_override = flung
        water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        splash.foam.mesh = flat
        var foam := _material(FOAM, 2, splash)
        foam.set_shader_parameter("noise_map", noise)
        foam.set_shader_parameter("life", LIFE)
        splash.foam.material_override = foam
        splash.foam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        splash.foam.position.y = 0.06
        splash.node.add_child(splash.foam)
        splash.node.add_child(water)
        splash.node.visible = false
        add_child(splash.node)
        _splashes.append(splash)


func _material(shader: Shader, priority: int, splash: Splash) -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = shader
    # Over the water and the wakes on it.
    material.render_priority = priority
    splash.materials.append(material)
    return material


## A splash at `at` (the plane of the rules), `strength` big (1: usual), the
## water going along `heading`.
func splash(at: Vector2, strength: float, heading: float) -> void:
    var one := _splashes[_next]
    _next = (_next + 1) % MOST
    one.age = 0.0
    one.node.position = Vector3(at.x, 0.0, -at.y)
    one.node.rotation.y = -heading
    one.node.visible = true
    one.foam.scale = Vector3.ONE * FOAM_REACH * sqrt(strength)
    for material in one.materials:
        material.set_shader_parameter("since", 0.0)
        material.set_shader_parameter("strength", strength)
        material.set_shader_parameter("seed", randf())


func draw(dt: float) -> void:
    for one in _splashes:
        if not one.node.visible:
            continue
        one.age += dt
        one.node.visible = one.age < LIFE
        for material in one.materials:
            material.set_shader_parameter("since", one.age)
