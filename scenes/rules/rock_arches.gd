class_name RockArches
extends Region

## The natural rock arches in the shallows (ArchesData), as the rules know
## them: Mira swims through an arch, under it, but not through its legs. To
## her, the region is the sea with the legs of the arches as small islands
## (Swimmer.step slides her round them as along a coast); the distances that
## turn her away from a coast ahead stay those of the sea, so that she is
## not turned away from an arch she swims at.

## Each leg is this wide (radius, metres) at the water.
const LEG := 2.4

var sea: Region
## The arches: where each stands, the way through, the opening, and its legs.
var centres := PackedVector2Array()
var throughs := PackedVector2Array()
var spans := PackedFloat32Array()
var legs := PackedVector2Array()


static func build(sea_region: Region, data: ArchesData) -> RockArches:
    var result := RockArches.new()
    result.sea = sea_region
    result.id = sea_region.id
    result.half_size = sea_region.half_size
    if data == null:
        return result
    for k in data.centres.size():
        var angle := deg_to_rad(data.headings[k])
        var through := Vector2(sin(angle), cos(angle))
        var across := Vector2(through.y, -through.x)
        var half := data.spans[k] * 0.5 + LEG
        result.centres.append(data.centres[k])
        result.throughs.append(through)
        result.spans.append(data.spans[k])
        result.legs.append(data.centres[k] + across * half)
        result.legs.append(data.centres[k] - across * half)
    return result


## How far `point` is from the nearest leg's rock (negative inside it).
func leg_distance(point: Vector2) -> float:
    var result := INF
    for leg in legs:
        result = minf(result, point.distance_to(leg) - LEG)
    return result


func is_land(point: Vector2) -> bool:
    return sea.is_land(point) or leg_distance(point) < 0.0


func coast_distance(point: Vector2) -> float:
    return minf(sea.coast_distance(point), leg_distance(point))


func distance(point: Vector2) -> float:
    return sea.distance(point)


func away_from_coast(point: Vector2) -> Vector2:
    for leg in legs:
        if point.distance_to(leg) < LEG + 1.0 and point != leg:
            return (point - leg).normalized()
    return sea.away_from_coast(point)


func depth(point: Vector2) -> float:
    return sea.depth(point)
