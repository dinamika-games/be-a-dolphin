class_name ArchesData
extends Resource

## The natural rock arches standing in the shallows of a region
## (data/regions/<region>/arches.tres): where each stands, the way through it
## (degrees from the north, clockwise), and how wide its opening is (metres
## between its legs).

@export var centres := PackedVector2Array()
@export var headings := PackedFloat32Array()
@export var spans := PackedFloat32Array()
