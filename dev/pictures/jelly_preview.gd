extends SceneTree

## Look at a jellyfish close up, to judge its tentacles: a sheet of frames,
## a fifth of a second apart, from the side, over the colour of the sea, with
## its tentacles moved by the water (JellyRig). With `wake`, Mira swims past.
##
## Run:
##   $GODOT --path . --resolution 1920x1080 --script dev/pictures/jelly_preview.gd -- \
##     <output.png> [wake]

const COLUMNS := 8
const ROWS := 2
const STEP := 0.2
const CELL := 320
const SIZE := 5.0
const WATER := Color(0.05, 0.36, 0.52)
const FPS := 30.0


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [wake]")
        quit(1)
        return
    _render(args[0], args.has("wake"))


func _render(path: String, wake: bool) -> void:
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
    var camera := Camera3D.new()
    viewport.add_child(camera)
    camera.look_at_from_position(Vector3(0, -0.8, 1.9), Vector3(0, -0.8, 0))

    var source := Models.made_mesh("jellyfish")
    var rig := JellyRig.new(source)
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/jellyfish.gdshader")
    material.set_shader_parameter("atlas", Models.made_texture(source))
    material.set_shader_parameter("sim", rig.texture)
    material.set_shader_parameter("chain_length", rig.chain_length)
    material.set_shader_parameter("veil", 0.15)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = rig.mesh
    multimesh.instance_count = 1
    multimesh.set_instance_transform(
        0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SIZE), Vector3.ZERO)
    )
    var pixel := 1.9 * 2.0 * tan(deg_to_rad(camera.fov) * 0.5) / CELL / SIZE
    multimesh.set_instance_custom_data(0, Color(0.0, 0.0, 1.0, pixel))
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.material_override = material
    view.extra_cull_margin = 2.0
    viewport.add_child(view)

    var sheet := Image.create(CELL * COLUMNS, CELL * ROWS, false, Image.FORMAT_RGBA8)
    var jelly: Array[Dictionary] = [
        {"index": 0, "phase": 0.0, "row": 0, "yaw": 0.0, "at": Vector2.ZERO}
    ]
    var now := 0.0
    # Settle first, then shoot.
    for k in int(4.0 * FPS):
        now += 1.0 / FPS
        rig.simulate(jelly, 1.0 / FPS, now, Vector2(100, 0), Vector2.ZERO, SIZE)
    for frame in COLUMNS * ROWS:
        for k in int(STEP * FPS):
            now += 1.0 / FPS
            # Mira swims past from the left, a metre in front of it.
            var mira := Vector2(-6.0 + (now - 4.0) * 3.0, 1.0) if wake else Vector2(100, 0)
            rig.simulate(
                jelly, 1.0 / FPS, now, mira, Vector2(3.0, 0.0) if wake else Vector2.ZERO, SIZE
            )
        material.set_shader_parameter("now", now)
        await process_frame
        await process_frame
        await RenderingServer.frame_post_draw
        var image := viewport.get_texture().get_image()
        image.convert(Image.FORMAT_RGBA8)
        sheet.blit_rect(
            image,
            Rect2i(0, 0, CELL, CELL),
            Vector2i((frame % COLUMNS) * CELL, (frame / COLUMNS) * CELL)
        )
    sheet.save_png(path)
    print("Wrote ", path)
    quit()
