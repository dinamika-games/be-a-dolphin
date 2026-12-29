extends SceneTree

## Render the game's dolphin from the side, facing right, on a transparent
## background, as the sprite sheet of the loading screen
## (assets/sprites/loading/): FRAMES of one whole beat of the tail (the last
## runs into the first again), then FRAMES of a leap (the tail held, the body
## arched in the air), which starts and ends in the first pose of the beat.
##
## Run (with a window: the viewport must render):
##   $GODOT --path . --script dev/pictures/loading_dolphin_sheet.gd -- \
##     [<output.png>] --no-camera
## Default output: assets/sprites/loading/dolphin_sheet.png.

const OUTPUT := "res://assets/sprites/loading/dolphin_sheet.png"
const CELL := Vector2i(512, 256)
## (The same in LoadingCover.)
const FRAMES := 24
const COLUMNS := 6
## How strongly the tail beats (DolphinBody.stroke).
const STRENGTH := 1.25
## How far the body bends at the top of the leap (DolphinBody.arch).
const LEAP_ARCH := 1.6
## The dolphin's length in metres and the camera's distance from its side.
const LENGTH := 2.5
const DISTANCE := 5.2


func _initialize() -> void:
    var output := OUTPUT
    for arg in OS.get_cmdline_user_args():
        if not arg.begins_with("--"):
            output = arg
    _render(output)


func _render(output: String) -> void:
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
    var rows := ceili(2.0 * FRAMES / COLUMNS)
    var sheet := Image.create(CELL.x * COLUMNS, CELL.y * rows, false, Image.FORMAT_RGBA8)
    for leaping: bool in [false, true]:
        for k in FRAMES:
            var f := float(k) / FRAMES
            var up := sin(PI * f) if leaping else 0.0
            # The beat is set by hand (and the pose takes no time), so that it closes.
            # (The gait beats harder down than up, with a jump in between that
            # the slow beat of the loading screen would show: evened out here.)
            var down := cos(TAU * (f - DolphinBody.WAVE_LAG)) < 0.0
            var even := DolphinBody.DOWNSTROKE if down else DolphinBody.UPSTROKE
            dolphin.body.set("_phase", f)
            dolphin.body.set("_amplitude", STRENGTH * (1.0 - 0.8 * up) / even)
            dolphin.pose(Vector2.ZERO, 0.0, 0.0, up, 3.5, 0.0)
            if leaping:
                # In a leap the whole body bends along the arc.
                dolphin.body.arch = LEAP_ARCH * up
                dolphin.body.apply(dolphin.get("_skeleton") as Skeleton3D)
            # Centred in the cell: no bobbing or pitch of the sea (the screen moves it).
            dolphin.position = Vector3.ZERO
            dolphin.rotation = Vector3.ZERO
            await process_frame
            await RenderingServer.frame_post_draw
            var image := viewport.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            image.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
            var cell := k + (FRAMES if leaping else 0)
            var place := Vector2i(cell % COLUMNS, floori(float(cell) / COLUMNS))
            sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), place * CELL)
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output).get_base_dir())
    sheet.save_png(output)
    print("Wrote ", output, ": 2 x ", FRAMES, " frames of ", CELL, " (swim, leap)")
    quit()
