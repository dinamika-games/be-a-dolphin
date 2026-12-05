class_name Mira
extends RefCounted

## Mira drawn in code, seen from above and behind (the fallback until the
## paintings exist, the guidelines 14.1): her body points into the screen,
## her tail beats with each superman, she rolls as she banks, and she rises
## and grows when she leaps, with her shadow left on the water.

const GREY := Color(0.42, 0.5, 0.6)
const BELLY := Color(0.82, 0.86, 0.9)
const OUTLINE := Color(0.08, 0.12, 0.18)


## Draw a dolphin body at `at` (the middle of the body on the screen),
## `scale` pixels per metre (she is 2.5 m long), rolled by `bank` in [-1, 1]
## (positive: the left side up, turning right), the tail at `beat` in [-1, 1].
static func draw_body(
    canvas: CanvasItem,
    at: Vector2,
    scale: float,
    bank: float,
    beat: float,
    colour: Color,
    alpha: float
) -> void:
    var length := 2.5 * scale
    var width := 0.62 * scale * (1.0 - 0.25 * absf(bank))
    var c := colour
    c.a = alpha
    var outline := OUTLINE
    outline.a = alpha

    # The body from above: a long drop, the snout up (away from us), the tail down.
    var body := PackedVector2Array()
    for k in 21:
        var u := k / 20.0  # 0 snout, 1 tail stock
        var half := width * 0.5 * sin(PI * clampf(u * 1.15, 0.0, 1.0)) * (1.0 - 0.45 * u)
        body.append(at + Vector2(half, (u - 0.45) * length))
    for k in range(20, -1, -1):
        var u := k / 20.0
        var half := width * 0.5 * sin(PI * clampf(u * 1.15, 0.0, 1.0)) * (1.0 - 0.45 * u)
        body.append(at + Vector2(-half, (u - 0.45) * length))
    # Roll: shift the outline a little towards the low side.
    var shift := Vector2(-bank * width * 0.15, 0.0)
    for i in body.size():
        body[i] += shift * (1.0 - absf(body[i].y - at.y) / length)
    canvas.draw_colored_polygon(body, c)
    canvas.draw_polyline(body, outline, maxf(1.5, scale * 0.05))

    # The belly shows on the high side when she rolls.
    if absf(bank) > 0.1:
        var side := -signf(bank)
        var belly := BELLY
        belly.a = alpha * clampf(absf(bank), 0.0, 1.0)
        canvas.draw_line(
            at + Vector2(side * width * 0.32, -length * 0.2),
            at + Vector2(side * width * 0.25, length * 0.25),
            belly,
            maxf(2.0, scale * 0.12)
        )

    # The pectoral fins, the higher one shorter (it points up, towards us).
    for side: float in [-1.0, 1.0]:
        var lift := clampf(-bank * side, -1.0, 1.0)  # +1 when this side is high
        var root := at + Vector2(side * width * 0.4, -length * 0.08)
        var tip := root + Vector2(side * width * (0.7 - 0.3 * lift), length * 0.18)
        var fin := PackedVector2Array([root, tip, root + Vector2(0, length * 0.12)])
        canvas.draw_colored_polygon(fin, c.darkened(0.15))
        canvas.draw_polyline(fin, outline, maxf(1.0, scale * 0.035))

    # The dorsal fin, seen from above: a dark blade along the back.
    canvas.draw_line(
        at + Vector2(shift.x, -length * 0.02),
        at + Vector2(shift.x, length * 0.16),
        c.darkened(0.35),
        maxf(2.0, scale * 0.1)
    )

    # The flukes: wide when the tail is level, narrow when it beats up or down.
    var stock := at + Vector2(0, length * 0.55)
    var spread := width * (1.2 - 0.5 * absf(beat))
    var reach := length * (0.12 + 0.05 * beat)
    var flukes := PackedVector2Array(
        [
            stock,
            stock + Vector2(-spread * 0.5, reach),
            stock + Vector2(0, reach * 0.6),
            stock + Vector2(spread * 0.5, reach)
        ]
    )
    canvas.draw_colored_polygon(flukes, c.darkened(0.1))
    canvas.draw_polyline(flukes, outline, maxf(1.0, scale * 0.04))

    # The eye on each side, near the snout, and the blowhole.
    canvas.draw_circle(at + Vector2(0, -length * 0.3), maxf(1.5, scale * 0.06), outline)
