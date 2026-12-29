class_name StartStyle
extends RefCounted

## The look of the start screen (scenes/start/): a friendly theme of big,
## rounded buttons in the colours of the sea and the sand, for children who
## press them with a mouse, a finger or the keys; and the symbols drawn on
## them (the arrows, ♀ and ♂, the dice, the dorsal fins with their nicks), so
## that they look the same with any font.

const SAND := Color(0.97, 0.93, 0.8)
const INK := Color(0.05, 0.16, 0.26)
const DEEP := Color(0.03, 0.2, 0.36)
const SHALLOW := Color(0.2, 0.62, 0.76)
const CORAL := Color(0.98, 0.5, 0.38)
const GOLD := Color(0.98, 0.76, 0.18)
const FOAM := Color(1.0, 1.0, 1.0, 0.92)
## The colours of the two players (the halves of the screen, their cards).
const PLAYER_COLOURS := [Color(0.98, 0.62, 0.3), Color(0.45, 0.82, 0.62)]
const TEXT_SIZE := 34


## The theme of all the controls of the start screen.
static func theme() -> Theme:
    var result := Theme.new()
    result.default_font_size = TEXT_SIZE
    result.set_stylebox("normal", "Button", _box(Color(SAND, 0.95), 26))
    result.set_stylebox("hover", "Button", _box(Color(1.0, 0.98, 0.9), 26, GOLD))
    result.set_stylebox("pressed", "Button", _box(GOLD, 26))
    result.set_stylebox("focus", "Button", _box(Color(0, 0, 0, 0), 26, GOLD, 5))
    result.set_stylebox("disabled", "Button", _box(Color(SAND, 0.4), 26))
    for state: String in [
        "font_color", "font_hover_color", "font_pressed_color", "font_focus_color"
    ]:
        result.set_color(state, "Button", INK)
    result.set_color("font_hover_pressed_color", "Button", INK)
    result.set_stylebox("normal", "LineEdit", _box(Color(1, 1, 1, 0.95), 20, SHALLOW, 3))
    result.set_stylebox("focus", "LineEdit", _box(Color(0, 0, 0, 0), 20, GOLD, 5))
    result.set_color("font_color", "LineEdit", INK)
    result.set_color("caret_color", "LineEdit", INK)
    result.set_font_size("font_size", "LineEdit", 44)
    result.set_color("font_color", "Label", FOAM)
    result.set_color("font_outline_color", "Label", Color(DEEP, 0.8))
    result.set_constant("outline_size", "Label", 8)
    # The sliders: a thick track of sand, a big round grabber.
    var track := _box(Color(1, 1, 1, 0.35), 14)
    track.content_margin_top = 14
    track.content_margin_bottom = 14
    result.set_stylebox("slider", "HSlider", track)
    var filled := _box(Color(SAND, 0.95), 14)
    filled.content_margin_top = 14
    filled.content_margin_bottom = 14
    result.set_stylebox("grabber_area", "HSlider", filled)
    result.set_stylebox("grabber_area_highlight", "HSlider", filled)
    result.set_icon("grabber", "HSlider", _dot(46, SAND))
    result.set_icon("grabber_highlight", "HSlider", _dot(46, GOLD))
    result.set_stylebox("panel", "PanelContainer", _box(Color(DEEP, 0.72), 32))
    # The buttons with a symbol on the left and their text beside it.
    result.set_type_variation("SymbolButton", "Button")
    for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
        var box := result.get_stylebox(state, "Button").duplicate() as StyleBoxFlat
        box.content_margin_left = 96
        result.set_stylebox(state, "SymbolButton", box)
    return result


static func _box(fill: Color, radius: int, border := Color(0, 0, 0, 0), width := 0) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = fill
    box.set_corner_radius_all(radius)
    box.border_color = border
    box.set_border_width_all(width)
    box.content_margin_left = 24
    box.content_margin_right = 24
    box.content_margin_top = 12
    box.content_margin_bottom = 12
    box.anti_aliasing = true
    box.shadow_color = Color(0, 0, 0, 0.18 if fill.a > 0.5 else 0.0)
    box.shadow_size = 6
    box.shadow_offset = Vector2(0, 3)
    return box


## A round grabber with a dark rim.
static func _dot(size: int, colour: Color) -> ImageTexture:
    var image := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
    var middle := (size - 1) * 0.5
    for y in size:
        for x in size:
            var d := Vector2(x - middle, y - middle).length()
            var inside := clampf(middle - d, 0.0, 1.0)
            var rim := clampf(middle - 4.0 - d, 0.0, 1.0)
            var pixel := INK.lerp(colour, rim)
            pixel.a = inside
            image.set_pixel(x, y, pixel)
    return ImageTexture.create_from_image(image)


## A big button of the start screen with a text, a symbol drawn left of it
## (see `draw_symbol`), or both.
static func button(text: String, symbol: String = "", size := Vector2(0, 96)) -> Button:
    var result := Button.new()
    result.text = text
    result.custom_minimum_size = size
    if symbol != "":
        result.set_meta("symbol", symbol)
        if text != "":
            # Room for the symbol on the left.
            result.theme_type_variation = "SymbolButton"
        result.draw.connect(_draw_on.bind(result))
    return result


static func _draw_on(on: Button) -> void:
    var symbol := str(on.get_meta("symbol"))
    var height := on.size.y
    var middle := Vector2(height * 0.55, height * 0.5) if on.text != "" else on.size * 0.5
    var colour: Color = on.get_meta("colour", INK)
    draw_symbol(on, symbol, middle, height * 0.32, colour)


## Draw a symbol on a control: "left", "right", "female", "male", "dice",
## "play", "plus", "cross", "pencil", "globe" (the languages, as on a television),
## or "fin:<0-4>" (a dorsal fin with its nick).
static func draw_symbol(
    on: CanvasItem, symbol: String, middle: Vector2, radius: float, colour: Color
) -> void:
    var width := maxf(3.0, radius * 0.2)
    match symbol:
        "left", "right":
            var side := -1.0 if symbol == "left" else 1.0
            (
                on
                . draw_colored_polygon(
                    PackedVector2Array(
                        [
                            middle + Vector2(side * radius, 0.0),
                            middle + Vector2(-side * radius * 0.6, -radius),
                            middle + Vector2(-side * radius * 0.6, radius),
                        ]
                    ),
                    colour
                )
            )
        "play":
            draw_symbol(on, "right", middle, radius, colour)
        "female":
            var ring := middle + Vector2(0.0, -radius * 0.35)
            on.draw_arc(ring, radius * 0.55, 0.0, TAU, 40, colour, width, true)
            var below := ring + Vector2(0.0, radius * 0.55)
            on.draw_line(below, below + Vector2(0.0, radius * 0.85), colour, width, true)
            var cross := below + Vector2(0.0, radius * 0.45)
            on.draw_line(
                cross - Vector2(radius * 0.35, 0.0),
                cross + Vector2(radius * 0.35, 0.0),
                colour,
                width,
                true
            )
        "male":
            var ring := middle + Vector2(-radius * 0.25, radius * 0.25)
            on.draw_arc(ring, radius * 0.55, 0.0, TAU, 40, colour, width, true)
            var out := Vector2(1.0, -1.0).normalized()
            var from := ring + out * radius * 0.55
            var tip := ring + out * radius * 1.3
            on.draw_line(from, tip, colour, width, true)
            on.draw_line(tip, tip + Vector2(-radius * 0.5, 0.0), colour, width, true)
            on.draw_line(tip, tip + Vector2(0.0, radius * 0.5), colour, width, true)
        "dice":
            var box := Rect2(middle - Vector2.ONE * radius * 0.8, Vector2.ONE * radius * 1.6)
            on.draw_rect(box, colour, false, width)
            for spot: Vector2 in [Vector2(-0.4, -0.4), Vector2(0.0, 0.0), Vector2(0.4, 0.4)]:
                on.draw_circle(middle + spot * radius, radius * 0.14, colour)
        "plus":
            on.draw_line(
                middle - Vector2(radius, 0), middle + Vector2(radius, 0), colour, width * 1.4
            )
            on.draw_line(
                middle - Vector2(0, radius), middle + Vector2(0, radius), colour, width * 1.4
            )
        "cross":
            var a := Vector2(radius, radius) * 0.7
            var b := Vector2(radius, -radius) * 0.7
            on.draw_line(middle - a, middle + a, colour, width * 1.3, true)
            on.draw_line(middle - b, middle + b, colour, width * 1.3, true)
        "pencil":
            # Slanting up to the right: the tip at the lower left.
            var along := Vector2(1.0, -1.0).normalized()
            var across := Vector2(along.y, -along.x)
            var tip := middle - along * radius * 0.95
            var neck := tip + along * radius * 0.45
            var end := middle + along * radius * 0.95
            var half := across * radius * 0.26
            on.draw_colored_polygon(
                PackedVector2Array([neck + half, end + half, end - half, neck - half]), colour
            )
            on.draw_colored_polygon(PackedVector2Array([tip, neck + half, neck - half]), colour)
        "globe":
            _draw_globe(on, middle, radius, colour, width)
        _:
            if symbol.begins_with("fin:"):
                _draw_fin(on, int(symbol.substr(4)), middle, radius, colour)


## The globe of the languages: its rim, the meridian down the middle and an
## oval one either side of it, the equator and two parallels.
static func _draw_globe(
    on: CanvasItem, middle: Vector2, radius: float, colour: Color, width: float
) -> void:
    var line := maxf(2.0, width * 0.7)
    on.draw_arc(middle, radius, 0.0, TAU, 64, colour, width, true)
    on.draw_line(middle - Vector2(0.0, radius), middle + Vector2(0.0, radius), colour, line, true)
    var oval := PackedVector2Array()
    for k in 49:
        var a := k * TAU / 48.0
        oval.append(middle + Vector2(cos(a) * radius * 0.48, sin(a) * radius))
    on.draw_polyline(oval, colour, line, true)
    on.draw_line(middle - Vector2(radius, 0.0), middle + Vector2(radius, 0.0), colour, line, true)
    for side: float in [-1.0, 1.0]:
        var y := side * radius * 0.52
        var half := sqrt(radius * radius - y * y)
        var parallel := PackedVector2Array()
        for k in 17:
            var x := lerpf(-half, half, k / 16.0)
            # Bowed a little away from the equator, as seen on a sphere.
            var bow := side * radius * 0.1 * (1.0 - pow(x / half, 2.0))
            parallel.append(middle + Vector2(x, y + bow))
        on.draw_polyline(parallel, colour, line, true)


## A dorsal fin seen from the side, swept back to the right, with the nick
## of this shape (DolphinLook.NICKS) bitten out of its trailing edge.
static func _draw_fin(
    on: CanvasItem, shape: int, middle: Vector2, radius: float, colour: Color
) -> void:
    var base_y := middle.y + radius * 0.9
    var points := PackedVector2Array()
    # The leading edge, curving up and back to the tip.
    for k in 13:
        var u := k / 12.0
        points.append(
            Vector2(
                middle.x - radius * 1.1 + radius * 1.6 * pow(u, 1.6),
                base_y - radius * 1.9 * sin(u * PI * 0.5)
            )
        )
    # The trailing edge, from the tip down, curving back to the base.
    var bites: Array = DolphinLook.NICKS[clampi(shape, 0, DolphinLook.NICKS.size() - 1)]
    for k in range(1, 25):
        var u := k / 24.0  # 0 at the tip, 1 at the base
        var share := 1.0 - u
        var x := middle.x + radius * 0.5 - radius * 0.35 * sin(u * PI) + radius * 0.6 * u * u
        var y := base_y - radius * 1.9 * share
        for bite: Array in bites:
            var at := float(bite[0])
            var reach := float(bite[1]) * 2.2
            if at < 1.0 and absf(share - at) < reach:
                x -= radius * 0.42 * sqrt(1.0 - pow((share - at) / reach, 2.0))
        points.append(Vector2(x, y))
    points.append(Vector2(middle.x + radius * 1.2, base_y))
    points.append(Vector2(middle.x - radius * 1.3, base_y))
    # The tip bitten off: the fin ends lower, slanting.
    if not bites.is_empty() and float(bites[0][0]) >= 1.0:
        var top := base_y - radius * 1.9 * 0.72
        var cut := PackedVector2Array()
        for k in points.size():
            var a := points[k]
            var b := points[(k + 1) % points.size()]
            var over_a := a.y - _bite_line(a.x, top, middle, radius)
            var over_b := b.y - _bite_line(b.x, top, middle, radius)
            if over_a >= 0.0:
                cut.append(a)
            if (over_a >= 0.0) != (over_b >= 0.0):
                cut.append(a.lerp(b, over_a / (over_a - over_b)))
        points = cut
    on.draw_colored_polygon(points, colour)


## The line of a bitten-off tip: the height (down the screen) at x.
static func _bite_line(x: float, top: float, middle: Vector2, radius: float) -> float:
    return top + radius * 0.12 - (x - middle.x + radius * 2.0) * 0.06
