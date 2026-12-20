extends SceneTree

## Look at a lobster close up, to judge its legs: a sheet of frames, a tenth
## of a second apart, from the side (above) and from above (below), as it
## walks, and at the end of the row as it flips its tail.
##
## Run:
##   $GODOT --path . --resolution 1920x1080 --script dev/pictures/lobster_preview.gd -- <output.png>

const COLUMNS := 8
const CELL := 320
const WATER := Color(0.1, 0.45, 0.55)
const STEP := 0.1
## A cycle of the gait a second, as it walks at its pace.
const GAIT := 0.7


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png>")
        quit(1)
        return
    _render(args[0])


func _render(path: String) -> void:
    var source := Models.made_mesh("lobster")
    var rig := LobsterRig.new(source)
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/lobster.gdshader")
    material.set_shader_parameter("atlas", Models.made_texture(source))
    material.set_shader_parameter("roots", rig.roots)
    material.set_shader_parameter("tips", rig.tips)
    material.set_shader_parameter("steps", rig.steps)
    material.set_shader_parameter("veil", 0.0)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = rig.mesh
    multimesh.instance_count = 1
    multimesh.set_instance_transform(0, Transform3D.IDENTITY)
    var sheet := Image.create(CELL * COLUMNS, CELL * 2, false, Image.FORMAT_RGBA8)
    for row in 2:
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
        if row == 0:
            camera.look_at_from_position(Vector3(0.75, -0.02, 0.12), Vector3(0, -0.06, 0.12))
        else:
            camera.look_at_from_position(Vector3(0, 0.75, 0.1), Vector3(0, 0, 0.1), Vector3.FORWARD)
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.material_override = material
        view.extra_cull_margin = 1.0
        viewport.add_child(view)
        for frame in COLUMNS:
            var flipping := frame >= COLUMNS - 2
            var flip := 1.0 if frame == COLUMNS - 1 else (0.6 if flipping else 0.0)
            multimesh.set_instance_custom_data(
                0, Color(frame * STEP * GAIT, 0.0 if flipping else 1.0, flip, 0.0)
            )
            await process_frame
            await process_frame
            await RenderingServer.frame_post_draw
            var image := viewport.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(frame * CELL, row * CELL))
        viewport.queue_free()
    sheet.save_png(path)
    print("Wrote ", path)
    quit()
