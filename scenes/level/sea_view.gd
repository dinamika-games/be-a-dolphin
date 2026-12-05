class_name SeaView
extends Node2D

## The sea seen from high above and behind Mira (DESIGN.md, section 5): the
## stream curving and rolling ahead to a horizon high on the screen, the waves
## seen from above, the sea bed with its life through the clear water, and the
## things on the surface. A pseudo-3D projection, segment by segment, drawn in
## code (the paintings come later).

## The focal length, in pixels.
const FOCAL := 760.0
## The horizon, in pixels from the top (high: we look steeply down).
const HORIZON := 190.0
## The camera is this high above the water and this far behind Mira, in metres.
const CAMERA_HEIGHT := 7.5
const CAMERA_BACK := 8.5
## Nothing nearer than this to the camera is drawn, in metres.
const NEAR := 2.0
## How many segments ahead are drawn.
const DRAW_SEGMENTS := 90
## The sea bed and the water reach this far to each side of the camera, in metres.
const SIDE := 70.0
## The width of the screen.
const WIDTH := 1920.0

var level: Level = null
var time := 0.0

var _camera := Vector3.ZERO  # x across, y up, z forward


func _process(delta: float) -> void:
    time += delta
    queue_redraw()


## The screen position of the world point and its scale (pixels per metre);
## z of the result is the scale, or 0 when the point is behind the near plane.
func project(x: float, y: float, z: float) -> Vector3:
    var dz := z - _camera.z
    if dz < NEAR:
        return Vector3.ZERO
    var scale := FOCAL / dz
    return Vector3(WIDTH * 0.5 + (x - _camera.x) * scale, HORIZON + (_camera.y - y) * scale, scale)


func _place_camera() -> void:
    var swimmer := level.swimmer
    var target_x := swimmer.x
    _camera.x = target_x if _camera == Vector3.ZERO else lerpf(_camera.x, target_x, 0.08)
    _camera.z = swimmer.z - CAMERA_BACK
    _camera.y = CAMERA_HEIGHT + level.track.height_at(swimmer.z) * 0.7


func _draw() -> void:
    if level == null or level.track == null:
        return
    _place_camera()
    var palette := level.palette
    var water: Color = palette["water"]
    _draw_sky(palette)

    var track := level.track
    var first := track.index_at(maxf(0.0, _camera.z + NEAR))
    var last := mini(track.segments.size() - 2, first + DRAW_SEGMENTS)

    # The sea bed, far to near, then what lies on it.
    for i in range(last, first - 1, -1):
        _draw_bed_segment(i, water)
    for i in range(last, first - 1, -1):
        _draw_bed_life(i, water)

    # The water over it, the stream, and the waves seen from above.
    for i in range(last, first - 1, -1):
        _draw_water_segment(i, water)
    for i in range(last, first - 1, -1):
        _draw_waves(i)

    # The things on the surface and Mira, far to near.
    var swimmer := level.swimmer
    var drawn_mira := false
    var items := level.items_between(_camera.z + NEAR, _camera.z + DRAW_SEGMENTS * Track.SEGMENT)
    for item in items:
        if not drawn_mira and item.z < swimmer.z:
            _draw_mira()
            drawn_mira = true
        _draw_item(item)
    if not drawn_mira:
        _draw_mira()
    for splash in level.splashes:
        _draw_splash(splash)


## How far across the quads at z reach: at least SIDE, and always to the screen edges.
func _side(z: float) -> float:
    return maxf(SIDE, (z - _camera.z) * WIDTH * 0.5 / FOCAL + 10.0)


func _fog(dz: float) -> float:
    return clampf((dz - 60.0) / (DRAW_SEGMENTS * Track.SEGMENT - 60.0), 0.0, 1.0)


func _draw_sky(palette: Dictionary) -> void:
    var sky_top: Color = palette["sky_top"]
    var sky_low: Color = palette["sky_low"]
    var horizon_y := HORIZON + 4.0
    # The far sea under the horizon, where the track no longer reaches.
    var far: Color = palette["water"]
    draw_rect(Rect2(0.0, horizon_y - 2.0, WIDTH, 1080.0), far.lerp(palette["sky_low"], 0.25))
    draw_polygon(
        PackedVector2Array(
            [Vector2(0, 0), Vector2(WIDTH, 0), Vector2(WIDTH, horizon_y), Vector2(0, horizon_y)]
        ),
        PackedColorArray([sky_top, sky_top, sky_low, sky_low])
    )
    # The far coast and its islands, sliding in parallax.
    var coast: Color = palette["coast"]
    var points := PackedVector2Array([Vector2(0, horizon_y)])
    var shift := _camera.x * 3.0 + _camera.z * 0.02
    for k in 65:
        var sx := k * WIDTH / 64.0
        var u := (sx + shift) * 0.004
        var hill := 18.0 + 22.0 * sin(u * 1.3) + 14.0 * sin(u * 3.1 + 1.0) + 7.0 * sin(u * 7.7)
        points.append(Vector2(sx, horizon_y - maxf(4.0, hill)))
    points.append(Vector2(WIDTH, horizon_y))
    draw_colored_polygon(points, coast)


## Two triangles, not a polygon: a quad bent across itself cannot be triangulated.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, colour: Color) -> void:
    if a.z == 0.0 or b.z == 0.0 or c.z == 0.0 or d.z == 0.0:
        return
    var colours := PackedColorArray([colour, colour, colour])
    draw_primitive(
        PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)]),
        colours,
        PackedVector2Array()
    )
    draw_primitive(
        PackedVector2Array([Vector2(a.x, a.y), Vector2(c.x, c.y), Vector2(d.x, d.y)]),
        colours,
        PackedVector2Array()
    )


func _draw_bed_segment(i: int, water: Color) -> void:
    var track := level.track
    var s0 := track.segments[i]
    var s1 := track.segments[i + 1]
    var y0 := s0.y - s0.depth
    var y1 := s1.y - s1.depth
    var side0 := _side(s0.z)
    var side1 := _side(s1.z)
    var a := project(_camera.x - side0, y0, s0.z)
    var b := project(_camera.x + side0, y0, s0.z)
    var c := project(_camera.x + side1, y1, s1.z)
    var d := project(_camera.x - side1, y1, s1.z)
    if a.z == 0.0 or d.z == 0.0:
        return
    var ground: Color = SeaBed.GROUNDS.get(s0.ground, SeaBed.GROUNDS["sand"])["colour"]
    # Ripples in the sand: every other segment a little lighter.
    if i % 2 == 0:
        ground = ground.lightened(0.06)
    var fade := clampf(s0.depth / 30.0, 0.0, 0.45) + _fog(s0.z - _camera.z) * 0.45
    _quad(a, b, c, d, SeaBed.through_water(ground, water, fade))


func _draw_bed_life(i: int, water: Color) -> void:
    var track := level.track
    var segment := track.segments[i]
    var swimmer := level.swimmer
    var y := segment.y - segment.depth
    var fade := clampf(segment.depth / 30.0, 0.0, 0.45) + _fog(segment.z - _camera.z) * 0.45
    var mira := project(swimmer.x, y, swimmer.z)
    for decoration in segment.decorations:
        if absf(decoration.x - _camera.x) > SIDE:
            continue
        var at := project(decoration.x, y, segment.z + decoration.dz)
        if at.z == 0.0 or at.y > 1200.0 or at.x < -200.0 or at.x > WIDTH + 200.0:
            continue
        var point := Vector2(at.x, at.y)
        # The shoals part around Mira's shadow.
        var away := Vector2.ZERO
        if decoration.kind == "shoal" and mira.z != 0.0:
            var offset := point - Vector2(mira.x, mira.y)
            var reach := 3.0 * at.z
            if offset.length() < reach:
                away = offset.normalized() * (reach - offset.length()) * 0.8
        # Flatten what lies on the ground: we look down at it at an angle.
        var flat := clampf((_camera.y - y) / (segment.z + decoration.dz - _camera.z), 0.2, 1.0)
        draw_set_transform(point, 0.0, Vector2(1.0, flat))
        SeaBed.draw(
            self, decoration, Vector2.ZERO, at.z, water, fade, time, away / Vector2(1.0, flat)
        )
    draw_set_transform(Vector2.ZERO)


func _draw_water_segment(i: int, water: Color) -> void:
    var track := level.track
    var s0 := track.segments[i]
    var s1 := track.segments[i + 1]
    var side0 := _side(s0.z)
    var side1 := _side(s1.z)
    var a := project(_camera.x - side0, s0.y, s0.z)
    var b := project(_camera.x + side0, s0.y, s0.z)
    var c := project(_camera.x + side1, s1.y, s1.z)
    var d := project(_camera.x - side1, s1.y, s1.z)
    if a.z == 0.0 or d.z == 0.0:
        return
    var dz := s0.z - _camera.z
    # Clear near, thicker far; the deeper, the bluer.
    var colour := water
    colour.a = clampf(0.2 + s0.depth * 0.015 + dz / 600.0, 0.2, 0.95)
    # Bands of the swell rolling under the camera.
    var band := 0.5 + 0.5 * sin(s0.z * 0.11 - time * 1.6)
    colour = colour.lightened(0.05 * band)
    _quad(a, b, c, d, colour)

    # The stream: a ribbon of brighter, sparkling water.
    var w0 := s0.half_width
    var w1 := s1.half_width
    var e := project(s0.x - w0, s0.y, s0.z)
    var f := project(s0.x + w0, s0.y, s0.z)
    var g := project(s1.x + w1, s1.y, s1.z)
    var h := project(s1.x - w1, s1.y, s1.z)
    var stream: Color = level.palette["stream"]
    stream.a = (0.16 + 0.1 * s0.stream) * (1.0 - _fog(dz) * 0.6)
    _quad(e, f, g, h, stream)
    # The bubbles along its edges.
    if i % 2 == 0:
        var bubble := Color(1, 1, 1, 0.55 * (1.0 - _fog(dz)))
        for edge: Vector3 in [e, f]:
            draw_circle(Vector2(edge.x, edge.y), maxf(1.0, 0.12 * edge.z), bubble)


func _draw_waves(i: int) -> void:
    var segment := level.track.segments[i]
    var dz := segment.z - _camera.z
    var fade := 1.0 - _fog(dz)
    if fade <= 0.05:
        return
    var foam := Color(1, 1, 1, 0.28 * fade)
    # A few crests per segment, drifting across with the wind.
    for k in 3:
        var seed_value := (i * 7919 + k * 104729) % 1000
        var across := fposmod(seed_value * 0.137 + time * 1.4, SIDE * 2.0) - SIDE + _camera.x
        across = _camera.x + fposmod(across - _camera.x + SIDE, SIDE * 2.0) - SIDE
        var forward := segment.z + (seed_value % 50) / 10.0
        var wobble := sin(time * 2.0 + seed_value) * 0.3
        var a := project(across - 1.2, segment.y, forward + wobble)
        var b := project(across, segment.y, forward - 0.25 + wobble)
        var c := project(across + 1.2, segment.y, forward + wobble)
        if a.z == 0.0 or b.z == 0.0 or c.z == 0.0:
            continue
        draw_polyline(
            PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y)]),
            foam,
            maxf(1.0, 0.1 * b.z)
        )
    # The glitter of the sun, far away.
    if dz > 120.0 and i % 3 == 0:
        var sparkle := 0.5 + 0.5 * sin(time * 5.0 + i)
        var p := project(_camera.x + sin(i * 12.9898) * SIDE * 0.6, segment.y, segment.z)
        if p.z != 0.0:
            draw_circle(Vector2(p.x, p.y), 1.5 + sparkle, Color(1, 1, 0.9, 0.6 * sparkle))


func _draw_mira() -> void:
    var swimmer := level.swimmer
    var surface := level.track.height_at(swimmer.z)
    var at := project(swimmer.x, surface + swimmer.height, swimmer.z)
    if at.z == 0.0:
        return
    # Her shadow on the water while she leaps.
    if swimmer.height > 0.05:
        var shadow := project(swimmer.x, surface, swimmer.z)
        draw_set_transform(Vector2(shadow.x, shadow.y), 0.0, Vector2(1.0, 0.5))
        draw_circle(Vector2.ZERO, 0.9 * shadow.z, Color(0.0, 0.1, 0.2, 0.3))
        draw_set_transform(Vector2.ZERO)
    var wobble := sin(time * 25.0) * 0.12 * swimmer.wobble
    var angle := atan(swimmer.heading) * 0.8 + wobble
    # Leaping, she comes nearer to the camera: bigger.
    var grow := 1.0 + swimmer.height * 0.08
    draw_set_transform(Vector2(at.x, at.y), angle, Vector2(grow, grow))
    Mira.draw_body(self, Vector2.ZERO, at.z, swimmer.bank, swimmer.beat, Mira.GREY, 1.0)
    draw_set_transform(Vector2.ZERO)


func _draw_splash(splash: Level.Splash) -> void:
    var at := project(splash.x, level.track.height_at(splash.z), splash.z)
    if at.z == 0.0:
        return
    var u := splash.age / Level.SPLASH_TIME
    var white := Color(1, 1, 1, 0.8 * (1.0 - u))
    for k in 10:
        var a := k * TAU / 10.0
        var r := (0.4 + 1.6 * u) * at.z * splash.size
        draw_circle(
            Vector2(at.x, at.y) + Vector2(cos(a), sin(a) * 0.5) * r, maxf(1.5, 0.12 * at.z), white
        )


func _draw_item(item: Level.Item) -> void:
    var surface := level.track.height_at(item.z)
    var at := project(item.x, surface, item.z)
    if at.z == 0.0 or at.x < -400.0 or at.x > WIDTH + 400.0:
        return
    var p := Vector2(at.x, at.y)
    var s := at.z
    var fog := _fog(item.z - _camera.z)
    match item.kind:
        "sardine":
            var flick := sin(time * 8.0 + item.phase) * 0.15 * s
            var silver := Color(0.85, 0.9, 0.95, 1.0 - fog)
            draw_line(
                p + Vector2(flick, -0.25 * s),
                p + Vector2(-flick, 0.25 * s),
                silver,
                maxf(2.0, 0.12 * s)
            )
            draw_circle(
                p + Vector2(flick, -0.25 * s), maxf(1.5, 0.07 * s), Color(0.2, 0.3, 0.45, 1.0 - fog)
            )
        "streamlet":
            var glow := Color(
                1.0, 0.85, 0.35, (0.55 + 0.3 * sin(time * 6.0 + item.z)) * (1.0 - fog)
            )
            var tip := project(item.x, surface, item.z + 2.0)
            var left := project(item.x - 1.0, surface, item.z)
            var right := project(item.x + 1.0, surface, item.z)
            if tip.z != 0.0:
                draw_polyline(
                    PackedVector2Array(
                        [Vector2(left.x, left.y), Vector2(tip.x, tip.y), Vector2(right.x, right.y)]
                    ),
                    glow,
                    maxf(2.0, 0.18 * s)
                )
        "jellyfish":
            var pulse := 1.0 + 0.12 * sin(time * 3.0 + item.phase)
            var pink := Color(0.85, 0.45, 0.75, 0.85 * (1.0 - fog))
            draw_circle(p, 0.45 * s * pulse, pink)
            draw_arc(
                p, 0.45 * s * pulse, 0, TAU, 16, Color(1, 0.9, 1, 1.0 - fog), maxf(1.0, 0.06 * s)
            )
            for k in 4:
                var a := k * TAU / 4.0 + time
                draw_circle(
                    p + Vector2(cos(a), sin(a)) * 0.2 * s,
                    0.06 * s,
                    Color(0.6, 0.2, 0.55, 1.0 - fog)
                )
        "buoy":
            var bob := sin(time * 2.0 + item.phase) * 0.06 * s
            draw_circle(p + Vector2(0, bob), 0.4 * s, Color(0.95, 0.3, 0.15, 1.0 - fog))
            draw_arc(
                p + Vector2(0, bob),
                0.4 * s,
                0,
                TAU,
                16,
                Color(1, 1, 1, 1.0 - fog),
                maxf(1.0, 0.07 * s)
            )
        "net":
            # A line of floats across the stream: leap over it.
            var a := project(item.x - item.width * 0.5, surface, item.z)
            var b := project(item.x + item.width * 0.5, surface, item.z)
            if a.z == 0.0:
                return
            var rope := Color(0.95, 0.9, 0.75, 1.0 - fog)
            draw_line(Vector2(a.x, a.y), Vector2(b.x, b.y), rope, maxf(1.5, 0.08 * s))
            for k in 9:
                var q := Vector2(a.x, a.y).lerp(Vector2(b.x, b.y), k / 8.0)
                draw_circle(q, 0.18 * s, Color(1.0, 0.75, 0.1, 1.0 - fog))
            # The dashed arc that shows where to leap.
            var arc_at := project(item.x, surface, item.z - 6.0)
            if arc_at.z != 0.0:
                var arc_colour := Color(1, 1, 1, 0.7 * (1.0 - fog))
                draw_arc(
                    Vector2(arc_at.x, arc_at.y),
                    1.6 * arc_at.z,
                    PI * 1.1,
                    PI * 1.9,
                    9,
                    arc_colour,
                    maxf(2.0, 0.1 * arc_at.z)
                )
        "island":
            var rock := Color(0.6, 0.55, 0.45).lerp(level.palette["sky_low"], fog * 0.8)
            var pine := Color(0.25, 0.45, 0.25).lerp(level.palette["sky_low"], fog * 0.8)
            var r := item.width * 0.5 * s
            draw_set_transform(p, 0.0, Vector2(1.0, 0.55))
            draw_circle(Vector2.ZERO, r, rock)
            draw_circle(Vector2(0, -0.15 * r), r * 0.75, pine)
            draw_set_transform(Vector2.ZERO)
            draw_arc(
                p, r, PI * 0.1, PI * 0.9, 16, Color(1, 1, 1, 0.5 * (1.0 - fog)), maxf(1.0, 0.1 * s)
            )
        "lighthouse":
            var r := 6.0 * s
            draw_set_transform(p, 0.0, Vector2(1.0, 0.55))
            draw_circle(
                Vector2.ZERO, r, Color(0.6, 0.55, 0.45).lerp(level.palette["sky_low"], fog * 0.8)
            )
            draw_set_transform(Vector2.ZERO)
            var top := project(item.x, surface + 12.0, item.z)
            draw_line(p, Vector2(top.x, top.y), Color(0.95, 0.95, 0.92), maxf(3.0, 1.2 * s))
            draw_circle(
                Vector2(top.x, top.y),
                maxf(3.0, 0.9 * s),
                Color(1.0, 0.85, 0.3, 0.6 + 0.4 * sin(time * 2.0))
            )
        "nona":
            SeaBed.draw_friend(self, p, s, time)
