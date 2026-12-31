class_name Cave
extends Region

## One sea cave as the rules know it (CaveData): its passages, laid under the
## cliff behind its mouth, as capsules (a link between two nodes, or a
## chamber about a node) melted together where they meet. Inside, the cave is
## the region Mira swims in (Swimmer.step): the rock is "land" to her, and she
## slides along its walls as along a coast.
##
## Each mouth reaches a little out to sea, so that she swims out of the cave
## as she swims in. The way out and the distances by the passages, for the
## sonar's echoes and for turning back, go by the nodes and the links.

## The capsules melt into each other over this many metres (a smooth minimum),
## so that a junction is a rounded hall, not a corner.
const MELT := 3.0
## Each mouth reaches this far out to sea.
const OUT_TO_SEA := 12.0
## The swimmer turns away from a coast far ahead (Swimmer.COAST_TURN): in the
## narrow, winding passages that would fight the player's
## steering at every bend, so the distances seem this great: she slides along
## the walls instead.
const ROOMY := 50.0

var data: CaveData
## The nodes in the rules plane, and their radii.
var nodes := PackedVector2Array()
var radii := PackedFloat32Array()
## The capsules: from, to, radius (a chamber goes from its node to itself).
var from := PackedVector2Array()
var to := PackedVector2Array()
var widths := PackedFloat32Array()
## The nodes at the ends of each capsule (-1: the end out at sea).
var ends_a := PackedInt32Array()
var ends_b := PackedInt32Array()
## The nodes linked to each node, and how far each is.
var neighbours: Array[PackedInt32Array] = []
var lengths: Array[PackedFloat32Array] = []
## Into the cave from the first mouth.
var inward := Vector2.UP
## The direction out of the cave at each of data.mouths.
var outward := PackedVector2Array()
## The distances by the passages between every two nodes, a row for each (made
## when first asked for: the way is asked for several times in every step).
var _between: Array[PackedFloat32Array] = []


static func build(cave: CaveData, sea: Region) -> Cave:
    var result := Cave.new()
    result.data = cave
    result.id = cave.id
    result.half_size = sea.half_size * 10.0
    var angle := deg_to_rad(cave.facing)
    result.inward = Vector2(sin(angle), cos(angle))
    var right := Vector2(result.inward.y, -result.inward.x)
    for node in cave.nodes:
        result.nodes.append(cave.mouth + right * node.x + result.inward * node.y)
        result.radii.append(node.z)
        result.neighbours.append(PackedInt32Array())
        result.lengths.append(PackedFloat32Array())
    for k in result.nodes.size():
        result._add(k, k, result.radii[k])
    for k in range(0, cave.links.size(), 2):
        var a := cave.links[k]
        var b := cave.links[k + 1]
        result._add(a, b, minf(result.radii[a], result.radii[b]))
        var length := result.nodes[a].distance_to(result.nodes[b])
        result.neighbours[a].append(b)
        result.lengths[a].append(length)
        result.neighbours[b].append(a)
        result.lengths[b].append(length)
    for mouth in cave.mouths:
        var inner: int = result.neighbours[mouth][0]
        var out := (result.nodes[mouth] - result.nodes[inner]).normalized()
        result.outward.append(out)
        result._add(mouth, -1, result.radii[mouth], result.nodes[mouth] + out * OUT_TO_SEA)
    return result


## The signed distance to the rock: negative in the water of the passages.
## It is exact for one capsule, and never more than the true distance where
## they meet, so that keeping a distance by it keeps at least as much.
func signed(point: Vector2) -> float:
    var result := INF
    for k in from.size():
        var d := Geometry2D.get_closest_point_to_segment(point, from[k], to[k]).distance_to(point)
        d -= widths[k]
        result = d if result == INF else _melt(result, d)
    return result


## The capsule nearest to `point` (whose rock it is nearest to the inside of).
func capsule_at(point: Vector2) -> int:
    var best := 0
    var best_d := INF
    for k in from.size():
        var d := (
            Geometry2D.get_closest_point_to_segment(point, from[k], to[k]).distance_to(point)
            - widths[k]
        )
        if d < best_d:
            best_d = d
            best = k
    return best


func is_land(point: Vector2) -> bool:
    return signed(point) > 0.0


func coast_distance(point: Vector2) -> float:
    return -signed(point)


func distance(_point: Vector2) -> float:
    return ROOMY


func away_from_coast(point: Vector2) -> Vector2:
    var e := 0.5
    var gradient := Vector2(
        signed(point - Vector2(e, 0)) - signed(point + Vector2(e, 0)),
        signed(point - Vector2(0, e)) - signed(point + Vector2(0, e))
    )
    if gradient.length_squared() < 1e-6:
        return -inward
    return gradient.normalized()


func depth(_point: Vector2) -> float:
    return 6.0


## The node nearest to `point` among those of the capsule it is in.
func node_at(point: Vector2) -> int:
    var best := 0
    for k in nodes.size():
        if point.distance_squared_to(nodes[k]) < point.distance_squared_to(nodes[best]):
            best = k
    return best


## The distances by the passages from `point` to every node: by the nearer of
## the ends of the capsule `point` is in.
func distances_from(point: Vector2) -> PackedFloat32Array:
    if _between.is_empty():
        for k in nodes.size():
            _between.append(_search(k))
    var result := PackedFloat32Array()
    result.resize(nodes.size())
    result.fill(INF)
    var capsule := capsule_at(point)
    for end: int in [ends_a[capsule], ends_b[capsule]]:
        if end < 0:
            continue
        var there := point.distance_to(nodes[end])
        var row := _between[end]
        for k in row.size():
            result[k] = minf(result[k], there + row[k])
    return result


## The distances from a node to every node (Dijkstra over the links).
func _search(start: int) -> PackedFloat32Array:
    var result := PackedFloat32Array()
    result.resize(nodes.size())
    result.fill(INF)
    result[start] = 0.0
    var done := PackedByteArray()
    done.resize(nodes.size())
    for _round in nodes.size():
        var next := -1
        for k in nodes.size():
            if done[k] == 0 and result[k] < INF and (next < 0 or result[k] < result[next]):
                next = k
        if next < 0:
            break
        done[next] = 1
        for j in neighbours[next].size():
            var other := neighbours[next][j]
            result[other] = minf(result[other], result[next] + lengths[next][j])
    return result


## The way out by the passages from `point`: the nodes to swim by, ending at
## the nearest mouth's point out at sea.
func way_out(point: Vector2) -> PackedVector2Array:
    return way_to(point, data.mouths)


## The way by the passages from `point` to the nearest of `goals` (nodes); a
## mouth's way goes on out to sea.
func way_to(point: Vector2, goals: PackedInt32Array) -> PackedVector2Array:
    var far := distances_from(point)
    var goal := goals[0]
    for k in goals:
        if far[k] < far[goal]:
            goal = k
    # Back from the goal, always to the neighbour nearer to the point.
    var nodes_back: Array[int] = [goal]
    var at := goal
    var capsule := capsule_at(point)
    for _guard in nodes.size():
        if at == ends_a[capsule] or at == ends_b[capsule]:
            break
        var best := at
        for j in neighbours[at].size():
            var other := neighbours[at][j]
            if far[other] + lengths[at][j] <= far[at] + 0.01 and far[other] < far[best]:
                best = other
        if best == at:
            break
        at = best
        nodes_back.append(at)
    var result := PackedVector2Array()
    for k in range(nodes_back.size() - 1, -1, -1):
        result.append(nodes[nodes_back[k]])
    var mouth := Array(data.mouths).find(goal)
    if mouth >= 0:
        result.append(nodes[goal] + outward[mouth] * (OUT_TO_SEA * 0.5))
    return result


## Whether the straight line from a to b keeps `clearance` from the walls.
func clear_way(a: Vector2, b: Vector2, clearance: float) -> bool:
    var steps := maxi(1, ceili(a.distance_to(b) / 2.0))
    for k in steps + 1:
        if signed(a.lerp(b, float(k) / steps)) > -clearance:
            return false
    return true


## The length of a way (from `point` along its points).
static func path_length(point: Vector2, way: PackedVector2Array) -> float:
    var result := 0.0
    var at := point
    for next in way:
        result += at.distance_to(next)
        at = next
    return result


## Which mouth (an index into data.mouths) `point` is out of: beyond it, out
## at sea; -1 inside.
func out_of_mouth(point: Vector2) -> int:
    for k in data.mouths.size():
        var mouth := nodes[data.mouths[k]]
        if (point - mouth).dot(outward[k]) > 2.0 and point.distance_to(mouth) < OUT_TO_SEA + 4.0:
            return k
    return -1


## A capsule from node a to node b (or to `sea`, out of a mouth).
func _add(a: int, b: int, width: float, sea: Vector2 = Vector2.INF) -> void:
    from.append(nodes[a])
    to.append(nodes[b] if b >= 0 else sea)
    ends_a.append(a)
    ends_b.append(b)
    widths.append(width)


## The smooth minimum (polynomial, Inigo Quilez): never above the minimum.
static func _melt(a: float, b: float) -> float:
    var h := maxf(MELT - absf(a - b), 0.0) / MELT
    return minf(a, b) - h * h * MELT * 0.25
