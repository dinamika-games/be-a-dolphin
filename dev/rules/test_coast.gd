extends "res://dev/rules/rule_test.gd"

## Mira swims at the coasts of every region from many places, at every pier
## from both sides and at its end, and straight at the thinnest land (spits
## and breakwaters, which she must not swim through: see also
## test_coast_holes.gd), steered in many ways (no bank, a constant bank, a
## random one), and must never touch the land with her body or her nose, nor
## cross it, nor get stuck: she slides along the coast (see Swimmer._slide).
## Fails with a non-zero exit code.
##
## Run: $GODOT --headless --path . --script dev/rules/test_coast.gd
## (`-- --region=<id>` for one region).

const DT := 1.0 / 30.0
## In the fast tier (`quick`), only every n-th run, and shorter.
const QUICK_EVERY := 19
## Thin land is looked for at every third stretch of coast.
const QUICK_STRIDE := 3
const QUICK_SECONDS := 15.0
const STARTS := 60
const SECONDS := 60.0
## In any 15 seconds, she must swim at least this far (metres of her path).
const LEAST_PROGRESS := 20.0

## A pixel of the land image (4 m) holds land up to this far in from the coast
## as drawn; deeper, she is through it.
const DRAWN_INSIDE := 3.0
## Land thinner than this across is swum at straight, from either side.
const THIN := 8.0


func _initialize() -> void:
    var only := ""
    for arg in arguments:
        if arg.begins_with("--region="):
            only = arg.trim_prefix("--region=")
    for id in DirAccess.get_directories_at(Region.DIRECTORY):
        if not FileAccess.file_exists("%s/%s/coast.json" % [Region.DIRECTORY, id]):
            continue
        if only == "" or id == only:
            failures += _check_region(Region.load_region(id))
    finish()


func _check_region(region: Region) -> int:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var found := 0
    var slid := 0
    var banks: Array[float] = [0.0, 1.0, -1.0, 0.3, -0.3, 2.0]
    # Where she starts, and straight at what.
    var runs: Array[Array] = []
    for k in STARTS:
        var start := _near_coast(region, rng)
        runs.append([start, start - region.away_from_coast(start)])
    for pier in region.piers:
        var out := pier.out
        var length := pier.shape().length
        var middle := pier.root + out * length * 0.6
        var side := Vector2(-out.y, out.x)
        for from: Vector2 in [middle + side * 20.0, middle - side * 20.0, middle + out * 25.0]:
            # (In a narrow harbour, a side may be the shore, or so near it
            # that she starts with her nose on it: not a run of the rules.)
            if not region.is_land(from) and region.coast_distance(from) >= 4.0:
                runs.append([from, middle])
    var thin := _thin_land(region)
    runs.append_array(thin)
    var seconds := QUICK_SECONDS if quick else SECONDS
    var swum := 0
    for k in runs.size():
        # (Not a multiple of the six ways to steer: all of them have their turn.)
        if quick and k % (QUICK_EVERY) != 0:
            continue
        swum += 1
        var start: Vector2 = runs[k][0]
        var bank_kind: float = banks[k % banks.size()]
        var swimmer := Swimmer.new()
        swimmer.position = start
        var to_coast: Vector2 = runs[k][1] - start
        swimmer.heading = atan2(to_coast.x, to_coast.y)
        var t := 0.0
        var kick_wait := 0.0
        var window_path := 0.0
        var window_time := 0.0
        var bank := bank_kind
        var stuck := false
        while t < seconds:
            kick_wait -= DT
            if kick_wait <= 0.0:
                swimmer.kick()
                kick_wait = 1.0
            if bank_kind == 2.0:
                bank = clampf(bank + rng.randf_range(-0.3, 0.3), -1.0, 1.0)
            var before := swimmer.position
            swimmer.step(DT, region, bank if bank_kind != 2.0 else bank, false)
            var nose := swimmer.position + swimmer.forward() * Swimmer.NOSE
            # In the land as drawn, deeper than a pixel of the land image can
            # explain: through a hole (the coast the player sees).
            var through := region.coast_distance(swimmer.position) < -DRAWN_INSIDE
            if region.is_land(swimmer.position) or region.is_land(nose) or through:
                printerr(
                    (
                        "FAIL %s start %s bank %s: on land at %s (t %.1f) body %s nose %s, %.2f"
                        % [
                            region.id,
                            start.round(),
                            bank_kind,
                            swimmer.position,
                            t,
                            region.is_land(swimmer.position),
                            region.is_land(nose),
                            before.distance_to(swimmer.position)
                        ]
                    )
                )
                found += 1
                break
            if before.distance_to(swimmer.position) < swimmer.metres_per_second() * DT * 0.9:
                slid += 1
            window_path += before.distance_to(swimmer.position)
            window_time += DT
            if window_time >= 15.0:
                if window_path < LEAST_PROGRESS:
                    stuck = true
                window_path = 0.0
                window_time = 0.0
            t += DT
        if stuck:
            printerr(
                (
                    "FAIL %s start %s bank %s: stuck near %s"
                    % [region.id, start.round(), bank_kind, swimmer.position.round()]
                )
            )
            found += 1
    print(
        (
            (
                "%-8s %d runs at the coast, the piers and the %d thin lands, %d steps slid,"
                % [region.id, swum, thin.size(), slid]
            )
            + " %d failures" % found
        )
    )
    return found


## Runs straight across the thinnest land: from 12 m off each stretch of
## coast whose land, square to it, is thinner than THIN, at the land.
func _thin_land(region: Region) -> Array[Array]:
    var result: Array[Array] = []
    var last := Vector2.INF
    for ring in region.islands:
        for i in range(0, ring.size(), QUICK_STRIDE if quick else 1):
            var a := ring[i]
            var b := ring[(i + 1) % ring.size()]
            if a.distance_to(b) < 1.0:
                continue
            var middle := (a + b) * 0.5
            var normal := (b - a).orthogonal().normalized()
            if not Geometry2D.is_point_in_polygon(middle + normal * 0.3, ring):
                normal = -normal
            var across := 0.5
            while across < THIN and region.coast_distance(middle + normal * across) < 0.0:
                across += 0.5
            if across >= THIN or across < 1.0 or middle.distance_to(last) < 30.0:
                continue
            var from := middle - normal * 12.0
            # (Not where the water before it is narrow: another coast is near.)
            if region.is_land(from) or region.coast_distance(from) < 4.0:
                continue
            last = middle
            result.append([from, middle + normal * across * 0.5])
    return result


## A point at sea, 8 to 30 metres from a coast (at least 6 from the coast as drawn).
func _near_coast(region: Region, rng: RandomNumberGenerator) -> Vector2:
    while true:
        var p := Vector2(
            rng.randf_range(-region.half_size.x, region.half_size.x) * 0.8,
            rng.randf_range(-region.half_size.y, region.half_size.y) * 0.8
        )
        var d := region.distance(p)
        # (And by the coast as drawn: the distance of the grid is coarse,
        # and read 8 m a metre off the coast of Lopud.)
        if d > 8.0 and d < 30.0 and not region.is_land(p) and region.coast_distance(p) > 6.0:
            return p
    return Vector2.ZERO
