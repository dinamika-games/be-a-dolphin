class_name ActivityRings
extends Node3D

## The rings of the activities on the water (Activities.rings, TODO.md item
## 3): a start of each kind in its colour, with a glowing post to be seen from
## afar; during a race the next ring bright and the one after faint, during
## herding the cove the shoal must reach. Simple glowing shapes, unshaded, so
## they read by day and by night.

const COLOURS := {
    "race": Color(1.0, 0.82, 0.25),
    "herd": Color(0.45, 0.95, 0.5),
    "frenzy": Color(1.0, 0.45, 0.3),
    "next": Color(1.0, 0.95, 0.7),
    "later": Color(1.0, 0.95, 0.7, 0.35),
    "goal": Color(0.45, 0.95, 0.5),
    # The race of two players (TwoPlayerGame): each one's next ring in the
    # player's colour (StartStyle.PLAYER_COLOURS).
    "next_0": StartStyle.PLAYER_COLOURS[0],
    "next_1": StartStyle.PLAYER_COLOURS[1],
}
## A ring's size: its middle (Activities.RING), the post's height.
const POST := 7.0
## Seen this far (the haze hides the rest).
const SEEN := 800.0

var _rings: Array[Node3D] = []


func draw(world: World) -> void:
    var wanted := world.game.rings(world) if world.game != null else world.activities.rings()
    while _rings.size() < wanted.size():
        _rings.append(_ring())
    for k in _rings.size():
        var ring := _rings[k]
        ring.visible = k < wanted.size()
        if not ring.visible:
            continue
        var at: Vector2 = wanted[k][0]
        var which: String = wanted[k][1]
        ring.position = Vector3(at.x, 0.15 + sin(world.time * 2.0 + k) * 0.05, -at.y)
        var colour: Color = COLOURS.get(which, Color.WHITE)
        var torus := ring.get_node("Torus") as MeshInstance3D
        (torus.material_override as StandardMaterial3D).albedo_color = colour
        var post := ring.get_node("Post") as MeshInstance3D
        post.visible = which in ["race", "herd", "frenzy", "next", "goal", "next_0", "next_1"]
        (post.material_override as StandardMaterial3D).albedo_color = Color(colour, 0.45)
        # The start being counted down in pulses.
        var pulse := 1.0
        if not world.activities.is_running() and world.activities.holding == k:
            pulse = 1.0 + 0.12 * sin(world.time * 12.0)
        ring.scale = Vector3.ONE * pulse


func _ring() -> Node3D:
    var ring := Node3D.new()
    var torus := MeshInstance3D.new()
    torus.name = "Torus"
    var mesh := TorusMesh.new()
    mesh.inner_radius = Activities.RING - 0.9
    mesh.outer_radius = Activities.RING
    mesh.rings = 48
    torus.mesh = mesh
    torus.material_override = _glow()
    torus.visibility_range_end = SEEN
    torus.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ring.add_child(torus)
    var post := MeshInstance3D.new()
    post.name = "Post"
    var column := CylinderMesh.new()
    column.top_radius = 0.25
    column.bottom_radius = 0.25
    column.height = POST
    post.mesh = column
    post.position.y = POST * 0.5
    post.material_override = _glow()
    post.visibility_range_end = SEEN
    post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ring.add_child(post)
    add_child(ring)
    return ring


static func _glow() -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.no_depth_test = false
    return material
