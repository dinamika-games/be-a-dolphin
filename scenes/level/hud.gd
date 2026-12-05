class_name Hud
extends Node2D

## What the player sees over the sea (DESIGN.md, section 10): the speed bar
## with its three dolphins, the goal, the lines of the friends, the cards of
## the briefing and the arrival, and the camera panel with the player in it.
## Everything stays at the top, away from Mira, and the lower corners stay
## free (the guidelines 10).

const PANEL := Rect2(1920.0 - 512.0 - 24.0, 24.0, 512.0, 384.0)
const SPEED_BAR := Rect2(40.0, 60.0, 520.0, 34.0)
const CARD := Rect2(560.0, 110.0, 800.0, 330.0)
const INK := Color(0.05, 0.12, 0.2)
const PAPER := Color(0.97, 0.95, 0.88, 0.94)
const GOLD := Color(0.95, 0.75, 0.2)
## The keypoints, by index (COCO).
const LEFT_SHOULDER := 5
const RIGHT_SHOULDER := 6
const LEFT_ELBOW := 7
const RIGHT_ELBOW := 8
const BONES := [[5, 6], [5, 7], [6, 8], [7, 9], [8, 10], [0, 1], [0, 2], [1, 3], [2, 4]]

var level: Level = null

var _picture: TextureRect = null
var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
    _picture = TextureRect.new()
    _picture.position = PANEL.position
    _picture.size = PANEL.size
    _picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    _picture.flip_h = true
    _picture.modulate = Color(1, 1, 1, 0.85)
    _picture.clip_contents = true
    get_parent().add_child.call_deferred(_picture)
    get_parent().move_child.call_deferred(_picture, 0)


func _process(_delta: float) -> void:
    if level != null and level.controls != null and level.controls.vision_running():
        var service := get_node("/root/Vision/Service")
        _picture.texture = service.call("GetCameraTexture")
        _picture.visible = true
    elif _picture != null:
        _picture.visible = false
    queue_redraw()


func _draw() -> void:
    if level == null:
        return
    _draw_speed_bar()
    _draw_goal()
    _draw_panel()
    if level.line_left > 0.0:
        _draw_line_of_friend()
    match level.phase:
        Level.Phase.BRIEFING:
            _draw_card(
                tr(str(level.data.get("title", ""))), _translated(level.data.get("briefing", [])), 0
            )
        Level.Phase.ARRIVED:
            _draw_card(
                tr(str(level.data.get("title", ""))),
                _translated(level.data.get("arrival", [])),
                level.stars
            )


func _translated(lines: Variant) -> PackedStringArray:
    var result := PackedStringArray()
    for line: Variant in lines:
        result.append(tr(str(line)))
    return result


func _text(at: Vector2, text: String, size: int, colour: Color, width: float = -1.0) -> void:
    draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, size, colour)


func _draw_speed_bar() -> void:
    var swimmer := level.swimmer
    var r := SPEED_BAR
    draw_rect(r.grow(6.0), Color(0, 0, 0, 0.35))
    draw_rect(r, Color(1, 1, 1, 0.25))
    draw_rect(
        Rect2(r.position, Vector2(r.size.x * swimmer.speed, r.size.y)), Color(0.55, 0.9, 1.0, 0.95)
    )
    draw_line(
        Vector2(r.position.x + r.size.x * swimmer.boost, r.position.y - 4.0),
        Vector2(r.position.x + r.size.x * swimmer.boost, r.end.y + 4.0),
        GOLD,
        3.0
    )
    # Three dolphins along it: cruising, swift, porpoising; the one reached is bright.
    for k in 3:
        var thresholds: Array[float] = [0.05, 0.6, 0.9]
        var reached: bool = swimmer.speed >= thresholds[k]
        var at := Vector2(r.position.x + r.size.x * (k + 0.5) / 3.0, r.position.y - 26.0)
        var colour := Mira.GREY if reached else Color(0.5, 0.55, 0.6, 0.45)
        draw_set_transform(at, PI * 0.5, Vector2.ONE)
        Mira.draw_body(self, Vector2.ZERO, 7.0 + 2.0 * k, 0.0, 0.0, colour, 1.0 if reached else 0.5)
        draw_set_transform(Vector2.ZERO)


func _draw_goal() -> void:
    # The way to the goal: Mira's dot travels along the line to Nona.
    var left := Vector2(700.0, 50.0)
    var right := Vector2(1220.0, 50.0)
    draw_line(left, right, Color(1, 1, 1, 0.7), 4.0)
    var u := clampf(
        (level.swimmer.z - Level.START) / maxf(1.0, level.track.length - 15.0 - Level.START),
        0.0,
        1.0
    )
    draw_circle(right, 12.0, Color(0.55, 0.6, 0.66))
    draw_circle(left.lerp(right, u), 10.0, Mira.GREY)
    draw_arc(left.lerp(right, u), 10.0, 0.0, TAU, 16, Color.WHITE, 2.0)
    _text(right + Vector2(20.0, 8.0), tr("Nona"), 24, Color.WHITE)
    # The sardines caught.
    if level.sardines_total > 0:
        var at := Vector2(700.0, 92.0)
        draw_line(at, at + Vector2(26.0, 0.0), Color(0.85, 0.9, 0.95), 6.0)
        _text(
            at + Vector2(36.0, 9.0),
            tr("{eaten} of {total}").format(
                {"eaten": level.sardines_eaten, "total": level.sardines_total}
            ),
            24,
            Color.WHITE
        )


func _draw_line_of_friend() -> void:
    var r := Rect2(560.0, 120.0, 800.0, 96.0)
    if level.phase != Level.Phase.SWIM:
        return
    draw_rect(r, PAPER)
    draw_rect(r, INK, false, 3.0)
    _text(r.position + Vector2(20.0, 36.0), level.line_who, 26, Color(0.2, 0.35, 0.55))
    _text(r.position + Vector2(20.0, 74.0), level.line_text, 28, INK, r.size.x - 40.0)


func _draw_card(title: String, lines: PackedStringArray, stars: int) -> void:
    var r := CARD
    draw_rect(r, PAPER)
    draw_rect(r, INK, false, 4.0)
    _text(r.position + Vector2(30.0, 52.0), title, 40, INK)
    var y := r.position.y + 104.0
    for line in lines:
        draw_multiline_string(
            _font,
            Vector2(r.position.x + 30.0, y),
            line,
            HORIZONTAL_ALIGNMENT_LEFT,
            r.size.x - 60.0,
            28,
            3,
            INK
        )
        y += (
            38.0
            * (
                1
                + int(
                    (
                        _font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
                        / (r.size.x - 60.0)
                    )
                )
            )
        )
    if stars > 0:
        for k in 3:
            _draw_star(
                Vector2(r.position.x + r.size.x - 200.0 + k * 60.0, r.position.y + 40.0),
                24.0,
                k < stars
            )
    var settle := Level.SETTLE * (2.0 if level.phase == Level.Phase.ARRIVED else 1.0)
    if level.phase_time > settle:
        _text(
            Vector2(r.position.x + 30.0, r.end.y - 24.0),
            tr("Do a superman to go on (or press Space)."),
            26,
            Color(0.2, 0.35, 0.55)
        )


func _draw_star(at: Vector2, radius: float, lit: bool) -> void:
    var points := PackedVector2Array()
    for k in 10:
        var a := -PI * 0.5 + k * TAU / 10.0
        points.append(at + Vector2(cos(a), sin(a)) * (radius if k % 2 == 0 else radius * 0.45))
    draw_colored_polygon(points, GOLD if lit else Color(0.6, 0.6, 0.6, 0.5))


## Map a normalized, mirrored camera position onto the panel, as the cover-cropped picture shows it.
func _to_panel(position: Vector2, frame: Vector2) -> Vector2:
    var pixel := position * frame
    var scale := maxf(PANEL.size.x / frame.x, PANEL.size.y / frame.y)
    var visible_size := PANEL.size / scale
    var crop := (frame - visible_size) * 0.5
    return (PANEL.position + (pixel - crop) * scale).clamp(PANEL.position, PANEL.end)


func _draw_panel() -> void:
    draw_rect(PANEL.grow(4.0), Color(0, 0, 0, 0.5), false, 8.0)
    var controls := level.controls
    if not controls.vision_running():
        draw_rect(PANEL, Color(0.05, 0.1, 0.15, 0.7))
        var service := get_node_or_null("/root/Vision/Service")
        var status := tr("No camera.") if service == null else str(service.call("GetStatusMessage"))
        _text(PANEL.position + Vector2(20.0, 50.0), status, 22, Color.WHITE, PANEL.size.x - 40.0)
        _text(PANEL.position + Vector2(20.0, 110.0), tr("Space: a superman"), 26, Color.WHITE)
        _text(PANEL.position + Vector2(20.0, 150.0), tr("Left and Right: bank"), 26, Color.WHITE)
        return
    var service := get_node("/root/Vision/Service")
    var frame: Vector2 = service.call("GetPictureSize")
    if not controls.sees_player():
        _text(
            PANEL.position + Vector2(20.0, PANEL.size.y - 24.0),
            tr("Lie down in front of the camera."),
            26,
            GOLD
        )
        return
    # The lines: where the shoulder rests, and where to lift it for a superman.
    var lines: Vector2 = service.call("GetLiftLines", 0)
    if not is_nan(lines.x):
        var rest := _to_panel(Vector2(0.5, lines.x), frame).y
        var line := _to_panel(Vector2(0.5, lines.y), frame).y
        draw_line(
            Vector2(PANEL.position.x, rest), Vector2(PANEL.end.x, rest), Color(1, 1, 1, 0.4), 2.0
        )
        var up := bool(service.call("IsUp", 0))
        draw_line(
            Vector2(PANEL.position.x, line),
            Vector2(PANEL.end.x, line),
            Color(0.4, 1.0, 0.5) if up else GOLD,
            4.0
        )
    var points: PackedVector2Array = service.call("GetKeypoints", 0)
    if points.size() < 17:
        return
    var scores: PackedFloat32Array = service.call("GetKeypointScores", 0)
    for bone: Array in BONES:
        var a := int(bone[0])
        var b := int(bone[1])
        if scores[a] >= 0.3 and scores[b] >= 0.3:
            draw_line(
                _to_panel(points[a], frame), _to_panel(points[b], frame), Color(1, 1, 1, 0.8), 3.0
            )
    # A fin on each elbow, so the player sees which elbow is up.
    var bank := float(service.call("GetBank", 0))
    for index: int in [LEFT_ELBOW, RIGHT_ELBOW]:
        if scores[index] < 0.3:
            continue
        var p := _to_panel(points[index], frame)
        var high: bool = (
            (bank > 0.0 and index == LEFT_ELBOW) or (bank < 0.0 and index == RIGHT_ELBOW)
        )
        var fin := PackedVector2Array(
            [p + Vector2(-14, 0), p + Vector2(14, 0), p + Vector2(0, -30)]
        )
        draw_colored_polygon(fin, GOLD if high else Mira.GREY)
        draw_polyline(fin, Color.WHITE, 2.0)
