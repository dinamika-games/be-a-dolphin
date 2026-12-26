class_name Fish
extends RefCounted

## A fish of a shoal (DESIGN.md, section 4): it swims around the place of its
## shoal and flees when Mira comes near. A caught fish comes back after a while,
## where its shoal lives.

## What each kind of fish is: its speed (metres per second), how much it fills
## Mira, how much experience it gives, and how long until it comes back.
const KINDS := {
    "mullet": {"speed": 3.5, "food": 0.3, "xp": 3, "back": 50.0, "length": 0.35},
    "sea_bream": {"speed": 3.8, "food": 0.3, "xp": 3, "back": 50.0, "length": 0.3},
    "sardine": {"speed": 4.5, "food": 0.12, "xp": 1, "back": 25.0, "length": 0.15},
    "garfish": {"speed": 5.0, "food": 0.25, "xp": 4, "back": 60.0, "length": 0.6},
    "flatfish": {"speed": 2.5, "food": 0.3, "xp": 3, "back": 60.0, "length": 0.3},
    "hake": {"speed": 3.5, "food": 0.4, "xp": 5, "back": 70.0, "length": 0.5},
    # The dentex of the far islands (Vis): fast and clever, the hunters' fish.
    "dentex": {"speed": 4.8, "food": 0.45, "xp": 6, "back": 80.0, "length": 0.6},
}
## A fish notices Mira this near, and flees.
const NOTICE := 8.0

var kind := "mullet"
var position := Vector2.ZERO
var heading := 0.0
var speed := 0.0
## Where its shoal lives, and how far around.
var anchor := Vector2.ZERO
var radius := 20.0
var alive := true
## The time until a caught fish comes back.
var back := 0.0
## Each fish swims its own little circle around the shoal.
var phase := 0.0
## Near Mira the shoal steers it (Shoal.school): the speed it wants (metres a
## second, INF when it swims its circle), and how frightened it is.
var flock := Vector2.INF
var fright := 0.0


func step(dt: float, region: Region, mira: Vector2, rng: RandomNumberGenerator) -> void:
    if not alive:
        back -= dt
        if back <= 0.0:
            alive = true
            position = region.to_sea(
                anchor + Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * radius, 3.0
            )
        return
    phase += dt * 0.35
    var fast: float = KINDS[kind]["speed"]
    var aim := anchor + Vector2(cos(phase), sin(phase * 1.3)) * radius
    var wanted := fast * 0.3
    var to_mira := position - mira
    if flock != Vector2.INF:
        aim = position + flock.normalized() * 10.0
        wanted = clampf(flock.length(), fast * 0.2, fast)
    elif to_mira.length() < NOTICE:
        aim = position + to_mira.normalized() * 10.0
        wanted = fast
    elif position.distance_to(anchor) > radius * 2.5:
        aim = anchor
        wanted = fast * 0.6
    var to := aim - position
    var turn := wrapf(atan2(to.x, to.y) - heading, -PI, PI)
    heading = wrapf(heading + clampf(turn, -1.0, 1.0) * 5.0 * dt, -PI, PI)
    speed += (wanted - speed) * (1.0 - exp(-dt / 0.3))
    var next := position + Vector2(sin(heading), cos(heading)) * speed * dt
    if region.distance(next) > 1.5:
        position = next
    else:
        heading += PI * 0.5


func catch() -> void:
    alive = false
    back = KINDS[kind]["back"]
