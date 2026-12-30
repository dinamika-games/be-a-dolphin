class_name HudFish
extends RefCounted

## Where the fish are, on the HUD (Hud):
##
## * on the map, a small fish at every ground with fish to catch: golden and
##   larger where the fish live that a mission asks for (any, when Mira is
##   hungry), pale elsewhere; the one to swim to stays at the map's edge while
##   it is off it;
## * around Mira, a golden arrow with a fish on it to that ground, whenever
##   the red arrow does not point there already (it shows the story first);
## * over each wanted fish near Mira, its picture in a golden glow, looking the
##   way it swims: in the deep water a fish is hardly to be seen, and so the
##   player learns which fish it is.

const WANTED := Color(1.0, 0.82, 0.25)
const PALE := Color(0.85, 0.97, 1.0, 0.85)
const INK := Color(0.05, 0.16, 0.26, 0.9)
## How far around Mira the golden arrow is on the screen (outside the red one).
const ARROW_AT := 275.0
## The fish glint this near to Mira (metres).
const GLINTS_WITHIN := 45.0
## The pictures of the fish (dev/pictures/fish_sprites.gd), and how wide one is
## drawn near Mira and at GLINTS_WITHIN (pixels).
const PICTURES := "res://assets/sprites/fish/%s.png"
const PICTURE_WIDE := Vector2(92.0, 50.0)
## Fish nearer to each other on the screen than this (pixels) show one picture.
const PICTURES_APART := 60.0
## Hungry, the nearest ground is looked for again after this long (seconds).
const LOOK_AGAIN := 15.0

## Whether fish are wanted now, of which kind ("" for any), and where they are.
var wanted := false
var kind := ""
var target := Vector2.INF

## The pictures by kind (null: none was made).
var _pictures := {}
var _food: Shoal = null
var _looked := -INF


## Find out what is wanted: a mission's fish, else food for a hungry Mira.
func step(world: World) -> void:
    wanted = false
    target = Vector2.INF
    if world.phase != World.Phase.SWIM or world.game != null:
        return
    for run in world.runner.runs():
        if not run.state.is_away() and run.current() is HuntStep:
            wanted = true
            kind = (run.current() as HuntStep).fish
            target = run.current().target(world, run)
            return
    if not world.hunger.is_hungry():
        _food = null
        return
    wanted = true
    kind = ""
    var gone := _food == null or not FishGrounds.has_fish(_food, "")
    var since := world.time - _looked
    if since > LOOK_AGAIN or (gone and since > 1.0):
        _food = FishGrounds.nearest(world, "", world.swimmer.position)
        _looked = world.time
    if _food != null:
        target = _food.anchor


## On the map (`scale`: pixels per metre, `middle`: where Mira is).
func draw_map(hud: Hud, world: World, middle: Vector2, scale: float) -> void:
    var inside := Hud.MAP.grow(-14.0)
    var mira := world.swimmer.position
    for shoal in world.shoals:
        var at := shoal.anchor - mira
        var point := middle + Vector2(at.x, -at.y) * scale
        if not inside.has_point(point) or not FishGrounds.has_fish(shoal, ""):
            continue
        if wanted and (kind == "" or shoal.kind == kind):
            mark(hud, point, WANTED, 0.85)
        else:
            mark(hud, point, PALE, 0.6)
    if target == Vector2.INF:
        return
    var to := target - mira
    var point := middle + Vector2(to.x, -to.y) * scale
    if not inside.has_point(point):
        mark(hud, point.clamp(inside.position, inside.end), WANTED, 0.85)


## The golden arrow (`red`: where the red one points; `from`: Mira on the
## screen; `heading`: the camera's).
func draw_arrow(hud: Hud, world: World, red: Vector2, from: Vector2, heading: float) -> void:
    if target == Vector2.INF or world.conversation != null:
        return
    var to := target - world.swimmer.position
    var angle := atan2(to.x, to.y) - heading
    var dir := Vector2(sin(angle), -cos(angle))
    if red.distance_to(target) < 1.0:
        # The red arrow points at the fish: only say so, with a fish beside it.
        mark(hud, from + dir * ARROW_AT, WANTED, 1.6)
        return
    var at := from + dir * ARROW_AT
    var side := Vector2(-dir.y, dir.x)
    var shape := PackedVector2Array(
        [at + dir * 62.0, at + dir * 30.0 + side * 18.0, at + dir * 30.0 - side * 18.0]
    )
    hud.draw_colored_polygon(shape, WANTED)
    shape.append(shape[0])
    hud.draw_polyline(shape, Color.WHITE, 3.0)
    mark(hud, at, WANTED, 1.6)
    hud.write_fit(
        at + Vector2(-60.0, 40.0),
        Grammar.format(hud.tr("{metres} m"), {"metres": snappedi(int(to.length()), 10)}),
        TextFit.DISTANCE,
        Color.WHITE,
        HORIZONTAL_ALIGNMENT_CENTER
    )


## Over the wanted fish near Mira: the picture of its kind in a golden glow that
## breathes, each in its own time; the nearest first, and in a dense shoal only
## some, so that they do not cover each other.
func draw_glints(hud: Hud, world: World) -> void:
    if not wanted:
        return
    var mira := world.swimmer.position
    var near: Array[Array] = []
    for k in world.fish.size():
        var one := world.fish[k]
        if not one.alive or (kind != "" and one.kind != kind):
            continue
        var off := one.position.distance_to(mira)
        if off <= GLINTS_WITHIN:
            near.append([off, k])
    near.sort()
    var right := hud.sea.camera.global_basis.x
    var drawn := PackedVector2Array()
    for entry in near:
        var off: float = entry[0]
        var one := world.fish[int(entry[1])]
        var place := Vector3(one.position.x, 0.0, -one.position.y)
        if hud.sea.camera.is_position_behind(place):
            continue
        var at := hud.sea.to_screen(place)
        # (Beside the camera, a point comes out far off the screen, too far to be drawn.)
        if not hud.get_viewport_rect().grow(20.0).has_point(at):
            continue
        var free := true
        for other in drawn:
            free = free and other.distance_to(at) > PICTURES_APART
        if not free:
            continue
        drawn.append(at)
        var light := 1.0 - smoothstep(GLINTS_WITHIN * 0.75, GLINTS_WITHIN, off)
        var breath := 0.5 + 0.5 * sin(world.time * 3.0 + int(entry[1]) * 2.4)
        var way := Vector3(sin(one.heading), 0.0, -cos(one.heading))
        var wide := lerpf(PICTURE_WIDE.x, PICTURE_WIDE.y, off / GLINTS_WITHIN)
        _draw_glint(hud, at, one.kind, wide, light, breath, way.dot(right) < 0.0)


## One glowing picture of a `kind`, `wide` pixels wide, its middle at `at`,
## looking left with `flip`.
func _draw_glint(
    hud: CanvasItem, at: Vector2, of: String, wide: float, light: float, breath: float, flip: bool
) -> void:
    # The glow: soft ellipses, lying as the fish does.
    hud.draw_set_transform(at, 0.0, Vector2(1.0, 0.62))
    for ring in 4:
        var grown := wide * (0.5 + 0.09 * ring + 0.05 * breath)
        hud.draw_circle(Vector2.ZERO, grown, Color(WANTED, (0.16 + 0.05 * breath) * light))
    hud.draw_set_transform(Vector2.ZERO)
    var picture := _picture_of(of)
    if picture == null:
        mark(hud, at, Color(WANTED, light), wide / 34.0)
        return
    var size := Vector2(wide, wide * picture.get_height() / picture.get_width())
    # (Drawn with a negative width, it looks the other way.)
    var rect := Rect2(at - size * 0.5, Vector2(-size.x if flip else size.x, size.y))
    hud.draw_texture_rect(picture, rect, false, Color(1.0, 1.0, 1.0, light))


func _picture_of(of: String) -> Texture2D:
    if not _pictures.has(of):
        var path := PICTURES % of
        _pictures[of] = load(path) if ResourceLoader.exists(path) else null
    return _pictures[of]


## A small fish facing right, its middle at `at`, with a dark rim to stand out.
static func mark(hud: CanvasItem, at: Vector2, colour: Color, size: float = 1.0) -> void:
    if size != 1.0 or colour == WANTED:
        _shape(hud, at, INK, size, 2.5)
    _shape(hud, at, colour, size, 0.0)
    if colour.a > 0.5:
        hud.draw_circle(at + Vector2(7.0, -1.5) * size, 1.6 * size, INK)


static func _shape(hud: CanvasItem, at: Vector2, colour: Color, size: float, rim: float) -> void:
    var body := PackedVector2Array()
    for k in 12:
        var a := TAU * k / 12.0
        body.append(at + Vector2(cos(a) * (13.0 * size + rim), sin(a) * (6.5 * size + rim)))
    hud.draw_colored_polygon(body, colour)
    hud.draw_colored_polygon(
        PackedVector2Array(
            [
                at + Vector2(-10.0 * size + rim, 0.0),
                at + Vector2(-19.0 * size - rim, -7.0 * size - rim),
                at + Vector2(-19.0 * size - rim, 7.0 * size + rim)
            ]
        ),
        colour
    )
