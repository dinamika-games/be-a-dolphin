class_name PanelPlace
extends RefCounted

## Where the camera panel sits on the screen (DESIGN.md, section 10): it
## never covers the players' dolphins, as in Steppe Rescue (HudLayout) and
## Baugenossen (the inset out of the hook's way). Its home is the top right;
## when a dolphin comes near it, it glides to the nearest spot that is clear of
## every dolphin (the bottom right, then the bottom left: the top left holds
## the map), and back home once the dolphins have been clearly away from there
## for a while.

## The panel's size and its spots on the 1920 x 1080 screen, home first.
const SIZE := Vector2(512.0, 384.0)
const SPOTS: Array[Vector2] = [
    Vector2(1920.0 - 512.0 - 24.0, 24.0),
    Vector2(1920.0 - 512.0 - 24.0, 1080.0 - 384.0 - 24.0),
    Vector2(24.0, 1080.0 - 384.0 - 24.0),
]
## A dolphin this near the panel (pixels) sends it away...
const NEAR := 40.0
## ...and it comes home only when they are all this far from home,
const AWAY := 140.0
## for this long (seconds).
const HOME_AFTER := 1.5
## How quickly it glides (per second).
const GLIDE := 6.0

## The spot it is gliding to, and where it is now.
var target: Vector2 = SPOTS[0]
var at: Vector2 = SPOTS[0]
var _clear_for := 0.0


## The panel's rectangle now.
func rect() -> Rect2:
    return Rect2(at, SIZE)


## Move it on by `dt`, away from the dolphins' boxes on the screen.
func step(dt: float, dolphins: Array[Rect2]) -> void:
    if covers(target, dolphins, NEAR):
        target = best_spot(target, dolphins)
        _clear_for = 0.0
    elif target != SPOTS[0]:
        if covers(SPOTS[0], dolphins, AWAY):
            _clear_for = 0.0
        else:
            _clear_for += dt
            if _clear_for >= HOME_AFTER:
                target = SPOTS[0]
                _clear_for = 0.0
    at = at.lerp(target, 1.0 - exp(-dt * GLIDE))
    if at.distance_to(target) < 0.5:
        at = target


## Whether the panel at `spot` comes within `margin` of any of the boxes.
static func covers(spot: Vector2, dolphins: Array[Rect2], margin: float) -> bool:
    var panel := Rect2(spot, SIZE).grow(margin)
    for box in dolphins:
        if panel.intersects(box):
            return true
    return false


## The clear spot nearest to `from` (home first among equals); if none is
## clear, the one that covers the least of the dolphins.
static func best_spot(from: Vector2, dolphins: Array[Rect2]) -> Vector2:
    var best := from
    var best_cost := INF
    for spot in SPOTS:
        var cost := from.distance_to(spot)
        if covers(spot, dolphins, NEAR):
            var hidden := 0.0
            for box in dolphins:
                hidden += Rect2(spot, SIZE).intersection(box).get_area()
            cost = 1.0e6 + hidden
        if cost < best_cost:
            best_cost = cost
            best = spot
    return best
