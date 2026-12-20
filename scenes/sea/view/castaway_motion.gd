class_name CastawayMotion
extends RefCounted

## How the castaway moves (a child in a life jacket, fallen off a sailing
## boat), on the skeleton of her model (dev/rig/rig_castaway.py).
##
## While she waits for help she treads water and waves:
##
## * The wave is a real one: the right arm overhead, side to side, from a
##   motion capture (assets/motions/castaway_wave.json, made by
##   dev/rig/wave_from_mocap.py from CMU trial 143_25), about 2.3 times a
##   second, with the shoulders rolling against it. She waves for a few
##   seconds, then sculls with both hands for a moment, then waves again.
## * The hands scull as in a support scull (Homma & Homma 2005; Francis &
##   Smith): the upper arm nearly still, only some 10 degrees in and out at
##   the shoulder, the elbow bending on the in-sweep and stretching on the
##   out-sweep, the hand turning at each end. A support scull takes 0.8 s;
##   her life jacket holds her up, so she sculls slower and smaller.
## * The legs cycle slowly, left and right half a cycle apart, as inexperienced
##   swimmers tread water (van Duijn et al. 2023); the ranges are those of the
##   eggbeater (Chiu et al.), made smaller for the life jacket. She bobs a
##   little, twice per cycle of the legs, and leans a little back in her
##   jacket.
##
## When Mira tows her, she holds on to Mira with both hands ahead, her body
## stretched out behind, kicking lightly.

const WAVE := "res://assets/motions/castaway_wave.json"

## A scull a second and a little (a support scull is 0.8 s; slower in a jacket).
const SCULL_RATE := 0.9
## The legs cycle this often a second.
const LEG_RATE := 0.75
## She waves this long, then sculls with both hands this long, over and over.
const WAVING := 4.5
const RESTING := 2.0
## How fast she changes between the two (seconds).
const EASE := 0.45

## The waving loop: its period and its samples (directions in the frame of
## her trunk; +X her left, +Y up, +Z her front).
static var _wave_period := 0.0
static var _wave: Array = []


## Poses her at `time` (seconds); `speed` is how fast she moves (Mira tows her).
static func pose(model: Node3D, time: float, speed: float) -> void:
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton == null:
        return
    if not skeleton.has_meta("rest"):
        _remember_rest(skeleton)
    var rest: Dictionary = skeleton.get_meta("rest")
    var bone: Dictionary = skeleton.get_meta("bones")
    _load_wave()

    # How much she is towed (0 waiting, 1 towed), and how much she waves.
    var towed := smoothstep(0.3, 1.5, speed)
    var cycle := fmod(time, WAVING + RESTING)
    var waving := smoothstep(0.0, EASE, cycle) * (1.0 - smoothstep(WAVING - EASE, WAVING, cycle))
    waving *= 1.0 - towed

    var scull := TAU * SCULL_RATE * time
    var legs := TAU * LEG_RATE * time

    # The body: a little back in the jacket while she waits, stretched out
    # ahead when towed; bobbing with the legs.
    var bob := 0.012 * sin(2.0 * legs) * (1.0 - towed)
    skeleton.set_bone_pose_position(bone["Hips"], rest["hips"] + Vector3(0.0, bob, 0.0))
    var lean := lerpf(-0.12, 1.1, towed)
    skeleton.set_bone_pose_rotation(bone["Hips"], Quaternion(Vector3.RIGHT, lean))

    # The shoulders roll against the waving arm, as in the capture; the head
    # stays level and looks about now and then.
    var sample := _wave_at(time)
    var roll := -float(sample["roll"]) * waving
    skeleton.set_bone_pose_rotation(bone["Spine"], Quaternion(Vector3.BACK, roll * 0.5))
    skeleton.set_bone_pose_rotation(bone["Chest"], Quaternion(Vector3.BACK, roll * 0.5))
    var look := sin(time * 0.37) * 0.35 * (1.0 - towed)
    var head := Quaternion(Vector3.UP, look) * Quaternion(Vector3.BACK, -roll * 0.8)
    # Towed, she lifts her head to see ahead.
    head = Quaternion(Vector3.RIGHT, -0.9 * towed) * head
    skeleton.set_bone_pose_rotation(bone["Neck"], Quaternion.IDENTITY.slerp(head, 0.4))
    skeleton.set_bone_pose_rotation(bone["Head"], Quaternion.IDENTITY.slerp(head, 0.6))

    # The arms.
    for side: float in [1.0, -1.0]:
        var suffix := ".L" if side > 0.0 else ".R"
        var phase := scull + (0.0 if side > 0.0 else 0.35)
        var arm := _sculling(side, phase)
        var hold := _holding(side)
        for k in 3:
            arm[k] = _blend(arm[k], hold[k], towed)
        var twist: float = lerpf(arm[3], 0.0, towed)
        if side < 0.0 and waving > 0.0:
            arm[0] = _blend(arm[0], sample["upper_arm"], waving)
            arm[1] = _blend(arm[1], sample["forearm"], waving)
            arm[2] = _blend(arm[2], sample["hand"], waving)
            twist *= 1.0 - waving
        _set_arm(skeleton, bone, rest, suffix, arm[0], arm[1], arm[2], twist)

    # The legs: cycling slowly, half a cycle apart; towed, they trail and
    # kick lightly.
    for side: float in [1.0, -1.0]:
        var suffix := ".L" if side > 0.0 else ".R"
        var phase := legs + (0.0 if side > 0.0 else PI)
        var kick := TAU * 2.0 * time + (0.0 if side > 0.0 else PI)
        var hip := lerpf(0.45 + 0.25 * sin(phase), 0.05 + 0.12 * sin(kick), towed)
        var knee := lerpf(0.85 + 0.4 * sin(phase - 1.0), 0.25 + 0.15 * sin(kick - 0.8), towed)
        var apart := lerpf(0.12 + 0.07 * sin(phase + PI * 0.5), 0.05, towed)
        var ankle := lerpf(0.3 + 0.2 * sin(phase - 1.6), 0.5 + 0.15 * sin(kick - 1.2), towed)
        skeleton.set_bone_pose_rotation(
            bone["UpperLeg" + suffix],
            Quaternion(Vector3.BACK, side * apart) * Quaternion(Vector3.RIGHT, -hip)
        )
        skeleton.set_bone_pose_rotation(bone["LowerLeg" + suffix], Quaternion(Vector3.RIGHT, knee))
        skeleton.set_bone_pose_rotation(bone["Foot" + suffix], Quaternion(Vector3.RIGHT, ankle))


## The arm of a side (+1 her left, -1 her right) sculling at `phase`: the
## directions of the upper arm, the forearm and the hand, in the frame of the
## trunk, and how far the hand turns about the forearm.
static func _sculling(side: float, phase: float) -> Array:
    # Out to the side, a little forward and down under the surface.
    var upper := Vector3(side * 0.72, -0.5, 0.48).normalized()
    # About 10 degrees in and out at the shoulder: in (forward) on the in-sweep.
    var sweep := sin(phase)
    upper = upper.rotated(Vector3.UP, -side * 0.09 * sweep)
    # The elbow bends on the in-sweep (to some 40 degrees) and stretches on
    # the out-sweep (to some 10), bending the forearm in, toward the front.
    var bend := 0.45 + 0.3 * sweep
    var forearm := upper.rotated(Vector3.UP, -side * bend).normalized()
    forearm = (forearm + Vector3(0.0, 0.12, 0.0)).normalized()
    # The hand goes on from the forearm, pitched at each end of the sweep.
    var hand := forearm.rotated(Vector3.UP, -side * 0.15 * cos(phase))
    var twist := side * 0.55 * cos(phase)
    return [upper, forearm, hand, twist]


## Holding on to Mira ahead (the body stretched out), both hands forward.
static func _holding(side: float) -> Array:
    var upper := Vector3(side * 0.22, 0.65, 0.73).normalized()
    var forearm := Vector3(side * 0.05, 0.55, 0.83).normalized()
    var hand := Vector3(-side * 0.1, 0.3, 0.95).normalized()
    return [upper, forearm, hand, 0.0]


## Turns the bones of an arm so that the upper arm, the forearm and the hand
## point the given ways (in the frame of the chest): each bone turns the
## shortest way from its direction at rest.
static func _set_arm(
    skeleton: Skeleton3D,
    bone: Dictionary,
    rest: Dictionary,
    suffix: String,
    upper: Vector3,
    forearm: Vector3,
    hand: Vector3,
    twist: float
) -> void:
    var upper_turn := Quaternion(rest["upper" + suffix], upper.normalized())
    var forearm_turn := Quaternion(rest["forearm" + suffix], forearm.normalized())
    var hand_turn := (
        Quaternion(hand.normalized(), twist) * Quaternion(rest["hand" + suffix], hand.normalized())
    )
    skeleton.set_bone_pose_rotation(bone["UpperArm" + suffix], upper_turn)
    skeleton.set_bone_pose_rotation(bone["LowerArm" + suffix], upper_turn.inverse() * forearm_turn)
    skeleton.set_bone_pose_rotation(bone["Hand" + suffix], forearm_turn.inverse() * hand_turn)


static func _blend(a: Vector3, b: Variant, weight: float) -> Vector3:
    var to: Vector3 = b if b is Vector3 else Vector3(b[0], b[1], b[2])
    return a.lerp(to, weight).normalized()


## The waving arm at `time`, between the samples of the loop.
static func _wave_at(time: float) -> Dictionary:
    if _wave.is_empty():
        return {"upper_arm": [-1, 0, 0], "forearm": [0, 1, 0], "hand": [0, 1, 0], "roll": 0.0}
    var at := fmod(time / _wave_period, 1.0) * _wave.size()
    var k := int(at) % _wave.size()
    var t := at - floorf(at)
    var a: Dictionary = _wave[k]
    var b: Dictionary = _wave[(k + 1) % _wave.size()]
    var result := {"roll": lerpf(float(a["roll"]), float(b["roll"]), t)}
    for key: String in ["upper_arm", "forearm", "hand"]:
        var from := Vector3(a[key][0], a[key][1], a[key][2])
        var to := Vector3(b[key][0], b[key][1], b[key][2])
        result[key] = from.lerp(to, t).normalized()
    return result


static func _load_wave() -> void:
    if not _wave.is_empty():
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(WAVE))
    if not parsed is Dictionary:
        push_error("Cannot read %s" % WAVE)
        return
    _wave_period = float(parsed["period"])
    _wave = parsed["samples"]
    # Only the sway of the shoulders, not the lean of the one captured.
    var mean := 0.0
    for sample: Dictionary in _wave:
        mean += float(sample["roll"])
    mean /= _wave.size()
    for sample: Dictionary in _wave:
        sample["roll"] = float(sample["roll"]) - mean


## The bones by name and the directions of the arms at rest (from the joints
## of the skeleton: the rest has no rotation, so these are in the model's axes).
static func _remember_rest(skeleton: Skeleton3D) -> void:
    var bone := {}
    for k in skeleton.get_bone_count():
        bone[skeleton.get_bone_name(k)] = k
    var at := func(name: String) -> Vector3: return skeleton.get_bone_global_rest(bone[name]).origin
    var rest := {"hips": skeleton.get_bone_rest(bone["Hips"]).origin}
    for suffix: String in [".L", ".R"]:
        rest["upper" + suffix] = (
            (at.call("LowerArm" + suffix) - at.call("UpperArm" + suffix)).normalized()
        )
        rest["forearm" + suffix] = (
            (at.call("Hand" + suffix) - at.call("LowerArm" + suffix)).normalized()
        )
    # The hands end at the fingertips (dev/rig/rig_castaway.py).
    rest["hand.R"] = Vector3(0.0, 0.15, 0.01).normalized()
    rest["hand.L"] = Vector3(0.09, -0.07, 0.02).normalized()
    skeleton.set_meta("bones", bone)
    skeleton.set_meta("rest", rest)
