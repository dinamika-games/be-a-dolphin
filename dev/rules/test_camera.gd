extends "res://dev/rules/rule_test.gd"

## Mira swims at the high cliffs (Cliffs.STRETCHES) from many places along
## them, at ordinary coasts and in the narrowest waters: straight at the
## coast, away from it, along it both ways and turning,
## and the camera (ChaseCamera) follows her. Checked every step against the
## blocks as placed (their boxes in 3D, not the ground plans the camera uses):
## the camera is never nearer to one than the corners of its near plane, no
## block stands between it and Mira, it stays out over the water past the
## rocky shore, and it never jumps. Fails with a non-zero exit code.
##
## Run: $GODOT --headless --path . --script dev/rules/test_camera.gd [-- --shard=i/n]
## (every n-th swim from the i-th on, i from 0: all the shards side by side are
## the whole test, which takes many minutes in one go).

const DT := 1.0 / 30.0
const SECONDS := 25.0
## In the fast tier (`quick`), only every n-th start (all the ways and banks
## have their turn), and shorter.
const QUICK_EVERY := 11
const QUICK_SECONDS := 8.0
## The corners of the near plane (0.3 m, 58°, 16:9) are this far from the eye.
const NEAR_CORNER := 0.45
## The camera may move at most this far in one step (metres, seen from Mira:
## her own move left out), once started.
const LARGEST_STEP := 1.2
## Unless Mira herself is this near a block (the rules keep her off the land
## more coarsely than the cliffs stand), the camera must keep out of them.
const MIRA_NEAR := 4.0
## Points along the line from the camera to Mira tested for a block.
const SIGHT_SAMPLES := 24
## Blocks farther than this from Mira are left out of the sums: the camera is
## never half as far from her, nor does any rule here ask for a wider gap.
const NEAR_ROOM := 60.0


func _initialize() -> void:
    var region := Region.load_region("losinj")
    var cliffs := Cliffs.new()
    cliffs.find(region)
    cliffs.build()
    if cliffs.placed.is_empty():
        printerr("FAIL no cliff blocks (is assets/models/cliff_set.glb there?)")
        failures += 1
        finish()
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = 5
    var runs := 0
    var nearest := INF
    var blocked := 0
    var pulled := 0
    var steps := 0
    # The camera as it was (a rigid boom behind her), for comparison.
    var old_inside := 0
    var mira_inside := 0
    var spent := 0
    var times := PackedInt32Array()
    # Starts along every stretch: 6 to 14 m out from the coast by a block.
    var starts: Array[Vector2] = []
    for k in range(0, cliffs.placed.size(), 2):
        var middle: Vector3 = (cliffs.placed[k][0] as Transform3D).origin
        var on_coast := Vector2(middle.x, -middle.z)
        for step in 40:
            on_coast += (
                region.away_from_coast(on_coast) * clampf(-region.distance(on_coast), -2.0, 2.0)
            )
        starts.append(on_coast + region.away_from_coast(on_coast) * rng.randf_range(6.0, 14.0))
    # And at ordinary coasts, and in the narrowest waters (the canal of Osor,
    # the harbour of Mali Lošinj).
    for k in 24:
        while true:
            var p := Vector2(
                rng.randf_range(-region.half_size.x, region.half_size.x) * 0.8,
                rng.randf_range(-region.half_size.y, region.half_size.y) * 0.8
            )
            var d := region.coast_distance(p)
            if d > 6.0 and d < Region.NEAR_COAST and not region.is_land(p):
                starts.append(p)
                break
    for place: String in ["osor", "mali_losinj", "nerezine"]:
        if region.has_place(place):
            starts.append(region.place(place))
    # How she swims: at the coast, away, along it either way; banks.
    var ways: Array[float] = [0.0, PI, PI * 0.5, -PI * 0.5, PI * 0.25, -PI * 0.75]
    var banks: Array[float] = [0.0, 0.4, -0.4, 1.0, -1.0, 2.0]
    var seconds := QUICK_SECONDS if quick else SECONDS
    var shard := shard_of_arguments()[0]
    var shards := shard_of_arguments()[1]
    for k in range(shard, starts.size(), shards):
        if quick and k % QUICK_EVERY != 0:
            continue
        if shards > 1:
            # (Its own luck, whatever swims before it in this shard.)
            rng.seed = 5 + k
        var start := starts[k]
        var to_coast := -region.away_from_coast(start)
        var swimmer := Swimmer.new()
        swimmer.position = start
        swimmer.heading = atan2(to_coast.x, to_coast.y) + ways[k % ways.size()]
        var bank_kind: float = banks[(k / ways.size()) % banks.size()]
        var bank := 0.0 if bank_kind == 2.0 else bank_kind
        var camera := ChaseCamera.new(region, cliffs, swimmer.heading)
        var old_heading := swimmer.heading
        var near_at := Vector2.INF
        var near: Array[Array] = []
        var was := Vector3.INF
        var mira_was := Vector3.ZERO
        var t := 0.0
        var kick_wait := 0.0
        var failed := false
        runs += 1
        while t < seconds and not failed:
            kick_wait -= DT
            if kick_wait <= 0.0:
                swimmer.kick()
                kick_wait = 1.2
            if bank_kind == 2.0:
                bank = clampf(bank + rng.randf_range(-0.3, 0.3), -1.0, 1.0)
            swimmer.step(DT, region, bank, false)
            var started := Time.get_ticks_usec()
            camera.follow(
                swimmer.position,
                swimmer.heading,
                swimmer.forward() * swimmer.metres_per_second(),
                DT
            )
            var took := Time.get_ticks_usec() - started
            spent += took
            times.append(took)
            steps += 1
            old_heading = lerp_angle(
                old_heading, swimmer.heading, clampf(DT * ChaseCamera.TURN, 0.0, 1.0)
            )
            var old_eye := Vector3(
                swimmer.position.x - sin(old_heading) * ChaseCamera.BACK,
                ChaseCamera.UP,
                -swimmer.position.y + cos(old_heading) * ChaseCamera.BACK
            )
            var old_gap := INF
            # (Only the blocks near her count: the others change no answer.)
            if near_at.distance_to(swimmer.position) > NEAR_ROOM * 0.5:
                near_at = swimmer.position
                near = _near_blocks(cliffs, near_at)
            for block in near:
                old_gap = minf(old_gap, _to_box(old_eye, block[0], block[1]))
            if old_gap < NEAR_CORNER:
                old_inside += 1
            var eye := camera.position
            var mira := Vector3(swimmer.position.x, 0.0, -swimmer.position.y)
            var plan := Vector2(eye.x, -eye.z)
            var problem := ""
            var gap := INF
            for block in near:
                gap = minf(gap, _to_box(eye, block[0], block[1]))
            nearest = minf(nearest, gap)
            var mira_gap := INF
            for block in near:
                mira_gap = minf(mira_gap, _to_box(mira + Vector3.UP * 0.3, block[0], block[1]))
            var mira_coast := region.coast_distance(swimmer.position)
            if mira_gap <= 0.0:
                mira_inside += 1
            var near_mira := mira_gap < MIRA_NEAR
            if gap < NEAR_CORNER and not near_mira:
                problem = "%.2f m from a cliff block (Mira %.2f m)" % [gap, mira_gap]
            elif (
                region.coast_distance(plan)
                < minf(mira_coast, ChaseCamera.SHORE + ChaseCamera.RADIUS) - 0.05
            ):
                problem = "%.2f m from the coast, over the shore" % region.coast_distance(plan)
            elif was != Vector3.INF and (eye - mira).distance_to(was - mira_was) > LARGEST_STEP:
                problem = (
                    "jumped %.2f m (seen from Mira)" % (eye - mira).distance_to(was - mira_was)
                )
            if _sight_blocked(eye, mira, near):
                blocked += 1
            if Vector2(eye.x - mira.x, eye.z - mira.z).length() < ChaseCamera.BACK - 0.5:
                pulled += 1
            if problem != "":
                printerr(
                    (
                        "FAIL start %s way %d bank %s at t %.1f: camera %s %s (Mira %s)"
                        % [start.round(), k % ways.size(), bank_kind, t, eye, problem, mira]
                    )
                )
                failures += 1
                failed = true
            was = eye
            mira_was = mira
            t += DT
    print(
        (
            (
                "%d runs at the cliffs and the coasts, %d steps: nearest a block %.2f m,"
                + " Mira hidden by a block in %d steps, the camera pulled in %d steps; %d failures"
                + " (the rigid camera of before: in or against a block in %d steps)"
            )
            % [runs, steps, nearest, blocked, pulled, failures, old_inside]
        )
    )
    print(
        (
            (
                "Mira in a block of the cliffs (the rules do not know them) in %d steps;"
                + " the camera took %.0f µs a step on average, %d in 99 of 100, %d at most"
            )
            % [mira_inside, float(spent) / steps, _percentile(times, 0.99), _percentile(times, 1.0)]
        )
    )
    cliffs.free()
    finish()


## The `share` percentile of `times`.
static func _percentile(times: PackedInt32Array, share: float) -> int:
    var sorted := times.duplicate()
    sorted.sort()
    return sorted[clampi(int(share * (sorted.size() - 1)), 0, sorted.size() - 1)]


## The distance from `point` to the box `box` of a block placed at `place`
## (its axes are square to each other: turned and scaled), 0 inside.
static func _to_box(point: Vector3, place: Transform3D, box: AABB) -> float:
    var centre := place * box.get_center()
    var off := point - centre
    var outside := 0.0
    for axis in 3:
        var direction := place.basis[axis]
        var half := box.size[axis] * 0.5 * direction.length()
        var along := absf(off.dot(direction.normalized()))
        outside += pow(maxf(along - half, 0.0), 2.0)
    return sqrt(outside)


## The blocks that come within NEAR_ROOM of a place, on the plan.
static func _near_blocks(cliffs: Cliffs, at: Vector2) -> Array[Array]:
    var result: Array[Array] = []
    for block in cliffs.placed:
        var place: Transform3D = block[0]
        var box: AABB = block[1]
        var middle := place * box.get_center()
        var reach := 0.0
        for axis in 3:
            reach += box.size[axis] * 0.5 * place.basis[axis].length()
        if Vector2(middle.x, -middle.z).distance_to(at) - reach < NEAR_ROOM:
            result.append(block)
    return result


## Whether a block stands between the camera and Mira (a point inside one).
static func _sight_blocked(eye: Vector3, mira: Vector3, near: Array[Array]) -> bool:
    for k in range(1, SIGHT_SAMPLES):
        var point := eye.lerp(mira + Vector3.UP * 0.3, float(k) / SIGHT_SAMPLES)
        for block in near:
            if _to_box(point, block[0], block[1]) <= 0.0:
                return true
    return false
