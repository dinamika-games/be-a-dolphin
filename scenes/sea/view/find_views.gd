class_name FindViews
extends Node3D

## The things to find (TODO.md, item 4): the secrets glinting on the water
## (Secrets: their looks are ThingModels' treasures), seen only from close by,
## and the finds lying on the bed by the wrecks (Dives), drawn through the
## water as the wrecks are. A thing found goes.

## The finds lie this far above the bed (the wreck sinks into the sand).
const ON_BED := 0.4

## Each secret's or find's id -> its view.
var _views := {}
## How far the secrets are seen now (farther with the sonar boost: Boosts).
var _seen := Secrets.SEEN


func draw(world: World) -> void:
    var wanted := {}
    var seen := world.boosts.seen_from(Secrets.SEEN)
    if seen != _seen:
        _seen = seen
        for secret in world.secrets.hidden:
            if _views.has(secret["id"]):
                _limit(_views[secret["id"]], seen)
    for secret in world.secrets.hidden:
        wanted[secret["id"]] = true
        if not _views.has(secret["id"]):
            var view := ThingModels.thing("treasure", secret["look"])
            _limit(view, _seen)
            add_child(view)
            _views[secret["id"]] = view
        var at: Vector2 = secret["at"]
        (_views[secret["id"]] as Node3D).position = Vector3(
            at.x, sin(world.time * 1.5 + at.x) * 0.08, -at.y
        )
    for find in world.dives.finds:
        wanted[find["id"]] = true
        if not _views.has(find["id"]):
            var model := WaterModels.sunken(find["look"])
            if model == null:
                model = ThingModels.thing("treasure", "amphora")
            var at: Vector2 = find["at"]
            var bed := lerpf(
                Region.COAST_DEPTH,
                Region.OPEN_DEPTH,
                smoothstep(0.0, Region.SHELF, world.region.distance(at))
            )
            model.position = Vector3(at.x, -bed + ON_BED, -at.y)
            model.rotation.y = float(absi(hash(find["id"])) % 628) / 100.0
            model.scale = Vector3.ONE * float(find["size"])
            _limit(model, 120.0)
            add_child(model)
            _views[find["id"]] = model
    for id: String in _views.keys():
        if not wanted.has(id):
            (_views[id] as Node3D).queue_free()
            _views.erase(id)


static func _limit(node: Node, reach: float) -> void:
    if node is GeometryInstance3D:
        (node as GeometryInstance3D).visibility_range_end = reach
    for child in node.get_children():
        _limit(child, reach)
