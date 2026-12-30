class_name RegionSights
extends Node3D

## The sights of a region that have a model of their own (RegionData.sights):
## the landmarks seen from the sea, the things on its shores and in its
## water. Each stands by the coast nearest its place, inland or out at sea,
## facing the sea, its longest side drawn as long as the data says.

## They are drawn this far (the haze hides them past Sea.FOG_END).
const DRAWN_TO := 900.0
## The sights that hang in the water from a line of floats and move with it
## (net.gdshader, as a fishing net): how far they flutter and belly out (in
## the metres of the model; the socks of mussels are heavy).
const HANGING := {"missions/mussel_farm": {"flutter": 0.2, "belly": 0.35}}


## Where the sights of `data` stand, for the trees to keep off them
## (Islands.more_clear): [where, how far around].
static func clear_of(data: RegionData, region: Region) -> Array[Array]:
    var spots: Array[Array] = []
    for sight in data.sights:
        if region.has_place(sight.place) and sight.inland > 0.0:
            spots.append([spot_of(sight, region)[0], sight.size * 0.6 + 2.0])
    return spots


## Where a sight stands, and the way out to sea from it: [where, out].
static func spot_of(sight: SightData, region: Region) -> Array:
    var at := region.place(sight.place)
    # Onto the coast nearest the place.
    for step in 40:
        var off := region.distance(at)
        if absf(off) < 0.5:
            break
        at -= region.away_from_coast(at) * off
    var out := region.away_from_coast(at)
    at += Vector2(-out.y, out.x) * sight.along - out * sight.inland
    return [at, out]


func build(data: RegionData, islands: Islands) -> void:
    var region := islands.region
    for sight in data.sights:
        var path := "%s/%s.glb" % [Models.DIRECTORY, sight.model]
        if not region.has_place(sight.place) or not ResourceLoader.exists(path):
            continue
        var spot := spot_of(sight, region)
        var at: Vector2 = spot[0]
        var out: Vector2 = spot[1]
        var model: Node3D = (load(path) as PackedScene).instantiate()
        var box := AABB()
        for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D"):
            box = box.merge(mesh.transform * mesh.get_aabb())
        var longest := maxf(box.size.x, box.size.z)
        var scale := sight.size / longest if longest > 0.01 else 1.0
        var ground := 0.0 if sight.inland < 0.0 else islands.height_at(at)
        var holder := Node3D.new()
        holder.position = Vector3(at.x, ground - sight.sink, -at.y)
        # The made models face +Z: their front to the sea.
        holder.rotation.y = atan2(out.x, -out.y) + sight.turn
        model.scale = Vector3.ONE * scale
        # On land it stands on its bottom; afloat (out at sea), the made
        # models have their waterline at their origin, what hangs under it
        # in the water.
        model.position.y = -box.position.y * scale if sight.inland >= 0.0 else 0.0
        if HANGING.has(sight.model):
            WaterModels.moving_net(model, true, HANGING[sight.model])
        holder.add_child(model)
        for mesh: GeometryInstance3D in model.find_children("*", "GeometryInstance3D"):
            mesh.visibility_range_end = DRAWN_TO
        add_child(holder)
        LoadingCover.settle()
