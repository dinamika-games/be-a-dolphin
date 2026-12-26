class_name Models
extends RefCounted

## The models of the animals, the boats and the things (DESIGN.md, section 15).
## A model made for the game lies in assets/models/<name>.glb (the names of the
## prompts in CONTRIBUTING.md: real size in metres, +Y up, the front to +Z);
## until it exists, a simple shape built here stands in for it, readable from
## above: a clear silhouette and clear colours.
##
## Every model faces -Z (the forward of a node), with its middle at the origin.

const DIRECTORY := "res://assets/models"
## Which model file each kind or character uses.
const FILES := {
    "kora": "kora_turtle",
    "turtle": "kora_turtle",
    "jegi": "jegi_conger",
    "eel": "jegi_conger",
    "shark": "blue_shark",
    "gull": "gull",
    "yellow_boat": "research_boat",
    "fishing_boat": "fishing_boat",
    "sailing_1": "sailing_boat",
    "sailing_2": "sailing_boat",
    "ferry": "ferry",
    # The ferries and the sailing boats of the pack
    # adriatic-ferries-and-sailboats-20-assets (assets/models/boats/).
    "ferry_01": "boats/ferry_01_double_ended_island_ro_ro",
    "ferry_02": "boats/ferry_02_classic_coastal_passenger",
    "ferry_03": "boats/ferry_03_fast_passenger_catamaran",
    "ferry_04": "boats/ferry_04_large_ro_ro_island",
    "ferry_05": "boats/ferry_05_small_open_vehicle_ferry",
    "ferry_06": "boats/ferry_06_traditional_island_mailboat",
    "ferry_07": "boats/ferry_07_coastal_passenger_ferry",
    "ferry_08": "boats/ferry_08_modern_ro_ro",
    "ferry_09": "boats/ferry_09_small_landing_ferry",
    "ferry_10": "boats/ferry_10_dayliner_catamaran",
    "sailing_3": "boats/sailboat_01_cruising_sloop",
    "sailing_4": "boats/sailboat_02_classic_cutter",
    "sailing_5": "boats/sailboat_03_blue_water_ketch",
    "sailing_6": "boats/sailboat_04_cruising_catamaran",
    "sailing_7": "boats/sailboat_05_racing_sloop",
    "sailing_8": "boats/sailboat_06_adriatic_lateen_barka",
    "sailing_9": "boats/sailboat_07_sailing_dinghy",
    "sailing_10": "boats/sailboat_08_traditional_gaff_cutter",
    "sailing_11": "boats/sailboat_09_two_masted_schooner",
    "sailing_12": "boats/sailboat_10_sport_trimaran",
    "person": "castaway",
    "vulture": "griffon_vulture",
    "octopus": "octopus",
    "ghost_net": "ghost_net",
    # Istria and Brijuni.
    # PLACEHOLDER(mission-assets): Perla and the mussel boat are draft models.
    "perla": "missions/young_loggerhead_tagged",
    "lim_farmer": "missions/mussel_boat",
    "turtle_hospital": "wooden_pasara_1",
    "istria_divers": "wooden_gajeta_1",
    "brijuni_boat": "boats/ferry_06_traditional_island_mailboat",
    "istria_fishing": "fishing_boat",
    "sailing_istria_1": "boats/sailboat_04_cruising_catamaran",
    "sailing_istria_2": "sailing_boat",
    "istria_ferry": "boats/ferry_03_fast_passenger_catamaran",
    "bepo": "wooden_pasara_2",
}

## The height of the waterline above the origin of a made model (in the
## metres of its file), for those whose origin is not at the waterline: the
## sailing boat stands on the bottom of its keel, the ferry on its hull, the
## castaway on her feet (her shoulders are out of the water). The other boats
## sit 0.25 m deep.
const WATERLINES := {
    "sailing_boat": 1.75,
    "ferry": 1.8,
    "castaway": 0.98,
    "ghost_net": 0.75,
    "net": 4.2,
    "marker_buoy": 0.4
}
## The models of assets/models/boats/ float with their waterline at their
## origin; their parts (one material) are merged into one mesh, one draw call.
const BOATS := "boats/"
## The nets move with the water (net.gdshader): a fishing net hangs from its
## floats, a ghost net is a heap.
const NETS := {"net": true, "ghost_net": false}

const BUOY_SHADER := preload("res://scenes/sea/view/buoy.gdshader")
const SUNKEN_SHADER := preload("res://scenes/sea/view/sunken.gdshader")
const BAG_SHADER := preload("res://scenes/sea/view/bag.gdshader")
## How much larger than made (36 cm) the bags are drawn, to be seen from afar.
const LITTER_SIZE := 2.5
## The litter adrift: the file, how it moves (a "bag" in bag.gdshader, "film"
## lying flat on the water in film.gdshader, "side" a bottle or cup on its
## side rolling in floater.gdshader, "flat" a rigid flat piece rocking in it)
## and how long it is drawn (metres: larger than made, to be seen from afar).
const LITTERS := [
    ["plastic_bag", "bag", 0.9],
    ["bottle", "side", 0.8],
    ["garbage_01_water_bottle", "side", 0.8],
    ["garbage_02_green_bottle", "side", 0.85],
    ["garbage_03_detergent_bottle", "side", 0.8],
    ["garbage_04_shampoo_bottle", "side", 0.7],
    ["garbage_05_red_cup", "side", 0.5],
    ["garbage_06_snack_wrapper", "film", 0.7],
    ["garbage_07_torn_bag", "film", 1.1],
    ["garbage_08_crate_fragment", "flat", 0.6],
    ["garbage_09_bottle_cap", "flat", 0.22],
    ["garbage_10_six_pack_rings", "film", 0.9],
]
const FILM_SHADER := preload("res://scenes/sea/view/film.gdshader")
const FLOATER_SHADER := preload("res://scenes/sea/view/floater.gdshader")

## The treasures which have a model of their own: the file, its scale (a bell
## of 30 cm is made larger, so that it can be seen from afar) and whether it
## lies on its side.
const TREASURES := {
    "amphora": ["amphora", 1.0, true],
    "bell": ["ship_bell", 2.0, false],
    "anchor": ["anchor", 1.0, true],
    "box": ["sailor_box", 2.0, false],
}

## The models of the missions 42 to 200 (MISSION_PROMPTS.md, M1 to M44) lie in
## assets/models/missions/, under the names of the prompts.
const MISSIONS := "missions/"
## PLACEHOLDER(mission-assets): every model of assets/models/missions/ is a
## procedural low-poly draft (2026-12-23), until the better ones are made
## (expected 2026-12-27). To replace one: overwrite its .glb under the same
## name, check its size, waterline and facing (+Z front) in its test scene,
## tune its scale where it is used (search PLACEHOLDER(mission-assets)), and
## take its name out of this list; when the list is empty, delete it.
const PLACEHOLDERS: Array[String] = [
    "bluefin_tuna",
    "brass_compass",
    "carrack",
    "castaway_adult",
    "clay_lamp",
    "cruise_ship",
    "dentex",
    "devil_ray",
    "dinosaur_footprints",
    "diving_helmet",
    "diving_mask",
    "dubrovnik_walls",
    "dusky_grouper",
    "eleonoras_falcon",
    "falkusa",
    "farm_float",
    "fin_whale",
    "fishing_lamp",
    "ghost_net_wall",
    "greek_amphora",
    "kayak_paddle",
    "komiza_kastel",
    "lovrijenac_fortress",
    "mediterranean_shag",
    "mljet_st_mary_monastery",
    "monk_seal",
    "monk_seal_pup",
    "moray_eel",
    "mussel_boat",
    "mussel_farm",
    "ocean_sunfish",
    "pilot_boat",
    # The draft Arena reads as a large dark box when seen up close (the Pula
    # test scene): the one to make first.
    "pula_arena",
    "ranger_boat",
    "red_coral",
    "rovinj_st_euphemia",
    "salema",
    "sea_kayak",
    "sibenik_st_james_cathedral",
    "sponge_boat",
    "st_nicholas_fortress",
    "striped_dolphin",
    "toy_duck",
    "young_loggerhead_tagged",
]
## The things of the missions which have a model (a CollectStep's `thing`):
## the file and its scale (the duck of 12 cm is drawn 1 m long, to be seen
## from afar). They float upright, their bottom at the water line.
const MISSION_THINGS := {
    # PLACEHOLDER(mission-assets): the draft duck; recheck the scale with the made one.
    "toy_duck": ["missions/toy_duck", 8.0],
    # PLACEHOLDER(mission-assets): the draft helmet, mask and float of chapter 2.
    "diving_helmet": ["missions/diving_helmet", 3.0],
    "diving_mask": ["missions/diving_mask", 4.0],
    "float": ["missions/farm_float", 2.0],
    # PLACEHOLDER(mission-assets): the finds of chapter 3 (the buoy: the marker's).
    "greek_amphora": ["missions/greek_amphora", 2.0],
    "clay_lamp": ["missions/clay_lamp", 10.0],
    "kayak_paddle": ["missions/kayak_paddle", 0.8],
    "brass_compass": ["missions/brass_compass", 6.0],
    "quiet_zone_buoy": ["marker_buoy", 1.5],
}

## The kinds whose model has variants (assets/models/<folder>/<file>_02..06.glb,
## their parts named as the model's, after the file's name): a creature of the
## kind (not a character, who has its own) gets one of them, or the model.
const VARIANTS := {"blue_shark": "sharks", "jegi_conger": "congers"}
const VARIANT_COUNT := 5

## The fish which have a model of their own: assets/models/<kind>.glb, one mesh.
const FISH_FILES := ["mullet", "sea_bream", "sardine", "garfish", "flatfish", "hake"]

## The merged meshes (merged_mesh), by path.
static var _merged := {}


## The mesh of a kind of fish from its model, or null until it exists.
static func fish_mesh(kind: String) -> Mesh:
    return made_mesh(kind) if kind in FISH_FILES else null


## The texture of a made mesh (its colour atlas).
static func made_texture(mesh: Mesh) -> Texture2D:
    var material := mesh.surface_get_material(0) as BaseMaterial3D
    return material.albedo_texture if material != null else null


## The mesh of a made model of one piece (a fish, a jellyfish), or null if it
## is not made yet.
static func made_mesh(file: String) -> Mesh:
    var path := "%s/%s.glb" % [DIRECTORY, file]
    if not ResourceLoader.exists(path):
        return null
    var scene: Node = (load(path) as PackedScene).instantiate()
    var found := scene.find_children("*", "MeshInstance3D", true, false)
    var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
    scene.free()
    return mesh


## The length of a mesh along Z.
static func length_of_mesh(mesh: Mesh) -> float:
    return mesh.get_aabb().size.z


## The parts of a model merged into one mesh (they share one material),
## loaded once.
static func merged_mesh(path: String) -> ArrayMesh:
    if _merged.has(path):
        return _merged[path]
    var scene: Node3D = (load(path) as PackedScene).instantiate()
    var tool := SurfaceTool.new()
    var material: Material = null
    for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
        var to_root := Transform3D.IDENTITY
        var node: Node = part
        while node != scene:
            to_root = (node as Node3D).transform * to_root
            node = node.get_parent()
        for surface in part.mesh.get_surface_count():
            tool.append_from(part.mesh, surface, to_root)
            if material == null:
                material = part.mesh.surface_get_material(surface)
    var mesh := with_lods(tool.commit_to_arrays(), material)
    scene.free()
    _merged[path] = mesh
    return mesh


## A mesh of one surface (`arrays`) with its lower-poly levels of detail, as
## Godot makes them on import: merging the parts of a model loses those.
static func with_lods(arrays: Array, material: Material) -> ArrayMesh:
    var importer := ImporterMesh.new()
    importer.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, material)
    importer.generate_lods(25.0, 60.0, [])
    return importer.get_mesh()


## The length (along Z) of all the meshes of a model.
static func _length_of(model: Node3D) -> float:
    return _extent_of(model, 2)


## The height (along Y) of all the meshes of a model.
static func _height_of(model: Node3D) -> float:
    return _extent_of(model, 1)


static func _extent_of(model: Node3D, axis: int) -> float:
    var low := INF
    var high := -INF
    var stack: Array[Node] = [model]
    while not stack.is_empty():
        var node: Node = stack.pop_back()
        stack.append_array(node.get_children())
        if node is MeshInstance3D:
            var mesh := node as MeshInstance3D
            var box := mesh.transform * mesh.get_aabb()
            low = minf(low, box.position[axis])
            high = maxf(high, box.end[axis])
    return high - low if high > low else 0.0


## The model for a creature: its own (by id), its kind's, or a stand-in.
static func make(kind: String, id: String, length: float, colour: Color) -> Node3D:
    for key: String in [id, kind]:
        var files: Dictionary = FILES if FILES.has(key) else RegionModels.FILES
        if files.has(key):
            var file: String = files[key]
            if key == kind and VARIANTS.has(file):
                var n := randi() % (VARIANT_COUNT + 1)
                var variant := "%s/%s_%02d" % [VARIANTS[file], file, n + 1]
                if n > 0 and ResourceLoader.exists("%s/%s.glb" % [DIRECTORY, variant]):
                    file = variant
            var path := "%s/%s.glb" % [DIRECTORY, file]
            if ResourceLoader.exists(path):
                var model: Node3D
                if file.begins_with(BOATS):
                    model = Node3D.new()
                    var merged := MeshInstance3D.new()
                    merged.mesh = merged_mesh(path)
                    model.add_child(merged)
                else:
                    model = (load(path) as PackedScene).instantiate()
                # A variant's parts are named after its file: as the model's.
                for part: Node in model.get_children():
                    part.name = part.name.trim_prefix(file.get_file() + "_")
                # The made models face +Z; ours face -Z. Scaled to the length
                # the creature has in the game.
                var holder := Node3D.new()
                model.rotation.y = PI
                # A person's length is her height, a net's its longest side.
                var made := _height_of(model) if kind == "person" else _length_of(model)
                if NETS.has(files[key]):
                    made = _extent_of(model, Vector3.AXIS_X)
                    moving_net(model, NETS[files[key]])
                if made > 0.01:
                    model.scale = Vector3.ONE * (length / made)
                # A boat sits in the water, not on it.
                if file.begins_with(BOATS):
                    pass
                elif WATERLINES.has(files[key]):
                    model.position.y = -WATERLINES[files[key]] * model.scale.y
                elif kind == "boat":
                    model.position.y = -0.25
                holder.add_child(model)
                return holder
    match kind:
        "turtle":
            return turtle(length, colour)
        "shark":
            return shark(length)
        "eel":
            return eel(length, colour)
        "boat":
            return boat(id, length, colour)
        "gull":
            return gull(length)
        "person":
            return person()
        "net":
            return net(length)
        "octopus":
            return octopus(length, colour)
    return _blob(length, colour)


## Oki: a soft mantle with two golden eyes, and eight arms spread on the rock,
## each on a pivot where it meets the body (named as in the prompt, so that
## `swim` curls them alike in the made model).
static func octopus(length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    var size := length / 0.6
    var body := Node3D.new()
    body.scale = Vector3.ONE * size
    root.add_child(body)
    var mantle := _part(_sphere(), colour, Vector3(0, 0.1, -0.05), Vector3(0.18, 0.16, 0.24), body)
    mantle.name = "mantle"
    for side: float in [-1.0, 1.0]:
        var eye := _part(
            _sphere(),
            Color(0.95, 0.8, 0.3),
            Vector3(side * 0.06, 0.1, 0.07),
            Vector3(0.035, 0.035, 0.035),
            body
        )
        eye.name = "eye"
    for k in 8:
        var angle := TAU * (float(k) + 0.5) / 8.0
        var pivot := Node3D.new()
        pivot.name = "arm_%d_Pivot" % (k + 1)
        pivot.position = Vector3(sin(angle) * 0.05, 0.02, cos(angle) * 0.05)
        pivot.rotation.y = angle
        body.add_child(pivot)
        var arm := _part(_sphere(), colour, Vector3(0, 0, 0.14), Vector3(0.04, 0.03, 0.28), pivot)
        arm.name = "arm_%d" % (k + 1)
    return root


static func material(colour: Color, roughness: float = 0.7) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color = colour
    result.roughness = roughness
    if colour.a < 1.0:
        result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    return result


static func _part(
    mesh: Mesh, colour: Color, at: Vector3, size: Vector3, parent: Node3D
) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = material(colour)
    instance.position = at
    instance.scale = size
    parent.add_child(instance)
    return instance


static func _sphere() -> SphereMesh:
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 16
    mesh.rings = 8
    return mesh


static func _box() -> BoxMesh:
    return BoxMesh.new()


static func _blob(length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    _part(_sphere(), colour, Vector3.ZERO, Vector3(length * 0.3, length * 0.2, length), root)
    return root


## A loggerhead: a domed reddish-brown shell, a big head, long front flippers.
static func turtle(length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    var skin := Color(0.62, 0.52, 0.38)
    _part(_sphere(), colour, Vector3(0, 0.05, 0), Vector3(0.85, 0.35, 1.0) * length, root)
    _part(
        _sphere(),
        colour.lightened(0.25),
        Vector3(0, 0.2, 0.0),
        Vector3(0.6, 0.2, 0.7) * length,
        root
    )
    _part(
        _sphere(), skin, Vector3(0, 0.02, -0.55 * length), Vector3(0.3, 0.22, 0.32) * length, root
    )
    for side: float in [-1.0, 1.0]:
        var flipper := _part(
            _sphere(),
            skin,
            Vector3(side * 0.5 * length, 0, -0.2 * length),
            Vector3(0.7, 0.06, 0.22) * length,
            root
        )
        flipper.rotation.y = side * 0.5
        var back := _part(
            _sphere(),
            skin,
            Vector3(side * 0.32 * length, 0, 0.42 * length),
            Vector3(0.3, 0.05, 0.18) * length,
            root
        )
        back.rotation.y = -side * 0.6
    return root


## A blue shark: slender, indigo above, white below, a tall fin and long pectorals.
static func shark(length: float) -> Node3D:
    var root := Node3D.new()
    var blue := Color(0.16, 0.3, 0.62)
    _part(_sphere(), blue, Vector3(0, 0, 0), Vector3(0.2, 0.18, 1.0) * length, root)
    _part(
        _sphere(),
        Color(0.92, 0.94, 0.96),
        Vector3(0, -0.04, 0),
        Vector3(0.17, 0.12, 0.9) * length,
        root
    )
    var fin := _part(
        _fin_mesh(),
        blue.darkened(0.2),
        Vector3(0, 0.08 * length, -0.02 * length),
        Vector3(1, 0.17, 0.16) * length,
        root
    )
    fin.rotation.y = PI * 0.5
    for side: float in [-1.0, 1.0]:
        var pectoral := _part(
            _sphere(),
            blue,
            Vector3(side * 0.2 * length, -0.03, -0.18 * length),
            Vector3(0.42, 0.03, 0.12) * length,
            root
        )
        pectoral.rotation.y = side * 0.7
    var tail := _part(
        _fin_mesh(), blue, Vector3(0, 0.02, 0.5 * length), Vector3(1, 0.3, 0.14) * length, root
    )
    tail.rotation = Vector3(0, PI * 0.5, 0)
    return root


static func _fin_mesh() -> PrismMesh:
    var mesh := PrismMesh.new()
    mesh.left_to_right = 0.2
    mesh.size = Vector3(1, 1, 0.05)
    return mesh


static func eel(length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    _part(_sphere(), colour, Vector3(0, -0.6, 0), Vector3(0.18, 0.18, 1.0) * length, root)
    # The rock of its cave around it.
    _part(_sphere(), Color(0.6, 0.57, 0.5), Vector3(0, -1.2, 0.6), Vector3(4.0, 2.2, 3.5), root)
    return root


## A boat: a hull, a cabin, and a mast with a sail for the sailing boats.
static func boat(id: String, length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    var hull := _part(_sphere(), colour, Vector3(0, 0.2, 0), Vector3(0.36, 0.5, 1.0) * length, root)
    hull.scale.y = length * 0.12
    _part(
        _box(),
        Color(0.55, 0.38, 0.22),
        Vector3(0, 0.45, 0),
        Vector3(0.3, 0.05, 0.85) * length,
        root
    )
    if id.begins_with("sailing"):
        _part(
            _box(),
            Color(0.9, 0.9, 0.9),
            Vector3(0, 0.5 * length, -0.05 * length),
            Vector3(0.12, length, 0.12),
            root
        )
        var sail := _part(
            _fin_mesh(),
            Color(0.98, 0.97, 0.92),
            Vector3(0.05, 0.55 * length, 0.12 * length),
            Vector3(1, 0.9, 0.45) * length,
            root
        )
        sail.rotation.y = PI * 0.5
        sail.scale.z = 0.08
    else:
        _part(
            _box(),
            Color(0.95, 0.95, 0.95),
            Vector3(0, 0.9, 0.12 * length),
            Vector3(0.24, 0.14, 0.25) * length,
            root
        )
    if id == "yellow_boat":
        # Two researchers in yellow jackets, small, seen from afar.
        for k in 2:
            _part(
                _sphere(),
                Color(1, 0.85, 0.1),
                Vector3(0.6 * (k - 0.5), 1.1, 0.25 * length),
                Vector3(0.5, 0.9, 0.5),
                root
            )
    return root


static func gull(length: float) -> Node3D:
    var root := Node3D.new()
    _part(_sphere(), Color(0.97, 0.97, 0.97), Vector3.ZERO, Vector3(0.25, 0.22, 1.0) * length, root)
    for side: float in [-1.0, 1.0]:
        var wing := _part(
            _box(),
            Color(0.7, 0.72, 0.75),
            Vector3(side * 0.9 * length, 0.05, 0),
            Vector3(1.6, 0.04, 0.35) * length,
            root
        )
        wing.rotation.z = side * 0.15
    root.position.y = 6.0
    return root


static func person() -> Node3D:
    var root := Node3D.new()
    _part(_sphere(), Color(1.0, 0.45, 0.05), Vector3(0, 0.1, 0), Vector3(0.7, 0.5, 0.55), root)
    _part(_sphere(), Color(0.95, 0.78, 0.62), Vector3(0, 0.55, 0), Vector3(0.32, 0.36, 0.32), root)
    var arm := _part(
        _box(), Color(0.95, 0.78, 0.62), Vector3(0.35, 0.7, 0), Vector3(0.1, 0.6, 0.1), root
    )
    arm.rotation.z = -0.4
    return root


## A lost net: a line of floats over a grey-green veil.
static func net(length: float) -> Node3D:
    var root := Node3D.new()
    for k in 8:
        _part(
            _sphere(),
            Color(1.0, 0.5, 0.1),
            Vector3((k / 7.0 - 0.5) * length, 0.05, sin(k * 1.3) * 0.6),
            Vector3(0.35, 0.3, 0.35),
            root
        )
    _part(
        _box(), Color(0.4, 0.5, 0.42, 0.55), Vector3(0, -0.6, 0), Vector3(length, 1.2, 0.05), root
    )
    return root


## A yellow marker buoy with a flag (marker_buoy.glb), floating at its
## waterline and rocking on the waves (buoy.gdshader); null until it exists.
static func marker_buoy() -> Node3D:
    var model := _with_shader("marker_buoy", BUOY_SHADER)
    if model != null:
        model.position.y = -WATERLINES["marker_buoy"]
    return model


## A wreck (roman_wreck.glb, steamship_wreck.glb: its keel at 0), drawn as
## the sea bed is, through the water (sunken.gdshader); null until it exists.
static func sunken(file: String) -> Node3D:
    return _with_shader(file, SUNKEN_SHADER)


## A model of assets/models/ with `shader` on every surface, given the colour
## texture of the surface's material as `atlas`.
static func _with_shader(file: String, shader: Shader) -> Node3D:
    var path := "%s/%s.glb" % [DIRECTORY, file]
    if not ResourceLoader.exists(path):
        return null
    var model: Node3D = (load(path) as PackedScene).instantiate()
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            part.set_surface_override_material(surface, material)
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return model


## Gives every part of `model` (a made model, under the water) `shader`,
## drawn over the water (render priority 1), its colours from the atlas of the
## part as made: the water would hide it otherwise.
static func over_water(model: Node3D, shader: Shader) -> void:
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.get_active_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            material.render_priority = 1
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            part.set_surface_override_material(surface, material)
        # (An override of the whole part would win over the surfaces'.)
        part.material_override = null


## A fishing net, as made (20 m long, its floats at the top), hanging in the
## water from its floats and moving with it.
static func fishing_net() -> Node3D:
    var path := "%s/net.glb" % DIRECTORY
    if not ResourceLoader.exists(path):
        return null
    var model: Node3D = (load(path) as PackedScene).instantiate()
    moving_net(model, true)
    model.position.y = -WATERLINES["net"]
    var holder := Node3D.new()
    holder.add_child(model)
    return holder


## The parts of a made net drawn with net.gdshader, which moves them with the
## water: `hanging` from its floats (a fishing net) or a heap (a ghost net).
static func moving_net(model: Node, hanging: bool) -> void:
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        var box := part.mesh.get_aabb()
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = preload("res://scenes/sea/view/net.gdshader")
            material.set_shader_parameter("atlas", made.albedo_texture)
            if made.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
                material.set_shader_parameter("alpha_cut", made.alpha_scissor_threshold)
            if made.emission_enabled:
                material.set_shader_parameter("glow", made.emission.r)
            material.set_shader_parameter("hanging", hanging)
            material.set_shader_parameter("top", box.end.y)
            material.set_shader_parameter("half_length", box.size.x * 0.5)
            material.set_shader_parameter("height", box.end.y)
            part.set_surface_override_material(surface, material)


## A thing in the sea: a plastic bag, or a treasure (`id`) glinting on the
## water: its model if it has one (TREASURES), else a terracotta jar.
static func thing(kind: String, id := "") -> Node3D:
    var root := Node3D.new()
    if kind == "treasure" and TREASURES.has(id):
        var path := "%s/%s.glb" % [DIRECTORY, TREASURES[id][0]]
        if ResourceLoader.exists(path):
            var model: Node3D = (load(path) as PackedScene).instantiate()
            var size: float = TREASURES[id][1]
            model.scale = Vector3.ONE * size
            if TREASURES[id][2]:
                # Lying in the water on its side, half above it.
                model.rotation = Vector3(0.0, 0.6, 1.35)
                model.position = Vector3(0.45 * size, -0.25 * size, 0.0)
            else:
                # Upright and tilted, its top above the water.
                model.rotation = Vector3(0.3, 0.6, 0.2)
                model.position = Vector3(0.0, -0.08 * size, 0.0)
            root.add_child(model)
            var glint := _part(
                _sphere(), Color(1, 0.95, 0.6), Vector3(0, 0.12, 0), Vector3(0.1, 0.1, 0.1), root
            )
            (glint.material_override as StandardMaterial3D).emission_enabled = true
            (glint.material_override as StandardMaterial3D).emission = Color(1, 0.9, 0.4)
            return root
    if MISSION_THINGS.has(kind):
        var path := "%s/%s.glb" % [DIRECTORY, MISSION_THINGS[kind][0]]
        if ResourceLoader.exists(path):
            var model: Node3D = (load(path) as PackedScene).instantiate()
            var size: float = MISSION_THINGS[kind][1]
            model.scale = Vector3.ONE * size
            # Sitting a little in the water, turned a little, as a thing adrift.
            # PLACEHOLDER(mission-assets): the sink (1 % of the size) suits the
            # draft duck, whose bottom is at its origin; recheck with the made ones.
            model.position = Vector3(0.0, -0.01 * size, 0.0)
            model.rotation = Vector3(0.0, float(absi(hash(id)) % 628) / 100.0, 0.0)
            root.add_child(model)
            return root
    if kind == "shiny":
        # A lost spoon or ring on the sand, glinting.
        var glint := _part(
            _sphere(), Color(0.9, 0.92, 0.95), Vector3(0, -0.6, 0), Vector3(0.35, 0.06, 0.12), root
        )
        var shine := glint.material_override as StandardMaterial3D
        shine.metallic = 1.0
        shine.roughness = 0.15
        shine.emission_enabled = true
        shine.emission = Color(1.0, 1.0, 0.9) * 0.6
        return root
    if kind == "litter":
        var model := _litter(id)
        if model != null:
            root.add_child(model)
            return root
        _part(
            _sphere(),
            Color(0.92, 0.95, 1.0, 0.8),
            Vector3(0, -0.1, 0),
            Vector3(0.7, 0.15, 0.5),
            root
        )
    else:
        _part(_sphere(), Color(0.8, 0.5, 0.25), Vector3(0, -0.4, 0), Vector3(0.45, 0.9, 0.45), root)
        var glint := _part(
            _sphere(), Color(1, 0.95, 0.6), Vector3(0, 0.2, 0), Vector3(0.25, 0.25, 0.25), root
        )
        (glint.material_override as StandardMaterial3D).emission_enabled = true
        (glint.material_override as StandardMaterial3D).emission = Color(1, 0.9, 0.4)
    return root


## A piece of litter (one of LITTERS: `id` picks which, any text: the same,
## the same one) adrift on the water, moving with it; null until its model
## exists.
static func _litter(id: String) -> Node3D:
    var which: Array = LITTERS[hash(id) % LITTERS.size()]
    var path := "%s/%s.glb" % [DIRECTORY, which[0]]
    if not ResourceLoader.exists(path):
        return null
    var how: String = which[1]
    var model: Node3D = (load(path) as PackedScene).instantiate()
    var turn := float(hash(id) % 628) * 0.01
    if how == "bag":
        model.scale = Vector3.ONE * LITTER_SIZE
        # Flat on the water, its handles to one side, just under the surface.
        model.rotation = Vector3(-PI * 0.45, turn, 0.0)
        model.position = Vector3(0.0, -0.12, 0.0)
        _shade_litter(model, BAG_SHADER, {})
        return model
    var box := AABB()
    var meshes := model.find_children("*", "MeshInstance3D", true, false)
    for k in meshes.size():
        var part := meshes[k] as MeshInstance3D
        var its := part.transform * part.mesh.get_aabb()
        box = its if k == 0 else box.merge(its)
    var scale: float = which[2] / maxf(box.size[box.get_longest_axis_index()], 0.001)
    var middle := box.get_center()
    model.scale = Vector3.ONE * scale
    var turned := Basis(Vector3.UP, turn)
    var shader: Shader = FILM_SHADER if how == "film" else FLOATER_SHADER
    var settings := {}
    if how == "film":
        # Flat on the water, just under the surface.
        var radius := maxf(box.size.x, box.size.z) * 0.5
        settings = {
            "radius": radius,
            "lengthwise": 1.0 if box.size.z > box.size.x else 0.0,
            "billow_length": radius * 1.3,
        }
        model.basis = turned.scaled(model.scale)
        model.position = Vector3(0.0, -0.02, 0.0)
    elif how == "side":
        # On its side (its length, made upright, along the water), half under.
        settings = {"middle": middle, "roll_axis": Vector3.UP, "pitch_axis": Vector3.RIGHT}
        model.basis = (turned * Basis(Vector3.BACK, PI * 0.5)).scaled(model.scale)
        model.position = -(model.basis * middle) + Vector3(0.0, -0.02, 0.0)
    else:
        # Lying flat, its top at the surface.
        settings = {
            "middle": middle,
            "roll_axis": Vector3.RIGHT,
            "pitch_axis": Vector3.BACK,
            "roll": 0.15,
            "pitch": 0.1,
        }
        model.basis = turned.scaled(model.scale)
        model.position = Vector3(0.0, -box.end.y * scale * 0.4, 0.0)
    _shade_litter(model, shader, settings)
    return model


## Gives every part of a piece of litter `shader` (its colours from the
## atlas as made) with `settings`, and no shadow.
static func _shade_litter(model: Node3D, shader: Shader, settings: Dictionary) -> void:
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            for key: String in settings:
                material.set_shader_parameter(key, settings[key])
            part.set_surface_override_material(surface, material)
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The shell above somebody with a mission: gold for the story, white for an errand.
static func shell(story: bool) -> Node3D:
    var root := Node3D.new()
    var colour := Color(1.0, 0.78, 0.15) if story else Color(0.97, 0.97, 0.97)
    var mesh := _sphere()
    var part := _part(mesh, colour, Vector3.ZERO, Vector3(1.1, 0.35, 0.9), root)
    var lit := part.material_override as StandardMaterial3D
    lit.emission_enabled = true
    lit.emission = colour
    lit.emission_energy_multiplier = 0.6
    for k in 5:
        var rib := _part(
            _box(),
            colour.darkened(0.25),
            Vector3((k - 2) * 0.18, 0.12, 0.1),
            Vector3(0.06, 0.06, 0.8),
            root
        )
        rib.rotation.y = (k - 2) * 0.25
    return root


## Moves the parts of a made model as it swims: Kora's front flippers beat
## slowly, the faster the faster she swims, the rear ones steer; Jegi sways; the
## shark sweeps its tail; the gull glides and flaps now and then; the vulture soars.
## A stand-in, which has no such parts, stays as it is.
static func swim(holder: Node3D, kind: String, time: float, speed: float) -> void:
    if holder.get_child_count() == 0:
        return
    var model := holder.get_child(0) as Node3D
    match kind:
        "turtle":
            var phase := time * (1.2 + speed * 0.8)
            var beat := sin(phase) * (0.35 + minf(speed, 2.0) * 0.15)
            _turn(model, "Front_Flipper_L", Vector3(0.0, beat * 0.3, beat))
            _turn(model, "Front_Flipper_R", Vector3(0.0, -beat * 0.3, -beat))
            _turn(model, "Rear_Flipper_L", Vector3(0.0, sin(phase - 1.0) * 0.15, 0.0))
            _turn(model, "Rear_Flipper_R", Vector3(0.0, -sin(phase - 1.0) * 0.15, 0.0))
            _turn(model, "Head_and_Neck", Vector3(sin(phase * 0.5) * 0.05, 0.0, 0.0))
        "eel":
            model.rotation.y = PI + sin(time * (1.5 + speed)) * 0.12
        "octopus":
            # The arms curl slowly, each a little after the other, about the
            # axis across each arm (made model or stand-in alike).
            for k in 8:
                _curl(model, "arm_%d" % (k + 1), sin(time * 0.9 + k * 0.8) * 0.25)
        "gull":
            # It glides on still wings, held a little up, and flaps for a
            # moment every few seconds; wings up is +Z for the right one.
            var cycle := fmod(time + float(holder.get_instance_id() % 97) * 0.13, 5.0)
            var flap := 0.12
            if cycle < 1.2:
                flap = sin(cycle * TAU * 3.0) * 0.6 + 0.1
            _turn(model, "Wing_L", Vector3(0.0, 0.0, -flap))
            _turn(model, "Wing_R", Vector3(0.0, 0.0, flap))
        "vulture":
            # It soars on the wind of the cliffs, wings a little up, and beats
            # them slowly only now and then.
            var cycle := fmod(time + float(holder.get_instance_id() % 89) * 0.21, 12.0)
            var lift := 0.1
            if cycle < 1.6:
                lift = sin(cycle * TAU * 1.2) * 0.4 + 0.1
            _turn(model, "Wing_L", Vector3(0.0, 0.0, -lift))
            _turn(model, "Wing_R", Vector3(0.0, 0.0, lift))
        "shark":
            # The tail sweeps, the body follows a little.
            var sweep := time * (2.0 + speed * 0.35)
            _turn(model, "Caudal_Fin", Vector3(0.0, sin(sweep) * 0.45, 0.0))
            model.rotation.y = PI + sin(sweep - 0.6) * 0.06
        "person":
            # The castaway treads water and waves (or holds on to Mira).
            CastawayMotion.pose(model, time, speed)
        "boat":
            # The sails of a sailing boat flutter in the wind: they turn a
            # little about their luffs (where their origins lie, on the mast
            # and the forestay), the jib quicker than the mainsail.
            var gust := float(holder.get_instance_id() % 83) * 0.17
            for sail: Array in [["mainsail", 1.3, 0.04], ["jib", 2.1, 0.07]]:
                var part := model.find_child(sail[0], true, false) as Node3D
                if part != null:
                    var flutter: float = (
                        sin(time * sail[1] + gust) + 0.4 * sin(time * sail[1] * 3.7 + gust)
                    )
                    part.rotation.y = flutter * sail[2]


## A boat rocks on the swell, a short boat more than a long one, and less under
## way, each in its own rhythm; and leans into its turns.
static func rock(view: Node3D, creature: Creature, time: float) -> void:
    var steady := clampf(6.0 / maxf(creature.length, 1.0), 0.25, 1.2)
    steady *= lerpf(1.0, 0.5, clampf(creature.speed / 5.0, 0.0, 1.0))
    var swell := time * 1.1 + float(absi(hash(creature.id)) % 100) * 0.37
    view.rotation.z = -creature.bank * 0.05 + sin(swell) * 0.07 * steady
    view.rotation.x = sin(swell * 0.71 + 1.9) * 0.025 * steady


## Curls an arm (on its pivot) by `angle` about the axis across it, keeping
## the direction it points to.
static func _curl(model: Node3D, part: String, angle: float) -> void:
    var pivot := model.find_child(part + "_Pivot", true, false) as Node3D
    if pivot == null:
        pivot = _pivot(model, part)
        if pivot == null:
            return
    if not pivot.has_meta("rest"):
        var arm := pivot.get_child(0) as MeshInstance3D
        var along := pivot.transform.basis * (arm.transform * arm.get_aabb().get_center())
        along.y = 0.0
        pivot.set_meta("rest", pivot.transform.basis)
        pivot.set_meta(
            "across",
            Vector3.UP.cross(along).normalized() if along.length() > 0.001 else Vector3.RIGHT
        )
    var rest: Basis = pivot.get_meta("rest")
    var across: Vector3 = pivot.get_meta("across")
    pivot.transform.basis = Basis(across, angle) * rest


static func _turn(model: Node3D, part: String, rotation: Vector3) -> void:
    var pivot := model.find_child(part + "_Pivot", false, false) as Node3D
    if pivot == null:
        pivot = _pivot(model, part)
        if pivot == null:
            return
    pivot.rotation = rotation


## The parts of a made model have their origin in the middle of the model; a
## flipper turns about where it meets the body: the edge of its box nearest the
## middle, put once under a pivot there.
static func _pivot(model: Node3D, part: String) -> Node3D:
    var mesh := model.find_child(part, true, false) as MeshInstance3D
    if mesh == null:
        return null
    var box := mesh.transform * mesh.get_aabb()
    var centre := box.get_center()
    var at := centre
    if absf(centre.x) > box.size.x * 0.3:
        # A side part: at its inner edge.
        at.x = box.position.x if centre.x > 0.0 else box.end.x
    else:
        # A part at the front or the back: at its edge nearest the middle.
        at.z = box.position.z if centre.z > 0.0 else box.end.z
    var pivot := Node3D.new()
    pivot.name = part + "_Pivot"
    pivot.position = at
    var parent := mesh.get_parent()
    parent.add_child(pivot)
    mesh.reparent(pivot, true)
    return pivot
