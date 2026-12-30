class_name SeabedLife
extends Node3D

## The small life of the sea bed (assets/models/seabed/): algae, sea stars,
## sea urchins and sea cucumbers, each where it lives: the urchins, the red
## stars and the brown and red algae on the rocks of the shallows, the pale
## stars, the sea cucumbers and the green algae on the sand, a few sea
## cucumbers in the meadows. The algae sway with the sea as the seagrass does
## (seabed.gdshader).
##
## As the seagrass (Seagrass), on a grid round Mira, gathered again as she
## swims: in each square some life or none, always the same, by the bed there
## (the same depth, rock and meadows as Seagrass and sea_bed.gdshader). Each
## model is one MultiMesh.

const DIRECTORY := "seabed"
## Each model: as big as this when drawn (metres: the height of the algae,
## across the others; bigger than in life, as the small life of the sea, since
## the camera is high above), how far its top goes with the flow (a share of
## its height; the animals do not sway), where it lives, and a tint (the
## pale fan algae browner, not to be taken for litter).
const KINDS := {
    "plant_01": {"size": 0.55, "sway": 0.25, "lives": "rock", "tint": Color(0.75, 0.6, 0.42)},
    "plant_02": {"size": 0.4, "sway": 0.35, "lives": "sand"},
    "plant_03": {"size": 1.1, "sway": 0.3, "lives": "rock"},
    "plant_04": {"size": 0.75, "sway": 0.5, "lives": "sand"},
    "plant_05": {"size": 0.65, "sway": 0.45, "lives": "rock"},
    "sea_star_01": {"size": 0.6, "lives": "rock"},
    "sea_star_02": {"size": 0.65, "lives": "sand"},
    "sea_star_03": {"size": 0.5, "lives": "sand"},
    "sea_star_04": {"size": 0.55, "lives": "rock"},
    "sea_star_05": {"size": 0.3, "lives": "sand"},
    "sea_urchin_01": {"size": 0.42, "lives": "rock"},
    "sea_urchin_02": {"size": 0.4, "lives": "rock"},
    "sea_urchin_03": {"size": 0.3, "lives": "rock"},
    "sea_urchin_04": {"size": 0.42, "lives": "rock"},
    "sea_urchin_05": {"size": 0.35, "lives": "rock"},
    "sea_cucumber_01": {"size": 0.7, "lives": "sand"},
    "sea_cucumber_02": {"size": 0.8, "lives": "meadow"},
    "sea_cucumber_03": {"size": 0.55, "lives": "sand"},
    "sea_cucumber_04": {"size": 0.8, "lives": "meadow"},
    "sea_cucumber_05": {"size": 0.65, "lives": "sand"},
}
## In how many squares out of a hundred something lives, by the bed.
const SHARES := {"rock": 45, "sand": 12, "meadow": 6}
## Those of a kind live together: up to this many in a square, this far apart.
const TOGETHER := {"plant": 3, "sea_urchin": 4, "sea_star": 1, "sea_cucumber": 2}
const SPREAD := 0.9
## A square of the grid, how far round Mira, and how far she swims before the
## life is gathered again.
const SQUARE := 3.0
const REACH := 28.0
const GATHER_EVERY := 3.0
## Nothing lives shallower than this, nor nearer the coast (the cliffs stand
## 3.5 m out), nor deeper than this.
const SHALLOWEST := 0.6
const OFF_COAST := 4.0
const DEEPEST := 22.0
## Veiled as the seagrass (Seagrass.HIDDEN_AT).
const HIDDEN_AT := 9.0
const SHADER := preload("res://scenes/sea/view/seabed.gdshader")

var world: World
var _seagrass: Seagrass
var _names: Array[String] = []
var _views: Array[MultiMeshInstance3D] = []
## The materials of the algae (they feel Mira).
var _swaying: Array[ShaderMaterial] = []
var _gathered_at := Vector2.INF
var _mira_was := Vector2.INF
## The spots of the meadows' `clear` near where the life was gathered last.
var _clear_near: Array = []


## The models, each with its material; the bed as the seagrass knows it.
func build(of: World, seagrass: Seagrass, noise: NoiseTexture2D) -> void:
    world = of
    _seagrass = seagrass
    for name: String in KINDS:
        var mesh := Models.made_mesh("%s/%s" % [DIRECTORY, name])
        if mesh == null:
            continue
        var kind: Dictionary = KINDS[name]
        var material := ShaderMaterial.new()
        material.shader = SHADER
        material.set_shader_parameter("albedo_texture", Models.made_texture(mesh))
        material.set_shader_parameter("noise_map", noise)
        material.set_shader_parameter("height", maxf(mesh.get_aabb().size.y, 0.01))
        material.set_shader_parameter("sway", float(kind.get("sway", 0.0)))
        var tint: Color = kind.get("tint", Color.WHITE)
        material.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
        material.render_priority = 1
        material.set_shader_parameter("seen_from_mira", REACH - GATHER_EVERY)
        if kind.has("sway"):
            _swaying.append(material)
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_custom_data = true
        multimesh.mesh = mesh
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.material_override = material
        view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(view)
        _names.append(name)
        _views.append(view)


func _process(delta: float) -> void:
    if _views.is_empty() or world == null or not _seagrass.is_ready():
        return
    var at := world.swimmer.position
    var velocity := Vector2.ZERO
    if _mira_was != Vector2.INF:
        velocity = ((at - _mira_was) / maxf(delta, 0.001)).limit_length(Seagrass.MIRA_FASTEST)
    _mira_was = at
    for material in _swaying:
        material.set_shader_parameter("mira", Vector3(at.x, 0.0, -at.y))
        material.set_shader_parameter("mira_velocity", Vector3(velocity.x, 0.0, -velocity.y))
    if at.distance_to(_gathered_at) > GATHER_EVERY:
        _gather(at)


## The life in the squares round `at` (the rules' plane).
func _gather(at: Vector2) -> void:
    _gathered_at = at
    var buffers: Array[PackedFloat32Array] = []
    buffers.resize(_names.size())
    var by_bed := {"rock": [], "sand": [], "meadow": []}
    for k in _names.size():
        by_bed[KINDS[_names[k]]["lives"]].append(k)
    var low := Vector2i(floori((at.x - REACH) / SQUARE), floori((at.y - REACH) / SQUARE))
    var high := Vector2i(floori((at.x + REACH) / SQUARE), floori((at.y + REACH) / SQUARE))
    _clear_near = _seagrass.clear.filter(
        func(spot: Vector2) -> bool: return spot.distance_to(at) < REACH + SQUARE + Seagrass.CLEAR
    )
    for x in range(low.x, high.x + 1):
        for y in range(low.y, high.y + 1):
            # Each square has its own life, always the same.
            var seed := absi(hash(Vector2i(x, y) * 7 + Vector2i(3, 1)))
            var p := Vector2(
                (x + 0.2 + 0.6 * float(seed % 1000) / 1000.0) * SQUARE,
                (y + 0.2 + 0.6 * float(seed / 1000 % 1000) / 1000.0) * SQUARE
            )
            if p.distance_to(at) > REACH:
                continue
            var bed := _bed(p)
            if bed == "" or seed / 1000000 % 100 >= int(SHARES[bed]):
                continue
            var kinds: Array = by_bed[bed]
            if kinds.is_empty():
                continue
            var k: int = kinds[seed / 100 % kinds.size()]
            var name := _names[k]
            var group := name.substr(0, name.rfind("_"))
            var count := 1 + seed / 7 % int(TOGETHER[group])
            for n in count:
                var one := absi(hash(seed + n * 101))
                var spot := p
                if n > 0:
                    spot += Vector2.from_angle(float(one % 6283) / 1000.0) * SPREAD
                buffers[k].append_array(_row(name, spot, one))
    for k in _views.size():
        var multimesh := _views[k].multimesh
        multimesh.instance_count = buffers[k].size() / 16
        if multimesh.instance_count > 0:
            multimesh.buffer = buffers[k]
        _views[k].custom_aabb = AABB(
            Vector3(at.x - REACH - 4.0, -DEEPEST - 4.0, -at.y - REACH - 4.0),
            Vector3(REACH * 2.0 + 8.0, DEEPEST + 6.0, REACH * 2.0 + 8.0)
        )


## What the bed is at `p`: "rock", "sand", "meadow", or "" where nothing lives.
func _bed(p: Vector2) -> String:
    if world.region.distance(p) < OFF_COAST:
        return ""
    if _clear_near.any(func(spot: Vector2) -> bool: return spot.distance_to(p) < Seagrass.CLEAR):
        return ""
    var depth := _seagrass.bed_depth(p)
    if depth < SHALLOWEST or depth > DEEPEST:
        return ""
    if _seagrass.rocky_at(p, depth) > 0.5:
        return "rock"
    if _seagrass.meadow_at(p, depth) > 0.5:
        return "meadow"
    return "sand"


## One of a kind at `p` (the rules' plane), turned and sized by `one`, as the
## multimesh keeps it with its custom data (veil, depth, a number of its own).
func _row(name: String, p: Vector2, one: int) -> PackedFloat32Array:
    var depth := _seagrass.bed_depth(p)
    var mesh := _views[_names.find(name)].multimesh.mesh
    var extent := mesh.get_aabb().size
    var made: float = extent.y if KINDS[name].has("sway") else maxf(extent.x, extent.z)
    var size := float(KINDS[name]["size"]) / maxf(made, 0.001)
    size *= 0.8 + 0.4 * float(one / 10 % 100) / 100.0
    var basis := Basis(Vector3.UP, float(one % 6283) / 1000.0).scaled(Vector3.ONE * size)
    # Sunk a little into the bed, so that it does not float on its bumps.
    var o := Vector3(p.x, -depth - 0.03, -p.y)
    var b := basis
    return PackedFloat32Array(
        [
            b.x.x,
            b.y.x,
            b.z.x,
            o.x,
            b.x.y,
            b.y.y,
            b.z.y,
            o.y,
            b.x.z,
            b.y.z,
            b.z.z,
            o.z,
            clampf(depth / HIDDEN_AT, 0.2, 0.85),
            depth,
            float(one % 997) / 997.0,
            0.0
        ]
    )
