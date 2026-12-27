class_name Ladders
extends MultiMeshInstance3D

## The steel ladders up out of the water: on both sides near the end of each
## pier (up the end of the head of a T pier), and a few along the quay of
## each town (Sights.ladders). Each is the made model (MODEL: its top at the
## edge of the pier, the sea to +Z, the water line 1 m under its top, its feet
## DOWN under the water), all of them one multimesh; a ladder up a quay higher
## or lower than the model's is stretched to it, its feet always DOWN deep.

const MODEL := "missions/pier_ladder"
## How deep into the water the rails go (metres below the sea), and how high
## above the sea the model's top is.
const DOWN := 1.8
const MADE_HIGH := 1.0
## The ladders this far from the end of a pier (metres).
const FROM_PIER_END := 3.0
## The kinds of pier (Region.pier_kinds) with a wall along one side, and
## which (+1: to the left of the way out, the model's -Z): no ladder there.
const WALLED := {4: 1.0}

## Each ladder: [where its top is (rules metres), the way out to sea, how
## high its top is above the sea].
var spots: Array[Array] = []


## Lay the ladders of the piers of `region` and the quay ladders of `quays`
## (Sights.ladders), and make their mesh.
func build(region: Region, quays: Array[Array]) -> void:
    spots.clear()
    for pier in region.piers:
        var kind := pier.shape()
        var length := kind.length
        var half := kind.half_wide
        var out := pier.out
        var root := pier.root
        # A pier with a head (the T): one ladder up the end of the head.
        if kind.head_length > 0.0:
            spots.append([root + out * length, out, Islands.DECK_UP])
            continue
        var side := Vector2(-out.y, out.x)
        var near_end := root + out * (length - FROM_PIER_END)
        for sign: float in [-1.0, 1.0]:
            if WALLED.get(pier.kind, 0.0) == sign:
                continue
            spots.append([near_end + side * sign * half, side * sign, Islands.DECK_UP])
    spots.append_array(quays)
    var path := "%s/%s.glb" % [Models.DIRECTORY, MODEL]
    if not ResourceLoader.exists(path):
        return
    var many := MultiMesh.new()
    many.transform_format = MultiMesh.TRANSFORM_3D
    many.mesh = Models.merged_mesh(path)
    many.instance_count = spots.size()
    for k in spots.size():
        many.set_instance_transform(k, _placed(spots[k][0], spots[k][1], float(spots[k][2])))
    multimesh = many
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where one ladder stands: its top at `at`, `high` above the sea, facing `out`.
static func _placed(at: Vector2, out: Vector2, high: float) -> Transform3D:
    var to_sea := Vector3(out.x, 0.0, -out.y).normalized()
    var stretch := (high + DOWN) / (MADE_HIGH + DOWN)
    var basis := Basis(Vector3.UP.cross(to_sea), Vector3.UP * stretch, to_sea)
    return Transform3D(basis, Vector3(at.x, high, -at.y))
