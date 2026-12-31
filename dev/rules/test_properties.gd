extends "res://dev/rules/rule_test.gd"

## Property-based and metamorphic tests of the rules (CONTRIBUTING.md,
## "Testing"): what must hold whatever the player does, checked
## over random play, and relations between runs that must hold whatever the
## outcome is.
##
## * Invariants: random play (random strokes, banks and holds, with stretches
##   where she swims where the arrow points and answers whoever asks, so that
##   missions are taken and steps run) checked after every step of the world,
##   by the invariants (dev/rules/invariants.gd: Mira never ashore nor jumping,
##   scores in their bounds and never falling, a mission done always
##   rewarded, creatures never in the land, and the rest). A failing run is
##   shrunk to the shortest that still fails the same way (by leaving out
##   stretches of it, as delta debugging does), and printed with the step it
##   fails at.
## * Metamorphic: banking the other way gives the mirror of the way she swims
##   (the same speed, the opposite turn); halving the step of the game keeps
##   where she gets to within a few metres, and how full she is within a
##   hundredth.
##
## In the fast tier (`quick`), one play of 8 s; the metamorphic relations in full.
##
## Run with `godot --headless --path . --script dev/rules/test_properties.gd --
## [--episodes=4] [--seconds=180] [--seed=1]`.

const DT := 1.0 / 15.0
## One choice of the random player lasts this many steps (a second).
const SEGMENT := 15
## The share of the segments she follows the arrow, a stroke at the start of each.
const AIMED_SHARE := 0.5
## Shrinking replays at most this often.
const REPLAYS := 60
const REGION := "losinj"
## The invariants, checked after each step (shared with the other rule tests).
const Invariants := preload("res://dev/rules/invariants.gd")

var _catalog: Array[Mission] = []


## What the player does in one step of the world.
class Action:
    var supermans: int
    var bank: float
    var holding: bool

    func _init(strokes: int, player_bank: float, holds: bool) -> void:
        supermans = strokes
        bank = player_bank
        holding = holds


func _initialize() -> void:
    var episodes := 1 if quick else 4
    var seconds := 8.0 if quick else 180.0
    var seed_value := 1
    for arg in arguments:
        if arg.begins_with("--episodes="):
            episodes = int(arg.trim_prefix("--episodes="))
        elif arg.begins_with("--seconds="):
            seconds = float(arg.trim_prefix("--seconds="))
        elif arg.begins_with("--seed="):
            seed_value = int(arg.trim_prefix("--seed="))
    _catalog = MissionRunner.load_catalog()
    var started := Time.get_ticks_msec()
    for k in episodes:
        _episode(seed_value + k, int(seconds / DT))
    _mirror()
    _halved_step()
    print("in %.0f s" % ((Time.get_ticks_msec() - started) / 1000.0))
    if failures == 0:
        print("PASS test_properties")
    finish()


# --- Invariants over random play ------------------------------------------


func _world(seed_value: int) -> World:
    var world := World.new(Regions.data(REGION), _catalog, seed_value)
    world.begin()
    return world


## One random play; on a broken invariant, shrunk and reported.
func _episode(seed_value: int, steps: int) -> void:
    var world := _world(seed_value)
    var rng := RandomNumberGenerator.new()
    rng.seed = seed_value * 7919
    var actions: Array[Action] = []
    var checker := Invariants.new()
    checker.begin(world)
    var aimed := false
    var choice := Action.new(0, 0.0, false)
    for n in steps:
        if n % SEGMENT == 0:
            aimed = rng.randf() < AIMED_SHARE
            choice = Action.new(
                1 if rng.randf() < 0.4 else 0, rng.randf_range(-1.0, 1.0), rng.randf() < 0.2
            )
        var action := choice
        if aimed:
            var to := world.target()
            var bank := world.swimmer.steer_towards(to) if to != Vector2.INF else 0.0
            if world.conversation != null:
                bank = 1.0
            action = Action.new(1 if n % SEGMENT == 0 else 0, bank, false)
        elif n % SEGMENT != 0:
            # (A stroke only at the start of a segment.)
            action = Action.new(0, choice.bank, choice.holding)
        actions.append(action)
        world.step(DT, action.supermans, action.bank, action.holding)
        var all_broken := checker.check(world, DT, n)
        if not all_broken.is_empty():
            var broken: Invariants.Broken = all_broken[0]
            var shortest := _shrink(seed_value, actions, broken)
            _fail(
                (
                    (
                        "seed %d: %s at step %d (%s); shrunk from %d to %d steps,"
                        + " failing at step %d: %s"
                    )
                    % [
                        seed_value,
                        broken.invariant,
                        broken.step,
                        broken.seen,
                        actions.size(),
                        shortest[0],
                        shortest[1].step,
                        shortest[1].seen,
                    ]
                )
            )
            return
    print(
        (
            "  play %d: %.0f s held every invariant (%d missions done, %d rewards)"
            % [seed_value, steps * DT, checker.done, checker.rewards]
        )
    )


## Plays `actions` from a new world; the first broken invariant, or null.
func _replay(seed_value: int, actions: Array[Action]) -> Invariants.Broken:
    var world := _world(seed_value)
    var checker := Invariants.new()
    checker.begin(world)
    for n in actions.size():
        var action := actions[n]
        world.step(DT, action.supermans, action.bank, action.holding)
        var broken := checker.check(world, DT, n)
        if not broken.is_empty():
            return broken[0]
    return null


## Leaves out stretches of the play while it still breaks the same
## invariant, from halves down to single seconds: [steps, Broken].
func _shrink(seed_value: int, actions: Array[Action], broken: Invariants.Broken) -> Array:
    var current := actions.duplicate()
    var last := broken
    var chunk := current.size() / 2
    var replays := 0
    while chunk >= SEGMENT and replays < REPLAYS:
        var start := 0
        while start < current.size() and replays < REPLAYS:
            var candidate: Array[Action] = []
            candidate.assign(current.slice(0, start) + current.slice(start + chunk))
            replays += 1
            var again := _replay(seed_value, candidate)
            if again != null and again.invariant == broken.invariant:
                current = candidate
                last = again
            else:
                start += chunk
        chunk /= 2
    return [last.step + 1, last]


# --- Metamorphic relations -------------------------------------------------


## Mira in open water, kicking every 2 s and banking `bank`, for `seconds`
## at steps of `dt`: [where she ends, her heading, how full she is].
func _swim(region: Region, from: Vector2, bank: float, seconds: float, dt: float) -> Array:
    var swimmer := Swimmer.new()
    swimmer.position = from
    swimmer.heading = 0.3
    var hunger := Hunger.new()
    var time := 0.0
    var next_kick := 0.0
    while time < seconds - dt * 0.5:
        if time >= next_kick - dt * 0.5:
            swimmer.kick()
            next_kick += 2.0
        swimmer.step(dt, region, bank, false)
        hunger.step(dt, swimmer.speed)
        time += dt
    return [swimmer.position, swimmer.heading, hunger.full, swimmer.speed]


## Banking left and right: the same speed, the opposite turn, mirrored ways.
func _mirror() -> void:
    var region := Region.load_region(REGION)
    var from := _open_water(region)
    for bank: float in [0.3, 0.8]:
        var left := _swim(region, from, -bank, 20.0, DT)
        var right := _swim(region, from, bank, 20.0, DT)
        var turned_left := float(left[1]) - 0.3
        var turned_right := float(right[1]) - 0.3
        # Mirrored about her first heading: the way along it the same, across it opposite.
        var axis := Vector2(sin(0.3), cos(0.3))
        var a: Vector2 = left[0] - from
        var b: Vector2 = right[0] - from
        var along := absf(a.dot(axis) - b.dot(axis))
        var across := absf(a.cross(axis) + b.cross(axis))
        if absf(turned_left + turned_right) > 1.0e-3 or along > 0.05 or across > 0.05:
            _fail(
                (
                    (
                        "mirror, bank %.1f: turns %.4f and %.4f,"
                        + " the ways %.3f m apart along, %.3f across"
                    )
                    % [bank, turned_left, turned_right, along, across]
                )
            )
        elif absf(float(left[3]) - float(right[3])) > 1.0e-4:
            _fail("mirror, bank %.1f: speeds %.4f and %.4f" % [bank, left[3], right[3]])
        else:
            print("  mirror, bank %.1f: the ways mirror each other" % bank)


## Half the step: where she gets to, and how full she is, nearly the same.
func _halved_step() -> void:
    var region := Region.load_region(REGION)
    var from := _open_water(region)
    for bank: float in [0.0, 0.4]:
        var whole := _swim(region, from, bank, 30.0, DT)
        var half := _swim(region, from, bank, 30.0, DT * 0.5)
        var apart := (whole[0] as Vector2).distance_to(half[0])
        var swum := (whole[0] as Vector2).distance_to(from)
        var fuller := absf(float(whole[2]) - float(half[2]))
        if apart > maxf(3.0, swum * 0.03) or fuller > 0.01:
            _fail(
                (
                    "half the step, bank %.1f: %.1f m apart of %.0f m swum, fullness %.4f apart"
                    % [bank, apart, swum, fuller]
                )
            )
        else:
            print(
                (
                    "  half the step, bank %.1f: %.2f m apart of %.0f m swum, fullness %.5f apart"
                    % [bank, apart, swum, fuller]
                )
            )


## A point of the region's open sea with room around it for half a minute's swim.
func _open_water(region: Region) -> Vector2:
    var data := Regions.data(REGION)
    var best := region.place(data.open_sea)
    for place: String in region.places:
        var at: Vector2 = region.places[place]
        if region.distance(at) > region.distance(best):
            best = at
    return best


func _fail(message: String) -> void:
    failures += 1
    print("FAIL: " + message)
