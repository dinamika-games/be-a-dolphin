extends SceneTree

## Mira swims at the coasts of the region from many places, and at every pier
## from both sides and at its end, steered in many ways (no bank, a constant
## bank, a random one), and must never touch the land with her body or her
## nose, nor get stuck: she slides along the coast (see Swimmer._slide).
## Fails with a non-zero exit code.
##
## Run: $GODOT --headless --path . --script dev/rules/test_coast.gd

const DT := 1.0 / 30.0
const STARTS := 60
const SECONDS := 60.0
## In any 15 seconds, she must swim at least this far (metres of her path).
const LEAST_PROGRESS := 20.0


func _initialize() -> void:
    var region := Region.load_region("losinj")
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var failures := 0
    var slid := 0
    var banks: Array[float] = [0.0, 1.0, -1.0, 0.3, -0.3, 2.0]
    # Where she starts, and straight at what.
    var runs: Array[Array] = []
    for k in STARTS:
        var start := _near_coast(region, rng)
        runs.append([start, start - region.away_from_coast(start)])
    for pier in region.piers:
        var out: Vector2 = pier["out"]
        var length := float(Region.PIER_KINDS[pier["kind"]][0])
        var middle: Vector2 = pier["root"] + out * length * 0.6
        var side := Vector2(-out.y, out.x)
        for from: Vector2 in [middle + side * 20.0, middle - side * 20.0, middle + out * 25.0]:
            # (In a narrow harbour, a side may be the shore.)
            if not region.is_land(from):
                runs.append([from, middle])
    for k in runs.size():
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
        while t < SECONDS:
            kick_wait -= DT
            if kick_wait <= 0.0:
                swimmer.kick()
                kick_wait = 1.0
            if bank_kind == 2.0:
                bank = clampf(bank + rng.randf_range(-0.3, 0.3), -1.0, 1.0)
            var before := swimmer.position
            swimmer.step(DT, region, bank if bank_kind != 2.0 else bank, false)
            var nose := swimmer.position + swimmer.forward() * Swimmer.NOSE
            if region.is_land(swimmer.position) or region.is_land(nose):
                printerr(
                    (
                        "FAIL start %s bank %s: on land at %s (t %.1f) body %s nose %s moved %.2f"
                        % [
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
                failures += 1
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
                    "FAIL start %s bank %s: stuck near %s"
                    % [start.round(), bank_kind, swimmer.position.round()]
                )
            )
            failures += 1
    print(
        (
            "%d runs at the coast and the piers, %d steps slid along them, %d failures"
            % [runs.size(), slid, failures]
        )
    )
    quit(1 if failures > 0 else 0)


## A point at sea, 8 to 30 metres from a coast.
func _near_coast(region: Region, rng: RandomNumberGenerator) -> Vector2:
    while true:
        var p := Vector2(
            rng.randf_range(-region.half_size.x, region.half_size.x) * 0.8,
            rng.randf_range(-region.half_size.y, region.half_size.y) * 0.8
        )
        var d := region.distance(p)
        if d > 8.0 and d < 30.0 and not region.is_land(p):
            return p
    return Vector2.ZERO
