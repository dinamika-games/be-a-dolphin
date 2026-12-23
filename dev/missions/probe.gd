extends SceneTree

## Measure before changing mission data (CONTRIBUTING.md, "Testing in
## tiers"): prints, in a second, the numbers a change to a mission depends on.
##
## * The way by water from a place (`--from`, default the pod's home) to
##   every place of the region, and the straight line: what counts is the way
##   by water (round an island it can be four times the straight line).
## * The story missions: the reputation step each needs, the points each
##   gives, and the points the story alone has given by then, against what
##   the step needs (what is left must come from errands).
##
## Run:
##   $GODOT --headless --path . --script dev/missions/probe.gd -- [--from=<place>]
## (the region is that of the place: --from=brijuni measures Istria).


func _initialize() -> void:
    var from := ""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--from="):
            from = arg.trim_prefix("--from=")
    # The region of the place (place ids are unique in the whole game).
    var region_id := Regions.of_place(from) if from != "" else Regions.HOME
    var data := Regions.data(region_id if region_id != "" else Regions.HOME)
    var world := World.new(data, MissionRunner.load_catalog(), 1)
    if from == "":
        from = data.home
    var region := world.region
    if not region.has_place(from):
        print("No place %s" % from)
        quit(2)
        return
    var start := region.place(from)
    var rows: Array = []
    for id: String in region.places:
        var at := region.place(id)
        rows.append([id, region.way_length(start, at), start.distance_to(at)])
    rows.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1])
    print("From %s, by water (straight line):" % from)
    for row: Array in rows:
        print("  %-18s %6.0f m  (%5.0f m)" % row)

    print("\nStory missions: step needed, points given, story points by then / needed:")
    var given := 0
    for mission in world.runner.catalog:
        if not mission.story:
            continue
        var needed := int(Reputation.STARTS[mission.reputation - 1])
        print(
            (
                "  %2d %-22s step %2d   +%2d   %3d / %3d%s"
                % [
                    mission.number,
                    mission.title,
                    mission.reputation,
                    mission.reputation_points,
                    given,
                    needed,
                    "   (%d from errands in all)" % (needed - given) if needed > given else ""
                ]
            )
        )
        given += mission.reputation_points
    quit(0)
