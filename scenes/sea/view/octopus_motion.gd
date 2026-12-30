class_name OctopusMotion
extends RefCounted

## An octopus on the sea floor, moved bone by bone (its rig: a body, the
## mantle and 24 bones along each arm, dev/rig/rig_octopus.py), after what is
## known of how octopuses move (CONTRIBUTING.md, "The octopuses"):
##
## * It crawls without a gait (Levy, Flash & Hochner 2015): an arm holds on
##   with its suckers and pushes the body by growing longer; when it is
##   stretched (or squeezed) too far, it lets go, lifts, and reaches out to
##   hold on again ahead, when it will, not in step with the others. The arms
##   behind push; the arms in front feel their way. The body faces where it
##   likes, not only where it goes, and turns slowly.
## * An arm reaches by a bend that runs from its base to its tip (Gutfreund
##   et al. 1996, Yekutieli et al. 2005): behind the bend the arm is straight,
##   ahead of it the arm keeps its curl.
## * At rest the arms lie curled at their tips, which wriggle a little; now
##   and then an arm in front reaches out to feel the ground and comes back.
##   The mantle breathes.
## * Startled, it draws its arms in, coils their tips, flattens and goes pale.
##
## Each arm is drawn from the shape it was made in: the turns of its centre
## line along the ground and its height above it, bent by the arm's swing at
## its root, its stretch, its curl, the bend running along it and its lift.
## The bones then take the frames of the line (carried along it without
## twisting), turned from the frames of the line at rest.
##
## The rules' plane: x east, y north; the octopus at `position` faces
## `heading` (as the rules' headings: 0 to the north, clockwise). `node`
## holds the model in the 3D world.

const ARMS := 8
const BONES := 24
## Crawling, in metres a second (of a real octopus of 60 cm across; the drawn
## one scales them): a cruise of 2 to 5 cm/s (Huffard 2006 measured 7 cm/s
## on average for a smaller species).
const CRUISE := 0.045
## How far an arm stretches or shrinks between root and hold before it lets
## go (a push grows it by 10 to 25 %), and how far it swings.
const STRETCH_MOST := 1.25
const SHRINK_MOST := 0.8
const SWING_MOST := 0.35
## An arm holds on at this share of its length.
const HOLD_AT := 0.6
## A step (let go, lift, reach, hold on) takes this long (seconds), the
## reach of a feeling arm at rest this long; the bend runs out along the arm.
const STEP_TIME := Vector2(0.5, 0.8)
const FEEL_TIME := Vector2(2.0, 4.0)
## How high an arm lifts in a step, and a feeling one, at most (in the
## model's units, an octopus 0.5 across).
const STEP_LIFT := 0.035
const FEEL_LIFT := 0.05
## The body turns this fast at most (radians a second).
const TURN := 0.7
## The breath of the mantle: a period of seconds and how much it swells.
const BREATH := 2.6
const SWELL := 0.045

## Holds the model, placed in the world.
var node := Node3D.new()
## Where it is, where it faces, and the floor under it (y of the 3D world).
var position := Vector2.ZERO
var heading := 0.0
var floor_y := 0.0
## Where it crawls to (INF: it stays).
var goal := Vector2.INF
## How much it hides (0 out, 1 hidden): it is drawn in, flat and pale.
var hiding := 0.0
## The model's units to metres of the world.
var size := 1.0

var _skeleton: Skeleton3D
var _meshes: Array[MeshInstance3D] = []
var _body_bone := -1
var _mantle_bone := -1
var _bones: Array[PackedInt32Array] = []
## The model at rest: the middle of the crown of the arms, and per arm its
## points, frames, the heading of its first piece, the turns of its line
## along the ground at each point, the lengths of its pieces along the
## ground, and the heights of its points.
var _crown := Vector3.ZERO
var _rest_points: Array[PackedVector3Array] = []
var _rest_frames: Array[Array] = []
var _rest_heading := PackedFloat32Array()
var _rest_turns: Array[PackedFloat32Array] = []
var _rest_steps: Array[PackedFloat32Array] = []
var _rest_heights: Array[PackedFloat32Array] = []
## Each arm's way about it: which way its tip curls (+1 or -1), its own
## time, and its state: swing, stretch, curl, lift and the bend (0 base to 1
## tip; < 0 none); holding on at `_holds` (INF: free); stepping since
## `_step_time` of `_step_length`; how far it stretches before it lets go.
var _curl_side := PackedFloat32Array()
var _phase := PackedFloat32Array()
var _swing := PackedFloat32Array()
var _stretch := PackedFloat32Array()
var _curl := PackedFloat32Array()
var _lift := PackedFloat32Array()
var _bend := PackedFloat32Array()
var _holds := PackedVector2Array()
var _step_time := PackedFloat32Array()
var _step_length := PackedFloat32Array()
var _step_from := PackedVector2Array()
var _let_go_at := PackedFloat32Array()
var _feeling := -1
var _feel_time := 0.0
var _feel_length := 0.0
var _next_feel := 3.0
var _time := 0.0
var _rng := RandomNumberGenerator.new()
var _bob := 0.0
var _bob_speed := 0.0
var _facing := 0.0
var _facing_wait := 0.0
var _speed := 0.0
## Where it crawls, in the model (x, z).
var _travel := Vector2.ZERO
## The time since it last moved (when it moves less often than every frame).
var _waited := 0.0


## The octopus of the rigged model `file`, `across` metres across (arm tip to
## arm tip, as made), drawn with `material` (octopus.gdshader) on its skin.
func _init(file: String, across: float, seed_value: int) -> void:
    _rng.seed = seed_value
    _time = _rng.randf() * 100.0
    var scene: PackedScene = load("%s/%s.glb" % [Models.DIRECTORY, file])
    var model: Node3D = scene.instantiate()
    node.add_child(model)
    _skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
    for found in model.find_children("*", "MeshInstance3D", true, false):
        _meshes.append(found as MeshInstance3D)
    _body_bone = _skeleton.find_bone("body")
    _mantle_bone = _skeleton.find_bone("head")
    _crown = _skeleton.get_bone_global_rest(_body_bone).origin
    var made_across := 0.0
    for arm in ARMS:
        var bones := PackedInt32Array()
        var points := PackedVector3Array()
        for i in BONES:
            var bone := _skeleton.find_bone("arm_%d_%02d" % [arm + 1, i])
            bones.append(bone)
            points.append(_skeleton.get_bone_global_rest(bone).origin)
        _bones.append(bones)
        _rest_points.append(points)
        _rest_frames.append(_frames(points))
        made_across = maxf(made_across, Vector2(points[-1].x, points[-1].z).length() * 2.0)
        var turns := PackedFloat32Array()
        var steps := PackedFloat32Array()
        var heights := PackedFloat32Array()
        var last := 0.0
        for i in BONES:
            heights.append(points[i].y - _crown.y)
            if i == 0:
                turns.append(0.0)
                steps.append(0.0)
                continue
            var piece := Vector2(points[i].x - points[i - 1].x, points[i].z - points[i - 1].z)
            var angle := piece.angle()
            if i == 1:
                _rest_heading.append(angle)
                turns.append(0.0)
            else:
                turns.append(wrapf(angle - last, -PI, PI))
            last = angle
            steps.append(piece.length())
        _rest_turns.append(turns)
        _rest_steps.append(steps)
        _rest_heights.append(heights)
        var tip_turn := 0.0
        for i in range(BONES * 2 / 3, BONES):
            tip_turn += turns[i]
        _curl_side.append(signf(tip_turn) if tip_turn != 0.0 else 1.0)
        _phase.append(_rng.randf() * TAU)
        _swing.append(0.0)
        _stretch.append(1.0)
        _curl.append(0.0)
        _lift.append(0.0)
        _bend.append(-1.0)
        _holds.append(Vector2.INF)
        _step_time.append(0.0)
        _step_length.append(1.0)
        _step_from.append(Vector2.ZERO)
        _let_go_at.append(_rng.randf_range(STRETCH_MOST - 0.1, STRETCH_MOST + 0.05))
    size = across / made_across
    model.scale = Vector3.ONE * size
    _facing = heading


## Draws it with octopus.gdshader: over the water and veiled by it, each
## part in the colour (and texture) it was made with; gone in the haze of the
## sea `seen_to` metres from the eye (0: never; sea_fog.gdshaderinc).
func use_shader(shader: Shader, seen_to: float = 0.0) -> void:
    for mesh in _meshes:
        for surface in mesh.mesh.get_surface_count():
            var made := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            material.render_priority = 1
            material.set_shader_parameter("seen_to", seen_to)
            if made != null:
                material.set_shader_parameter("colour", made.albedo_color)
                if made.albedo_texture != null:
                    material.set_shader_parameter("atlas", made.albedo_texture)
                    material.set_shader_parameter("textured", true)
            mesh.set_surface_override_material(surface, material)
        mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Follows the rules (a character, Oki): hides at once when they say so
## (`shy`), and comes out slowly; moves every frame when `near` Mira,
## otherwise every fourth (`frame`: the count of frames).
func follow(shy: bool, near: bool, frame: int, dt: float) -> void:
    hiding = move_toward(hiding, 1.0 if shy else 0.0, dt * (4.0 if shy else 0.5))
    _waited += dt
    if near or (frame + node.get_instance_id()) % 4 == 0:
        update(_waited)
        set_pale(hiding)
        _waited = 0.0


## How pale it is (0 its colours, 1 the grey of the rock).
func set_pale(amount: float) -> void:
    for mesh in _meshes:
        mesh.set_instance_shader_parameter("pale", amount)


## Moves it by `dt` seconds: crawls towards the goal (if any), its arms
## holding on, letting go and reaching; breathes; hides as `hiding` says.
func update(dt: float) -> void:
    _time += dt
    _crawl(dt)
    for arm in ARMS:
        _move_arm(arm, dt)
    _feel(dt)
    # The body bobs a little as arms let go and hold on (a spring).
    _bob_speed += (-_bob * 60.0 - _bob_speed * 9.0) * dt
    _bob += _bob_speed * dt
    node.position = Vector3(position.x, floor_y, -position.y)
    node.rotation.y = PI - heading
    _pose()


## The body moves towards the goal, faster as more arms push.
func _crawl(dt: float) -> void:
    var wanted := 0.0
    var direction := Vector2.ZERO
    if goal != Vector2.INF and hiding < 0.5:
        var to := goal - position
        if to.length() > 0.05 * size:
            direction = to.normalized()
            wanted = CRUISE * clampf(to.length() / (0.3 * size), 0.3, 1.0)
    # The pushes are not even: the speed wanders.
    wanted *= 0.75 + 0.35 * (0.5 + 0.5 * sin(_time * 1.3 + sin(_time * 0.47) * 2.0))
    _speed = move_toward(_speed, wanted, dt * 0.08)
    position += direction * _speed * dt
    if direction != Vector2.ZERO:
        _travel = _from_plane(position + direction) - _from_plane(position)
    # It faces where it goes, more or less (it may crawl a little aside).
    _facing_wait -= dt
    if direction != Vector2.ZERO and _facing_wait <= 0.0:
        _facing = atan2(direction.x, direction.y) + _rng.randf_range(-0.6, 0.6)
        _facing_wait = _rng.randf_range(4.0, 9.0)
    var turn := wrapf(_facing - heading, -PI, PI)
    heading = wrapf(heading + clampf(turn, -TURN * dt, TURN * dt), -PI, PI)


## One arm: holding on (pushing by its stretch), stepping, or lying free.
func _move_arm(arm: int, dt: float) -> void:
    var crawling := _speed > 0.004 and hiding < 0.5
    var root := _root_of(arm)
    var hold_rest := _hold_rest(arm)
    if _step_time[arm] > 0.0:
        _step(arm, dt)
        return
    if crawling and _holds[arm] == Vector2.INF:
        # Free while crawling: hold on where the arm lies.
        _holds[arm] = _to_plane(_hold_point(arm))
    elif not crawling:
        _holds[arm] = Vector2.INF
    var hidden := hiding
    if _holds[arm] != Vector2.INF:
        # Swing and stretch so that the hold stays where it is.
        var to := _from_plane(_holds[arm]) - root
        var stretch := to.length() / maxf(hold_rest.length(), 0.001)
        var swing := wrapf(to.angle() - hold_rest.angle(), -PI, PI)
        _swing[arm] = swing
        _stretch[arm] = stretch
        if stretch > _let_go_at[arm] or stretch < SHRINK_MOST or absf(swing) > SWING_MOST:
            _begin_step(arm)
    else:
        # Free: back to rest, or drawn in when it hides.
        var rate := 1.0 - exp(-dt * 2.5)
        _swing[arm] = lerpf(_swing[arm], 0.0, rate)
        _stretch[arm] = lerpf(_stretch[arm], lerpf(1.0, 0.62, hidden), rate)
    var rest := 1.0 - exp(-dt * 2.0)
    _curl[arm] = lerpf(_curl[arm], hidden * 1.2, rest)
    if arm != _feeling:
        _lift[arm] = lerpf(_lift[arm], 0.0, rest)
        _bend[arm] = -1.0


## Lets go: lifts the arm and reaches to hold on ahead.
func _begin_step(arm: int) -> void:
    _step_from[arm] = Vector2(_swing[arm], _stretch[arm])
    _step_length[arm] = _rng.randf_range(STEP_TIME.x, STEP_TIME.y)
    _step_time[arm] = 0.0001
    _holds[arm] = Vector2.INF
    _let_go_at[arm] = _rng.randf_range(STRETCH_MOST - 0.1, STRETCH_MOST + 0.05)
    _bob_speed += 0.004


## The step: the bend runs out along the arm, the arm lifts behind it and
## swings ahead, to hold on where the body will have gone.
func _step(arm: int, dt: float) -> void:
    _step_time[arm] += dt
    var t := clampf(_step_time[arm] / _step_length[arm], 0.0, 1.0)
    # Where it will hold: its rest place, ahead by what the body crawls
    # while it pushes again.
    var ahead := _travel.normalized() * _speed / size * _step_length[arm] * 1.6
    var target := _hold_rest(arm) + ahead
    var from := _step_from[arm]
    var swing := wrapf(target.angle() - _hold_rest(arm).angle(), -PI, PI)
    var stretch := target.length() / maxf(_hold_rest(arm).length(), 0.001)
    var ease := t * t * (3.0 - 2.0 * t)
    _swing[arm] = lerpf(from.x, swing, ease)
    _stretch[arm] = lerpf(from.y, stretch, ease) - 0.12 * sin(PI * t)
    _lift[arm] = STEP_LIFT * sin(PI * t)
    _bend[arm] = 1.25 * ease - 0.1
    if t >= 1.0:
        _step_time[arm] = 0.0
        _holds[arm] = _to_plane(_hold_point(arm))
        _bend[arm] = -1.0
        _bob_speed -= 0.003


## Now and then, at rest, an arm in front reaches out, feels about and comes
## back, the bend running out along it.
func _feel(dt: float) -> void:
    if _feeling >= 0:
        _feel_time += dt
        var t := clampf(_feel_time / _feel_length, 0.0, 1.0)
        var out := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(0.75, 1.0, t))
        _lift[_feeling] = FEEL_LIFT * out
        _bend[_feeling] = 1.2 * smoothstep(0.0, 0.4, t) - 0.1 if t < 0.75 else -1.0
        _stretch[_feeling] = lerpf(_stretch[_feeling], 1.0 + 0.22 * out, 1.0 - exp(-dt * 4.0))
        _swing[_feeling] = 0.15 * sin(_time * 1.7 + _phase[_feeling]) * out
        if t >= 1.0 or hiding > 0.3 or _speed > 0.01:
            _feeling = -1
        return
    _next_feel -= dt
    if _next_feel <= 0.0 and hiding < 0.1:
        _next_feel = _rng.randf_range(4.0, 12.0)
        # One of the front arms (the ones nearer +Z).
        var best := -1
        var best_score := -INF
        for arm in ARMS:
            var score := _rest_points[arm][1].z - _crown.z + _rng.randf() * 0.05
            if score > best_score and _holds[arm] == Vector2.INF:
                best_score = score
                best = arm
        _feeling = best
        _feel_time = 0.0
        _feel_length = _rng.randf_range(FEEL_TIME.x, FEEL_TIME.y)


## Where the arm's root is, on the ground plane of the model (x, z).
func _root_of(arm: int) -> Vector2:
    return Vector2(_rest_points[arm][0].x, _rest_points[arm][0].z)


## From the root to where the arm would hold on, as it lies at rest.
func _hold_rest(arm: int) -> Vector2:
    var shape := _shape(arm, 0.0, 1.0, 0.0, 0.0, -1.0, false)
    var at := shape[int(HOLD_AT * (BONES - 1))]
    return Vector2(at.x, at.z) - _root_of(arm)


## Where the arm holds on now (in the model, x and z).
func _hold_point(arm: int) -> Vector2:
    var shape := _shape(arm, _swing[arm], _stretch[arm], _curl[arm], 0.0, -1.0, false)
    var at := shape[int(HOLD_AT * (BONES - 1))]
    return Vector2(at.x, at.z)


## A point of the model's ground plane (x, z) to the rules' plane, and back.
func _to_plane(at: Vector2) -> Vector2:
    var side := Vector2(-cos(heading), sin(heading))
    var forward := Vector2(sin(heading), cos(heading))
    return position + (side * at.x + forward * at.y) * size


func _from_plane(at: Vector2) -> Vector2:
    var side := Vector2(-cos(heading), sin(heading))
    var forward := Vector2(sin(heading), cos(heading))
    var off := (at - position) / size
    return Vector2(off.dot(side), off.dot(forward))


## The centre line of an arm: from its root, each piece along the ground at
## the heading of the one before turned by the turn of the line at rest (the
## tip's turns grown by `curl`, the ones behind the bend straightened), as
## long as at rest by `stretch` up to where it holds on, the whole swung by
## `swing`; as high as at rest, lifted by `lift` most behind the bend.
func _shape(
    arm: int, swing: float, stretch: float, curl: float, lift: float, bend: float, wriggle: bool
) -> PackedVector3Array:
    var points := PackedVector3Array()
    var root: Vector3 = _rest_points[arm][0]
    points.append(root)
    var turns: PackedFloat32Array = _rest_turns[arm]
    var steps: PackedFloat32Array = _rest_steps[arm]
    var heights: PackedFloat32Array = _rest_heights[arm]
    var angle := _rest_heading[arm] + swing
    var at := Vector2(root.x, root.z)
    var hold := int(HOLD_AT * (BONES - 1))
    for i in range(1, BONES):
        var s := float(i) / (BONES - 1)
        var turn: float = turns[i]
        # The tip curls more (to its own side) as `curl` grows.
        var tip := smoothstep(0.55, 1.0, s)
        turn += curl * tip * 0.55 * _curl_side[arm]
        if bend >= 0.0:
            # Behind the bend, straight; ahead of it, curled as before.
            turn *= smoothstep(bend - 0.12, bend + 0.05, s)
        if wriggle:
            # The tip feels about: a slow, small wriggle of its own.
            turn += (
                tip
                * 0.09
                * sin(_time * (0.9 + 0.25 * arm) + s * 7.0 + _phase[arm])
                * (1.0 + 0.6 * float(arm == _feeling))
            )
        angle += turn
        var length: float = steps[i] * (stretch if i <= hold else lerpf(stretch, 1.0, 0.5))
        at += Vector2.from_angle(angle) * length
        var up := (
            lift * (smoothstep(0.15, 0.6, s) if bend < 0.0 else smoothstep(bend - 0.6, bend, s))
        )
        points.append(Vector3(at.x, _crown.y + heights[i] * (1.0 - 0.4 * hiding) + up, at.y))
    return points


## Frames along a line, carried along it without twisting (tangent, up,
## side as the columns: x along the line).
static func _frames(points: PackedVector3Array) -> Array[Basis]:
    var frames: Array[Basis] = []
    var up := Vector3.UP
    for i in points.size():
        var a := points[maxi(i - 1, 0)]
        var b := points[mini(i + 1, points.size() - 1)]
        var along := (b - a).normalized()
        up = (up - along * up.dot(along)).normalized()
        if up.length_squared() < 0.5:
            up = Vector3.UP.cross(along).cross(along).normalized() * -1.0
        frames.append(Basis(along, up, along.cross(up)))
    return frames


## Sets the bones: the body (bobbing, flattened as it hides), the mantle
## (breathing, and lower and flatter as it hides), and the arms along their lines.
func _pose() -> void:
    var flat := 1.0 - 0.3 * hiding
    var body := Transform3D(Basis(), _crown + Vector3(0.0, _bob - 0.015 * hiding, 0.0))
    _skeleton.set_bone_pose_position(_body_bone, body.origin)
    _skeleton.set_bone_pose_rotation(_body_bone, Quaternion.IDENTITY)
    var breath := 1.0 + SWELL * sin(_time * TAU / BREATH) * (1.0 - 0.6 * hiding)
    _skeleton.set_bone_pose_scale(_mantle_bone, Vector3(breath, breath * flat, breath))
    # The mantle leans back as the body crawls.
    _skeleton.set_bone_pose_rotation(
        _mantle_bone, Quaternion(Vector3.RIGHT, -_speed / CRUISE * 0.12 + _bob * 3.0)
    )
    var offset := Vector3(0.0, _bob - 0.015 * hiding, 0.0)
    for arm in ARMS:
        var points := _shape(
            arm, _swing[arm], _stretch[arm], _curl[arm], _lift[arm], _bend[arm], true
        )
        var frames := _frames(points)
        var rest_frames: Array = _rest_frames[arm]
        var bones: PackedInt32Array = _bones[arm]
        var parent := body
        for i in BONES:
            var turn: Basis = frames[i] * (rest_frames[i] as Basis).transposed()
            var global := Transform3D(turn, points[i] + offset)
            var local := parent.affine_inverse() * global
            _skeleton.set_bone_pose_position(bones[i], local.origin)
            _skeleton.set_bone_pose_rotation(bones[i], local.basis.get_rotation_quaternion())
            parent = global
