extends SceneTree

## Pictures of the loading screen (LoadingCover) at given times of the
## dolphin's crossing, side by side at their real pixels, and how long a frame
## takes to draw at each size (DrawnSize).
##
## Run (with a window: the viewport must render):
##   $GODOT --path . --windowed --script dev/pictures/loading_preview.gd -- \
##     <prefix> <seconds,seconds,...> [--level=N] [--story] [--locale=de] --no-camera
## It writes <prefix>_<seconds>.png for each time.

const FRAMES := 30


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() < 2:
        push_error("Usage: -- <prefix> <seconds,...> [--level=N]")
        quit(1)
        return
    var level := 0
    for arg in args:
        if arg.begins_with("--level="):
            level = int(arg.get_slice("=", 1))
    _shoot(args[0], args[1].split(","), level)


func _shoot(prefix: String, times: PackedStringArray, level: int) -> void:
    await process_frame
    var args := OS.get_cmdline_user_args()
    for arg in args:
        if arg.begins_with("--locale="):
            TranslationServer.set_locale(arg.get_slice("=", 1))
    var word := String(TranslationServer.translate("Diving in..."))
    var cover := LoadingCover.open(self, word, "", args.has("--story"))
    LoadingCover.stage("islands")
    # Drawn by hand from here on, at the times asked.
    cover.set_process(false)
    await process_frame
    await process_frame
    var picture: SubViewport = cover.get("_picture")
    for each in DrawnSize.WIDTHS.size():
        picture.size = DrawnSize.of(LoadingCover.SCREEN, each)
        _draw(cover, 1.0)
        root.get_texture().get_image()
        var from := Time.get_ticks_usec()
        for k in FRAMES:
            _draw(cover, 1.0 + k * 0.1)
        # (Reading the picture waits for the graphics card.)
        root.get_texture().get_image()
        print(picture.size, ": ", (Time.get_ticks_usec() - from) / 1000.0 / FRAMES, " ms a frame")
    picture.size = DrawnSize.of(LoadingCover.SCREEN, level)
    for time in times:
        _draw(cover, float(time))
        root.get_texture().get_image().save_png("%s_%s.png" % [prefix, time])
    quit()


func _draw(cover: LoadingCover, seconds: float) -> void:
    cover.call("_move", int(cover.get("_started")) + roundi(seconds * 1000.0))
    RenderingServer.force_draw(true, 0.01)
