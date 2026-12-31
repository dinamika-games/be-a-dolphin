extends "res://dev/rules/rule_test.gd"

## The regions the fast tier reads from the disk (dev/fast/kept_regions.gd) are
## those the game makes: one made anew here is the same in every variable, and
## in every cell of the grid of the ways; and changed data make another key.
## Run with `godot --headless --path . --script dev/rules/test_kept_regions.gd`.

const KeptRegions := preload("res://dev/fast/kept_regions.gd")
## The one quickest to make.
const REGION := "korcula"


func _initialize() -> void:
    var made := Region._load_region(REGION)
    var kept := KeptRegions.read(REGION)
    if kept == null:
        KeptRegions.write(made)
        kept = KeptRegions.read(REGION)
    _check(kept != null, "the region is not kept")
    if kept != null:
        var expected := KeptRegions.values_of(made)
        var values := KeptRegions.values_of(kept)
        _check(expected.size() > 10, "only %d variables are kept" % expected.size())
        _check(values.keys() == expected.keys(), "other variables are kept than Region has")
        for name: String in expected:
            _check(values.get(name) == expected[name], "%s is read back otherwise" % name)
        _check(made._nav.region == kept._nav.region, "the grid of the ways has another size")
        var others := 0
        for y in made.grid_size.y:
            for x in made.grid_size.x:
                var cell := Vector2i(x, y)
                if (
                    made._nav.is_point_solid(cell) != kept._nav.is_point_solid(cell)
                    or (
                        made._nav.get_point_weight_scale(cell)
                        != kept._nav.get_point_weight_scale(cell)
                    )
                ):
                    others += 1
        _check(others == 0, "%d cells of the grid of the ways are others" % others)
    var keys := {}
    for id in Regions.ids():
        keys[KeptRegions.key_of(id)] = true
    _check(keys.size() == Regions.ids().size(), "two regions have the same key")
    if failures == 0:
        print("PASS test_kept_regions")
    finish()


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
