class_name JellyRig
extends RefCounted

## The rig of the mauve stinger and the water that moves its tentacles.
##
## The made model is one mesh. At load, every vertex below the rim of the
## bell is bound to a chain: one for each of the eight long tentacles on the
## rim and the four frilled oral arms in the middle (found from the mesh by
## the angles of its vertices), with how far down the chain it hangs. Both go
## to the mesh's UV2, read by jellyfish.gdshader.
##
## Each chain is a string of particles carried by the water around it:
## * the jellyfish swims up through the water on each beat of its bell, so the
##   water streams down past it, fastest while the bell squeezes;
## * each squeeze sheds a ring vortex from the rim that sinks and spreads:
##   the water turns down inside the ring and up outside it, so that the
##   tentacles curl round it and are drawn in under the bell;
## * slow eddies, which change with the depth and drift through, so the
##   tentacles flow out of step like ribbons;
## * the wake of Mira, when she swims by.
## A particle's speed relaxes to the water's (drag), and the chain keeps its
## length and bends smoothly (each link leans on the one above it). The
## offsets of the particles from the chain hanging straight go to a float
## texture, a row for each jellyfish near enough to be worth it; the others
## move by the shader alone.

const SEGMENTS := 10
const OUTER := 8
const INNER := 4
const CHAINS := OUTER + INNER
## The model's top of the bell, its rim and the tips of its tentacles, and
## how much longer the tentacles hang than in the model (as in the shader).
const TOP_Y := 0.024
const RIM_Y := -0.018
const TIPS_Y := -0.161
const STRETCH := 2.4
## The beats of the bell in a second (as in the shader).
const BEATS := 0.3
## The long tentacles hang outside this radius, the oral arms inside it.
const ARMS_WITHIN := 0.036
## How many jellyfish are simulated (the nearest), and how near they must be.
const SIMULATED := 6
const SIMULATED_WITHIN := 45.0
## The water, in the model's units (the bell is 0.1 across) per second.
const STREAM := 0.015
const THRUST := 0.09
const RING_SINKS := 0.045
const RING_SPREADS := 0.012
const RING_STRENGTH := 0.0017
const EDDIES := 0.013
## How quickly a particle takes the water's speed, how much a link leans on
## the one above it, and how heavy the tentacles are in the water: the oral
## arms are thicker, slower and stiffer.
const DRAG := 3.5
const ARM_DRAG := 1.8
const BEND := 0.12
const ARM_BEND := 0.3
const SINK := 0.01

var mesh: ArrayMesh
var texture: ImageTexture
## How far down each chain reaches, in [0, 1] of the longest.
var chain_length := PackedFloat32Array()
var _anchors := PackedVector2Array()
## Jellyfish index -> [positions, previous positions] of its particles.
var _states := {}
var _data := PackedFloat32Array()


func _init(source: Mesh) -> void:
    _rig(source)
    _data.resize(CHAINS * SEGMENTS * SIMULATED * 4)
    var image := Image.create_from_data(
        CHAINS * SEGMENTS, SIMULATED, false, Image.FORMAT_RGBAF, _data.to_byte_array()
    )
    texture = ImageTexture.create_from_image(image)


## Moves the tentacles of the jellyfish near enough. Each in `jellies` is
## {"index", "phase", "row", "yaw", "at" (Vector2, metres)}; `size` is how
## many times the model they are drawn, `wake` Mira's speed (metres a
## second) where she is.
func simulate(
    jellies: Array[Dictionary], dt: float, now: float, mira: Vector2, wake: Vector2, size: float
) -> void:
    var step := minf(dt, 1.0 / 20.0)
    var kept := {}
    _data.fill(0.0)
    for jelly in jellies:
        var index := int(jelly["index"])
        kept[index] = true
        if not _states.has(index):
            _states[index] = _rest_state()
        var local_wake := _local_wake(jelly, mira, wake, size)
        _step_jelly(_states[index], float(jelly["phase"]), now, step, local_wake)
        _write(_states[index], int(jelly["row"]))
    for index: int in _states.keys():
        if not kept.has(index):
            _states.erase(index)
    texture.update(
        Image.create_from_data(
            CHAINS * SEGMENTS, SIMULATED, false, Image.FORMAT_RGBAF, _data.to_byte_array()
        )
    )


## A beat of the bell in [0, 1]: a quick squeeze, then a slow letting go.
static func beat(t: float) -> float:
    var c := fposmod(t, 1.0)
    return smoothstep(0.0, 0.2, c) if c < 0.2 else 1.0 - smoothstep(0.2, 1.0, c)


# --- The rig -------------------------------------------------------------------


func _rig(source: Mesh) -> void:
    var arrays := source.surface_get_arrays(0)
    var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
    var outer := _peaks(vertices, true, OUTER)
    var inner := _peaks(vertices, false, INNER)
    var uv2 := PackedVector2Array()
    uv2.resize(vertices.size())
    chain_length.resize(CHAINS)
    chain_length.fill(0.05)
    var sums := PackedVector3Array()
    sums.resize(CHAINS)
    for i in vertices.size():
        var v := vertices[i]
        if v.y >= RIM_Y:
            uv2[i] = Vector2(-1.0, 0.0)
            continue
        var d := clampf((RIM_Y - v.y) / (RIM_Y - TIPS_Y), 0.0, 1.0)
        var radius := Vector2(v.x, v.z).length()
        var angle := atan2(v.z, v.x)
        var chain := (
            _nearest(outer, angle) if radius > ARMS_WITHIN else OUTER + _nearest(inner, angle)
        )
        uv2[i] = Vector2(chain, d)
        chain_length[chain] = maxf(chain_length[chain], d)
        if d < 0.12:
            sums[chain] += Vector3(v.x, v.z, 1.0)
    _anchors.resize(CHAINS)
    for chain in CHAINS:
        var sum := sums[chain]
        _anchors[chain] = Vector2(sum.x, sum.y) / sum.z if sum.z > 0.0 else Vector2.ZERO
    arrays[Mesh.ARRAY_TEX_UV2] = uv2
    mesh = ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    mesh.surface_set_material(0, source.surface_get_material(0))


## The angles where the tentacles (outside ARMS_WITHIN) or the oral arms
## (inside) hang: the highest of the smoothed counts of the angles of the
## vertices, apart from each other.
func _peaks(vertices: PackedVector3Array, outside: bool, count: int) -> PackedFloat32Array:
    const BINS := 72
    var counts := PackedFloat32Array()
    counts.resize(BINS)
    for v in vertices:
        if v.y > RIM_Y - 0.01:
            continue
        if (Vector2(v.x, v.z).length() > ARMS_WITHIN) != outside:
            continue
        counts[int(fposmod(atan2(v.z, v.x), TAU) / TAU * BINS) % BINS] += 1.0
    var smooth := PackedFloat32Array()
    smooth.resize(BINS)
    for k in BINS:
        smooth[k] = counts[(k + BINS - 1) % BINS] + 2.0 * counts[k] + counts[(k + 1) % BINS]
    var order := range(BINS)
    order.sort_custom(func(a: int, b: int) -> bool: return smooth[a] > smooth[b])
    var result := PackedFloat32Array()
    var apart := TAU / count * 0.6
    for k: int in order:
        var angle := (k + 0.5) / BINS * TAU
        var free := true
        for other in result:
            if absf(angle_difference(angle, other)) < apart:
                free = false
        if free:
            result.append(angle)
        if result.size() == count:
            break
    return result


static func _nearest(angles: PackedFloat32Array, angle: float) -> int:
    var best := 0
    for k in angles.size():
        if absf(angle_difference(angle, angles[k])) < absf(angle_difference(angle, angles[best])):
            best = k
    return best


# --- The water -----------------------------------------------------------------


func _rest(chain: int, k: int) -> Vector3:
    var anchor := _anchors[chain]
    var length := chain_length[chain] * (RIM_Y - TIPS_Y) * STRETCH
    return Vector3(anchor.x, RIM_Y - length * k / (SEGMENTS - 1), anchor.y)


func _rest_state() -> Array[PackedVector3Array]:
    var positions := PackedVector3Array()
    for chain in CHAINS:
        for k in SEGMENTS:
            positions.append(_rest(chain, k))
    return [positions, positions.duplicate()]


## Mira's wake where the jellyfish is, in its own frame and units.
func _local_wake(jelly: Dictionary, mira: Vector2, wake: Vector2, size: float) -> Vector3:
    var at: Vector2 = jelly["at"]
    var near := exp(-at.distance_squared_to(mira) / (2.0 * 3.0 * 3.0))
    if near < 0.01:
        return Vector3.ZERO
    var world := Vector3(wake.x, 0.0, -wake.y) * near * 0.35 / size
    return world.rotated(Vector3.UP, -float(jelly["yaw"]))


func _water(p: Vector3, c: float, since: float, now: float, phase: float, wake: Vector3) -> Vector3:
    # The stream past the swimming bell, strongest while it squeezes.
    var thrust := sin(c / 0.2 * PI) if c < 0.2 else 0.0
    var water := Vector3(0.0, -(STREAM + THRUST * thrust), 0.0)
    # The ring vortex of the last squeeze: down inside it, up outside it.
    var ring_y := RIM_Y - 0.01 - since * RING_SINKS
    var ring_radius := 0.045 + since * RING_SPREADS
    var radius := Vector2(p.x, p.z).length()
    var q := Vector2(radius - ring_radius, p.y - ring_y)
    var swirl := RING_STRENGTH * exp(-since * 0.8) / (q.length_squared() + 0.0006)
    var turn := Vector2(-q.y, q.x) * swirl
    if radius > 0.001:
        water.x += p.x / radius * turn.x
        water.z += p.z / radius * turn.x
    water.y += turn.y
    # Slow eddies, changing with the depth, drifting through.
    var s := phase * TAU
    water.x += EDDIES * sin(p.y * 40.0 + now * 0.42 + s)
    water.z += EDDIES * cos(p.y * 37.0 - now * 0.36 + s * 1.3)
    water.y += EDDIES * 0.4 * sin(p.x * 35.0 + now * 0.3 + s * 0.7)
    return water + wake


func _step_jelly(
    state: Array[PackedVector3Array], phase: float, now: float, dt: float, wake: Vector3
) -> void:
    var positions := state[0]
    var previous := state[1]
    var t := now * BEATS + phase
    var c := fposmod(t, 1.0)
    var since := c / BEATS
    var squeeze := beat(t)
    var rim_down := 0.22 * (TOP_Y - RIM_Y) * squeeze
    for chain in CHAINS:
        var arm := chain >= OUTER
        var drag := minf(1.0, (ARM_DRAG if arm else DRAG) * dt)
        var bend := ARM_BEND if arm else BEND
        var first := chain * SEGMENTS
        var link := chain_length[chain] * (RIM_Y - TIPS_Y) * STRETCH / (SEGMENTS - 1)
        # The top follows the rim of the bell as it squeezes.
        var anchor := _anchors[chain] * (1.0 - 0.2 * squeeze)
        positions[first] = Vector3(anchor.x, RIM_Y - rim_down, anchor.y)
        previous[first] = positions[first]
        for k in range(1, SEGMENTS):
            var i := first + k
            var p := positions[i]
            var velocity := (p - previous[i]) / dt
            velocity += (_water(p, c, since, now, phase, wake) - velocity) * drag
            velocity.y -= SINK * dt
            previous[i] = p
            positions[i] = p + velocity * dt
        # Keep the links, each bending a little towards the one above it.
        var above := Vector3.DOWN
        for k in range(1, SEGMENTS):
            var i := first + k
            var along := positions[i] - positions[i - 1]
            var direction := along.normalized() if along.length_squared() > 1e-12 else above
            direction = direction.lerp(above, bend).normalized()
            var kept := positions[i - 1] + direction * link
            # Most of the correction is not taken as speed, or it shakes.
            previous[i] += (kept - positions[i]) * 0.8
            positions[i] = kept
            above = direction
    state[0] = positions
    state[1] = previous


func _write(state: Array[PackedVector3Array], row: int) -> void:
    var positions := state[0]
    for chain in CHAINS:
        for k in SEGMENTS:
            var offset := positions[chain * SEGMENTS + k] - _rest(chain, k)
            var at := ((row * CHAINS + chain) * SEGMENTS + k) * 4
            _data[at] = offset.x
            _data[at + 1] = offset.y
            _data[at + 2] = offset.z
