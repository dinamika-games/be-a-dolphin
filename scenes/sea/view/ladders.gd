class_name Ladders
extends MeshInstance3D

## The steel ladders up out of the water: on both sides near the end of each
## pier (up the end of the head of a T pier), and a few along the quay of
## each town (Sights.ladders). Two rails bent over the edge into hand-holds,
## and rungs, all of them one mesh made here.
## PLACEHOLDER(ladders): drawn simply, as lines of tube; better made models
## will replace them (put at the same spots: `spots`).

## How deep into the water the rails go (metres below the sea).
const DOWN := 1.8
## How wide a ladder is, between its rails (metres).
const WIDE := 0.5
## Its rungs, this far apart.
const RUNG := 0.3
const RAIL_RADIUS := 0.032
const RUNG_RADIUS := 0.022
## The ladders this far from the end of a pier (metres).
const FROM_PIER_END := 3.0
## The kinds of pier (Region.PIER_KINDS) with a wall along one side, and
## which (+1: to the left of the way out, the model's -Z): no ladder there.
const WALLED := {4: 1.0}
## Sides of each tube.
const SIDES := 6

## Each ladder: [where its top is (rules metres), the way out to sea, how
## high its top is above the sea].
var spots: Array[Array] = []


## Lay the ladders of the piers of `region` and the quay ladders of `quays`
## (Sights.ladders), and make their mesh.
func build(region: Region, quays: Array[Array]) -> void:
    spots.clear()
    for pier in region.piers:
        var kind: Array = Region.PIER_KINDS[pier["kind"]]
        var length := float(kind[0])
        var half := float(kind[1])
        var out: Vector2 = pier["out"]
        var root: Vector2 = pier["root"]
        # A pier with a head (the T): one ladder up the end of the head.
        if float(kind[2]) > 0.0:
            spots.append([root + out * length, out, Islands.DECK_UP])
            continue
        var side := Vector2(-out.y, out.x)
        var near_end := root + out * (length - FROM_PIER_END)
        for sign: float in [-1.0, 1.0]:
            if WALLED.get(int(pier["kind"]), 0.0) == sign:
                continue
            spots.append([near_end + side * sign * half, side * sign, Islands.DECK_UP])
    spots.append_array(quays)
    var steel := StandardMaterial3D.new()
    steel.albedo_color = Color(0.62, 0.65, 0.67)
    steel.metallic = 0.6
    steel.roughness = 0.38
    var tool := SurfaceTool.new()
    tool.begin(Mesh.PRIMITIVE_TRIANGLES)
    # (The material with the surface, before the mesh is drawn: a surface
    # without one is an error to the renderer.)
    tool.set_material(steel)
    for spot: Array in spots:
        _ladder(tool, spot[0], spot[1], float(spot[2]))
    tool.generate_normals()
    material_override = steel
    mesh = tool.commit()
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One ladder: its top at `at`, `high` above the sea, facing `out`.
func _ladder(tool: SurfaceTool, at: Vector2, out: Vector2, high: float) -> void:
    var to_sea := Vector3(out.x, 0.0, -out.y)
    var across := Vector3(-out.y, 0.0, -out.x)
    var foot := Vector3(at.x, 0.0, -at.y)
    for sign: float in [-0.5, 0.5]:
        var x := foot + across * WIDE * sign
        # Up from the water along the edge, over it in a bow and down onto
        # the deck or the quay.
        var rail := PackedVector3Array(
            [
                x + Vector3.UP * -DOWN,
                x + Vector3.UP * high,
                x + Vector3.UP * (high + 0.6),
                x + Vector3.UP * (high + 0.82) - to_sea * 0.12,
                x + Vector3.UP * (high + 0.75) - to_sea * 0.32,
                x + Vector3.UP * (high + 0.45) - to_sea * 0.42,
                x + Vector3.UP * high - to_sea * 0.42,
            ]
        )
        for k in rail.size() - 1:
            _tube(tool, rail[k], rail[k + 1], RAIL_RADIUS)
    var y := -DOWN + RUNG * 0.5
    while y < high - 0.05:
        var middle := foot + Vector3.UP * y
        _tube(tool, middle - across * WIDE * 0.5, middle + across * WIDE * 0.5, RUNG_RADIUS)
        y += RUNG


## A tube from `a` to `b`.
func _tube(tool: SurfaceTool, a: Vector3, b: Vector3, radius: float) -> void:
    var along := (b - a).normalized()
    var side := along.cross(Vector3.UP)
    if side.length_squared() < 0.01:
        side = along.cross(Vector3.RIGHT)
    side = side.normalized()
    var up := side.cross(along)
    for k in SIDES:
        var t0 := TAU * k / SIDES
        var t1 := TAU * (k + 1) / SIDES
        var o0 := (side * cos(t0) + up * sin(t0)) * radius
        var o1 := (side * cos(t1) + up * sin(t1)) * radius
        for p: Vector3 in [a + o0, b + o0, b + o1, a + o0, b + o1, a + o1]:
            tool.add_vertex(p)
