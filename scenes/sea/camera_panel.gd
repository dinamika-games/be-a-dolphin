class_name CameraPanel
extends Control

## The camera panel of the HUD (DESIGN.md, sections 10 and 11): the players
## see themselves, mirrored, with rounded corners and a soft shadow; the
## picture itself is drawn by a shader (camera_panel.gdshader: graded like
## the sea, light rippling over it, each player's half glowing at its rim in
## their colour, parted by a rippling line of light with bubbles).
##
## Over it, each player's head and hands (YOLOX, VisionService.GetBoxes)
## glow in their colour (the head as a ring, the hands as pearls, arms of
## light between them: soft strokes added onto the picture, crisp cores on
## top), a fin rises on the higher hand (gold, and larger). A band and a line
## lie over the picture (VisionService.GetHeadLines, the very thresholds of the
## controls), each with a dolphin at both ends and its word: the swim band is
## thick, and the head has to go all the way through it, up and down again, to
## swim (short movements of the neck do nothing); it fills up behind the head,
## and its chevrons show which way to go next. Coming out above it is a
## superman, which sets off a burst of rings and sparkles; the jump line
## above it (the head above it: a leap) turns gold. A ring round the head fills
## as she swims harder. Each half carries its
## dolphin's name on a tag; a half nobody lies in shows a lying figure,
## bobbing, and asks them to lie down there.
## Without a camera, keycaps show each player's keys.
##
## The Hud places it (PanelPlace) and calls `refresh` every frame.

const RADIUS := 22.0
## The chevrons run through the swim band and this far before it (pixels).
const CHEVRONS := 26.0
## How quickly "seen" and "up" fade in and out (per second).
const FADE := 6.0
## A burst lasts this long (seconds).
const BURST := 0.8
const AQUA := Color(0.7, 0.95, 1.0)
## Half the width of the dolphins at the ends of the swim and jump lines.
const ICON := 17.0
const DARK := Color(0.02, 0.07, 0.12)

## How many swim (1 or 2), their names and colours.
var count := 1
var names: Array[String] = ["Mira", "Niko"]
var colours: Array[Color] = [Color(0.98, 0.62, 0.3), Color(0.45, 0.82, 0.62)]

var _screen := ColorRect.new()
var _material := ShaderMaterial.new()
var _glow := Control.new()
var _ink := Control.new()
var _font: Font = ThemeDB.fallback_font
var _service: Node = null
var _controls: Array[SwimControls] = []
var _running := false
var _status := ""
var _frame := Vector2(640, 480)
## Per player: seen, up (the head out above the swim band) and high (above the
## jump line), smoothed; up last frame; how high each hand's fin stands.
var _seen := Vector2.ZERO
var _up := Vector2.ZERO
var _high := Vector2.ZERO
var _was_up: Array[bool] = [false, false]
var _fins: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## The bursts of a superman: {"player", "at", "age"}.
## How hard each player swims (0 to 1, smoothed): the ring round the head.
var _effort := Vector2.ZERO
var _bursts: Array[Dictionary] = []
var _time := 0.0


func _init() -> void:
    size = PanelPlace.SIZE
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _material.shader = preload("res://scenes/sea/view/camera_panel.gdshader")
    _material.set_shader_parameter("size", size)
    _material.set_shader_parameter("radius", RADIUS)
    _screen.material = _material
    _screen.size = size
    _screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_screen)
    # The glow is added onto the picture: light, never a dark smear.
    var add := CanvasItemMaterial.new()
    add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    for layer: Control in [_glow, _ink]:
        layer.size = size
        layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(layer)
    _glow.material = add
    _glow.draw.connect(_draw_glow)
    _ink.draw.connect(_draw_ink)


## Show it larger than in the game (dev/vision/try_controls.gd).
func enlarge(to: Vector2) -> void:
    size = to
    _material.set_shader_parameter("size", to)
    for layer: Control in [_screen, _glow, _ink]:
        layer.size = to


## Take the state of this frame: the vision (or null), each swimmer's controls.
func refresh(dt: float, service: Node, controls: Array[SwimControls]) -> void:
    _time += dt
    _service = service
    _controls = controls
    count = clampi(controls.size(), 1, 2)
    _running = not controls.is_empty() and controls[0].vision_running()
    if _running:
        _frame = service.call("GetPictureSize")
        _material.set_shader_parameter("camera", service.call("GetCameraTexture"))
    elif service != null:
        # (The vision's messages are translated here: VisionService.SetStatus.)
        _status = tr(str(service.call("GetStatusMessage")))
    else:
        _status = tr("No camera.")
    var fade := 1.0 - exp(-dt * FADE)
    for k in 2:
        var seen := 0.0
        var up := false
        var high := false
        if k < count and _running and controls[k].sees_player():
            seen = 1.0
            up = bool(service.call("IsUp", k))
            high = bool(service.call("IsHigh", k))
        _seen[k] = lerpf(_seen[k], seen, fade)
        _up[k] = lerpf(_up[k], 1.0 if up else 0.0, fade)
        _high[k] = lerpf(_high[k], 1.0 if high else 0.0, fade)
        if up and not _was_up[k]:
            _bursts.append({"player": k, "at": _burst_at(k), "age": 0.0})
        _was_up[k] = up
        _effort[k] = lerpf(_effort[k], float(service.call("GetEffort", k)) * seen, fade)
        var bank := float(service.call("GetBank", k)) if seen > 0.0 else 0.0
        _fins[k] = _fins[k].lerp(
            Vector2(1.0 if bank > 0.0 else 0.0, 1.0 if bank < 0.0 else 0.0), fade
        )
    for burst in _bursts:
        burst["age"] = float(burst["age"]) + dt
    _bursts = _bursts.filter(func(b: Dictionary) -> bool: return float(b["age"]) < BURST)
    _material.set_shader_parameter("has_camera", _running)
    _material.set_shader_parameter("frame", _frame)
    _material.set_shader_parameter("players", count)
    _material.set_shader_parameter("colour_a", colours[0])
    _material.set_shader_parameter("colour_b", colours[1])
    _material.set_shader_parameter("seen", _seen if _running else Vector2.ONE)
    _material.set_shader_parameter("up", _up)
    _glow.queue_redraw()
    _ink.queue_redraw()


func _draw() -> void:
    # A soft shadow under the panel.
    var box := StyleBoxFlat.new()
    box.bg_color = Color(DARK, 0.6)
    box.set_corner_radius_all(int(RADIUS))
    box.shadow_color = Color(0, 0, 0, 0.45)
    box.shadow_size = 18
    box.shadow_offset = Vector2(0, 6)
    draw_style_box(box, Rect2(Vector2.ZERO, size))


## The part of the panel of `player`: the whole, or their half.
func part(player: int) -> Rect2:
    if count < 2:
        return Rect2(Vector2.ZERO, size)
    var half := size.x * 0.5
    return Rect2(Vector2(half * player, 0.0), Vector2(half, size.y))


func _colour(player: int) -> Color:
    return AQUA if count < 2 else colours[player]


## A normalized, mirrored camera position on the panel, as the cropped picture shows it.
func to_panel(position: Vector2) -> Vector2:
    var scale := maxf(size.x / _frame.x, size.y / _frame.y)
    var crop := (_frame - size / scale) * 0.5
    return (position * _frame - crop) * scale


## The head and the hands of `player` on the panel: {"head", "left", "right"}
## as Rect2, each only if the vision sees it.
func _boxes(player: int) -> Dictionary:
    var result := {}
    if not _running or _seen[player] < 0.05:
        return result
    var boxes: Dictionary = _service.call("GetBoxes", player)
    var clip := part(player)
    for key: String in boxes:
        var box: Rect2 = boxes[key]
        var from := to_panel(box.position).clamp(clip.position, clip.end)
        var to := to_panel(box.end).clamp(clip.position, clip.end)
        result[key] = Rect2(from, to - from)
    return result


## Where a superman's burst starts: the head, or the middle of the half.
func _burst_at(player: int) -> Vector2:
    var boxes := _boxes(player)
    return (boxes["head"] as Rect2).get_center() if "head" in boxes else part(player).get_center()


## The head's ring: half the head box's height, 12 to 70 px.
func _head_radius(head: Rect2) -> float:
    return clampf(head.size.y * 0.5, 12.0, 70.0)


## A hand's pearl: half the hand box, 6 to 16 px.
func _hand_radius(hand: Rect2) -> float:
    return clampf(maxf(hand.size.x, hand.size.y) * 0.35, 6.0, 16.0)


# --- The glow (added onto the picture) ---------------------------------------------------


func _draw_glow() -> void:
    for k in count:
        var boxes := _boxes(k)
        if boxes.is_empty():
            continue
        var colour := _colour(k)
        var alpha := _seen[k]
        # The arms: from the head to each hand, soft strokes in three passes.
        if "head" in boxes:
            var head: Rect2 = boxes["head"]
            for side: String in ["left", "right"]:
                if side in boxes:
                    var hand := (boxes[side] as Rect2).get_center()
                    for pass_of: Vector2 in [Vector2(22, 0.08), Vector2(12, 0.16), Vector2(6, 0.3)]:
                        _glow.draw_line(
                            head.get_center(),
                            hand,
                            Color(colour, pass_of.y * alpha),
                            pass_of.x,
                            true
                        )
            # A halo round the head, brighter in a superman.
            for ring in 3:
                _glow.draw_circle(
                    head.get_center(),
                    _head_radius(head) + 6.0 + ring * 7.0,
                    Color(colour, (0.05 + 0.08 * _up[k]) * alpha)
                )
        for side in 2:
            var key := "left" if side == 0 else "right"
            if key in boxes:
                var hand: Rect2 = boxes[key]
                _glow.draw_circle(
                    hand.get_center(), _hand_radius(hand) + 8.0, Color(colour, 0.25 * alpha)
                )
                if _fins[k][side] > 0.05:
                    _glow.draw_circle(
                        hand.get_center() + Vector2(0, -16),
                        30.0,
                        Color(Hud.GOLD, 0.25 * _fins[k][side])
                    )
    for burst in _bursts:
        var age := float(burst["age"]) / BURST
        var colour := _colour(int(burst["player"]))
        var at: Vector2 = burst["at"]
        var fade := 1.0 - age
        _glow.draw_arc(at, 20.0 + age * 90.0, 0.0, TAU, 48, Color(colour, 0.6 * fade), 6.0, true)
        _glow.draw_arc(
            at, 10.0 + age * 60.0, 0.0, TAU, 40, Color(Color.WHITE, 0.4 * fade), 3.0, true
        )
        for spark in 10:
            var direction := Vector2.from_angle(spark * TAU / 10.0 + float(burst["player"]))
            var tip := at + direction * (24.0 + age * 110.0)
            _glow.draw_circle(tip, 4.0 * fade + 1.0, Color(Hud.GOLD, fade))


# --- The crisp layer --------------------------------------------------------------------


func _draw_ink() -> void:
    if not _running:
        _draw_keys()
    else:
        for k in count:
            if _seen[k] < 0.5:
                _draw_lie_down(k)
            _draw_lines(k)
            _draw_body(k)
    if count > 1:
        for k in 2:
            _draw_tag(k)


## The swim band and the jump line for the head (VisionService.GetHeadLines, the
## very thresholds of the controls). The band: the head has to come out above
## it, then below it, and so on; the part it has gone through on this way is
## filled (green on the way up, blue on the way down), and the chevrons show the
## way. The jump line is higher: the head above it is a leap (gold while high).
## Both show (fainter) before the player is seen, too: she moves, or tilts the
## screen, so that her resting head is below the band. Each has a dolphin at
## both ends, swimming or leaping, and its word.
func _draw_lines(player: int) -> void:
    var lines: Vector3 = _service.call("GetHeadLines", player)
    var clip := part(player)
    var top := to_panel(Vector2(0.5, lines.x)).y
    var bottom := to_panel(Vector2(0.5, lines.y)).y
    var jump := to_panel(Vector2(0.5, lines.z)).y
    var alpha := lerpf(0.45, 1.0, _seen[player])
    # Which way the head has to go now.
    var down := _was_up[player]
    var colour := AQUA if down else Hud.GOLD
    var filled := AQUA if down else Color(0.45, 1.0, 0.55)
    var from := clip.position.x + 4.0
    var width := clip.size.x - 8.0
    _ink.draw_rect(Rect2(from, top, width, bottom - top), Color(colour, 0.2 * alpha))
    var head := float(_service.call("GetHeadY", player))
    if _seen[player] > 0.5 and not is_nan(head):
        var at := clampf(to_panel(Vector2(0.5, head)).y, top, bottom)
        var gone := (
            Rect2(from, top, width, at - top) if down else Rect2(from, at, width, bottom - at)
        )
        if gone.size.y > 0.5:
            _ink.draw_rect(gone, Color(filled, 0.4 * alpha))
    # The edge to come out over is bright, the other one thin.
    for edge: float in [top, bottom]:
        var goal := (edge == bottom) == down
        _ink.draw_line(
            Vector2(from, edge),
            Vector2(from + width, edge),
            Color(colour, (1.0 if goal else 0.45) * alpha),
            5.0 if goal else 2.0,
            true
        )
    # TRANSLATORS: a word beside a line over the camera picture, with a swimming
    # dolphin: lifting the head above the line makes the dolphin swim (keep it short)
    var word := tr("Swim")
    var middle_y := (top + bottom) * 0.5
    var bob := sin(_time * 2.0) * 2.0
    for right: bool in [false, true]:
        var x := clip.end.x - ICON - 8.0 if right else clip.position.x + ICON + 8.0
        _draw_dolphin(Vector2(x, middle_y + bob), false, right, colour, alpha, false)
    _write(
        Vector2(clip.position.x + ICON * 2.0 + 16.0, middle_y + 7.0),
        word,
        20,
        Color(colour.lerp(Color.WHITE, 0.4), alpha)
    )
    var jump_colour := AQUA.lerp(Hud.GOLD, _high[player])
    # TRANSLATORS: a word beside a higher line over the camera picture, with a
    # leaping dolphin: lifting the head above it makes the dolphin jump out of
    # the water (keep it short)
    _draw_line_of(clip, jump, jump_colour, alpha, _high[player] > 0.5, true, tr("Jump"))
    # Chevrons running through the band the way the head has to go, right of
    # the middle, where the face does not hide them.
    var x := clip.position.x + clip.size.x * 0.76
    var way := 1.0 if down else -1.0
    var start := top - CHEVRONS if down else bottom + CHEVRONS
    var run := bottom - top + CHEVRONS
    for k in 3:
        var phase := fmod(_time * 0.6 + k / 3.0, 1.0)
        var y := start + way * run * phase
        _ink.draw_polyline(
            PackedVector2Array(
                [
                    Vector2(x - 14.0, y - way * 10.0),
                    Vector2(x, y),
                    Vector2(x + 14.0, y - way * 10.0)
                ]
            ),
            Color(colour.lerp(Color.WHITE, 0.3), sin(phase * PI) * alpha),
            5.0,
            true
        )


## One line across the half at `y`: solid when reached, else dashes marching
## along; a dolphin at both ends (leaping on the jump line), the word beside
## the left one. Nothing if the line is out of the picture.
func _draw_line_of(
    clip: Rect2, y: float, colour: Color, alpha: float, reached: bool, leap: bool, word: String
) -> void:
    if y < clip.position.y + ICON or y > clip.end.y - 4.0:
        return
    var from := clip.position.x + ICON * 2.0 + 6.0
    var to := clip.end.x - ICON * 2.0 - 6.0
    if reached:
        _ink.draw_line(Vector2(from, y), Vector2(to, y), Color(colour, alpha), 5.0, true)
    else:
        var shift := fmod(_time * 40.0, 24.0)
        var x := from - 24.0 + shift
        while x < to:
            var a := maxf(x, from)
            var b := minf(x + 14.0, to)
            if b > a:
                _ink.draw_line(Vector2(a, y), Vector2(b, y), Color(colour, alpha), 4.0, true)
            x += 24.0
    var bob := sin(_time * (5.0 if reached else 2.0)) * 2.0
    _draw_dolphin(
        Vector2(clip.position.x + ICON + 4.0, y + bob), leap, false, colour, alpha, reached
    )
    _draw_dolphin(Vector2(clip.end.x - ICON - 4.0, y + bob), leap, true, colour, alpha, reached)
    _write(Vector2(from + 2.0, y - 9.0), word, 20, Color(colour.lerp(Color.WHITE, 0.4), alpha))


## A small dolphin icon centred on `at`, ICON wide: swimming level, or
## leaping in an arch; facing right, or left with `flip`; a white glint when
## the line is reached.
func _draw_dolphin(
    at: Vector2, leap: bool, flip: bool, colour: Color, alpha: float, reached: bool
) -> void:
    var length := ICON * 2.0
    var facing := -1.0 if flip else 1.0
    var spine := PackedVector2Array()
    var steps := 12
    for k in steps + 1:
        var t := float(k) / steps
        var p := Vector2((0.5 - t) * length, 0.0)
        if leap:
            # An arch: the nose up front, the tail low behind.
            var angle := lerpf(-0.15 * PI, 1.15 * PI, t)
            p = Vector2(cos(angle) * length * 0.42, -sin(angle) * length * 0.32 + length * 0.12)
        else:
            p.y = sin(t * PI * 1.2) * length * 0.04
        spine.append(at + Vector2(p.x * facing, p.y))
    var upper := PackedVector2Array()
    var lower := PackedVector2Array()
    for k in spine.size():
        var t := float(k) / steps
        var along := (spine[mini(k + 1, steps)] - spine[maxi(k - 1, 0)]).normalized()
        var normal := Vector2(along.y, -along.x) * facing
        var width := length * 0.13 * sin(PI * pow(t, 0.6)) + 0.6
        upper.append(spine[k] + normal * width)
        lower.append(spine[k] - normal * width)
    var outline := upper.duplicate()
    lower.reverse()
    outline.append_array(lower)
    var body := Color(colour.lerp(Color.WHITE, 0.25), alpha)
    var edge := Color(DARK, 0.7 * alpha)
    # The dorsal fin on the back, the flukes at the tail.
    var back := steps * 4 / 10
    var along_back := (spine[back + 1] - spine[back - 1]).normalized()
    var up_back := Vector2(along_back.y, -along_back.x) * facing
    var fin := PackedVector2Array(
        [
            upper[back] - along_back * length * 0.08,
            upper[back] + up_back * length * 0.16 + along_back * length * 0.06,
            upper[back] + along_back * length * 0.1,
        ]
    )
    var tail := spine[steps]
    var along_tail := (spine[steps] - spine[steps - 1]).normalized()
    var side := Vector2(along_tail.y, -along_tail.x)
    var flukes := PackedVector2Array(
        [
            tail - along_tail * 2.0,
            tail + along_tail * length * 0.1 + side * length * 0.12,
            tail + along_tail * length * 0.04,
            tail + along_tail * length * 0.1 - side * length * 0.12,
        ]
    )
    for shape: PackedVector2Array in [fin, flukes, outline]:
        var closed := shape.duplicate()
        closed.append(shape[0])
        _ink.draw_polyline(closed, edge, 4.0, true)
    for shape: PackedVector2Array in [fin, flukes, outline]:
        _ink.draw_colored_polygon(shape, body)
    # The eye, and a glint when reached.
    var eye := spine[2] + (upper[2] - spine[2]) * 0.3
    _ink.draw_circle(eye, 1.6, Color(DARK, alpha))
    if reached:
        _ink.draw_circle(spine[steps / 2] + Vector2(0, -4), 2.0, Color(1, 1, 1, 0.9 * alpha))


## The crisp head and hands over their glow: the head as a ring in the
## player's colour, the arms as light strokes, the hands as white pearls
## ringed in the player's colour, with a fin on each hand (gold and larger on
## the higher one, which banks).
func _draw_body(player: int) -> void:
    var boxes := _boxes(player)
    if boxes.is_empty():
        return
    var colour := _colour(player)
    var core := colour.lerp(Color.WHITE, 0.55)
    var alpha := _seen[player]
    if "head" in boxes:
        var head: Rect2 = boxes["head"]
        var radius := _head_radius(head)
        for key: String in ["left", "right"]:
            if key in boxes:
                var hand := (boxes[key] as Rect2).get_center()
                var towards := (hand - head.get_center()).normalized()
                _ink.draw_line(
                    head.get_center() + towards * radius, hand, Color(core, alpha), 3.0, true
                )
        _ink.draw_arc(head.get_center(), radius, 0.0, TAU, 40, Color(colour, alpha), 4.0, true)
        _ink.draw_arc(
            head.get_center(), radius - 3.0, 0.0, TAU, 40, Color(core, 0.6 * alpha), 1.5, true
        )
        # How hard she swims: a gold ring filling from the top.
        if _effort[player] > 0.02:
            _ink.draw_arc(
                head.get_center(),
                radius + 7.0,
                -PI * 0.5,
                -PI * 0.5 + TAU * _effort[player],
                48,
                Color(Hud.GOLD, alpha),
                7.0,
                true
            )
    for side in 2:
        var key := "left" if side == 0 else "right"
        if key in boxes:
            var hand: Rect2 = boxes[key]
            var radius := _hand_radius(hand)
            _ink.draw_circle(hand.get_center(), radius, Color(colour, alpha))
            _ink.draw_circle(hand.get_center(), radius * 0.5, Color(1, 1, 1, alpha))
            _draw_fin(
                hand.get_center() + Vector2(0, -radius),
                _fins[player][side],
                side == 0,
                colour,
                alpha
            )


## A dolphin's dorsal fin standing on `at`: swept back, shaded from its root
## to its tip; it grows and turns gold as `high` goes from 0 to 1.
func _draw_fin(at: Vector2, high: float, left: bool, colour: Color, alpha: float) -> void:
    var scale := 0.8 + 0.45 * high
    var sweep := -1.0 if left else 1.0
    var outline := PackedVector2Array()
    var shades := PackedColorArray()
    var root := Color(0.32, 0.4, 0.5).lerp(Hud.GOLD.darkened(0.25), high)
    var tip := Color(0.7, 0.78, 0.86).lerp(Hud.GOLD.lightened(0.35), high)
    # The leading edge curves up and back to the tip, the trailing edge comes back in.
    for k in 9:
        var t := k / 8.0
        var p := Vector2(lerpf(-16.0, 10.0, t * t), -34.0 * sin(t * PI * 0.5))
        outline.append(at + Vector2(p.x * sweep, p.y) * scale)
        shades.append(Color(root.lerp(tip, t), alpha))
    for k in 6:
        var t := k / 5.0
        var p := Vector2(lerpf(10.0, 16.0, t) - 7.0 * sin(t * PI), lerpf(-34.0, 0.0, t))
        outline.append(at + Vector2(p.x * sweep, p.y) * scale)
        shades.append(Color(tip.lerp(root, t), alpha))
    _ink.draw_polygon(outline, shades)
    var edge := outline.duplicate()
    edge.append(outline[0])
    _ink.draw_polyline(edge, Color(colour.lerp(Color.WHITE, 0.5), alpha), 2.0, true)


## A half nobody lies in: a lying figure, bobbing as it lifts its chest, and
## the words, fading in and out.
func _draw_lie_down(player: int) -> void:
    var clip := part(player)
    var middle := clip.get_center() + Vector2(0, -24)
    var colour := _colour(player)
    var gone := 1.0 - _seen[player]
    var lift := (sin(_time * 2.4) * 0.5 + 0.5) * 12.0
    var ink := Color(colour.lerp(Color.WHITE, 0.45), 0.95 * gone)
    # The mat, in the player's colour, seen a little from above.
    var mat := PackedVector2Array(
        [
            middle + Vector2(-86, 22),
            middle + Vector2(86, 22),
            middle + Vector2(70, 40),
            middle + Vector2(-102, 40),
        ]
    )
    _ink.draw_colored_polygon(mat, Color(colour, 0.45 * gone))
    var mat_edge := mat.duplicate()
    mat_edge.append(mat[0])
    _ink.draw_polyline(mat_edge, Color(colour.lerp(Color.WHITE, 0.3), 0.8 * gone), 2.0, true)
    # The child, lying on the tummy, lifting chest and arms: a superman.
    var floor_y := middle.y + 28.0
    var hips := Vector2(middle.x + 14, floor_y - 6)
    var feet := Vector2(middle.x + 72, floor_y - 4 - lift * 0.3)
    var chest := Vector2(middle.x - 28, floor_y - 10 - lift)
    var hands := chest + Vector2(-44, -6 - lift * 0.8)
    _ink.draw_line(hips, feet, ink, 8.0, true)
    _ink.draw_line(chest, hips, ink, 11.0, true)
    _ink.draw_line(chest + Vector2(-4, -2), hands, ink, 6.0, true)
    _ink.draw_circle(chest + Vector2(-14, -18 - lift * 0.4), 11.0, ink)
    var words := (
        tr("Lie down in front of the camera.")
        if count < 2
        else Grammar.format(tr("{name}: lie down here."), {"name": names[player]})
    )
    var pulse := 0.6 + 0.4 * sin(_time * 2.4)
    _write(
        Vector2(clip.position.x, middle.y + 74.0),
        words,
        22,
        Color(Hud.GOLD, pulse * (1.0 - _seen[player])),
        clip.size.x,
        HORIZONTAL_ALIGNMENT_CENTER
    )


## The name of a half's dolphin on a tag: left in the left half, right in the right.
func _draw_tag(player: int) -> void:
    var clip := part(player)
    var colour := colours[player]
    var width := _font.get_string_size(names[player], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
    var tag_size := Vector2(width + 50.0, 36.0)
    var x := clip.position.x + 12.0 if player == 0 else clip.end.x - 12.0 - tag_size.x
    var tag := Rect2(Vector2(x, 12.0), tag_size)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(DARK, 0.72)
    box.set_corner_radius_all(18)
    box.border_color = Color(colour, 0.9)
    box.set_border_width_all(2)
    box.shadow_color = Color(colour, 0.35 + 0.4 * _up[player])
    box.shadow_size = 6 + int(8.0 * _up[player])
    _ink.draw_style_box(box, tag)
    var dot := tag.position + Vector2(19.0, 18.0)
    _ink.draw_circle(dot, 8.0, colour)
    _ink.draw_circle(dot + Vector2(-2.5, -2.5), 2.5, Color(1, 1, 1, 0.8))
    _write(tag.position + Vector2(34.0, 26.0), names[player], 22, Color.WHITE)


## Without a camera: each player's keys as keycaps, and the camera's word below.
func _draw_keys() -> void:
    for k in count:
        var clip := part(k)
        var keys: Array = (
            [[tr("Space", "the key")], ["←", "→"]]
            if count < 2
            else ([["W"], ["A", "D"]] if k == 0 else [["↑"], ["←", "→"]])
        )
        # TRANSLATORS: beside the keys: a superman (the player lies on the belly
        # and lifts the chest and the head: the dolphin's stroke), and to bank (to tilt and turn)
        var words := [tr("a superman"), tr("bank")]
        var y := clip.position.y + (90.0 if count > 1 else 70.0)
        for row in 2:
            var x := clip.position.x + 24.0
            for key: String in keys[row]:
                x += _keycap(Vector2(x, y), key, _colour(k)) + 8.0
            _write(Vector2(x + 6.0, y + 34.0), words[row], 24, Color.WHITE)
            y += 72.0
    var caption := Rect2(0.0, size.y - 46.0, size.x, 46.0)
    var box := StyleBoxFlat.new()
    box.bg_color = Color(DARK, 0.85)
    box.corner_radius_bottom_left = int(RADIUS)
    box.corner_radius_bottom_right = int(RADIUS)
    _ink.draw_style_box(box, caption)
    _write(caption.position + Vector2(18.0, 31.0), _status, 20, Color(1, 1, 1, 0.9), size.x - 36.0)


## A keycap with its key on it; returns its width.
func _keycap(at: Vector2, key: String, colour: Color) -> float:
    var width := maxf(52.0, _font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 28.0)
    var cap := Rect2(at, Vector2(width, 50.0))
    var box := StyleBoxFlat.new()
    box.bg_color = Color(0.95, 0.95, 0.9)
    box.set_corner_radius_all(10)
    box.border_color = colour.darkened(0.2)
    box.border_width_bottom = 6
    box.set_border_width(SIDE_LEFT, 1)
    box.set_border_width(SIDE_RIGHT, 1)
    box.set_border_width(SIDE_TOP, 1)
    box.shadow_color = Color(colour, 0.5)
    box.shadow_size = 6
    _ink.draw_style_box(box, cap)
    _ink.draw_string(
        _font, cap.position + Vector2(0, 34), key, HORIZONTAL_ALIGNMENT_CENTER, width, 26, DARK
    )
    return width


func _write(
    at: Vector2,
    text: String,
    font_size: int,
    colour: Color,
    width: float = -1.0,
    align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
    text = Languages.directed(text)
    _ink.draw_string_outline(
        _font, at, text, align, width, font_size, 6, Color(0, 0, 0, 0.55 * colour.a)
    )
    _ink.draw_string(_font, at, text, align, width, font_size, colour)
