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
    "person": "castaway",
    "vulture": "griffon_vulture",
}

## The fish which have a model of their own: assets/models/<kind>.glb, one mesh.
const FISH_FILES := ["mullet", "sea_bream", "sardine", "garfish", "flatfish", "hake"]


## The mesh of a kind of fish from its model, or null until it exists.
static func fish_mesh(kind: String) -> Mesh:
    var path := "%s/%s.glb" % [DIRECTORY, kind]
    if not kind in FISH_FILES or not ResourceLoader.exists(path):
        return null
    var scene: Node = (load(path) as PackedScene).instantiate()
    var found := scene.find_children("*", "MeshInstance3D", true, false)
    var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
    scene.free()
    return mesh


## The length of a mesh along Z.
static func length_of_mesh(mesh: Mesh) -> float:
    return mesh.get_aabb().size.z


## The length (along Z) of all the meshes of a model.
static func _length_of(model: Node3D) -> float:
    var low := INF
    var high := -INF
    var stack: Array[Node] = [model]
    while not stack.is_empty():
        var node: Node = stack.pop_back()
        stack.append_array(node.get_children())
        if node is MeshInstance3D:
            var mesh := node as MeshInstance3D
            var box := mesh.transform * mesh.get_aabb()
            low = minf(low, box.position.z)
            high = maxf(high, box.end.z)
    return high - low if high > low else 0.0


## The model for a creature: its own (by id), its kind's, or a stand-in.
static func make(kind: String, id: String, length: float, colour: Color) -> Node3D:
    for key: String in [id, kind]:
        if FILES.has(key):
            var path := "%s/%s.glb" % [DIRECTORY, FILES[key]]
            if ResourceLoader.exists(path):
                var scene: PackedScene = load(path)
                var model: Node3D = scene.instantiate()
                # The made models face +Z; ours face -Z. Scaled to the length
                # the creature has in the game.
                var holder := Node3D.new()
                model.rotation.y = PI
                var made := _length_of(model)
                if made > 0.01:
                    model.scale = Vector3.ONE * (length / made)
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
    return _blob(length, colour)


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


## A thing in the sea: a plastic bag, or a treasure glinting on the bottom.
static func thing(kind: String) -> Node3D:
    var root := Node3D.new()
    if kind == "litter":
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
