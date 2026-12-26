class_name FishViews
extends Node3D

## The fish of the sea (Fish), drawn: each kind by its models (its own,
## assets/models/<kind>.glb, and its variants, assets/models/fish/<kind>_NN.glb:
## slender, robust, pale, dark and young), each model one MultiMesh; every fish
## keeps one of them for life, so that a shoal is many different fish. Until a
## kind has a model, a tinted shape stands in for it.

## Fish are drawn this near Mira, at most this many of a model.
const REACH := 160.0
const MOST := 200
const VARIANTS := "fish"
const COLOURS := {
    "mullet": Color(0.62, 0.66, 0.7),
    "sea_bream": Color(0.78, 0.8, 0.78),
    "sardine": Color(0.45, 0.62, 0.75),
    "garfish": Color(0.4, 0.65, 0.55),
    "flatfish": Color(0.72, 0.65, 0.5),
    "hake": Color(0.55, 0.56, 0.6),
    # PLACEHOLDER(mission-assets): the dentex is a tinted shape until it has a model.
    "dentex": Color(0.62, 0.55, 0.6),
}
const SHADER := preload("res://scenes/sea/view/fish.gdshader")

## The views of each kind: kind -> Array of MultiMeshInstance3D (its models).
var _views := {}
## The length of each kind's own model (its variants are sized by it, so that
## the young ones stay small).
var _lengths := {}


func build(to_sun: Vector3) -> void:
    for kind: String in Fish.KINDS:
        var own := Models.fish_mesh(kind)
        var meshes: Array[Mesh] = []
        if own != null:
            meshes.append(own)
            _lengths[kind] = Models.length_of_mesh(own)
            for n in range(2, 10):
                var variant := Models.made_mesh("%s/%s_%02d" % [VARIANTS, kind, n])
                if variant != null:
                    meshes.append(variant)
        var views: Array[MultiMeshInstance3D] = []
        if meshes.is_empty():
            views.append(_view(_shape(), null, kind, to_sun))
        for mesh in meshes:
            views.append(_view(mesh, mesh, kind, to_sun))
        _views[kind] = views


## Puts the living fish near `at` (the rules' plane) in their views.
func draw(fish: Array[Fish], at: Vector2) -> void:
    var counts := {}
    for one in fish:
        if not one.alive or one.position.distance_to(at) > REACH:
            continue
        var views: Array = _views[one.kind]
        var own := fposmod(one.get_instance_id() * 0.6180339, 1.0)
        # Its model, for life (by a number of its own, not the same as `own`).
        var view: MultiMeshInstance3D = views[int(
            fposmod(one.get_instance_id() * 0.7548777, 1.0) * views.size()
        )]
        var multimesh := view.multimesh
        var count: int = counts.get(view, 0)
        if count >= multimesh.instance_count:
            continue
        var size: float = Fish.KINDS[one.kind]["length"]
        var flat := one.kind == "flatfish"
        var depth := -1.6 if flat else -0.5 - 0.3 * sin(one.phase * 3.0)
        var basis: Basis
        if _lengths.has(one.kind):
            # A made model faces +Z, ours -Z; scaled to the length of its kind,
            # give or take, and swimming with its body (fish.gdshader).
            var scale := size / maxf(float(_lengths[one.kind]), 0.01) * (0.85 + 0.3 * own)
            basis = Basis(Vector3.UP, PI - one.heading).scaled_local(Vector3.ONE * scale)
            var top: float = Fish.KINDS[one.kind]["speed"]
            multimesh.set_instance_custom_data(count, Color(own, one.speed / top, 0, 0))
        else:
            basis = Basis(Vector3.UP, -one.heading).scaled_local(
                Vector3(size * (0.6 if flat else 0.25), size * (0.1 if flat else 0.3), size) * 1.6
            )
            multimesh.set_instance_color(count, COLOURS.get(one.kind, Color.SILVER))
        multimesh.set_instance_transform(
            count, Transform3D(basis, Vector3(one.position.x, depth, -one.position.y))
        )
        counts[view] = count + 1
    for kind: String in _views:
        for view: MultiMeshInstance3D in _views[kind]:
            view.multimesh.visible_instance_count = counts.get(view, 0)


## A view of a kind: of a made model (`made`), or of a stand-in shape.
func _view(mesh: Mesh, made: Mesh, kind: String, to_sun: Vector3) -> MultiMeshInstance3D:
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_colors = made == null
    multimesh.use_custom_data = made != null
    multimesh.mesh = mesh
    multimesh.instance_count = MOST
    multimesh.visible_instance_count = 0
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if made != null:
        # Each swims with its body and has its own look (fish.gdshader).
        var material := ShaderMaterial.new()
        material.shader = SHADER
        material.set_shader_parameter("atlas", Models.made_texture(made))
        material.set_shader_parameter("head", made.get_aabb().end.z)
        material.set_shader_parameter("tail", made.get_aabb().position.z)
        material.set_shader_parameter("flatfish", kind == "flatfish")
        material.set_shader_parameter("to_sun", to_sun)
        view.material_override = material
    add_child(view)
    return view


func _shape() -> Mesh:
    var body := SphereMesh.new()
    body.radius = 0.5
    body.height = 1.0
    body.radial_segments = 8
    body.rings = 4
    var material := StandardMaterial3D.new()
    material.vertex_color_use_as_albedo = true
    material.roughness = 0.3
    material.metallic_specular = 0.8
    body.material = material
    return body
