extends SceneTree

## Look at an octopus close up, to judge how it moves (OctopusMotion): a
## sheet of frames, a row each for crawling (seen from above and behind,
## the camera following), resting (an arm now and then feels about) and
## hiding, on a plain sandy floor.
##
## Run:
##   $GODOT --path . --windowed --display-driver x11 --script dev/pictures/octopus_preview.gd -- \
##     <output.png> [model] [seconds between frames]

const COLUMNS := 8
const CELL := 360
const WATER := Color(0.1, 0.45, 0.55)
const SAND := Color(0.76, 0.7, 0.55)
const DT := 1.0 / 60.0


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [model] [seconds]")
        quit(1)
        return
    _render(
        args[0],
        args[1] if args.size() > 1 else "octopus",
        float(args[2]) if args.size() > 2 else 0.5
    )


func _render(path: String, file: String, every: float) -> void:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL, CELL)
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = WATER
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    viewport.add_child(world_environment)
    var floor_mesh := PlaneMesh.new()
    floor_mesh.size = Vector2(40, 40)
    var sand := StandardMaterial3D.new()
    sand.albedo_color = SAND
    sand.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    floor_mesh.material = sand
    var ground := MeshInstance3D.new()
    ground.mesh = floor_mesh
    ground.position.y = -0.002
    viewport.add_child(ground)
    var camera := Camera3D.new()
    camera.fov = 40.0
    viewport.add_child(camera)
    var octopus := OctopusMotion.new(file, 0.6, 3)
    octopus.use_shader(load("res://scenes/sea/view/octopus.gdshader"))
    viewport.add_child(octopus.node)
    var sheet := Image.create(CELL * COLUMNS, CELL * 3, false, Image.FORMAT_RGBA8)
    for row in 3:
        octopus.position = Vector2.ZERO
        octopus.heading = 0.0
        octopus.hiding = 0.0
        octopus.goal = Vector2(0.0, 3.0) if row == 0 else Vector2.INF
        # Settle first.
        for k in 60:
            octopus.update(DT)
        for frame in COLUMNS:
            var steps := roundi(every / DT)
            for k in steps:
                if row == 2:
                    octopus.hiding = clampf(float(frame) / 3.0, 0.0, 1.0)
                octopus.update(DT)
            var at := Vector3(octopus.position.x, 0.0, -octopus.position.y)
            if row == 0:
                camera.look_at_from_position(at + Vector3(0.0, 0.75, 0.55), at)
            else:
                camera.look_at_from_position(at + Vector3(0.0, 0.85, 0.35), at)
            await process_frame
            await process_frame
            await RenderingServer.frame_post_draw
            var image := viewport.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(frame * CELL, row * CELL))
    sheet.save_png(path)
    print("Wrote ", path)
    quit()
