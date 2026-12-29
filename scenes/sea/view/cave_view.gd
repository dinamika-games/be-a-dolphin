class_name CaveView
extends Node

## The caves as the player sees them (DESIGN.md, section 4, "Caves"), and the
## rock arches of the shallows (RockArchViews).
##
## When Mira dives into a cave, the sea fades to black and her sonar takes
## its place (sonar.gdshader): black and white only, the walls soft white
## where the echoes of her clicks come back, the light falling in through
## the mouth and the cracks of the roof, and Mira swimming up the screen,
## her breath an arc around her. Meanwhile the 3D sea is not drawn at all.
## The sonar is drawn at half the size of the screen and stretched: its
## edges are soft anyway, and so it costs little on a weak graphics card.

const SONAR_SHADER := preload("res://scenes/sea/view/sonar.gdshader")
## The sonar is drawn at this share of the screen's size.
const SCALE := 0.5
## The picture is this many metres high, and looks this far ahead of Mira.
const VIEW_HEIGHT := 55.0
const LOOK_AHEAD := 9.0
## Diving in and coming out fade over this many seconds.
const FADE_TIME := 0.8
## How quickly the picture turns after Mira (per second).
const TURN_RATE := 2.5
## As many capsules as the shader takes (sonar.gdshader).
const CAPSULES := 40
const FIND_KINDS := {
    "conger": 0.0, "jegi": 0.0, "character": 0.0, "lobsters": 1.0, "lost": 2.0, "air": 3.0
}

var sea: Sea
var arches: RockArchViews

var _viewport := SubViewport.new()
var _material := ShaderMaterial.new()
var _picture := TextureRect.new()
var _cave: Cave = null
var _fade := 0.0
var _eye_heading := 0.0
var _tail := 0.0


func _init(sea_scene: Sea) -> void:
    sea = sea_scene
    # (Here, not in the tree: while the sea loads, on another thread.)
    arches = RockArchViews.new()
    add_child(arches)
    arches.build(sea.world.caves.arches)


func _ready() -> void:
    _viewport.disable_3d = true
    _viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
    add_child(_viewport)
    var rect := ColorRect.new()
    rect.set_anchors_preset(Control.PRESET_FULL_RECT)
    _material.shader = SONAR_SHADER
    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
    noise.fractal_octaves = 3
    noise.frequency = 1.0 / 16.0
    var texture := NoiseTexture2D.new()
    texture.width = 256
    texture.height = 256
    texture.seamless = true
    texture.generate_mipmaps = true
    texture.noise = noise
    _material.set_shader_parameter("noise", texture)
    _material.set_shader_parameter("echo_speed", Caves.ECHO_SPEED)
    _material.set_shader_parameter("echo_reach", Caves.ECHO_REACH)
    _material.set_shader_parameter("view_height", VIEW_HEIGHT)
    rect.material = _material
    _viewport.add_child(rect)

    # Over the picture of the sea (layer 0), under the HUD (layer 1, added
    # after this one).
    var layer := CanvasLayer.new()
    layer.layer = 1
    add_child(layer)
    _picture.texture = _viewport.get_texture()
    _picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _picture.stretch_mode = TextureRect.STRETCH_SCALE
    _picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    _picture.set_anchors_preset(Control.PRESET_FULL_RECT)
    _picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _picture.visible = false
    layer.add_child(_picture)


func _process(delta: float) -> void:
    var caves := sea.world.caves
    if caves.inside != null and caves.inside != _cave:
        _cave = caves.inside
        _set_up(_cave)
        _eye_heading = sea.world.swimmer.heading
    var wanted := 1.0 if caves.inside != null else 0.0
    _fade = move_toward(_fade, wanted, delta / FADE_TIME)
    var showing := _fade > 0.0 and _cave != null
    _picture.visible = showing
    _viewport.render_target_update_mode = (
        SubViewport.UPDATE_ALWAYS if showing else SubViewport.UPDATE_DISABLED
    )
    # Under the full sonar, the sea is not drawn.
    sea.view.render_target_update_mode = (
        SubViewport.UPDATE_DISABLED if _fade >= 1.0 else SubViewport.UPDATE_ALWAYS
    )
    if not showing:
        return
    var screen := get_viewport().get_visible_rect().size
    _viewport.size = Vector2i(roundi(screen.x * SCALE), roundi(screen.y * SCALE))
    # First the sea goes dark, then the echoes come.
    _picture.modulate.a = smoothstep(0.0, 0.5, _fade)
    _material.set_shader_parameter("fade", smoothstep(0.4, 1.0, _fade))
    _material.set_shader_parameter("aspect", screen.x / maxf(screen.y, 1.0))
    _draw(caves, delta)


## What stays the same in a cave: its passages, its light and what it holds.
func _set_up(cave: Cave) -> void:
    var capsules := PackedVector4Array()
    for k in cave.from.size():
        capsules.append(Vector4(cave.from[k].x, cave.from[k].y, cave.to[k].x, cave.to[k].y))
    capsules.resize(CAPSULES)
    _material.set_shader_parameter("capsules", capsules)
    _material.set_shader_parameter("capsule_count", mini(cave.from.size(), CAPSULES))
    var lights := PackedVector4Array()
    for k in cave.data.mouths.size():
        var at := cave.nodes[cave.data.mouths[k]] + cave.outward[k] * 5.0
        lights.append(Vector4(at.x, at.y, 16.0, 0.9))
    for node in cave.data.lights:
        var at := cave.nodes[node]
        lights.append(Vector4(at.x, at.y, cave.radii[node] * 1.1, 0.3))
    _material.set_shader_parameter("light_count", mini(lights.size(), 8))
    lights.resize(8)
    _material.set_shader_parameter("lights", lights)
    var finds := PackedVector4Array()
    for j in cave.data.find_nodes.size():
        var kind := cave.data.find_kinds[j]
        if not FIND_KINDS.has(kind):
            continue
        var at := cave.nodes[cave.data.find_nodes[j]]
        finds.append(Vector4(at.x, at.y, FIND_KINDS[kind], j * 2.1 + 0.7))
    _material.set_shader_parameter("find_count", mini(finds.size(), 4))
    finds.resize(4)
    _material.set_shader_parameter("finds", finds)


## What changes: Mira, the picture following her, the clicks, the walls
## heard, her breath and the way out.
func _draw(caves: Caves, delta: float) -> void:
    var swimmer := sea.world.swimmer
    var turn := wrapf(swimmer.heading - _eye_heading, -PI, PI)
    _eye_heading = wrapf(_eye_heading + turn * minf(1.0, delta * TURN_RATE), -PI, PI)
    var ahead := Vector2(sin(_eye_heading), cos(_eye_heading))
    var eye := swimmer.position + ahead * LOOK_AHEAD
    _material.set_shader_parameter("eye", eye)
    _material.set_shader_parameter("eye_heading", _eye_heading)
    _material.set_shader_parameter("mira", swimmer.position)
    _material.set_shader_parameter("mira_heading", swimmer.heading)
    _tail += delta * (2.5 + swimmer.speed * 7.0)
    _material.set_shader_parameter("tail", sin(_tail) * (0.4 + swimmer.speed))
    _material.set_shader_parameter("breath", caves.breath)
    _material.set_shader_parameter("breath_low", 1.0 if caves.turning_back else 0.0)

    var cave := _cave
    var count := mini(cave.from.size(), CAPSULES)
    var on_way := {}
    if caves.turning_back:
        for point in caves.way:
            on_way[cave.node_at(point)] = true
    var info := PackedVector4Array()
    for k in count:
        var a := cave.ends_a[k]
        var b := cave.ends_b[k]
        var way := on_way.has(a) and (b < 0 or on_way.has(b))
        var heard := k < caves.heard.size() and caves.heard[k] == 1
        info.append(Vector4(cave.widths[k], 1.0 if heard else 0.0, 1.0 if way else 0.0, 0.0))
    info.resize(CAPSULES)
    _material.set_shader_parameter("capsule_info", info)

    var clicks := PackedVector4Array()
    var entries := PackedVector4Array()
    entries.resize(Caves.CLICKS * CAPSULES)
    for j in Caves.CLICKS:
        if j >= caves.clicks.size() or caves.inside == null:
            clicks.append(Vector4.ZERO)
            continue
        var click: Dictionary = caves.clicks[j]
        var at: Vector2 = click["at"]
        clicks.append(Vector4(at.x, at.y, caves.time - float(click["time"]), 1.0))
        var entry: PackedVector2Array = click["entry"]
        var far: PackedFloat32Array = click["far"]
        for k in mini(entry.size(), CAPSULES):
            entries[j * CAPSULES + k] = Vector4(entry[k].x, entry[k].y, minf(far[k], 1.0e5), 0.0)
    _material.set_shader_parameter("clicks", clicks)
    _material.set_shader_parameter("click_entries", entries)
