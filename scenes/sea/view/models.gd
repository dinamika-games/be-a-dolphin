class_name Models
extends RefCounted

## The models of the animals and the boats (DESIGN.md, section 15); the things
## in the sea are ThingModels', the nets, buoys and wrecks WaterModels', and
## how the models move CreatureMotion's.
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
    # The divers of the museum of Lošinj (Čikat).
    "divers": "wooden_gajeta_1",
    # The traffic (Traffic): kayaks, divers, and its boats.
    "kayak": "missions/sea_kayak",
    "diver": "castaway",
    "bather": "castaway",
    "traffic_dive_boat": "wooden_gajeta_1",
    "traffic_motor_boat": "missions/pilot_boat",
    "traffic_lampara": "fishing_boat",
    # The patrol boat of the marine park's rangers (Rangers).
    "rangers": "missions/ranger_boat",
    # The ski boats, which tow a water skier or a wakeboarder (Watersports).
    "ski_boat_losinj": "watersports/watersports_towboat",
    "ski_boat_korcula": "watersports/watersports_towboat",
    "ski_boat_sibenik": "watersports/watersports_towboat",
    "wakeboard_boat_istria": "watersports/watersports_towboat",
    "wakeboard_boat_dubrovnik": "watersports/watersports_towboat",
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
## floats (and so does the wall of a ghost net of the Kornati, its floats at
## its origin), a ghost net is a heap.
const NETS := {"net": true, "ghost_net": false, "missions/ghost_net_wall": true}

## The made animals of one piece (only a `body`) that swim with it
## (swimmer.gdshader): a fish waves it side to side, a whale up and down.
const SWIMMERS := {
    "missions/dusky_grouper": false,
    "missions/bluefin_tuna": false,
    "missions/fin_whale": true,
}

const SWIMMER_SHADER := preload("res://scenes/sea/view/swimmer.gdshader")

## The kinds whose model has variants (assets/models/<folder>/<file>_02..06.glb,
## their parts named as the model's, after the file's name): a creature of the
## kind (not a character, who has its own) gets one of them, or the model.
const VARIANTS := {"blue_shark": "sharks", "jegi_conger": "congers"}

const VARIANT_COUNT := 5

## The fish which have a model of their own: assets/models/<kind>.glb, one mesh.
const FISH_FILES := ["mullet", "sea_bream", "sardine", "garfish", "flatfish", "hake"]

## The fish whose model is a mission's: the kind and its file.
const FISH_ELSEWHERE := {"dentex": "missions/dentex"}

## The merged meshes (merged_mesh), by path.
static var _merged := {}


## The mesh of a kind of fish from its model, or null until it exists.
static func fish_mesh(kind: String) -> Mesh:
    if kind in FISH_FILES:
        return made_mesh(kind)
    return made_mesh(FISH_ELSEWHERE[kind]) if FISH_ELSEWHERE.has(kind) else null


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
    LoadingCover.settle()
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
    LoadingCover.settle()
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
                    WaterModels.moving_net(model, NETS[files[key]])
                if SWIMMERS.has(files[key]):
                    _swimming(model, SWIMMERS[files[key]])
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
    var mantle := shape_part(
        sphere_mesh(), colour, Vector3(0, 0.1, -0.05), Vector3(0.18, 0.16, 0.24), body
    )
    mantle.name = "mantle"
    for side: float in [-1.0, 1.0]:
        var eye := shape_part(
            sphere_mesh(),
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
        var arm := shape_part(
            sphere_mesh(), colour, Vector3(0, 0, 0.14), Vector3(0.04, 0.03, 0.28), pivot
        )
        arm.name = "arm_%d" % (k + 1)
    return root


static func material(colour: Color, roughness: float = 0.7) -> StandardMaterial3D:
    var result := StandardMaterial3D.new()
    result.albedo_color = colour
    result.roughness = roughness
    if colour.a < 1.0:
        result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    return result


static func shape_part(
    mesh: Mesh, colour: Color, at: Vector3, size: Vector3, parent: Node3D
) -> MeshInstance3D:
    var instance := MeshInstance3D.new()
    instance.mesh = mesh
    instance.material_override = material(colour)
    instance.position = at
    instance.scale = size
    parent.add_child(instance)
    return instance


static func sphere_mesh() -> SphereMesh:
    var mesh := SphereMesh.new()
    mesh.radius = 0.5
    mesh.height = 1.0
    mesh.radial_segments = 16
    mesh.rings = 8
    return mesh


static func box_mesh() -> BoxMesh:
    return BoxMesh.new()


static func _blob(length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    shape_part(
        sphere_mesh(), colour, Vector3.ZERO, Vector3(length * 0.3, length * 0.2, length), root
    )
    return root


## A loggerhead: a domed reddish-brown shell, a big head, long front flippers.
static func turtle(length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    var skin := Color(0.62, 0.52, 0.38)
    shape_part(sphere_mesh(), colour, Vector3(0, 0.05, 0), Vector3(0.85, 0.35, 1.0) * length, root)
    shape_part(
        sphere_mesh(),
        colour.lightened(0.25),
        Vector3(0, 0.2, 0.0),
        Vector3(0.6, 0.2, 0.7) * length,
        root
    )
    shape_part(
        sphere_mesh(),
        skin,
        Vector3(0, 0.02, -0.55 * length),
        Vector3(0.3, 0.22, 0.32) * length,
        root
    )
    for side: float in [-1.0, 1.0]:
        var flipper := shape_part(
            sphere_mesh(),
            skin,
            Vector3(side * 0.5 * length, 0, -0.2 * length),
            Vector3(0.7, 0.06, 0.22) * length,
            root
        )
        flipper.rotation.y = side * 0.5
        var back := shape_part(
            sphere_mesh(),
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
    shape_part(sphere_mesh(), blue, Vector3(0, 0, 0), Vector3(0.2, 0.18, 1.0) * length, root)
    shape_part(
        sphere_mesh(),
        Color(0.92, 0.94, 0.96),
        Vector3(0, -0.04, 0),
        Vector3(0.17, 0.12, 0.9) * length,
        root
    )
    var fin := shape_part(
        _fin_mesh(),
        blue.darkened(0.2),
        Vector3(0, 0.08 * length, -0.02 * length),
        Vector3(1, 0.17, 0.16) * length,
        root
    )
    fin.rotation.y = PI * 0.5
    for side: float in [-1.0, 1.0]:
        var pectoral := shape_part(
            sphere_mesh(),
            blue,
            Vector3(side * 0.2 * length, -0.03, -0.18 * length),
            Vector3(0.42, 0.03, 0.12) * length,
            root
        )
        pectoral.rotation.y = side * 0.7
    var tail := shape_part(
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
    shape_part(sphere_mesh(), colour, Vector3(0, -0.6, 0), Vector3(0.18, 0.18, 1.0) * length, root)
    # The rock of its cave around it.
    shape_part(
        sphere_mesh(), Color(0.6, 0.57, 0.5), Vector3(0, -1.2, 0.6), Vector3(4.0, 2.2, 3.5), root
    )
    return root


## A boat: a hull, a cabin, and a mast with a sail for the sailing boats.
static func boat(id: String, length: float, colour: Color) -> Node3D:
    var root := Node3D.new()
    var hull := shape_part(
        sphere_mesh(), colour, Vector3(0, 0.2, 0), Vector3(0.36, 0.5, 1.0) * length, root
    )
    hull.scale.y = length * 0.12
    shape_part(
        box_mesh(),
        Color(0.55, 0.38, 0.22),
        Vector3(0, 0.45, 0),
        Vector3(0.3, 0.05, 0.85) * length,
        root
    )
    if id.begins_with("sailing"):
        shape_part(
            box_mesh(),
            Color(0.9, 0.9, 0.9),
            Vector3(0, 0.5 * length, -0.05 * length),
            Vector3(0.12, length, 0.12),
            root
        )
        var sail := shape_part(
            _fin_mesh(),
            Color(0.98, 0.97, 0.92),
            Vector3(0.05, 0.55 * length, 0.12 * length),
            Vector3(1, 0.9, 0.45) * length,
            root
        )
        sail.rotation.y = PI * 0.5
        sail.scale.z = 0.08
    else:
        shape_part(
            box_mesh(),
            Color(0.95, 0.95, 0.95),
            Vector3(0, 0.9, 0.12 * length),
            Vector3(0.24, 0.14, 0.25) * length,
            root
        )
    if id == "yellow_boat":
        # Two researchers in yellow jackets, small, seen from afar.
        for k in 2:
            shape_part(
                sphere_mesh(),
                Color(1, 0.85, 0.1),
                Vector3(0.6 * (k - 0.5), 1.1, 0.25 * length),
                Vector3(0.5, 0.9, 0.5),
                root
            )
    return root


static func gull(length: float) -> Node3D:
    var root := Node3D.new()
    shape_part(
        sphere_mesh(),
        Color(0.97, 0.97, 0.97),
        Vector3.ZERO,
        Vector3(0.25, 0.22, 1.0) * length,
        root
    )
    for side: float in [-1.0, 1.0]:
        var wing := shape_part(
            box_mesh(),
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
    shape_part(
        sphere_mesh(), Color(1.0, 0.45, 0.05), Vector3(0, 0.1, 0), Vector3(0.7, 0.5, 0.55), root
    )
    shape_part(
        sphere_mesh(), Color(0.95, 0.78, 0.62), Vector3(0, 0.55, 0), Vector3(0.32, 0.36, 0.32), root
    )
    var arm := shape_part(
        box_mesh(), Color(0.95, 0.78, 0.62), Vector3(0.35, 0.7, 0), Vector3(0.1, 0.6, 0.1), root
    )
    arm.rotation.z = -0.4
    return root


## A lost net: a line of floats over a grey-green veil.
static func net(length: float) -> Node3D:
    var root := Node3D.new()
    for k in 8:
        shape_part(
            sphere_mesh(),
            Color(1.0, 0.5, 0.1),
            Vector3((k / 7.0 - 0.5) * length, 0.05, sin(k * 1.3) * 0.6),
            Vector3(0.35, 0.3, 0.35),
            root
        )
    shape_part(
        box_mesh(),
        Color(0.4, 0.5, 0.42, 0.55),
        Vector3(0, -0.6, 0),
        Vector3(length, 1.2, 0.05),
        root
    )
    return root


## Gives every part of a made animal of one piece swimmer.gdshader, which
## waves its body (`up_and_down`: a whale's), its colours from the atlas as made.
static func _swimming(model: Node3D, up_and_down: bool) -> void:
    var phase := randf() * TAU
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        var box := part.mesh.get_aabb()
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = SWIMMER_SHADER
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            material.set_shader_parameter("head", box.end.z)
            material.set_shader_parameter("tail", box.position.z)
            material.set_shader_parameter("up_and_down", up_and_down)
            material.set_shader_parameter("phase", phase)
            part.set_surface_override_material(surface, material)


## The shell above somebody with a mission: gold for the story, white for an errand.
static func shell(story: bool) -> Node3D:
    var root := Node3D.new()
    var colour := Color(1.0, 0.78, 0.15) if story else Color(0.97, 0.97, 0.97)
    var mesh := sphere_mesh()
    var part := shape_part(mesh, colour, Vector3.ZERO, Vector3(1.1, 0.35, 0.9), root)
    var lit := part.material_override as StandardMaterial3D
    lit.emission_enabled = true
    lit.emission = colour
    lit.emission_energy_multiplier = 0.6
    for k in 5:
        var rib := shape_part(
            box_mesh(),
            colour.darkened(0.25),
            Vector3((k - 2) * 0.18, 0.12, 0.1),
            Vector3(0.06, 0.06, 0.8),
            root
        )
        rib.rotation.y = (k - 2) * 0.25
    return root
