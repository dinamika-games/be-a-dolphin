extends SceneTree

## Look at the dolphin close up, to judge its look and its gait: a sheet of
## frames of one bout of strokes, from the angle of the game (above and
## behind) and from the side, over the colour of the sea.
##
## Run:
##   $GODOT --path . --resolution 1920x1080 --script dev/pictures/dolphin_preview.gd -- \
##     <output.png> [far] [turn]
## `far` shows the far model; `turn` a turn to the right.

const COLUMNS := 8
const ROWS := 2
const STEP := 0.09
const CELL := 240
const WATER := Color(0.1, 0.42, 0.55)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [far] [turn]")
        quit(1)
        return
    _render(args[0], args.has("far"), args.has("turn"))


func _render(path: String, far: bool, turning: bool) -> void:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL * 2, CELL * 2)
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = WATER
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.78, 0.9)
    environment.ambient_light_energy = 0.55
    var world := WorldEnvironment.new()
    world.environment = environment
    viewport.add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(150.0), 0.0)
    sun.light_energy = 1.2
    viewport.add_child(sun)
    var camera := Camera3D.new()
    camera.fov = 40.0
    viewport.add_child(camera)

    var dolphin := DolphinModel.new(2.5, not far)
    viewport.add_child(dolphin)
    dolphin.body.stroke(4.0, 1.25)
    var sheet := Image.create(CELL * COLUMNS, CELL * ROWS, false, Image.FORMAT_RGBA8)
    var back := 40.0 if far else 5.0
    for column in COLUMNS:
        for row in ROWS:
            # Heading north (-Z): from behind and above, or from the side.
            dolphin.pose(Vector2.ZERO, 0.0, 1.0 if turning else 0.0, 0.0, 3.5, 0.0)
            if row == 0:
                camera.position = Vector3(0.0, back * 0.7, back)
            else:
                camera.position = Vector3(back * 1.2, 0.3, 0.0)
            camera.look_at(dolphin.position, Vector3.UP)
            await process_frame
            await RenderingServer.frame_post_draw
            var image := viewport.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            image.resize(CELL, CELL)
            sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
        dolphin.pose(Vector2.ZERO, 0.0, 1.0 if turning else 0.0, 0.0, 3.5, STEP)
    sheet.save_png(path)
    print("Wrote ", path)
    quit()
