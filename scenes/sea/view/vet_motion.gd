class_name VetMotion
extends RefCounted

## How the veterinarians move, on the 17 bones of their models
## (assets/models/veterinarian_*.glb), from motion captures of real people
## (assets/motions/vet.json, made by dev/rig/vet_from_mocap.py from CMU trials
## 69_70 and 141_16):
##
## * Waiting on the coast, they stand at ease, the arms hanging, breathing and
##   shifting their weight a little.
## * Treating Mira, they kneel down on the right knee as the subject of trial
##   23_03 does to comfort someone sitting, the back straight and the head up
##   towards her, and kneel there (playing the captured kneel to and fro, its
##   small shifts of weight and all) with both hands low before them, at the
##   waterline, stroking her (the forearms move a little, as a hand does over
##   a dolphin's skin); and rise at the end.
## * When she swims off, they wave hello and goodbye as in trial 141_16: the
##   right hand up at the height of the head, waving (the arm and the upper
##   body from the capture, standing as they wait).
##
## The fingers (rigged by dev/rig/vet_fingers.py: the four together at the
## knuckles and at the middle joints, and the thumb, as the mittens of the
## models allow) are not in the captures. They curl as measured of real hands:
##
## * Hanging at rest, in the relaxed cascade: the knuckles bent about 30°, the
##   middle and the end joints about 40° together (the end joint about 2/3 of
##   the middle one; Neff and Seidel 2006, "Modeling relaxed hand shape for
##   character animation"; Lee and Jung, resting finger angles measured by
##   motion capture).
## * Stroking Mira, nearly flat on her skin, the fingers trailing each sweep a
##   little (follow-through).
## * Waving, open, the fingers trailing the swing of the hand. The capture's
##   wave (about 5 Hz) is played at half speed: people wave at 1.5 to 3 Hz
##   (Panteris, Manschitz and Calinon 2020, "Learning, generating and adapting
##   wave gestures for expressive human-robot interaction").
##
## Each bone is turned to its direction in the capture (retargeting by
## direction: the bones of the two skeletons differ in length and in rest),
## from the hips out; the hips are then moved so that the feet stay where
## they stand.

const MOTIONS := "res://assets/motions/vet.json"
## The bones from the hips out, and the next joint which gives each its direction.
const ORDER := [
    "Hips",
    "Spine",
    "Chest",
    "Neck",
    "Head",
    "UpperArm.L",
    "Forearm.L",
    "Hand.L",
    "UpperArm.R",
    "Forearm.R",
    "Hand.R",
    "Thigh.L",
    "Shin.L",
    "Foot.L",
    "Thigh.R",
    "Shin.R",
    "Foot.R",
]
const NEXT := {
    "Hips": "Spine",
    "Spine": "Chest",
    "Chest": "Neck",
    "Neck": "Head",
    "UpperArm.L": "Forearm.L",
    "Forearm.L": "Hand.L",
    "UpperArm.R": "Forearm.R",
    "Forearm.R": "Hand.R",
    "Thigh.L": "Shin.L",
    "Shin.L": "Foot.L",
    "Thigh.R": "Shin.R",
    "Shin.R": "Foot.R",
}
## While holding Mira, the forearms stroke this often a second, this much.
const STROKE_RATE := 0.7
const STROKE := 0.12
## They wave this many times over, then stand; the capture plays this much slower.
const WAVES := 2
const WAVE_SLOWER := 2.0
## The curls of the fingers (degrees: the knuckles, the middle joints, the
## thumb): relaxed, flat on her, and open to wave.
const RELAXED := Vector3(30.0, 40.0, 15.0)
const FLAT := Vector3(10.0, 8.0, 8.0)
const OPEN := Vector3(5.0, 4.0, 4.0)
## The fingers trail a sweep or a swing by this much (degrees), this late (radians).
const TRAIL := 7.0
const TRAIL_LATE := 0.9
## They kneel while the hips are no higher than this over their lowest (a
## share of standing).
const KNEELING := 0.03
## The middle of a knee on the ground stands this high (metres).
const KNEE_HIGH := 0.06
## Kneeling, the arms reach forward and down to her in the water, the elbows
## in (the capture's subject reaches to someone sitting beside).
const REACHING := {
    "UpperArm.L": Vector3(0.12, -0.7, 0.7),
    "Forearm.L": Vector3(-0.08, -0.6, 0.8),
    "Hand.L": Vector3(-0.05, -0.75, 0.66),
    "UpperArm.R": Vector3(-0.12, -0.7, 0.7),
    "Forearm.R": Vector3(0.08, -0.6, 0.8),
    "Hand.R": Vector3(0.05, -0.75, 0.66),
}
## Standing at ease (+X her left, +Y up, +Z her front).
const STANDING := {
    "Hips": Vector3(0.0, 1.0, 0.0),
    "Spine": Vector3(0.0, 1.0, 0.02),
    "Chest": Vector3(0.0, 1.0, -0.03),
    "Neck": Vector3(0.0, 1.0, 0.08),
    "Head": Vector3(0.0, 1.0, 0.05),
    "UpperArm.L": Vector3(0.14, -0.99, 0.02),
    "Forearm.L": Vector3(0.08, -0.97, 0.22),
    "Hand.L": Vector3(0.04, -0.98, 0.18),
    "UpperArm.R": Vector3(-0.14, -0.99, 0.02),
    "Forearm.R": Vector3(-0.08, -0.97, 0.22),
    "Hand.R": Vector3(-0.04, -0.98, 0.18),
    "Thigh.L": Vector3(0.05, -1.0, 0.0),
    "Shin.L": Vector3(0.03, -1.0, -0.03),
    "Foot.L": Vector3(0.05, -0.56, 0.83),
    "Thigh.R": Vector3(-0.05, -1.0, 0.0),
    "Shin.R": Vector3(-0.03, -1.0, -0.03),
    "Foot.R": Vector3(-0.05, -0.56, 0.83),
}
## What of the wave is taken from the capture.
## (Not the hand: the capture's hand markers are unsteady; it waves from the
## wrist by WRIST_WAVE to each side, in time with the forearm.)
const WAVING := ["Spine", "Chest", "Neck", "Head", "UpperArm.R", "Forearm.R"]
const WRIST_WAVE := 0.35
## The forearm rolls (supinates) by this much to show the palm (radians).
const PALM_OUT := 1.4

static var _clips := {}
static var _fps := 30.0


## How long kneeling down takes, and getting up (seconds: they get up as they
## knelt down, backwards; the subject of the capture gets up stepping
## forward, to the one comforted).
static func kneel_times() -> Vector2:
    _load()
    var held := _kneeling()
    return Vector2(held.x / _fps, held.x / _fps)


## How long the waving takes (seconds).
static func wave_time() -> float:
    _load()
    return (_clips["wave"] as Array).size() / _fps * WAVES * WAVE_SLOWER


## Poses a veterinarian: `state` "wait", "treat" (`t` seconds into a treatment
## of `total` seconds) or "wave" (`t` seconds after Mira left).
static func pose(model: Node3D, state: String, t: float, total: float = 0.0) -> void:
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton == null:
        return
    _load()
    if _clips.is_empty():
        return
    var sample: Dictionary
    var curl := RELAXED
    var trail := 0.0
    match state:
        "treat":
            sample = _treating(t, total)
            # Flat on her once down, relaxed again as they rise.
            var times := kneel_times()
            var down := minf(
                smoothstep(0.4, 1.0, t / maxf(times.x, 0.01)),
                1.0 - smoothstep(total - times.y, total - times.y * 0.4, t)
            )
            curl = RELAXED.lerp(FLAT, down)
            trail = sin(TAU * STROKE_RATE * (t - times.x) - TRAIL_LATE) * down
        "wave":
            var frames: Array = _clips["wave"]
            var length := frames.size() / _fps * WAVE_SLOWER
            sample = _waiting(t)
            if t < length * WAVES:
                var at := fmod(t, length) / WAVE_SLOWER * _fps
                var wave := _at("wave", at)
                for bone: String in WAVING:
                    sample[bone] = wave[bone]
                # The hand along the forearm, swung to the sides from the wrist
                # as the capture's hand swings (to her left at +X).
                # (The forearm up, not across the face, as in a salute.)
                var raised: Vector3 = wave["Forearm.R"]
                raised.x = minf(raised.x, 0.1)
                sample["Forearm.R"] = raised
                var forearm := raised.normalized()
                var side := Vector3(1.0, 0.0, 0.0) - forearm * forearm.x
                var swing := clampf((wave["Hand.R"] as Vector3).x, -1.0, 1.0) * WRIST_WAVE
                sample["Hand.R"] = forearm * cos(swing) + side.normalized() * sin(swing)
                # The palm to the one leaving.
                var open_palm := minf(
                    smoothstep(0.0, 0.4, t),
                    1.0 - smoothstep(length * WAVES - 0.4, length * WAVES, t)
                )
                sample["roll"] = {"Forearm.R": PALM_OUT * open_palm}
                # Open while waving, the fingers trailing the hand's swing
                # (it swings to its left where the capture's hand points).
                var open := minf(
                    smoothstep(0.0, 0.3, t),
                    1.0 - smoothstep(length * WAVES - 0.4, length * WAVES, t)
                )
                curl = RELAXED.lerp(OPEN, open)
                var later := _at("wave", at - TRAIL_LATE / TAU * 6.0)
                trail = clampf((later["Hand.R"] as Vector3).x, -1.0, 1.0) * open
        _:
            sample = _waiting(t)
    var rig := _rig(skeleton)
    _apply(skeleton, rig, sample)
    _curl(skeleton, rig, curl, trail)


static func _waiting(t: float) -> Dictionary:
    var sample := STANDING.duplicate()
    # Breathing, and the weight shifting a little from foot to foot.
    sample["Chest"] = sample["Chest"] + Vector3(0.0, 0.0, 0.025 * sin(t * 1.6))
    sample["Spine"] = sample["Spine"] + Vector3(0.03 * sin(t * 0.37), 0.0, 0.0)
    return sample


static func _treating(t: float, total: float) -> Dictionary:
    var held := _kneeling()
    var times := kneel_times()
    var rise_at := maxf(times.x, total - times.y)
    var sample: Dictionary
    if t < times.x:
        sample = _at("kneel", t * _fps)
    elif t >= rise_at:
        sample = _at("kneel", held.x - (t - rise_at) * _fps)
    else:
        # To and fro through the kneel as captured, and to its start by the rise.
        var span := float(held.y - held.x)
        var into := fmod((t - times.x) * _fps, span * 2.0)
        if into > span:
            into = span * 2.0 - into
        into = lerpf(into, 0.0, smoothstep(rise_at - 1.0, rise_at, t))
        sample = _at("kneel", held.x + into)
    # The arms reach to her as they go down, and come back as they rise.
    var reach := minf(
        smoothstep(0.3, 1.0, t / maxf(times.x, 0.01)),
        1.0 - smoothstep(rise_at, rise_at + times.y * 0.6, t)
    )
    for bone: String in REACHING:
        sample[bone] = (sample[bone] as Vector3).normalized().slerp(REACHING[bone], reach)
    if t < times.x or t >= rise_at:
        return sample
    # Stroking her: the forearms sweep a little along her, the two by turns.
    var sweep := sin(TAU * STROKE_RATE * (t - times.x))
    sample["Forearm.L"] = sample["Forearm.L"] + Vector3(0.0, 0.0, STROKE * sweep)
    sample["Forearm.R"] = sample["Forearm.R"] + Vector3(0.0, 0.0, -STROKE * sweep)
    return sample


## The directions of the bones at `frame` (a fraction between two) of a clip.
static func _at(clip: String, frame: float) -> Dictionary:
    var frames: Array = _clips[clip]
    var f := clampf(frame, 0.0, frames.size() - 1.0)
    var a: Dictionary = frames[floori(f)]
    var b: Dictionary = frames[mini(floori(f) + 1, frames.size() - 1)]
    var share := f - floorf(f)
    var sample := {}
    for bone: String in ORDER:
        var from: Array = a[bone]
        var to: Array = b[bone]
        sample[bone] = Vector3(from[0], from[1], from[2]).lerp(Vector3(to[0], to[1], to[2]), share)
    return sample


## The frames of the kneel held: the first and the last as low as KNEELING
## over the lowest.
static func _kneeling() -> Vector2i:
    var frames: Array = _clips["kneel"]
    var lowest := 1.0
    for frame: Dictionary in frames:
        lowest = minf(lowest, float(frame["hips"][0]))
    var held := Vector2i(-1, 0)
    for k in frames.size():
        if float(frames[k]["hips"][0]) <= lowest + KNEELING:
            held.x = k if held.x < 0 else held.x
            held.y = k
    return held


## Turns every bone to its direction, from the hips out (the model's axes are
## those of the capture: +X her left, +Y up, +Z her front), and moves the hips
## so that the feet stay where they stand, and the lowest of the ankles and
## the knees on the ground.
static func _apply(skeleton: Skeleton3D, rig: Dictionary, sample: Dictionary) -> void:
    var posed := {}
    for bone: String in ORDER:
        var k: int = rig["index"][bone]
        var rest: Transform3D = rig["rest"][bone]
        var to: Vector3 = (sample[bone] as Vector3).normalized()
        var parent := skeleton.get_bone_parent(k)
        var above: Transform3D = posed.get(parent, Transform3D()) if parent >= 0 else Transform3D()
        # The least swing from where the posed parent carries it, so that the
        # bone keeps its twist (a swing from the rest in the skeleton can twist
        # an arm raised from hanging about any axis).
        var carried: Basis = (
            above.basis * skeleton.get_bone_rest(k).basis if parent >= 0 else rest.basis
        )
        var along: Vector3 = (carried * (rig["along_local"][bone] as Vector3)).normalized()
        var turned := Basis(Quaternion(along, to)) * carried
        # Rolled about itself (radians), as given.
        var roll: float = sample.get("roll", {}).get(bone, 0.0)
        if roll != 0.0:
            turned = Basis(to, roll) * turned
        var local := skeleton.get_bone_rest(k).origin
        posed[k] = Transform3D(turned, above * local)
        skeleton.set_bone_pose_rotation(
            k, (above.basis.inverse() * turned).get_rotation_quaternion()
        )
        skeleton.set_bone_pose_position(k, local)
    var feet := Vector3.ZERO
    var rest_feet := Vector3.ZERO
    var low := INF
    for side: String in ["L", "R"]:
        var ankle := (posed[rig["index"]["Foot." + side]] as Transform3D).origin
        var rest_ankle := (rig["rest"]["Foot." + side] as Transform3D).origin
        feet += ankle * 0.5
        rest_feet += rest_ankle * 0.5
        low = minf(low, ankle.y - rest_ankle.y)
        low = minf(low, (posed[rig["index"]["Shin." + side]] as Transform3D).origin.y - KNEE_HIGH)
    var shift := rest_feet - feet
    shift.y = -low
    var hips: int = rig["index"]["Hips"]
    skeleton.set_bone_pose_position(hips, skeleton.get_bone_rest(hips).origin + shift)


## Curls the fingers (`curl` in degrees, the knuckles, the middle joints and
## the thumb), trailing by `trail` (a share of TRAIL, the right hand the other
## way than the left as their sweeps go).
static func _curl(skeleton: Skeleton3D, rig: Dictionary, curl: Vector3, trail: float) -> void:
    for side: String in ["L", "R"]:
        var lag := TRAIL * trail * (1.0 if side == "R" else -1.0)
        var angles := {
            "Fingers1." + side: curl.x + lag,
            "Fingers2." + side: curl.y + lag * 0.6,
            "Thumb." + side: curl.z,
        }
        for bone: String in angles:
            var k: int = rig["fingers"].get(bone, -1)
            if k < 0:
                continue
            var rest := skeleton.get_bone_rest(k).basis.get_rotation_quaternion()
            var turn := Quaternion(Vector3.RIGHT, deg_to_rad(float(angles[bone])))
            skeleton.set_bone_pose_rotation(k, rest * turn)


## Each bone's index, its rest (in the skeleton) and the direction along it at rest.
static func _rig(skeleton: Skeleton3D) -> Dictionary:
    if skeleton.has_meta("vet_rig"):
        return skeleton.get_meta("vet_rig")
    var rig := {"index": {}, "rest": {}, "along": {}, "along_local": {}, "fingers": {}}
    for bone: String in [
        "Fingers1.L", "Fingers2.L", "Thumb.L", "Fingers1.R", "Fingers2.R", "Thumb.R"
    ]:
        rig["fingers"][bone] = skeleton.find_bone(bone)
    for bone: String in ORDER:
        var k := skeleton.find_bone(bone)
        rig["index"][bone] = k
        rig["rest"][bone] = skeleton.get_bone_global_rest(k)
    for bone: String in ORDER:
        var rest: Transform3D = rig["rest"][bone]
        var along := rest.basis.y
        if NEXT.has(bone):
            along = (rig["rest"][NEXT[bone]] as Transform3D).origin - rest.origin
        rig["along"][bone] = along.normalized()
        rig["along_local"][bone] = (rest.basis.inverse() * along).normalized()
    skeleton.set_meta("vet_rig", rig)
    return rig


static func _load() -> void:
    if not _clips.is_empty():
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MOTIONS))
    if not parsed is Dictionary:
        push_error("Cannot read %s" % MOTIONS)
        return
    _fps = float(parsed["fps"])
    _clips = parsed["clips"]
