extends SceneTree

## The ways by water between every two places of a region, as a table (to
## lay out the missions of a new region: what counts is the way by water,
## CONTRIBUTING.md, "Measure before changing mission data").
##
## Run:
##   $GODOT --headless --path . --script dev/missions/ways.gd -- --region=<id>


func _initialize() -> void:
    var region_id := Regions.HOME
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--region="):
            region_id = arg.trim_prefix("--region=")
    var world := World.new(Regions.data(region_id), MissionRunner.load_catalog(), 1)
    var region := world.region
    var ids: Array = region.places.keys()
    ids.sort()
    var header := "%-20s" % ""
    for k in ids.size():
        header += " %5d" % k
    print(header)
    for k in ids.size():
        var line := "%2d %-17s" % [k, str(ids[k]).left(17)]
        for other: String in ids:
            line += " %5.0f" % region.way_length(region.place(ids[k]), region.place(other))
        print(line)
    quit(0)
