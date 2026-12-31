extends "res://dev/rules/rule_test.gd"

## Nobody of the sea gets onto the land, by the rules alone (no
## mission), and the quick question for a clear line answers as the slow one:
##
## * two creatures pressed together by the coast push each other by less than a
##   millimetre a step; however many such pushes, none goes onto the land
##   (Region.move_by_water let the smallest moves through unchecked, and Pipo
##   was found on the cape by the pier of Veli Lošinj);
## * a dolphin that is on the land all the same (home by a pier: the distances
##   to the coast know no piers) slips back into the sea in its first step,
##   whatever it does;
## * Region.clear_line leaves out samples far from every coast: over many lines
##   it says what asking every sample says.
## * Region.to_sea never gives a place on the land, near any place of any region
##   (a dolphin of a pod began on the strip by Osor, too narrow for the grid);
## * a dolphin that flees, its nose at the rock, gets off the coast (the turn
##   from the coast cancelled the turn to the clear way: Pero swam against the
##   rock by Stiniva, and Dino by Veli Lošinj, to the end of a game of tag).
##
## Run with `godot --headless --path . --script dev/rules/test_ashore.gd`.

const REGION := "losinj"
const HOME := "veli_losinj"
## Small pushes: this far each (metres), so often, from this many places.
const PUSH := 0.0006
const PUSHES := 400
const PLACES := 60
const LINES := 3000
const AROUND := 72
## Where the two were held: the region, where, their heading, whom they fled.
const HELD: Array[Array] = [
    ["vis", Vector2(944.7, 113.9), Vector2(0.98, 0.2), Vector2(978.7, -74.0)],
    ["losinj", Vector2(1131.5, -2306.6), Vector2(-1.0, 0.0), Vector2(1426.5, -2098.8)],
]
## In this long (seconds) they must be this far from there (metres).
const FREE_IN := 8.0
const FREE_AT := 15.0


func _initialize() -> void:
    var region := Region.load_region(REGION)
    _check_pushes(region)
    _check_slips_back(region)
    _check_lines(region)
    _check_to_sea()
    _check_flees_off_the_coast()
    if failures == 0:
        print("PASS test_ashore")
    finish()


## Points at sea a few pushes from the land, all round the harbour, pushed
## straight at it.
func _check_pushes(region: Region) -> void:
    var home := region.place(HOME)
    var tried := 0
    for k in PLACES:
        # From the sea towards the land, halved down to the edge between them.
        var sea := home
        var land := home + Vector2.from_angle(k * TAU / PLACES) * 160.0
        if not region.is_land(land):
            continue
        while sea.distance_to(land) > PUSH * 3.0:
            var middle := sea.lerp(land, 0.5)
            if region.is_land(middle):
                land = middle
            else:
                sea = middle
        tried += 1
        var push := (land - sea).normalized() * PUSH
        for n in PUSHES:
            sea = region.move_by_water(sea, sea + push, 0.0)
        _check(not region.is_land(sea), "pushed onto the land at %s" % sea)
    _check(tried > PLACES / 4, "only %d places by the land to push at" % tried)


func _check_slips_back(region: Region) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 1
    var ashore := 0
    for pier in region.piers:
        # The end of the pier: at sea, by the distances to the coast.
        var at := pier.root + pier.out * (pier.shape().length - 2.0)
        if not region.is_land(at):
            continue
        ashore += 1
        for mode: Creature.Mode in [
            Creature.Mode.IDLE,
            Creature.Mode.WANDER,
            Creature.Mode.GO,
            Creature.Mode.FOLLOW,
            Creature.Mode.FLEE,
            Creature.Mode.CIRCLE,
        ]:
            var dolphin := Creature.new()
            dolphin.position = at
            dolphin.home = at
            dolphin.goal = at + pier.out * 30.0
            dolphin.target = at + pier.out * 30.0
            dolphin.mode = mode
            dolphin.step(1.0 / 15.0, region, rng)
            _check(
                not region.is_land(dolphin.position),
                "a dolphin in the mode %d stays on the pier at %s" % [mode, at]
            )
    _check(ashore > 0, "no pier to put a dolphin on")


func _check_lines(region: Region) -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var clear := 0
    for n in LINES:
        var at := Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * region.half_size
        var a := region.to_sea(at, 3.0)
        var far: float = [60.0, 400.0, 3000.0][n % 3]
        var b := region.to_sea(a + Vector2.from_angle(rng.randf() * TAU) * far * rng.randf(), 3.0)
        var clearance: float = [2.0, 4.0, 7.0, 14.0][n % 4]
        var is_clear := _every_sample(region, a, b, clearance)
        clear += 1 if is_clear else 0
        _check(
            region.clear_line(a, b, clearance) == is_clear,
            (
                "the line from %s to %s (%.0f m) is %sclear"
                % [a, b, clearance, "" if is_clear else "not "]
            )
        )
    _check(clear > LINES / 10 and clear < LINES * 9 / 10, "%d of %d lines clear" % [clear, LINES])


## Round every place of every region, as the pods are put round their homes.
func _check_to_sea() -> void:
    for id: String in Regions.ids():
        var region := Region.load_region(id)
        for place: String in region.places:
            for k in AROUND:
                var from := region.place(place) + Vector2.from_angle(k * TAU / AROUND) * 40.0
                var at := region.to_sea(from, 6.0)
                _check(not region.is_land(at), "%s: to_sea(%s) by %s is land" % [id, from, place])


func _check_flees_off_the_coast() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 1
    for held in HELD:
        var region := Region.load_region(held[0] as String)
        var from: Vector2 = held[1]
        var nose: Vector2 = held[2]
        var dolphin := Creature.new()
        dolphin.position = from
        dolphin.heading = atan2(nose.x, nose.y)
        dolphin.target = held[3]
        dolphin.mode = Creature.Mode.FLEE
        dolphin.top = 7.0
        dolphin.speed = 7.0
        var farthest := 0.0
        for k in int(FREE_IN * 15.0):
            dolphin.step(1.0 / 15.0, region, rng)
            farthest = maxf(farthest, dolphin.position.distance_to(from))
        _check(
            farthest > FREE_AT,
            (
                "%s: fleeing at %s, held at the coast (%.1f m in %.0f s)"
                % [held[0], from, farthest, FREE_IN]
            )
        )


## Region.clear_line, asking every sample.
func _every_sample(region: Region, a: Vector2, b: Vector2, clearance: float) -> bool:
    var steps := maxi(1, ceili(a.distance_to(b) / (Region.GRID * 0.5)))
    for k in range(1, steps):
        var point := a.lerp(b, float(k) / steps)
        var d := region.distance(point)
        if d < clearance:
            return false
        if (
            d < clearance + Region.GRID
            and (region.is_land(point) or region.is_land(point - (b - a) / (2.0 * steps)))
        ):
            return false
    return true


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        if failures <= 10:
            print("FAIL: " + message)
