class_name Thing
extends RefCounted

## Something lying in the sea (World.things): litter to pick up, a treasure
## to bring to somebody, a thing of a mission, or small life laid only to be
## counted (CollectStep, `stays`).

## "litter", "treasure", or a thing of a mission (ThingModels.MISSION_THINGS).
var kind := ""
## The treasure's id; for the others their kind.
var id := ""
var position := Vector2.ZERO
## Only to be counted, never taken (CollectStep.take false).
var stays := false


func _init(of_kind: String, with_id: String, at: Vector2, only_counted := false) -> void:
    kind = of_kind
    id = with_id
    position = at
    stays = only_counted
