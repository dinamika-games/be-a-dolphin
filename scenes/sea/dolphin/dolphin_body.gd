class_name DolphinBody
extends RefCounted

## How a bottlenose dolphin moves its body, to pose the rig of the dolphin
## models (dev/rig/rig_dolphin.py). No nodes here: the gait is numbers, and
## `apply` puts them on a skeleton.
##
## From the studies of swimming dolphins (body length L):
## * They swim in bouts of strokes and glide in between, the body straight
##   (Skrovan et al. 1999; Videler & Kamermans 1985).
## * The flukes beat up and down about 0.2 L from peak to peak, at every speed;
##   faster means more beats, not bigger ones: about 1.2 beats per body length
##   swum (Fish 1993; Rohr & Fish 2004).
## * The downstroke is the power stroke; up and down take equal time
##   (Videler & Kamermans 1985).
## * The body is stiff in front of the dorsal fin; it bends from about 0.55 L
##   on, mostly at the tail stock, as a short wave running to the flukes about a
##   third of a beat behind (Fish 1998). The snout heaves a little against the
##   flukes (Fish, Peacock and Rohr 2003).
## * The flukes pitch about a quarter of a beat ahead of their heave, so they
##   meet the water at an angle, steeper when slow (Fish 1993).
## * In a turn they bank and bend the body to the inside, and lower the inside
##   flipper (Maresh et al. 2004; Fish 2002); swimming straight, the flippers
##   are held still, with small trims.
## * In the air they hold the flukes still (Au and Weihs 1980).
## * Travelling, they breathe in a rolling arc: the head comes up and blows,
##   the back and the fin follow, the head dips again (about 1 to 2 s), a few
##   times a minute.

## Where the bones of the rig lie, in the model's units along its length (snout -2.71, tip 3.10).
const SNOUT := -2.71
const TIP := 3.10
## The spine from the snout to the flukes: the bone, its x in the model.
const SPINE := [
    ["Head", -1.5],
    ["Chest", -0.6],
    ["Back", 0.35],
    ["Tail", 1.05],
    ["Peduncle", 1.7],
    ["Flukes", 2.3],
]
## The body bends from here on, in fractions of the length from the snout.
const FLEX_FROM := 0.55
## Half of the heave of the fluke tip (0.2 L from peak to peak), in body lengths.
const FLUKE_HEAVE := 0.1
## Half of the heave of the snout, against the flukes, in body lengths.
const SNOUT_HEAVE := 0.015
## The same when the tail follows the head of the player: larger, to be seen.
const LED_HEAVE := 0.26
## ...and the snout goes against it, for the whole body to rock (half its heave).
const LED_SNOUT := 0.04
## How quickly it starts to follow, and the tail stock and the flukes come after (seconds).
const LED_IN := 0.4
const STOCK_TIME := 0.03
const FLUKES_TIME := 0.06
## The wave reaches the fluke tip this much of a beat after the flexion point.
const WAVE_LAG := 0.3
## The flukes pitch this much beyond the bend of the body, slow and fast (radians).
const FLUKE_PITCH_SLOW := deg_to_rad(18.0)
const FLUKE_PITCH_FAST := deg_to_rad(10.0)
## The downstroke is stronger than the upstroke.
const DOWNSTROKE := 1.15
const UPSTROKE := 0.85
## Beats per body length swum, and the slowest and fastest beats (per second).
const BEATS_PER_LENGTH := 1.2
const SLOWEST := 0.7
const FASTEST := 3.0
## How quickly a bout starts and the body straightens into a glide (seconds).
const EASE_IN := 0.12
const EASE_OUT := 0.35
## The rolling arc of a breath: how long it lasts, how high it lifts her (in
## body lengths) and how far it pitches her (radians); she rests a little lower between.
const BREATH_TIME := 1.8
const BREATH_LIFT := 0.07
const BREATH_PITCH := deg_to_rad(7.0)
const BREATH_REST := -0.03
## How far the body bends into a full turn (radians, over the whole spine).
const TURN_BEND := deg_to_rad(30.0)
## The inside flipper goes down this much in a full turn; the trims swimming straight.
const FLIPPER_TURN := deg_to_rad(30.0)
const FLIPPER_TRIM := deg_to_rad(5.0)

## How fast she swims, in body lengths per second (sets the beat).
var lengths_per_second := 1.0
## The turn in [-1, 1], positive to the right.
var turn := 0.0
## The arch of the body in the air, in [-1, 1] (positive: the snout and flukes down).
var arch := 0.0
## Whether she is in the air (the flukes are held).
var in_air := false
## She takes a breath this often, in seconds (0: never).
var breath_every := 8.0
## True for the one step in which she blows.
var blew := false

## The tail follows the head of the player (`follow`): how much it does now (0
## to 1), where the tail stock and, a little later, the flukes are ([-1, 1],
## positive up), and how fast the flukes move (per second).
var _led := 0.0
var _stock := 0.0
var _flukes := 0.0
var _flukes_speed := 0.0

## The phase of the beat, in cycles; the fluke tip is highest at a quarter.
var _phase := 0.25
## How much she beats now, eased towards _target.
var _amplitude := 0.0
var _target := 0.0
## The beats left in this bout, and how strong they are.
var _bout := 0.0
var _strength := 1.0
var _bones := {}
## The time since the last breath started.
var _breath := 0.0


## Start a bout of `beats` strokes now, `strength` times the usual heave,
## starting with a downstroke (the flukes from the top).
func stroke(beats: float = 2.0, strength: float = 1.0) -> void:
    # From the top, unless she is beating already: then on with the beat.
    if _amplitude < 0.2:
        _phase = 0.25 + WAVE_LAG
    _bout = beats
    _strength = strength


## The tail goes where the head of the player is, `lift` in [-1, 1], positive up
## (NAN: nobody is seen, and she beats by herself). Call it every step.
func follow(lift: float, dt: float) -> void:
    var seen := not is_nan(lift)
    _led = move_toward(_led, 1.0 if seen else 0.0, dt / LED_IN)
    _stock += ((lift if seen else 0.0) - _stock) * (1.0 - exp(-dt / STOCK_TIME))
    var step_up := (_stock - _flukes) * (1.0 - exp(-dt / FLUKES_TIME))
    _flukes += step_up
    if dt > 0.0:
        _flukes_speed = step_up / dt


func is_beating() -> bool:
    return _bout > 0.0


## The beats per second at this speed.
func frequency() -> float:
    return clampf(BEATS_PER_LENGTH * lengths_per_second, SLOWEST, FASTEST)


func step(dt: float) -> void:
    var before := _breath
    if breath_every > 0.0 and not in_air:
        _breath += dt
        if _breath > breath_every:
            _breath = 0.0
            before = 0.0
    blew = before < BREATH_TIME * 0.3 and _breath >= BREATH_TIME * 0.3
    var beats := frequency() * dt
    if _bout > 0.0 and not in_air:
        _bout -= beats
        _target = _strength
    else:
        _bout = 0.0
        _target = 0.0
    var tau := EASE_IN if _target > _amplitude else EASE_OUT
    _amplitude += (_target - _amplitude) * (1.0 - exp(-dt / tau))
    # Gliding, the tail settles straight; the phase runs on only while it beats.
    if _amplitude > 0.01:
        _phase = fposmod(_phase + beats, 1.0)


## The rolling arc of the breath now: how high the body comes up (in body
## lengths, x) and how far the snout lifts (radians, y).
func surfacing() -> Vector2:
    if breath_every <= 0.0 or in_air:
        return Vector2.ZERO
    if _breath < BREATH_TIME:
        var u := _breath / BREATH_TIME
        var lift := lerpf(BREATH_REST, BREATH_LIFT, sin(PI * u))
        return Vector2(lift, BREATH_PITCH * cos(PI * u) * sin(PI * minf(1.0, u * 2.0)))
    return Vector2(BREATH_REST, 0.0)


## How high the fluke tip is above the middle of the body now, in body lengths.
func fluke_lift() -> float:
    return heave_at(1.0)


## The heave of the midline at `s` (fractions of the length from the snout),
## in body lengths, positive up.
func heave_at(s: float) -> float:
    var cycle := TAU * _phase
    var h := 0.0
    if s < FLEX_FROM:
        var u := (FLEX_FROM - s) / FLEX_FROM
        h = -SNOUT_HEAVE * u * u * sin(cycle)
    else:
        var u := (s - FLEX_FROM) / (1.0 - FLEX_FROM)
        h = FLUKE_HEAVE * u * sin(cycle - TAU * WAVE_LAG * u)
    # The power is in the downstroke: the tail comes down harder than it goes up.
    var going_down := cos(cycle - TAU * WAVE_LAG) < 0.0
    h *= _amplitude * (DOWNSTROKE if going_down else UPSTROKE)
    if _led <= 0.0:
        return h
    var led := 0.0
    if s < FLEX_FROM:
        var u := (FLEX_FROM - s) / FLEX_FROM
        led = -LED_SNOUT * u * u * _stock
    else:
        var u := (s - FLEX_FROM) / (1.0 - FLEX_FROM)
        led = LED_HEAVE * u * lerpf(_stock, _flukes, u)
    return lerpf(h, led, _led)


## Put the pose on a skeleton of the rig.
func apply(skeleton: Skeleton3D) -> void:
    var bones := _bones_of(skeleton)
    var length := TIP - SNOUT
    var xs: Array[float] = []
    var hs: Array[float] = []
    for entry: Array in SPINE:
        var x: float = entry[1]
        xs.append(x)
        hs.append(heave_at((x - SNOUT) / length) * length)
    var snout_h := heave_at(0.0) * length
    var tip_h := heave_at(1.0) * length

    # The pitch of each segment towards the tail (about Z: +X towards +Y).
    var pitches: Array[float] = []
    for k in range(1, SPINE.size()):
        var next_x: float = xs[k + 1] if k + 1 < SPINE.size() else TIP
        var next_h: float = hs[k + 1] if k + 1 < SPINE.size() else tip_h
        pitches.append(atan2(next_h - hs[k], next_x - xs[k]))
    # pitches[0] is the chest's, pitches[-1] the flukes'.

    # The arch in the air: the snout and the flukes droop around the middle.
    var arch_per_bone := deg_to_rad(6.0) * arch

    # The bend into a turn, spread along the spine behind the chest; the head leads.
    var bend := TURN_BEND * turn

    # The chest carries the whole body: its heave and its pitch.
    var chest: int = bones["Chest"]
    skeleton.set_bone_pose_position(
        chest, skeleton.get_bone_rest(chest).origin + Vector3(0.0, hs[1], 0.0)
    )
    var chest_pitch: float = pitches[0]
    skeleton.set_bone_pose_rotation(chest, Quaternion(Vector3.BACK, chest_pitch))

    # The head points the other way (to -X): it follows the snout's heave.
    var head_pitch := -atan2(snout_h - hs[0], xs[0] - SNOUT) - chest_pitch
    skeleton.set_bone_pose_rotation(
        bones["Head"],
        Quaternion(Vector3.UP, -bend * 0.2) * Quaternion(Vector3.BACK, head_pitch + arch_per_bone)
    )

    var share := {"Back": 0.25, "Tail": 0.3, "Peduncle": 0.3, "Flukes": 0.15}
    var fluke_pitch := lerpf(
        FLUKE_PITCH_SLOW,
        FLUKE_PITCH_FAST,
        clampf((frequency() - SLOWEST) / (FASTEST - SLOWEST), 0.0, 1.0)
    )
    for k in range(2, SPINE.size()):
        var name: String = SPINE[k][0]
        var pitch: float = pitches[k - 1] - pitches[k - 2] - arch_per_bone
        if name == "Flukes":
            # A quarter beat ahead of the heave: trailing edge down on the way up.
            var cycle := TAU * (_phase - WAVE_LAG)
            var beating := cos(cycle) * _amplitude
            pitch -= fluke_pitch * lerpf(beating, clampf(_flukes_speed / 3.0, -1.0, 1.0), _led)
        skeleton.set_bone_pose_rotation(
            bones[name],
            Quaternion(Vector3.UP, bend * float(share[name])) * Quaternion(Vector3.BACK, pitch)
        )

    # The flippers (about X: the left one goes down, the right one up): small
    # trims with the beat, and the inside one down in a turn.
    var trim := FLIPPER_TRIM * sin(TAU * _phase) * _amplitude
    var turn_right := maxf(0.0, turn) * FLIPPER_TURN
    var turn_left := maxf(0.0, -turn) * FLIPPER_TURN
    skeleton.set_bone_pose_rotation(
        bones["Flipper.L"], Quaternion(Vector3.RIGHT, trim + turn_left - 0.3 * turn_right)
    )
    skeleton.set_bone_pose_rotation(
        bones["Flipper.R"], Quaternion(Vector3.RIGHT, -trim - turn_right + 0.3 * turn_left)
    )


func _bones_of(skeleton: Skeleton3D) -> Dictionary:
    var key := skeleton.get_instance_id()
    if not _bones.has(key):
        var found := {}
        for name: String in ["Head", "Chest", "Back", "Tail", "Peduncle", "Flukes"]:
            found[name] = skeleton.find_bone(name)
        found["Flipper.L"] = skeleton.find_bone("Flipper.L")
        found["Flipper.R"] = skeleton.find_bone("Flipper.R")
        for name: String in found:
            assert(found[name] >= 0, "the dolphin rig has no bone %s" % name)
        _bones[key] = found
    return _bones[key]
