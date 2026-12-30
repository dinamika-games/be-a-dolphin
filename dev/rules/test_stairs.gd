extends SceneTree

## All the stone stairs down into the water stand on the shore, in every
## region: those of the veterinarians (Vets) and of the quays (Sights). The
## whole upper end of the stairs (its middle and both corners) lies on the land
## as drawn, and their foot in the water. Only the coasts are read, nothing is
## drawn. Run with `godot --headless --path . --script dev/rules/test_stairs.gd`,
## for some regions with `-- --region=losinj,vis` (precommit.py runs them side by side).

const REGIONS := "res://data/regions"
## The shore as drawn is cut back this far behind the coast where stairs come
## down (Islands._shore_mesh).
const CUT_BACK := 0.4

var _failures: Array[String] = []
var _checked := 0


func _initialize() -> void:
    var from := Time.get_ticks_msec()
    var ids := DirAccess.get_directories_at(REGIONS)
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--region="):
            ids = arg.get_slice("=", 1).split(",")
    for id in ids:
        _check_region(id)
    if _checked == 0:
        _failures.append("no stairs found at all")
    for failure in _failures:
        printerr("FAIL ", failure)
    print(
        (
            "%s: %d stairs, %d faults, in %.1f s"
            % [", ".join(ids), _checked, _failures.size(), (Time.get_ticks_msec() - from) / 1000.0]
        )
    )
    quit(1 if not _failures.is_empty() else 0)


func _check_region(id: String) -> void:
    var data: RegionData = load("%s/%s/region.tres" % [REGIONS, id])
    var region := Region.load_region(id)
    var care := Care.new(region, data.vets)
    var stairs := Vets.stairs_of(care)
    for k in stairs.size():
        _check(region, stairs[k], "the veterinarian of %s (%s)" % [care.vets[k]["place"], id])
    # The quays' stairs, laid as in the game.
    var islands := Islands.new()
    islands.region = region
    islands.town_list = data.towns
    islands.towns.measure(islands)
    islands.sights.lay_stairs(islands)
    for one: Array in islands.sights.stairs:
        # (The ladders are in the list too, without a length.)
        if one.size() > 3:
            _check(region, one, "the quay at %s (%s)" % [(one[0] as Vector2).round(), id])
    for part: Node in [islands.sights, islands.towns, islands.trees, islands.ladders]:
        part.free()
    islands.free()


## `stairs`: [foot, out, width, length].
func _check(region: Region, stairs: Array, whose: String) -> void:
    var foot: Vector2 = stairs[0]
    var out: Vector2 = stairs[1]
    var top := foot - out * float(stairs[3])
    var side := out.orthogonal() * float(stairs[2]) * 0.5
    var off := -INF
    for corner: Vector2 in [top, top + side, top - side]:
        off = maxf(off, region.coast_distance(corner))
    var wet := region.coast_distance(foot)
    _checked += 1
    if off > -CUT_BACK:
        _failures.append("the stairs of %s end %.1f m off the shore" % [whose, off + CUT_BACK])
    if wet < 0.0:
        _failures.append("the foot of the stairs of %s is %.1f m ashore" % [whose, -wet])
