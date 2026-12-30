class_name HudBoosts
extends RefCounted

## The parts of the HUD (Hud) for the currents, the boosts and the night:
##
## * the boosts on now, as round icons right of the map, each with a ring
##   that drains as its time runs out (and blinks in its last seconds);
## * on the map: the currents as streams of arrows, the boosts floating at
##   sea as glowing dots in their colours, with the sonar on the secrets in
##   its reach as violet pings, and the sleeping pod's bay as a "z";
## * over the sleeping pod in the sea, little "z"s rising;
## * the night passing when Mira sleeps with the pod: the screen goes dark
##   and the morning comes up.

const SWIFT := Color(1.0, 0.78, 0.3)
const SONAR := Color(0.72, 0.52, 1.0)
const CURRENT := Color(0.6, 0.95, 1.0)
const COLOURS := {"swift": SWIFT, "sonar": SONAR}
## The icons' place (right of the map, one under the other) and size.
const ICONS := Vector2(344.0, 236.0)
const ICON := 22.0
## The last seconds of a boost, when its icon blinks.
const ENDING := 8.0
## The map shows the arrows of a current every this many metres.
const ARROW_EVERY := 60.0
## How wide a current is drawn on the map (pixels).
const LANE_WIDE := 9.0
## The "z"s rise over sleepers this near Mira.
const ZZZ_NEAR := 160.0
## How long the night takes to pass on the screen.
const NIGHT_PASSES := 2.5


## The boosts on now, right of the map.
static func draw_icons(hud: Hud, world: World) -> void:
    var at := ICONS
    for kind: String in Boosts.KINDS:
        if not world.boosts.has(kind):
            continue
        var left := float(world.boosts.active[kind])
        var colour: Color = COLOURS[kind]
        if left < ENDING and fmod(world.time, 0.5) < 0.25:
            colour.a = 0.4
        hud.draw_circle(at, ICON + 6.0, Color(0, 0, 0, 0.5))
        hud.draw_circle(at, ICON, Color(colour, 0.35 * colour.a))
        var share := world.boosts.share(kind)
        hud.draw_arc(at, ICON + 3.0, -PI * 0.5, -PI * 0.5 + TAU * share, 32, colour, 5.0)
        if kind == "swift":
            draw_chevrons(hud, at, ICON * 0.55, colour)
        else:
            draw_waves(hud, at, ICON * 0.7, colour)
        hud.write(at + Vector2(ICON + 10.0, 8.0), "%d" % ceili(left), 20, Color(1, 1, 1, colour.a))
        at.y += (ICON + 6.0) * 2.0 + 8.0


## Two chevrons pointing up (swift, also drawn over the boosts in the sea).
static func draw_chevrons(hud: CanvasItem, at: Vector2, size: float, colour: Color) -> void:
    for k in 2:
        var y := at.y + size * (0.5 - k * 0.8)
        hud.draw_polyline(
            PackedVector2Array(
                [
                    Vector2(at.x - size, y + size * 0.4),
                    Vector2(at.x, y - size * 0.4),
                    Vector2(at.x + size, y + size * 0.4)
                ]
            ),
            colour,
            4.0
        )


## Arcs of a sonar's echoes, running out to the right.
static func draw_waves(hud: CanvasItem, at: Vector2, size: float, colour: Color) -> void:
    hud.draw_circle(at + Vector2(-size * 0.6, 0.0), 3.5, colour)
    for k in 3:
        var r := size * (0.35 + 0.35 * k)
        hud.draw_arc(at + Vector2(-size * 0.6, 0.0), r, -0.8, 0.8, 10, colour, 3.0)


## On the map (scale: pixels per metre): the currents, the boosts, the
## secrets the sonar hears and the sleeping pod's bay.
static func draw_map(hud: Hud, world: World, middle: Vector2, scale: float) -> void:
    var mira := world.swimmer.position
    var flow := fmod(world.time * 0.6, 1.0)
    for lane in world.currents.lanes:
        _draw_lane(hud, lane, mira, middle, scale)
        for p in lane.size() - 1:
            var a := lane[p]
            var b := lane[p + 1]
            var way := (b - a).normalized()
            var steps := maxi(1, int(a.distance_to(b) / ARROW_EVERY))
            for s in steps:
                var at := a.lerp(b, (s + flow) / steps)
                var point := _on_map(at, mira, middle, scale)
                if not Hud.MAP.grow(-4.0).has_point(point):
                    continue
                var f := Vector2(way.x, -way.y) * 7.0
                var side := Vector2(-f.y, f.x) * 0.8
                var arrow := PackedVector2Array([point - f + side, point, point - f - side])
                hud.draw_polyline(arrow, Hud.INK, 5.5)
                hud.draw_polyline(arrow, Color.WHITE, 2.5)
    for spot in world.boosts.spots:
        if not Boosts.is_there(spot):
            continue
        var point := _on_map(spot["at"], mira, middle, scale)
        if Hud.MAP.grow(-4.0).has_point(point):
            var colour: Color = COLOURS[spot["kind"]]
            hud.draw_circle(point, 6.0 + sin(world.time * 4.0) * 1.0, Color(colour, 0.45))
            hud.draw_circle(point, 3.5, colour)
    if world.boosts.has("sonar"):
        var reach := world.boosts.seen_from(Secrets.SEEN)
        var ring := fmod(world.time, 1.5) / 1.5
        hud.draw_arc(middle, reach * scale * ring, 0, TAU, 32, Color(SONAR, 1.0 - ring), 2.0)
        for secret in world.secrets.hidden:
            var at: Vector2 = secret["at"]
            if at.distance_to(mira) < reach:
                var point := _on_map(at, mira, middle, scale)
                hud.draw_circle(point, 5.0, SONAR)
                hud.draw_arc(point, 8.0, 0, TAU, 12, Color.WHITE, 1.5)
    if world.pod_sleep.sleeping:
        var point := _on_map(world.pod_sleep.bay, mira, middle, scale)
        if Hud.MAP.grow(-8.0).has_point(point):
            hud.write(point + Vector2(-6.0, 8.0), "z", 22, Color(0.85, 0.9, 1.0))


## "z z z" rising over the sleeping dolphins near Mira, and the night passing
## (`since_slept`: seconds since Mira slept with the pod).
static func draw_night(hud: Hud, world: World, camera: Camera3D, since_slept: float) -> void:
    if world.pod_sleep.sleeping and camera != null:
        for dolphin in PodSleep.sleepers(world):
            if (
                not dolphin.has_meta(PodSleep.ASLEEP)
                or dolphin.position.distance_to(world.swimmer.position) > ZZZ_NEAR
            ):
                continue
            var at := Vector3(dolphin.position.x, 1.5, -dolphin.position.y)
            if camera.is_position_behind(at):
                continue
            var screen := camera.unproject_position(at)
            for k in 3:
                var u := fmod(world.time * 0.4 + k / 3.0 + dolphin.looks % 7 * 0.13, 1.0)
                var colour := Color(0.88, 0.92, 1.0, sin(u * PI) * 0.9)
                hud.write(screen + Vector2(u * 18.0, -u * 60.0), "z", int(16 + u * 14), colour)
    if since_slept < NIGHT_PASSES:
        # Dark at once, then the morning comes up.
        var dark := 1.0 - smoothstep(NIGHT_PASSES * 0.4, NIGHT_PASSES, since_slept)
        hud.draw_rect(hud.get_viewport_rect(), Color(0.02, 0.03, 0.08, dark))


## A current as a bright band across the map, dark at its rim, cut at the
## map's edge.
static func _draw_lane(
    hud: Hud, lane: PackedVector2Array, mira: Vector2, middle: Vector2, scale: float
) -> void:
    var line := PackedVector2Array()
    for corner in lane:
        line.append(_on_map(corner, mira, middle, scale))
    var map := Hud.MAP.grow(-LANE_WIDE * 0.5 - 1.0)
    var frame := PackedVector2Array(
        [
            map.position,
            Vector2(map.end.x, map.position.y),
            map.end,
            Vector2(map.position.x, map.end.y)
        ]
    )
    for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, frame):
        hud.draw_polyline(piece, Color(Hud.INK, 0.6), LANE_WIDE + 3.0, true)
        hud.draw_polyline(piece, Color(CURRENT, 0.75), LANE_WIDE, true)


static func _on_map(point: Vector2, mira: Vector2, middle: Vector2, scale: float) -> Vector2:
    return middle + Vector2(point.x - mira.x, -(point.y - mira.y)) * scale
