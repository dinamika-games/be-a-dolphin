extends SceneTree

## Render the game's dolphin from the side, facing right, on a transparent
## background, as the sprite sheet of the loading screen
## (assets/sprites/loading/): a row of a swimming bout (the tail beating) and a
## row of a leap (the body arched, in the air).
##
## Run (with a window: the viewport must render):
##   $GODOT --path . --script dev/pictures/loading_dolphin_sheet.gd -- \
##     [<output.png>] [--frames=12] [--step=0.06] --no-camera
## Default output: assets/sprites/loading/dolphin_sheet.png.

const OUTPUT := "res://assets/sprites/loading/dolphin_sheet.png"
const CELL := Vector2i(512, 256)
## The dolphin's length in metres and the camera's distance from its side.
const LENGTH := 2.5
const DISTANCE := 5.2


func _initialize() -> void:
    var output := OUTPUT
    var frames := 12
    var step := 0.06
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--frames="):
            frames = int(arg.get_slice("=", 1))
        elif arg.begins_with("--step="):
            step = float(arg.get_slice("=", 1))
        elif not arg.begins_with("--"):
            output = arg
    _render(output, frames, step)


func _render(output: String, frames: int, step: float) -> void:
    var viewport := SubViewport.new()
    viewport.size = CELL * 2
    viewport.own_world_3d = true
    viewport.transparent_bg = true
    viewport.msaa_3d = Viewport.MSAA_8X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.7, 0.82, 0.92)
    environment.ambient_light_energy = 0.65
    var world := WorldEnvironment.new()
    world.environment = environment
    viewport.add_child(world)
    # The sun from above and a little in front, as over the sea.
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(70.0), 0.0)
    sun.light_energy = 1.25
    viewport.add_child(sun)
    var fill := DirectionalLight3D.new()
    fill.rotation = Vector3(deg_to_rad(30.0), deg_to_rad(110.0), 0.0)
    fill.light_energy = 0.35
    viewport.add_child(fill)
    # From the east (+X) looking west: the dolphin heading north (-Z) faces right.
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.size = LENGTH * 0.62
    camera.position = Vector3(DISTANCE, 0.0, 0.0)
    viewport.add_child(camera)
    camera.rotation = Vector3(0.0, PI * 0.5, 0.0)

    var dolphin := DolphinModel.new(LENGTH, true)
    viewport.add_child(dolphin)
    dolphin.body.stroke(4.0, 1.25)
    var sheet := Image.create(CELL.x * frames, CELL.y * 2, false, Image.FORMAT_RGBA8)
    for row in 2:
        var height := 0.0 if row == 0 else 1.0
        for column in frames:
            dolphin.pose(Vector2.ZERO, 0.0, 0.0, height, 3.5, step)
            # Centred in the cell: no bobbing or pitch of the sea (the screen moves it).
            dolphin.position = Vector3.ZERO
            dolphin.rotation = Vector3.ZERO
            if column % 4 == 0 and row == 0:
                dolphin.body.stroke(4.0, 1.25)
            await process_frame
            await RenderingServer.frame_post_draw
            var image := viewport.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            image.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
            sheet.blit_rect(
                image, Rect2i(Vector2i.ZERO, CELL), Vector2i(column * CELL.x, row * CELL.y)
            )
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output).get_base_dir())
    sheet.save_png(output)
    print("Wrote ", output, ": ", frames, " frames of ", CELL, " in 2 rows (swim, leap)")
    quit()
