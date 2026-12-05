extends SceneTree

## Take screenshots of a scene as it shows on a 1080p screen, for review.
##
## Run (on a virtual display, so no window pops up):
##   xvfb-run -a -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY \
##     $GODOT --path . --resolution 1920x1080 --script dev/pictures/screenshot.gd -- \
##     <scene> <prefix> <seconds,seconds,...> [the arguments of the scene]
## e.g. -- res://scenes/level/level.tscn shot 1,10 --no-camera --autopilot
## It writes <prefix>_<seconds>.png for each time.


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() < 3:
        push_error("Usage: -- <scene> <prefix> <seconds,...> [arguments]")
        quit(1)
        return
    var scene: PackedScene = load(args[0])
    var node := scene.instantiate()
    root.add_child(node)
    current_scene = node
    _shoot(args[1], args[2].split(","))


func _shoot(prefix: String, times: PackedStringArray) -> void:
    var elapsed := 0.0
    for time in times:
        var wait := float(time) - elapsed
        if wait > 0.0:
            await create_timer(wait).timeout
        elapsed = float(time)
        await process_frame
        await RenderingServer.frame_post_draw
        var image := root.get_texture().get_image()
        var path := "%s_%s.png" % [prefix, time]
        image.save_png(path)
        print("Wrote ", path)
    quit()
