class_name Fish
extends RefCounted

## A fish of a shoal (DESIGN.md, section 4): it swims around the place of its
## shoal and flees when Mira comes near. A caught fish comes back after a while,
## where its shoal lives.

## A fish notices Mira this near, and flees.
const NOTICE := 8.0


## What each kind of fish is: its speed (metres per second), how much it fills
## Mira, how much experience it gives, how long until it comes back (seconds),
## and how long it is (metres).
class Kind:
    var speed: float
    var food: float
    var xp: int
    var back: float
    var length: float

    func _init(top: float, fills: float, experience: int, comes_back: float, long: float) -> void:
        speed = top
        food = fills
        xp = experience
        back = comes_back
        length = long


## Kind name -> Kind.
## (A child who moves little swims at about 2.5 m/s at the first level, and must
## still catch the first fish, the mullets. Half as fast since 2026-12-30: with
## real supermans, they were still too hard to catch.)
static var kinds: Dictionary = {
    "mullet": Kind.new(1.05, 0.3, 3, 50.0, 0.35),
    "sea_bream": Kind.new(1.15, 0.3, 3, 50.0, 0.3),
    "sardine": Kind.new(1.35, 0.12, 1, 25.0, 0.15),
    "garfish": Kind.new(1.5, 0.25, 4, 60.0, 0.6),
    "flatfish": Kind.new(0.75, 0.3, 3, 60.0, 0.3),
    "hake": Kind.new(1.05, 0.4, 5, 70.0, 0.5),
    # The dentex of the far islands (Vis): fast and clever, the hunters' fish.
    "dentex": Kind.new(1.45, 0.45, 6, 80.0, 0.6),
}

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
    var fast := (kinds[kind] as Kind).speed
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
    # (A fish of a shoal the pod herded to a hungry dolphin, `back` 1.0e9,
    # never comes back: World._step_fish drops it.)
    if back < 1.0e8:
        back = (kinds[kind] as Kind).back


## The kind of fish of that name, null if there is none.
static func kind_of(name: String) -> Kind:
    return kinds.get(name)
