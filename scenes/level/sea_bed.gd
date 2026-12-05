class_name SeaBed
extends RefCounted

## The life of the sea bed, seen from above through the water (DESIGN.md,
## section 5, "The sea bed"): which plants, creatures and things lie on each
## kind of ground, and how to draw them in code (the fallback until the
## paintings exist, the guidelines 14.1).

## The colour of each ground, and what lives there, with the weights.
const GROUNDS := {
    "sand":
    {
        "colour": Color(0.83, 0.75, 0.55),
        "count": 6,
        "kinds":
        {
            "starfish": 3,
            "urchin": 2,
            "shell": 3,
            "grass": 2,
            "shoal": 2,
            "stingray": 1,
            "amphora": 1,
            "crab": 1,
        },
    },
    "seagrass":
    {
        "colour": Color(0.55, 0.62, 0.42),
        "count": 9,
        "kinds":
        {
            "grass": 10,
            "shoal": 2,
            "seahorse": 1,
            "pen_shell": 1,
            "cuttlefish": 1,
            "starfish": 1,
        },
    },
    "rock":
    {
        "colour": Color(0.52, 0.5, 0.46),
        "count": 8,
        "kinds":
        {
            "rock": 6,
            "gorgonian": 3,
            "sponge": 2,
            "urchin": 3,
            "octopus": 1,
            "moray": 1,
            "grouper": 1,
            "shoal": 2,
            "crab": 1,
            "amphora": 1,
        },
    },
}

## How far across the decorations spread around the middle of the stream, in metres.
const SPREAD := 26.0


class Decoration:
    extends RefCounted
    var kind := ""
    ## Across, in the world, in metres.
    var x := 0.0
    ## Forward from the start of its segment, in metres.
    var dz := 0.0
    ## In metres.
    var size := 1.0
    ## For the animation and the variety.
    var phase := 0.0


static func decorate(
    ground: String, middle: float, depth: float, rng: RandomNumberGenerator
) -> Array[Decoration]:
    var spec: Dictionary = GROUNDS.get(ground, GROUNDS["sand"])
    var kinds: Dictionary = spec["kinds"]
    var total := 0
    for kind: String in kinds:
        total += int(kinds[kind])
    var result: Array[Decoration] = []
    # Deeper water hides more: fewer things far down.
    var count := int(spec["count"]) if depth < 10.0 else maxi(1, int(spec["count"]) / 2)
    for i in count:
        var pick := rng.randi_range(1, total)
        var chosen := ""
        for kind: String in kinds:
            pick -= int(kinds[kind])
            if pick <= 0:
                chosen = kind
                break
        var decoration := Decoration.new()
        decoration.kind = chosen
        decoration.x = middle + rng.randf_range(-SPREAD, SPREAD)
        decoration.dz = rng.randf_range(0.0, Track.SEGMENT)
        decoration.size = rng.randf_range(0.9, 1.8)
        decoration.phase = rng.randf_range(0.0, TAU)
        result.append(decoration)
    return result


## The colour seen through the water: the deeper and the farther, the more it
## takes the colour of the water.
static func through_water(colour: Color, water: Color, amount: float) -> Color:
    return colour.lerp(water, clampf(amount, 0.0, 1.0))


## Draw a decoration at the screen point `at`, `scale` pixels per metre,
## tinted by `fade` towards `water`; `away` is the screen direction away from
## Mira (for the shoals that part around her), with its strength.
static func draw(
    canvas: CanvasItem,
    decoration: Decoration,
    at: Vector2,
    scale: float,
    water: Color,
    fade: float,
    time: float,
    away: Vector2
) -> void:
    var s := scale * decoration.size

    var tint := func(c: Color) -> Color: return through_water(c, water, fade)
    match decoration.kind:
        "starfish":
            var points := PackedVector2Array()
            for k in 10:
                var r := (0.45 if k % 2 == 0 else 0.18) * s
                var a := decoration.phase + k * TAU / 10.0
                points.append(at + Vector2(cos(a), sin(a) * 0.6) * r)
            canvas.draw_colored_polygon(points, tint.call(Color(0.85, 0.25, 0.15)))
        "urchin":
            var dark: Color = tint.call(Color(0.18, 0.1, 0.2))
            for k in 12:
                var a := k * TAU / 12.0 + decoration.phase
                canvas.draw_line(
                    at, at + Vector2(cos(a), sin(a) * 0.6) * 0.35 * s, dark, maxf(1.0, s * 0.04)
                )
            canvas.draw_circle(at, 0.16 * s, dark)
        "shell":
            canvas.draw_circle(at, 0.12 * s, tint.call(Color(0.95, 0.88, 0.8)))
        "grass":
            var green: Color = tint.call(Color(0.2, 0.45, 0.25))
            for k in 7:
                var base := at + Vector2((k - 3) * 0.09 * s, 0.0)
                var sway := sin(time * 1.3 + decoration.phase + k) * 0.15 * s
                canvas.draw_line(base, base + Vector2(sway, -0.9 * s), green, maxf(1.0, s * 0.05))
        "seahorse":
            var gold: Color = tint.call(Color(0.9, 0.7, 0.2))
            var bob := sin(time * 2.0 + decoration.phase) * 0.05 * s
            canvas.draw_arc(
                at + Vector2(0, bob), 0.18 * s, -PI * 0.5, PI * 1.2, 10, gold, maxf(1.5, s * 0.07)
            )
            canvas.draw_circle(at + Vector2(0.05 * s, -0.22 * s + bob), 0.07 * s, gold)
        "pen_shell":
            var shell := PackedVector2Array(
                [
                    at + Vector2(0, -0.6 * s),
                    at + Vector2(0.18 * s, 0.1 * s),
                    at + Vector2(-0.18 * s, 0.1 * s)
                ]
            )
            canvas.draw_colored_polygon(shell, tint.call(Color(0.55, 0.4, 0.3)))
        "stingray":
            var glide := Vector2(sin(time * 0.3 + decoration.phase), 0.0) * 0.6 * s
            var p := at + glide
            var body := PackedVector2Array(
                [
                    p + Vector2(0, -0.5 * s),
                    p + Vector2(0.7 * s, 0),
                    p + Vector2(0, 0.4 * s),
                    p + Vector2(-0.7 * s, 0)
                ]
            )
            canvas.draw_colored_polygon(body, tint.call(Color(0.45, 0.4, 0.33)))
            canvas.draw_line(
                p + Vector2(0, 0.4 * s),
                p + Vector2(0, 1.2 * s),
                tint.call(Color(0.35, 0.3, 0.25)),
                maxf(1.0, s * 0.04)
            )
        "amphora":
            var clay: Color = tint.call(Color(0.7, 0.38, 0.22))
            var vase := PackedVector2Array(
                [
                    at + Vector2(-0.12 * s, -0.55 * s),
                    at + Vector2(0.12 * s, -0.55 * s),
                    at + Vector2(0.28 * s, -0.1 * s),
                    at + Vector2(0.1 * s, 0.45 * s),
                    at + Vector2(-0.1 * s, 0.45 * s),
                    at + Vector2(-0.28 * s, -0.1 * s),
                ]
            )
            canvas.draw_colored_polygon(vase, clay)
        "crab":
            var red: Color = tint.call(Color(0.8, 0.3, 0.2))
            var walk := Vector2(sin(time * 1.5 + decoration.phase) * 0.4 * s, 0.0)
            canvas.draw_circle(at + walk, 0.14 * s, red)
            for side: float in [-1.0, 1.0]:
                canvas.draw_line(
                    at + walk,
                    at + walk + Vector2(side * 0.28 * s, -0.12 * s),
                    red,
                    maxf(1.0, s * 0.04)
                )
        "rock":
            var grey: Color = tint.call(
                Color(0.42, 0.4, 0.37).lerp(
                    Color(0.6, 0.57, 0.5), 0.5 + 0.5 * sin(decoration.phase)
                )
            )
            var points := PackedVector2Array()
            for k in 8:
                var a := k * TAU / 8.0
                var r := (0.5 + 0.18 * sin(decoration.phase * 3.0 + k * 1.7)) * s
                points.append(at + Vector2(cos(a) * r, sin(a) * r * 0.65))
            canvas.draw_colored_polygon(points, grey)
        "gorgonian":
            var fan: Color = tint.call(Color(0.85, 0.2, 0.25))
            for k in 6:
                var a := -PI * 0.5 + (k - 2.5) * 0.25
                var tip := at + Vector2(cos(a), sin(a)) * 0.8 * s
                canvas.draw_line(at, tip, fan, maxf(1.0, s * 0.05))
                canvas.draw_line(
                    tip.lerp(at, 0.4), tip + Vector2(0.15 * s, -0.05 * s), fan, maxf(1.0, s * 0.03)
                )
        "sponge":
            canvas.draw_circle(at, 0.25 * s, tint.call(Color(0.95, 0.7, 0.2)))
            canvas.draw_circle(at, 0.1 * s, tint.call(Color(0.55, 0.35, 0.1)))
        "octopus":
            var shade := 0.5 + 0.5 * sin(time * 0.8 + decoration.phase)
            var skin: Color = tint.call(Color(0.85, 0.45, 0.25).lerp(Color(0.55, 0.5, 0.45), shade))
            for k in 8:
                var a := k * TAU / 8.0 + sin(time + k) * 0.2
                canvas.draw_line(
                    at, at + Vector2(cos(a), sin(a) * 0.6) * 0.55 * s, skin, maxf(1.5, s * 0.06)
                )
            canvas.draw_circle(at + Vector2(0, -0.08 * s), 0.2 * s, skin)
        "moray":
            var green: Color = tint.call(Color(0.35, 0.4, 0.15))
            var sway := sin(time * 1.2 + decoration.phase) * 0.15 * s
            canvas.draw_circle(at, 0.3 * s, tint.call(Color(0.3, 0.28, 0.26)))
            canvas.draw_line(at, at + Vector2(sway, -0.5 * s), green, maxf(2.0, s * 0.1))
        "grouper":
            var fish := at + Vector2(sin(time * 0.4 + decoration.phase) * 0.8 * s, 0.0)
            canvas.draw_colored_polygon(
                ellipse(fish, Vector2(0.45, 0.25) * s), tint.call(Color(0.45, 0.3, 0.2))
            )
        "cuttlefish":
            var c := at + Vector2(0.0, sin(time * 0.7 + decoration.phase) * 0.3 * s)
            canvas.draw_colored_polygon(
                ellipse(c, Vector2(0.18, 0.3) * s), tint.call(Color(0.75, 0.65, 0.5))
            )
        "shoal":
            # Damselfish and sea bream circle, and part around Mira's shadow.
            var fishes: Color = tint.call(Color(0.25, 0.3, 0.55))
            for k in 9:
                var a := time * 0.9 + decoration.phase + k * TAU / 9.0
                var p := at + Vector2(cos(a), sin(a) * 0.5) * 0.9 * s + away
                var heading := Vector2(-sin(a), cos(a) * 0.5).normalized()
                canvas.draw_line(p, p + heading * 0.22 * s, fishes, maxf(1.5, s * 0.07))


## An ellipse around `centre` with the half axes `radii`, as a polygon.
static func ellipse(centre: Vector2, radii: Vector2, points: int = 16) -> PackedVector2Array:
    var result := PackedVector2Array()
    for k in points:
        var a := k * TAU / points
        result.append(centre + Vector2(cos(a) * radii.x, sin(a) * radii.y))
    return result


## Draw Nona or another dolphin friend seen from above, a little smaller than Mira.
static func draw_friend(canvas: CanvasItem, at: Vector2, scale: float, time: float) -> void:
    Mira.draw_body(canvas, at, scale * 0.9, 0.0, sin(time * 3.0), Color(0.55, 0.6, 0.66), 1.0)
