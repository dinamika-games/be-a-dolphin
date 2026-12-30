class_name CoastRocks
extends Node3D

## The rocks of the coasts (DESIGN.md, section 15): boulders of pale karst
## limestone along every coast, half in the water, bigger under the cliffs, so
## that the coast is a rugged shore rather than a line.
##
## The boulders are a few shapes made when the sea opens: a finely divided
## sphere pushed in and out by noise, flattened and broken into the ledges of
## layered limestone, with smooth normals. Each shape is drawn many times (a
## MultiMesh per shape and tile), turned, stretched and sunk differently.
##
## The 3D world: x to the east, y up, z to the south (z = -y of the rules).

const ROCK_SHADER := preload("res://scenes/sea/view/rock.gdshader")
## How many shapes of boulders.
const SHAPES := 6
## How finely the sphere of a boulder is divided (4: 5120 triangles; Godot
## makes the levels of detail for the distance).
const DIVISIONS := 4
## A cluster of boulders along the coast every this many metres: big blocks
## on the edge of the land, which break its line, and smaller boulders at the
## foot of the cliff in the water; this many of each, this big across
## (metres), bigger where the coast is high.
const STEP := 7.0
const BLOCKS := Vector2i(1, 2)
const BLOCK_SIZE := Vector2(3.0, 7.5)
const BOULDERS := Vector2i(1, 3)
const BOULDER_SIZE := Vector2(1.2, 3.5)
## Mira never comes nearer the coast than this (Swimmer), so the boulders
## stay within it: she never swims through one.
const REACH := 4.0
## The rocks are drawn in tiles this big (metres), this far.
const TILE := 60.0
const DRAWN_TO := 650.0
## The noise volume of the shader: voxels across, and cells of the noise.
const NOISE_SIZE := 64
const NOISE_CELLS := 8

static var _noise_volume: ImageTexture3D = null

var _shapes: Array[ArrayMesh] = []


## The material of the rock of the coasts: rock.gdshader with the scanned
## limestone (assets/textures/, CC0 from Poly Haven).
static func stone_material() -> ShaderMaterial:
    var material := ShaderMaterial.new()
    material.shader = ROCK_SHADER
    material.set_shader_parameter(
        "stone_colour", load("res://assets/textures/marble_cliff_05_diff_1k.jpg")
    )
    material.set_shader_parameter(
        "stone_normal", load("res://assets/textures/marble_cliff_05_nor_1k.jpg")
    )
    material.set_shader_parameter("noise_volume", noise_volume())
    return material


## A seamless volume of smooth noise (four octaves), NOISE_CELLS cells of the
## noise across, for the shader to look up instead of computing it: the
## hashes of a procedural noise, many times a pixel, cost the GPU dearly.
static func noise_volume() -> ImageTexture3D:
    if _noise_volume == null:
        var noise := FastNoiseLite.new()
        noise.seed = 23
        noise.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
        noise.fractal_type = FastNoiseLite.FRACTAL_FBM
        noise.fractal_octaves = 4
        noise.fractal_lacunarity = 2.0
        noise.frequency = float(NOISE_CELLS) / NOISE_SIZE
        var images := noise.get_seamless_image_3d(NOISE_SIZE, NOISE_SIZE, NOISE_SIZE)
        _noise_volume = ImageTexture3D.new()
        _noise_volume.create(
            images[0].get_format(), NOISE_SIZE, NOISE_SIZE, NOISE_SIZE, false, images
        )
    return _noise_volume


## The boulders keep clear of `stairs` ([foot, out, width], Sights.stairs):
## none on the steps nor in the water in front of them.
func build(region: Region, islands: Islands, stairs: Array[Array] = []) -> void:
    var material := stone_material()
    for shape in SHAPES:
        _shapes.append(boulder(shape))
    var rng := RandomNumberGenerator.new()
    rng.seed = 11
    # The boulders of each tile, by shape.
    var tiles := {}
    for ring in region.islands:
        var count := ring.size()
        var along := 0.0
        for i in count:
            var p := ring[i]
            var q := ring[(i + 1) % count]
            var edge := p.distance_to(q)
            if edge < 0.01:
                continue
            # Outwards is to the right of the coast (the land is on its left).
            var out := Vector2(q.y - p.y, p.x - q.x) / edge
            var at := STEP - along
            while at < edge:
                var base := p.lerp(q, at / edge)
                # Under the high cliffs (Cliffs), the blocks of the cliff are
                # the rock; the boulders would hang in the air.
                if islands.cliffs.lift(base, 0.0) > 1.0:
                    at += STEP
                    continue
                var high := clampf((islands.coast_height(base) - 1.0) / 4.0, 0.0, 1.0)
                var along_coast := (q - p) / edge
                var blocks := rng.randi_range(BLOCKS.x, BLOCKS.y)
                for k in blocks + rng.randi_range(BOULDERS.x, BOULDERS.y + roundi(high)):
                    var block := k < blocks
                    var range_of := BLOCK_SIZE if block else BOULDER_SIZE
                    var size := (
                        lerpf(range_of.x, range_of.y, pow(rng.randf(), 1.5)) * (0.8 + 0.4 * high)
                    )
                    # Blocks on the edge, mostly on the land; boulders at the
                    # foot of the cliff (which reaches out about 2 m). None
                    # out where Mira swims.
                    var out_by := (
                        rng.randf_range(-size * 0.6, 0.5)
                        if block
                        else rng.randf_range(0.5, REACH - size * 0.45)
                    )
                    var spot := (
                        base + out * out_by + along_coast * rng.randf_range(-0.5, 0.5) * STEP
                    )
                    if region.distance(spot) + size * 0.45 > REACH:
                        continue
                    # Not in the stone of a pier, nor on the stairs.
                    if region.on_pier(spot, size * 0.5 + 0.5):
                        continue
                    if _on_stairs(spot, size, stairs):
                        continue
                    var turn := Basis(Vector3.UP, rng.randf() * TAU)
                    var tilt := Basis(Vector3(1, 0, 0), rng.randf_range(-0.3, 0.3))
                    var stretch := Basis.from_scale(
                        (
                            Vector3(
                                size * rng.randf_range(0.9, 1.4),
                                size * rng.randf_range(0.45, 0.8),
                                size * rng.randf_range(0.75, 1.1)
                            )
                            * 0.5
                        )
                    )
                    # Boulders sunk so that a third to two thirds stand above
                    # the water; blocks rise a little over the land.
                    var height := size * rng.randf_range(-0.15, 0.2)
                    if block:
                        # On the land: between the height at the coast and
                        # the height of the land inland (its triangles are
                        # about Islands.SPACING across), standing out of it.
                        var inland := clampf(-region.distance(spot) / Islands.SPACING, 0.0, 1.0)
                        var ground := lerpf(
                            islands.coast_height(spot), islands.height_at(spot), inland
                        )
                        height = ground + size * rng.randf_range(0.0, 0.18)
                    var place := Transform3D(
                        turn * tilt * stretch, Vector3(spot.x, height, -spot.y)
                    )
                    var key := Vector2i(floori(spot.x / TILE), floori(-spot.y / TILE))
                    if not tiles.has(key):
                        tiles[key] = []
                        for shape in SHAPES:
                            tiles[key].append([])
                    tiles[key][rng.randi() % SHAPES].append(place)
                at += STEP
            along = fposmod(along + edge, STEP)
    for key: Vector2i in tiles:
        for shape in SHAPES:
            var places: Array = tiles[key][shape]
            if places.is_empty():
                continue
            var multimesh := MultiMesh.new()
            multimesh.transform_format = MultiMesh.TRANSFORM_3D
            multimesh.mesh = _shapes[shape]
            multimesh.instance_count = places.size()
            for k in places.size():
                multimesh.set_instance_transform(k, places[k])
            var instance := MultiMeshInstance3D.new()
            instance.multimesh = multimesh
            instance.material_override = material
            instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            instance.visibility_range_end = DRAWN_TO
            add_child(instance)
            LoadingCover.tick()


## A boulder of about a unit across: a divided sphere pushed in and out by
## noise, its top flattened, broken into ledges, with smooth normals.
static func boulder(seed: int) -> ArrayMesh:
    var noise := FastNoiseLite.new()
    noise.seed = 101 + seed * 37
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.fractal_type = FastNoiseLite.FRACTAL_FBM
    noise.fractal_octaves = 5
    noise.frequency = 0.9
    var cracks := FastNoiseLite.new()
    cracks.seed = 7 + seed * 13
    cracks.noise_type = FastNoiseLite.TYPE_CELLULAR
    cracks.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
    cracks.frequency = 1.6
    var rng := RandomNumberGenerator.new()
    rng.seed = seed
    # The layers of the limestone: how thick, and how they lean.
    var layer := rng.randf_range(0.18, 0.3)
    var lean := (
        Vector3(rng.randf_range(-0.25, 0.25), 1.0, rng.randf_range(-0.25, 0.25)).normalized()
    )
    # The planes along which the block broke off: flat faces, as limestone
    # breaks.
    var cuts: Array[Plane] = []
    for k in rng.randi_range(4, 7):
        var normal := Vector3(
            rng.randf_range(-1, 1), rng.randf_range(-0.6, 1.0), rng.randf_range(-1, 1)
        )
        cuts.append(Plane(normal.normalized(), rng.randf_range(0.55, 0.85)))
    var sphere := _sphere(DIVISIONS)
    var vertices: PackedVector3Array = sphere[0]
    var indices: PackedInt32Array = sphere[1]
    for k in vertices.size():
        var direction := vertices[k]
        var radius := 1.0 + 0.32 * noise.get_noise_3dv(direction * 1.2)
        # Cracks between blocks.
        radius -= 0.08 * (1.0 - smoothstep(0.0, 0.12, cracks.get_noise_3dv(direction)))
        var point := direction * radius
        for cut in cuts:
            var beyond := cut.distance_to(point)
            if beyond > 0.0:
                # Mostly flat, a little rough.
                point -= cut.normal * beyond * (0.9 + 0.1 * noise.get_noise_3dv(point * 4.0))
        # Flattened on top, as the sea and the rain wear the limestone.
        point.y = point.y if point.y < 0.45 else 0.45 + (point.y - 0.45) * 0.35
        # The ledges of the layers: along the lean, each layer steps back a
        # little where the next one begins.
        var level := point.dot(lean) / layer
        var step := level - floorf(level)
        var ledge := smoothstep(0.75, 1.0, step) * 0.07
        point -= Vector3(point.x, 0.0, point.z).normalized() * ledge
        vertices[k] = point * 0.5
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_INDEX] = indices
    var tool := SurfaceTool.new()
    tool.create_from_arrays(arrays)
    tool.generate_normals()
    var importer := ImporterMesh.new()
    importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, tool.commit_to_arrays())
    importer.generate_lods(25.0, 60.0, [])
    return importer.get_mesh()


## A sphere of unit radius, an icosahedron divided `divisions` times: the
## vertices (each shared by its triangles) and the indices.
static func _sphere(divisions: int) -> Array:
    var t := (1.0 + sqrt(5.0)) / 2.0
    var vertices := PackedVector3Array()
    for corner: Vector3 in [
        Vector3(-1, t, 0),
        Vector3(1, t, 0),
        Vector3(-1, -t, 0),
        Vector3(1, -t, 0),
        Vector3(0, -1, t),
        Vector3(0, 1, t),
        Vector3(0, -1, -t),
        Vector3(0, 1, -t),
        Vector3(t, 0, -1),
        Vector3(t, 0, 1),
        Vector3(-t, 0, -1),
        Vector3(-t, 0, 1),
    ]:
        vertices.append(corner.normalized())
    var faces := PackedInt32Array(
        [
            0,
            11,
            5,
            0,
            5,
            1,
            0,
            1,
            7,
            0,
            7,
            10,
            0,
            10,
            11,
            1,
            5,
            9,
            5,
            11,
            4,
            11,
            10,
            2,
            10,
            7,
            6,
            7,
            1,
            8,
            3,
            9,
            4,
            3,
            4,
            2,
            3,
            2,
            6,
            3,
            6,
            8,
            3,
            8,
            9,
            4,
            9,
            5,
            2,
            4,
            11,
            6,
            2,
            10,
            8,
            6,
            7,
            9,
            8,
            1,
        ]
    )
    for division in divisions:
        var middles := {}
        var finer := PackedInt32Array()
        for f in range(0, faces.size(), 3):
            var corners := [faces[f], faces[f + 1], faces[f + 2]]
            var between: Array[int] = []
            for e in 3:
                var a: int = corners[e]
                var b: int = corners[(e + 1) % 3]
                var key := Vector2i(mini(a, b), maxi(a, b))
                if not middles.has(key):
                    middles[key] = vertices.size()
                    vertices.append(((vertices[a] + vertices[b]) * 0.5).normalized())
                between.append(middles[key])
            finer.append_array([corners[0], between[0], between[2]])
            finer.append_array([corners[1], between[1], between[0]])
            finer.append_array([corners[2], between[2], between[1]])
            finer.append_array([between[0], between[1], between[2]])
        faces = finer
    # Godot's front faces wind clockwise, the icosahedron's the other way.
    for f in range(0, faces.size(), 3):
        var first := faces[f + 1]
        faces[f + 1] = faces[f + 2]
        faces[f + 2] = first
    return [vertices, faces]


## Whether a boulder this big at `spot` would lie on stairs or in the water in
## front of them (`stairs`: [foot, out, width]).
static func _on_stairs(spot: Vector2, size: float, stairs: Array[Array]) -> bool:
    for one: Array in stairs:
        var foot: Vector2 = one[0]
        if spot.distance_squared_to(foot) > 400.0:
            continue
        var out: Vector2 = one[1]
        var from_foot := spot - foot
        var along := from_foot.dot(out)
        var across := absf(from_foot.dot(Vector2(-out.y, out.x)))
        if across < float(one[2]) * 0.5 + size * 0.5 + 0.8 and along > -12.0 and along < 6.0:
            return true
    return false
