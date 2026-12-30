class_name Vets
extends Node3D

## The veterinarians (World.vets), each a figure of its own
## (assets/models/veterinarian_01.glb to _11), waiting on the lowest step of
## stone stairs down into the water of its coast, facing the sea. When Mira is
## brought to one (World.Phase.TREAT), it kneels and holds her at the
## waterline; when she swims off, it waves (VetMotion).

const FIGURES := 11
## The figure stands this far in from where Mira floats to be treated (its
## hands reach her), on a step this high above the water; the stairs reach
## this far out past it.
const STANDS_IN := 1.05
const STEP := 0.18
const STAIRS_OUT := 0.35
## The figures move only this near the camera.
const MOVED_WITHIN := 90.0

## The camera the figures move near.
var camera: Camera3D

var _models: Array[Node3D] = []
var _world: World
## The one waving and since when (seconds of the world).
var _waving := -1
var _waved_at := 0.0
var _was_treating := -1


func build(world: World, islands: Islands, view_camera: Camera3D) -> void:
    _world = world
    camera = view_camera
    for k in world.care.vets.size():
        var spot: Dictionary = world.care.vets[k]
        var sea: Vector2 = spot["sea"]
        var out: Vector2 = spot["out"]
        var at := sea - out * STANDS_IN
        var yaw := atan2(out.x, -out.y)
        _build_stairs(k, at, out, islands.coast_height(spot["coast"]))
        var file := "res://assets/models/veterinarian_%02d.glb" % (k % FIGURES + 1)
        var model: Node3D = (
            (load(file) as PackedScene).instantiate()
            if ResourceLoader.exists(file)
            else Node3D.new()
        )
        model.position = Vector3(at.x, STEP, -at.y)
        model.rotation.y = yaw
        add_child(model)
        _models.append(model)
        VetMotion.pose(model, "wait", 0.0)


## The stairs of the veterinarians: [foot, out, width, length] (as Sights.stairs),
## known from the rules before they are built, for the boulders to keep clear.
static func stairs_of(care: Care) -> Array[Array]:
    var result: Array[Array] = []
    for k in care.vets.size():
        var spot: Dictionary = care.vets[k]
        var out: Vector2 = spot["out"]
        var at: Vector2 = (spot["sea"] as Vector2) - out * STANDS_IN
        var mesh := Models.made_mesh(Sights.STAIRS[k % Sights.STAIRS.size()])
        var size := mesh.get_aabb().size if mesh != null else Vector3(3.0, 1.0, 3.0)
        result.append([at + out * STAIRS_OUT, out, size.z, size.x])
    return result


## Stairs from the coast down into the water, their foot under the figure
## (made going down to -X).
func _build_stairs(k: int, at: Vector2, out: Vector2, high: float) -> void:
    var file: String = Sights.STAIRS[k % Sights.STAIRS.size()]
    var mesh := Models.made_mesh(file)
    if mesh == null:
        return
    var box := mesh.get_aabb()
    var middle := at + out * STAIRS_OUT - out * box.size.x * 0.5
    var stairs := MeshInstance3D.new()
    stairs.mesh = mesh
    stairs.position = Vector3(middle.x, -0.6, -middle.y)
    stairs.rotation.y = atan2(out.x, -out.y) + PI * 0.5
    stairs.scale = Vector3(1.0, (high + 0.6) / maxf(box.end.y, 0.5), 1.0)
    add_child(stairs)


func _process(_delta: float) -> void:
    if _world == null:
        return
    var treating := _world.care.vet if _world.phase == World.Phase.TREAT else -1
    if _was_treating >= 0 and treating < 0:
        _waving = _was_treating
        _waved_at = _world.time
    _was_treating = treating
    for k in _models.size():
        var model := _models[k]
        if (
            camera != null
            and model.global_position.distance_to(camera.global_position) > MOVED_WITHIN
        ):
            continue
        if k == treating:
            var t := Care.TREAT_TIME - _world.rest_left
            VetMotion.pose(model, "treat", t, Care.TREAT_TIME)
        elif k == _waving and _world.time - _waved_at < VetMotion.wave_time() + 2.0:
            VetMotion.pose(model, "wave", _world.time - _waved_at)
        else:
            VetMotion.pose(model, "wait", _world.time + k * 1.7)
