extends SceneTree

## Pictures of the wrecks of a region in the sea, as the game draws them: Mira
## at the surface before each wreck, looking along it (Sea.start_at
## wreck:<place>), at noon in calm weather, the HUD hidden; then, with
## --dive, down at it (Dives). One picture a wreck: <prefix>_<place>.png.
##
## Run (a window opens; loading a region takes minutes when the machine is busy):
##   $GODOT --path . --windowed --display-driver x11 --resolution 1280x720 \
##       --script dev/pictures/wrecks_in_sea.gd -- <prefix> <region> [--dive] --no-camera

## Frames to wait after moving Mira (the camera follows, the bed moves along).
const SETTLE := 90


func _initialize() -> void:
    _run()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() < 2:
        push_error("Usage: -- <prefix> <region> [--dive]")
        quit(1)
        return
    var places: Array[String] = []
    for spot in Dives.spots(Region.load_region(args[1])):
        places.append(spot["place"])
    if places.is_empty():
        push_error("No wrecks in %s" % args[1])
        quit(1)
        return
    var sea: Sea = (load("res://scenes/sea/sea.tscn") as PackedScene).instantiate()
    sea.new_voyage = true
    sea.saves = false
    sea.shows_hud = false
    sea.clock = 0.5
    sea.weather = "calm"
    sea.start_at = "wreck:" + places[0]
    root.add_child(sea)
    current_scene = sea
    while sea.world == null:
        await process_frame
    for place in places:
        StartAt.place(sea.world, "wreck:" + place, null)
        var dives := sea.world.dives
        if "--dive" in args:
            for k in dives.wrecks.size():
                if dives.wrecks[k]["place"] == place:
                    dives.diving = true
                    dives.wreck = k
                    dives.depth = Dives.DEPTH
        for k in SETTLE:
            sea.world.swimmer.speed = 0.0
            dives.breath = 1.0
            await process_frame
        await RenderingServer.frame_post_draw
        var path := "%s_%s.png" % [args[0], place]
        root.get_texture().get_image().save_png(path)
        print("Wrote ", path)
    quit()
