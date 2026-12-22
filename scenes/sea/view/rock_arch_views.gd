class_name RockArchViews
extends Node3D

## The natural rock arches of the shallows (RockArches), drawn: arches of
## the pale karst limestone of the coasts (CoastRocks.stone_material, so that
## they weather, wet and foam as the coast does), each standing on two legs
## in the water, with fallen blocks at their feet, outside the way through.
##
## An arch is made when the sea opens: a tube swept along a curve from the
## sea bed up over the opening and down again, thick at the legs and thinner
## at the top, as the sea wears an arch through a cape; its surface pushed in
## and out by noise, cut into flat faces where the limestone broke, and
## stepped into the ledges of its layers, like the boulders of the coast.
##
## The 3D world: x to the east, y up, z to the south (z = -y of the rules).

## The legs reach this deep (metres below the water: into the sea bed, so
## that they do not end in the open water) ...
const FOOT := -12.0
## ... and the opening is this high over the water, for a span of 9 m (it
## grows with the span).
const HEIGHT := 5.5
## Steps along the curve and around it.
const ALONG := 64
const AROUND := 20


func build(rules: RockArches) -> void:
    var material := CoastRocks.stone_material()
    # Below the water, the stone is drawn again, over the water
    # (rock_under.gdshader), lest it look like glass.
    var under := ShaderMaterial.new()
    under.shader = preload("res://scenes/sea/view/rock_under.gdshader")
    under.set_shader_parameter("stone_colour", material.get_shader_parameter("stone_colour"))
    under.set_shader_parameter("noise_volume", material.get_shader_parameter("noise_volume"))
    under.render_priority = 1
    material.next_pass = under
    for k in rules.centres.size():
        var arch := MeshInstance3D.new()
        arch.mesh = arch_mesh(rules.spans[k], k)
        arch.material_override = material
        arch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
        arch.visibility_range_end = CoastRocks.DRAWN_TO
        var through := rules.throughs[k]
        var across := Vector3(through.y, 0.0, through.x)
        var forward := Vector3(through.x, 0.0, -through.y)
        var centre := rules.centres[k]
        arch.transform = Transform3D(
            Basis(across, Vector3.UP, -forward), Vector3(centre.x, 0.0, -centre.y)
        )
        add_child(arch)
        _add_blocks(rules, k, material)


## One arch, across x (its legs at x = ±(span / 2 + RockArches.LEG)), through
## along z, standing in the water at y = 0.
static func arch_mesh(span: float, seed_value: int) -> ArrayMesh:
    var noise := FastNoiseLite.new()
    noise.seed = 311 + seed_value * 17
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 5
    noise.frequency = 0.16
    var rng := RandomNumberGenerator.new()
    rng.seed = 77 + seed_value
    var half := span * 0.5 + RockArches.LEG
    var height := HEIGHT * span / 9.0
    # The curve: up the first leg, over the top (half an ellipse), down the other.
    var curve := PackedVector3Array()
    var legs := 0.42
    for i in ALONG + 1:
        var s := float(i) / ALONG
        var point: Vector3
        if s < legs * 0.5:
            point = Vector3(-half, lerpf(FOOT, height * 0.15, s / (legs * 0.5)), 0.0)
        elif s > 1.0 - legs * 0.5:
            point = Vector3(
                half, lerpf(height * 0.15, FOOT, (s - 1.0 + legs * 0.5) / (legs * 0.5)), 0.0
            )
        else:
            var u := (s - legs * 0.5) / (1.0 - legs)
            var angle := PI * (1.0 - u)
            point = Vector3(cos(angle) * half, height * 0.15 + sin(angle) * height * 0.85, 0.0)
        curve.append(point)
    # The planes along which the limestone broke (in the arch's own space,
    # around its middle), and the lean of its layers.
    var cuts: Array[Plane] = []
    for k in 6:
        var normal := Vector3(
            rng.randf_range(-0.4, 0.4), rng.randf_range(-0.2, 1.0), -1.0 if k % 2 == 0 else 1.0
        )
        cuts.append(Plane(normal.normalized(), rng.randf_range(1.8, 2.4)))
    var lean := Vector3(rng.randf_range(-0.15, 0.15), 1.0, rng.randf_range(-0.1, 0.1)).normalized()
    var layer := rng.randf_range(0.5, 0.8)

    var vertices := PackedVector3Array()
    var uvs := PackedVector2Array()
    for i in ALONG + 1:
        var s := float(i) / ALONG
        var at := curve[i]
        var tangent := (curve[mini(i + 1, ALONG)] - curve[maxi(i - 1, 0)]).normalized()
        var side := Vector3(0, 0, 1)
        # Towards the opening (under the top, inside the legs).
        var opening := tangent.cross(side).normalized()
        # At the water the legs are as wide as the rules' legs (Mira swims
        # round them, close); under it they flare to the bed. Over the opening
        # a thick slab, rounded underneath and broad on top, as the sea wears
        # an arch out of a cape.
        var top := smoothstep(0.3, 0.75, sin(PI * s))
        var inner := lerpf(RockArches.LEG * 0.95, 1.2, top)
        var outer := lerpf(RockArches.LEG * 0.95, 2.6, top)
        var deep := lerpf(RockArches.LEG * 0.95, 2.9, top)
        var flare := 1.0 + 0.5 * smoothstep(-1.0, FOOT, at.y)
        for j in AROUND:
            var angle := TAU * j / AROUND
            var across := cos(angle) * (inner if cos(angle) > 0.0 else outer)
            var direction := (opening * across + side * sin(angle) * deep) * flare
            var point := at + direction
            var normal := direction.normalized()
            var bump := noise.get_noise_3dv(point) * 0.9 + noise.get_noise_3dv(point * 3.1) * 0.2
            # Less where Mira swims by: the legs at the water.
            var free := lerpf(0.35, 1.0, maxf(top, smoothstep(-0.5, -2.0, at.y)))
            point += normal * bump * minf(inner, deep) * 0.45 * free
            # Flat faces where it broke (along the way through: its sides).
            var middle := Vector3(point.x * 0.15, point.y - height * 0.5, point.z)
            for cut in cuts:
                var beyond := cut.distance_to(middle)
                if beyond > 0.0:
                    point -= cut.normal * beyond * 0.85
                    middle -= cut.normal * beyond * 0.85
            # Worn flat on top, like the boulders of the coast.
            var crest := height + 1.2
            if point.y > crest:
                point.y = crest + (point.y - crest) * 0.3
            # The ledges of the layers, stepping in where each ends.
            var level := point.dot(lean) / layer
            var ledge := smoothstep(0.7, 1.0, level - floorf(level)) * 0.22 * free
            point -= normal * ledge
            vertices.append(point)
            uvs.append(Vector2(float(j) / AROUND, s))
    var indices := PackedInt32Array()
    for i in ALONG:
        for j in AROUND:
            var a := i * AROUND + j
            var b := i * AROUND + (j + 1) % AROUND
            var c := (i + 1) * AROUND + j
            var d := (i + 1) * AROUND + (j + 1) % AROUND
            indices.append_array([a, c, b, b, c, d])
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_TEX_UV] = uvs
    arrays[Mesh.ARRAY_INDEX] = indices
    var tool := SurfaceTool.new()
    tool.create_from_arrays(arrays)
    tool.generate_normals()
    var importer := ImporterMesh.new()
    importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
    importer.generate_lods(25.0, 60.0, [])
    return importer.get_mesh()


## Blocks fallen from the arch at the outer sides of its legs, half in the
## water, never in the way through.
func _add_blocks(rules: RockArches, k: int, material: Material) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 901 + k
    var through := rules.throughs[k]
    var across := Vector2(through.y, -through.x)
    for leg_side: float in [1.0, -1.0]:
        var leg := rules.legs[k * 2 + (0 if leg_side > 0.0 else 1)]
        for n in rng.randi_range(2, 3):
            var size := rng.randf_range(1.0, 1.8)
            var at := (
                leg
                + across * leg_side * rng.randf_range(2.2, 3.0)
                + through * rng.randf_range(-2.0, 2.0)
            )
            var block := MeshInstance3D.new()
            block.mesh = CoastRocks.boulder(rng.randi_range(0, 5) + 40 * k)
            block.material_override = material
            var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(
                Vector3(size, size * rng.randf_range(0.6, 0.9), size * rng.randf_range(0.8, 1.2))
            )
            block.transform = Transform3D(basis, Vector3(at.x, rng.randf_range(-0.6, 0.1), -at.y))
            add_child(block)
