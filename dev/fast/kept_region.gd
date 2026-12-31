extends Region

## A region of the fast tier (kept_regions.gd): the same region, but a way by
## water once found is remembered, from one run to the next. A way depends on the
## region alone and on its two ends, to the last bit; the tests ask for the same
## ways in every run, and finding them is most of what the static checker does.

const KeptRegion := preload("res://dev/fast/kept_region.gd")
## No more are kept than this (then only those of the last run).
const MOST := 20000

## Not while a test changes the grid of the ways itself (test_checker.gd).
var remembers := true
## [from, to] -> the way; and whether there is one at all.
var ways := {}
var reached := {}
## What else was made of the region, by whoever made it (MissionWalk).
var extras := {}
## Whether anything of these is new in this run, and the ways asked for in it.
var is_new := false
var _asked := {}


func way(a: Vector2, b: Vector2) -> PackedVector2Array:
    if not remembers:
        return super(a, b)
    var key := Vector4(a.x, a.y, b.x, b.y)
    var known: Variant = ways.get(key)
    if known == null:
        known = super(a, b)
        ways[key] = known
        is_new = true
    _asked[key] = true
    # (A copy: whoever asks may add to it.)
    return (known as PackedVector2Array).duplicate()


func reaches(a: Vector2, b: Vector2) -> bool:
    if not remembers:
        return super(a, b)
    var key := Vector4(a.x, a.y, b.x, b.y)
    if not reached.has(key):
        reached[key] = super(a, b)
        is_new = true
    return reached[key]


## The ways to keep, with those kept by another program meanwhile.
func ways_to_keep(others: Dictionary) -> Dictionary:
    var result := others.duplicate()
    result.merge(ways)
    if result.size() <= MOST:
        return result
    result.clear()
    for key: Vector4 in _asked:
        result[key] = ways[key]
    return result


## What `make` makes of the region: in the fast tier, what is kept of it under
## `name`, as long as the code of `maker` is the same.
static func made_of(region: Region, name: String, maker: Object, make: Callable) -> Variant:
    var kept := region as KeptRegion
    if kept == null:
        return make.call(region)
    var path := (maker.get_script() as Script).resource_path
    var key := "%s %s" % [name, FileAccess.get_md5(path)]
    if not kept.extras.has(key):
        kept.extras = {key: make.call(region)}
        kept.is_new = true
    return kept.extras[key]
