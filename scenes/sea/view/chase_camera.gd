class_name ChaseCamera
extends RefCounted

## The camera follows Mira from high above and behind, turning after her, and
## never goes into the land or the cliffs, as the cameras of games keep out of
## walls (see CONTRIBUTING.md, "The camera"):
##
## * It is a sphere (RADIUS), larger than the corners of its near plane, so a
##   wall never cuts the picture (Undersander, "Accurate Collision Zoom for
##   Cameras", 2013).
## * Where it may be is known without physics: out over the water, clear of
##   the rocky shore (the coast's signed distance, Region.distance) and of the
##   cliff blocks (their ground plans, Cliffs.clearance). Everything else by
##   the coast is lower than the camera.
## * Before a wall comes between, it swings round Mira the least it must,
##   showing her from the side or even from the front (whiskers along the
##   boom, also where Mira will be in a moment; Nesky, "50 Game Camera
##   Mistakes", GDC 2014; Cinemachine's Deoccluder, "preserve camera height").
## * If no swing clears it, it comes in along the boom, fast, where it will
##   have to in a moment, and goes back out slowly once clear for a while; the
##   nearer, the higher, to keep looking down at her (asymmetric damping with
##   a dwell). It keeps to one side and holds a swing for a moment, so that it
##   does not flicker from side to side.
## * Last, never damped: if it is still in the rock, it is pushed out.

## Behind Mira, above her, and where it looks, in metres.
const BACK := 7.0
const UP := 5.8
const AHEAD := 4.0
## How fast it turns after her (per second).
const TURN := 1.8
## Its radius: more than the distance to the corners of the near plane
## (0.3 m, 58°, 16:9: 0.45 m).
const RADIUS := 0.6
## The rocky shore reaches this far out from the coast of the rules
## (Islands.RAGGED_OUT and its roughness).
const SHORE := 3.5
## The swings tried (radians each side, up to the most), how fast it swings
## (per second).
const SWING_STEP := PI / 12.0
const SWING_MOST := PI
const SWING_RATE := 2.0
## The other side is taken only if nearer by more than this many swings; a
## swing is held this long (seconds) before it eases back.
const SIDE_STEPS := 2
const HOLD := 0.6
## It looks for a new swing every this many steps (or when blocked).
const SEARCH_EVERY := 4
## Where Mira will be this many seconds ahead is looked at too.
const LOOK_AHEAD := 0.4
## Points along the boom tried.
const SAMPLES := 8
## Its boom never shorter than this; it comes in this fast (metres per
## second) and goes out at this rate (per second), once clear for this long;
## and rises this much for a metre it comes in.
const SHORTEST := 1.5
const COME_IN := 12.0
const GO_OUT := 3.0
const DWELL := 0.4
const RISE := 1.2
## Mira moved farther than this in one step: a new start, not a swim.
const JUMP := 15.0

## Where it is and where it looks (the 3D world).
var position := Vector3.ZERO
var looks_at := Vector3.ZERO

var _region: Region
var _cliffs: Cliffs
var _heading := 0.0
var _swing := 0.0
var _wanted := 0.0
var _held := 0.0
var _since_search := 0
var _length := BACK
var _clear_for := 0.0
var _last_at := Vector2.INF
## Mira, and how clear of the coast and of the blocks she is.
var _mira := Vector2.ZERO
var _mira_coast := 0.0
var _mira_block := 0.0


func _init(region: Region, cliffs: Cliffs, heading: float) -> void:
    _region = region
    _cliffs = cliffs
    _heading = heading


## How clear of the land and the cliffs a point is (the plane of the rules,
## metres): less than 0 where the camera may not be. Mira herself may be
## nearer the coast than the camera should, even in a block of a cliff (the
## rules keep her off the land on a coarser grid than the shore is drawn):
## the camera may then be as near the coast as she is, and in a block only
## where she is, close to her (Cinemachine's "minimum distance from target").
func clearance(point: Vector2) -> float:
    var coast := _region.coast_distance(point) - SHORE - RADIUS - minf(_mira_coast, 0.0)
    if _cliffs == null:
        return coast
    var block := _cliffs.clearance(point) - RADIUS
    if _mira_block < 0.0:
        block -= (
            _mira_block * (1.0 - smoothstep(SHORTEST, SHORTEST + 2.5, point.distance_to(_mira)))
        )
    return minf(coast, block)


## Follows Mira (at `at`, heading `heading`, moving at `velocity`, all on
## the plane of the rules) for `dt` seconds.
func follow(at: Vector2, heading: float, velocity: Vector2, dt: float) -> void:
    _mira = at
    _mira_coast = _region.coast_distance(at) - SHORE - RADIUS
    _mira_block = _cliffs.clearance(at) - RADIUS if _cliffs != null else INF
    # Moved far at once (a new start): there at once, too.
    var jumped := _last_at == Vector2.INF or at.distance_to(_last_at) > JUMP
    _last_at = at
    if jumped:
        _heading = heading
        _swing = _least_swing(at, at)
        _wanted = _swing
        _length = _boom_clear_to(at, _heading + _swing)
        _clear_for = 0.0
    _heading = lerp_angle(_heading, heading, clampf(dt * TURN, 0.0, 1.0))
    # The swing: the least that clears the boom, now and in a moment.
    var soon := at + velocity * LOOK_AHEAD
    # At the coast she slides along it, not on into it: there, no looking ahead.
    if clearance(soon) < minf(clearance(at), 0.0):
        soon = at
    # A new swing at once if the one wanted no longer clears it; back towards
    # none only after holding it for a while. Looked for every few steps only,
    # unless it is blocked (Haigh-Hutchinson: cameras need not decide every
    # frame).
    _held += dt
    _since_search += 1
    var blocked := _boom_room(at, _heading + _wanted) < 0.0
    if not blocked and soon != at:
        blocked = _boom_room(soon, _heading + _wanted) < 0.0
    if not blocked and _since_search < SEARCH_EVERY:
        _swing = move_toward(_swing, _wanted, SWING_RATE * dt)
        _place(at, soon, dt)
        return
    _since_search = 0
    var wanted := _least_swing(at, soon)
    if blocked or (absf(wanted) > absf(_wanted) and signf(wanted) == signf(_wanted)):
        _wanted = wanted
        _held = 0.0
    elif _held > HOLD and wanted != _wanted:
        _wanted = wanted
        _held = 0.0
    _swing = move_toward(_swing, _wanted, SWING_RATE * dt)
    _place(at, soon, dt)


## Places it on its boom, swung as it is: in or out, out of the rock.
func _place(at: Vector2, soon: Vector2, dt: float) -> void:
    var yaw := _heading + _swing
    # The boom: in at once to where it is clear, out slowly when clear.
    var allowed := _boom_clear_to(at, yaw)
    if soon != at:
        allowed = minf(allowed, _boom_clear_to(soon, yaw))
    if allowed < _length:
        _length = move_toward(_length, allowed, COME_IN * dt)
        _clear_for = 0.0
    else:
        _clear_for += dt
        if _clear_for > DWELL:
            _length = lerpf(_length, allowed, 1.0 - exp(-GO_OUT * dt))
    var back := Vector2(sin(yaw), cos(yaw))
    var spot := at - back * _length
    # Never in the rock: pushed out, along the way out, undamped.
    for attempt in 4:
        var clear := clearance(spot)
        if clear >= 0.0:
            break
        spot += _out_of(spot) * (-clear + 0.01)
    var height := UP + (BACK - _length) * RISE
    position = Vector3(spot.x, height, -spot.y)
    var ahead := Vector2(sin(_heading), cos(_heading))
    var target := at + ahead * AHEAD
    looks_at = Vector3(target.x, 0.0, -target.y)


## The least swing (radians, + or -) that leaves the whole boom clear from
## `at` and from `soon`, the side it swings to already first at each step
## (so it does not flip sides); if none, the one with the most room.
func _least_swing(at: Vector2, soon: Vector2) -> float:
    var steps := int(SWING_MOST / SWING_STEP)
    var least := {1.0: INF, -1.0: INF}
    var roomiest := 0.0
    var room := -INF
    var found_at := steps + 1
    for k in steps + 1:
        # A little past the first found, in case the other side is as near.
        if k > found_at + SIDE_STEPS:
            break
        for side: float in [1.0, -1.0]:
            if k == 0 and side < 0.0:
                continue
            var swing := SWING_STEP * k * side
            var clear := _boom_room(at, _heading + swing)
            if clear >= 0.0:
                clear = minf(clear, _boom_room(soon, _heading + swing))
            if clear >= 0.0:
                if k == 0:
                    return 0.0
                if least[side] == INF:
                    least[side] = absf(swing)
                    found_at = mini(found_at, k)
            elif clear > room:
                room = clear
                roomiest = swing
    var right: float = least[1.0]
    var left: float = least[-1.0]
    if right == INF and left == INF:
        return roomiest
    # The side it swings to, unless the other is clearly nearer.
    var side := signf(_wanted) if _wanted != 0.0 else signf(_swing)
    if side == 0.0:
        side = 1.0 if right <= left else -1.0
    var here: float = least[side]
    var there: float = least[-side]
    if here <= there + SIDE_STEPS * SWING_STEP:
        return here * side
    return -there * side


## The least clearance along the full boom from `at` at `yaw`.
func _boom_room(at: Vector2, yaw: float) -> float:
    var back := Vector2(sin(yaw), cos(yaw))
    var room := INF
    for k in range(1, SAMPLES + 1):
        var along := lerpf(SHORTEST, BACK, float(k) / SAMPLES)
        room = minf(room, clearance(at - back * along))
        if room < -1.0:
            break
    return room


## How long the boom from `at` at `yaw` may be: up to the first point that is
## not clear (found between the samples by halving), at least SHORTEST.
func _boom_clear_to(at: Vector2, yaw: float) -> float:
    var back := Vector2(sin(yaw), cos(yaw))
    var last := SHORTEST
    for k in range(1, SAMPLES + 1):
        var along := lerpf(SHORTEST, BACK, float(k) / SAMPLES)
        if clearance(at - back * along) < 0.0:
            var low := last
            var high := along
            for halving in 5:
                var middle := (low + high) * 0.5
                if clearance(at - back * middle) < 0.0:
                    high = middle
                else:
                    low = middle
            return maxf(SHORTEST, low)
        last = along
    return BACK


## Which way is out of the rock at `point`: down the clearance.
func _out_of(point: Vector2) -> Vector2:
    var e := 0.25
    var gradient := Vector2(
        clearance(point + Vector2(e, 0.0)) - clearance(point - Vector2(e, 0.0)),
        clearance(point + Vector2(0.0, e)) - clearance(point - Vector2(0.0, e))
    )
    if gradient.length_squared() < 1e-6:
        return _region.away_from_coast(point)
    return gradient.normalized()
