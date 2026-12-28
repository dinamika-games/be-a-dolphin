class_name DiverMotion
extends RefCounted

## How a snorkeller or a scuba diver of the pack be-a-dolphin-10-rigged-divers
## (assets/models/divers/, 21 bones) moves, posed bone by bone each frame
## from two sources, mixed per bone:
##
## * the strokes of real swimmers (assets/motions/divers.json, from the CMU
##   swimming trials by dev/rig/divers_from_mocap.py): the breast stroke (the
##   children swim it, and its kick is the divers' frog kick), the crawl (a
##   snorkeller swimming off fast) and the flutter kick of the crawl (the fin
##   kick of divers and snorkellers), retargeted by the direction of each
##   bone, from the hips out, as VetMotion does;
## * the clips made with the pack (the arms of a diver folded as they glide,
##   the hover, the snorkeller's float, treading water, the gestures: the OK
##   sign, a wave, looking round...), sampled per bone from their tracks.
##
## The hips (the bone `pelvis`) take the attitude that Divers gives: how far
## the body is laid down (`pitch`, 0 upright, PI/2 prone, more head down) and
## rolled about its length; the clips' own pelvis is left out.
##
## A pose is a Dictionary: "clip" and "t" (seconds), the clip of the pack
## under it all; "arms", "arms_phase" (0 to 1), "arms_weight", a stroke of
## the capture over the trunk, the head and the arms; "legs", "legs_phase",
## "legs_weight", one over the legs ("arms_gain", "legs_gain" widen them); "gesture", "gesture_t",
## "gesture_weight", a clip of the pack over the upper body. Divers
## crossfades from the last pose when the gait changes (`fade`).

const MOTIONS := "res://assets/motions/divers.json"

## The bones from the hips out (parents first).
const ORDER := [
    "pelvis",
    "spine",
    "chest",
    "neck",
    "head",
    "clavicle_L",
    "upper_arm_L",
    "forearm_L",
    "hand_L",
    "clavicle_R",
    "upper_arm_R",
    "forearm_R",
    "hand_R",
    "thigh_L",
    "shin_L",
    "foot_L",
    "toe_L",
    "thigh_R",
    "shin_R",
    "foot_R",
    "toe_R",
]
## Which bone each points to (the leaves point along their own +Y).
const NEXT := {
    "spine": "chest",
    "chest": "neck",
    "neck": "head",
    "clavicle_L": "upper_arm_L",
    "upper_arm_L": "forearm_L",
    "forearm_L": "hand_L",
    "clavicle_R": "upper_arm_R",
    "upper_arm_R": "forearm_R",
    "forearm_R": "hand_R",
    "thigh_L": "shin_L",
    "shin_L": "foot_L",
    "foot_L": "toe_L",
    "thigh_R": "shin_R",
    "shin_R": "foot_R",
    "foot_R": "toe_R",
}
const LEGS := ["thigh_L", "shin_L", "foot_L", "thigh_R", "shin_R", "foot_R"]
const UPPER := [
    "spine",
    "chest",
    "neck",
    "head",
    "clavicle_L",
    "upper_arm_L",
    "forearm_L",
    "hand_L",
    "clavicle_R",
    "upper_arm_R",
    "forearm_R",
    "hand_R",
]
## With fins the ankles are stretched: the foot follows the shin this much
## (a diver's fin is a long lever; bare feet in the capture flex freely).
const FINS_STRETCH := 0.7

static var _strokes := {}


## Each bone's index, its rest (local, from the pack) and the direction along
## it at rest in its own frame; the tracks of each clip of the pack by bone.
static func rig(model: Node3D) -> Dictionary:
    var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
    var player := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
    var rig := {"skeleton": skeleton, "index": {}, "rest": {}, "along": {}, "clips": {}}
    var global_rest := {}
    for bone: String in ORDER:
        var k := skeleton.find_bone(bone)
        rig["index"][bone] = k
        rig["rest"][bone] = skeleton.get_bone_rest(k)
        global_rest[bone] = skeleton.get_bone_global_rest(k)
    for bone: String in ORDER:
        var rest: Transform3D = global_rest[bone]
        var along := rest.basis.y
        if NEXT.has(bone):
            along = (global_rest[NEXT[bone]] as Transform3D).origin - rest.origin
        rig["along"][bone] = (rest.basis.inverse() * along).normalized()
    if player != null:
        player.stop()
        player.active = false
        for clip: String in player.get_animation_list():
            var animation := player.get_animation(clip)
            var tracks := {}
            for track in animation.get_track_count():
                if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
                    continue
                var bone := str(animation.track_get_path(track).get_concatenated_subnames())
                tracks[bone] = track
            rig["clips"][clip] = {"animation": animation, "tracks": tracks}
    return rig


static func has_clip(rig: Dictionary, clip: String) -> bool:
    return (rig["clips"] as Dictionary).has(clip)


static func clip_length(rig: Dictionary, clip: String) -> float:
    if not has_clip(rig, clip):
        return 0.0
    return (rig["clips"][clip]["animation"] as Animation).length


## The period of a stroke of the capture (seconds, as the swimmer swam it).
static func period(stroke: String) -> float:
    _load()
    return float(_strokes.get(stroke, {}).get("period", 1.0))


## The local turns of the bones (not the hips) for `pose`, from the hips out.
static func compute(rig: Dictionary, pose: Dictionary, fins: bool) -> Dictionary:
    _load()
    var turns := {}
    var posed := {}
    var base: String = pose.get("clip", "")
    var t: float = pose.get("t", 0.0)
    # The capture over the clip: the arms (and the trunk and head) and the legs.
    var layers := {}
    for part: String in ["arms", "legs"]:
        var stroke: String = pose.get(part, "")
        var weight: float = pose.get(part + "_weight", 1.0)
        if stroke != "" and weight > 0.0:
            var at := _stroke_at(stroke, float(pose.get(part + "_phase", 0.0)))
            var gain: float = pose.get(part + "_gain", 1.0)
            var level: float = pose.get(part + "_level", 0.0)
            if gain != 1.0 or level > 0.0:
                at = _widened(stroke, at, gain, level)
            layers[part] = [at, weight]
    var gesture: String = pose.get("gesture", "")
    var gesture_weight: float = pose.get("gesture_weight", 0.0) if gesture != "" else 0.0
    posed["pelvis"] = Basis.IDENTITY
    for k in range(1, ORDER.size()):
        var bone: String = ORDER[k]
        var rest: Transform3D = rig["rest"][bone]
        var q := _sample(rig, base, bone, t, rest.basis.get_rotation_quaternion())
        if gesture_weight > 0.0 and bone in UPPER:
            q = q.slerp(_sample(rig, gesture, bone, pose.get("gesture_t", 0.0), q), gesture_weight)
        var parent := _parent(bone)
        var above: Basis = posed[parent]
        var part := "legs" if bone in LEGS else ("arms" if bone in UPPER else "")
        if layers.has(part) and (layers[part][0] as Dictionary).has(bone):
            var to: Vector3 = layers[part][0][bone]
            if fins and bone.begins_with("foot"):
                # Stretched along the shin, as a fin is.
                var shin: Vector3 = posed["shin" + bone.substr(4)] * Vector3.UP
                to = to.lerp(shin, FINS_STRETCH).normalized()
            var carried := above * rest.basis
            var along: Vector3 = (carried * (rig["along"][bone] as Vector3)).normalized()
            var turned := Basis(_arc(along, to)) * carried
            var local := (above.inverse() * turned).get_rotation_quaternion()
            var weight: float = layers[part][1]
            if gesture_weight > 0.0 and part == "arms":
                weight *= 1.0 - gesture_weight
            q = q.slerp(local, weight)
        if fins and bone.begins_with("toe"):
            # The blade of the fin goes on in line with the foot.
            var foot: Basis = posed["foot" + bone.substr(3)]
            var foot_along: Vector3 = (
                (foot * (rig["along"]["foot" + bone.substr(3)] as Vector3)).normalized()
            )
            var carried := above * Basis(q)
            var along: Vector3 = (carried * (rig["along"][bone] as Vector3)).normalized()
            q = (
                (above.inverse() * (Basis(_arc(along, foot_along)) * carried))
                . get_rotation_quaternion()
            )
        turns[bone] = q
        posed[bone] = above * Basis(q)
    return turns


## Sets the turns (crossfaded from `from` by `fade`, 0: all `from`) and the
## hips' attitude on the skeleton; returns what was set (for the next fade).
static func apply(
    rig: Dictionary, turns: Dictionary, from: Dictionary, fade: float, hips: Quaternion
) -> Dictionary:
    var skeleton: Skeleton3D = rig["skeleton"]
    var applied := {}
    for bone: String in turns:
        var q: Quaternion = turns[bone]
        if fade < 1.0 and from.has(bone):
            q = (from[bone] as Quaternion).slerp(q, fade)
        applied[bone] = q
        skeleton.set_bone_pose_rotation(rig["index"][bone], q)
    skeleton.set_bone_pose_rotation(rig["index"]["pelvis"], hips)
    return applied


## Turns the head (and a little the neck) towards `target` (a direction in the
## space of the hips: +Y the head, +Z the front), at most `most` radians, by
## `share`; the face is the head's +Z.
static func look(turns: Dictionary, target: Vector3, most: float, share: float) -> void:
    if share <= 0.0 or target.length() < 0.001:
        return
    var chest := Basis.IDENTITY
    for bone: String in ["spine", "chest"]:
        chest = chest * Basis(turns[bone] as Quaternion)
    var neck := chest * Basis(turns["neck"] as Quaternion)
    var head := neck * Basis(turns["head"] as Quaternion)
    var face := head * Vector3.BACK
    var to := target.normalized()
    var angle := face.angle_to(to)
    var axis := face.cross(to)
    if angle < 0.01 or axis.length() < 0.0001:
        return
    axis = axis.normalized()
    var turn := minf(angle, most) * share
    # The neck turns a third of the way, the head the rest.
    var new_neck := Basis(axis, turn * 0.35) * neck
    var new_head := Basis(axis, turn) * head
    turns["neck"] = (chest.inverse() * new_neck).get_rotation_quaternion()
    turns["head"] = (new_neck.inverse() * new_head).get_rotation_quaternion()


## The directions of the bones at `phase` (0 to 1) of a stroke's loop.
static func _stroke_at(stroke: String, phase: float) -> Dictionary:
    var frames: Array = _strokes.get(stroke, {}).get("frames", [])
    if frames.is_empty():
        return {}
    var n := frames.size()
    var f := fposmod(phase, 1.0) * n
    var a: Dictionary = frames[int(f) % n]
    var b: Dictionary = frames[(int(f) + 1) % n]
    var u := f - floorf(f)
    var out := {}
    for bone: String in a:
        if bone == "roll":
            out["roll"] = lerpf(float(a["roll"][0]), float(b["roll"][0]), u)
            continue
        var from: Array = a[bone]
        var to: Array = b[bone]
        out[bone] = Vector3(from[0], from[1], from[2]).lerp(Vector3(to[0], to[1], to[2]), u)
    return out


## The directions widened by `gain` about the stroke's mean (the swimmers of
## the capture lay on a stool, which cut their kicks short; with fins divers
## kick wide from the hips).
##
## `level` (0 to 1) also brings the thighs and shins of the mean in line with
## the body (straight back from the hips, -Y), as a diver in trim holds them:
## the subjects' legs hung down off the stool.
static func _widened(stroke: String, at: Dictionary, gain: float, level: float = 0.0) -> Dictionary:
    var mean: Dictionary = _strokes[stroke].get("mean", {})
    if mean.is_empty():
        var sums := {}
        for frame: Dictionary in _strokes[stroke]["frames"]:
            for bone: String in frame:
                if bone != "roll":
                    var v: Array = frame[bone]
                    sums[bone] = sums.get(bone, Vector3.ZERO) + Vector3(v[0], v[1], v[2])
        for bone: String in sums:
            mean[bone] = (sums[bone] as Vector3).normalized()
        _strokes[stroke]["mean"] = mean
    var out := at.duplicate()
    for bone: String in mean:
        if out.has(bone):
            var m: Vector3 = mean[bone]
            var centre := m
            if level > 0.0 and (bone.begins_with("thigh") or bone.begins_with("shin")):
                centre = m.slerp(Vector3.DOWN, level)
            # (A fin kick comes from the hips: the knees bend little more.)
            var wide := gain if not bone.begins_with("shin") else 1.0 + (gain - 1.0) * 0.25
            out[bone] = (centre + ((out[bone] as Vector3).normalized() - m) * wide).normalized()
    return out


## How far the shoulders roll at `phase` of a stroke (radians, right up).
static func roll(stroke: String, phase: float) -> float:
    _load()
    return float(_stroke_at(stroke, phase).get("roll", 0.0))


static func _sample(
    rig: Dictionary, clip: String, bone: String, t: float, fallback: Quaternion
) -> Quaternion:
    var clips: Dictionary = rig["clips"]
    if not clips.has(clip):
        return fallback
    var entry: Dictionary = clips[clip]
    var tracks: Dictionary = entry["tracks"]
    if not tracks.has(bone):
        return fallback
    var animation: Animation = entry["animation"]
    var length := maxf(animation.length, 0.001)
    return animation.rotation_track_interpolate(tracks[bone], fposmod(t, length))


static func _parent(bone: String) -> String:
    match bone:
        "spine", "thigh_L", "thigh_R":
            return "pelvis"
        "chest":
            return "spine"
        "neck", "clavicle_L", "clavicle_R":
            return "chest"
        "head":
            return "neck"
    # The rest follow the one before them in ORDER.
    return ORDER[ORDER.find(bone) - 1]


## The least turn from `a` to `b` (both of length 1).
static func _arc(a: Vector3, b: Vector3) -> Quaternion:
    var d := a.dot(b)
    if d > 0.99999:
        return Quaternion.IDENTITY
    if d < -0.99999:
        var side := a.cross(Vector3.RIGHT)
        if side.length() < 0.01:
            side = a.cross(Vector3.UP)
        return Quaternion(side.normalized(), PI)
    return Quaternion(a, b)


static func _load() -> void:
    if not _strokes.is_empty():
        return
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MOTIONS))
    if not parsed is Dictionary:
        push_error("Cannot read %s" % MOTIONS)
        return
    _strokes = parsed["clips"]
