extends SceneTree

## Look at the Posidonia close up, to judge how it sways (seagrass.gdshader):
## a sheet of frames half a second apart, through two periods of the waves.
## The first row from the side, the second from above as the game's camera
## sees it, the third from above with Mira swimming over it from the left.
##
## Run (a window opens for a while):
##   $GODOT --path . --windowed --script dev/pictures/seagrass_preview.gd -- <output.png>

const COLUMNS := 8
const STEP := 0.625
const CELL := 320
const WATER := Color(0.05, 0.36, 0.52)
const DEPTH := 4.0


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png>")
        quit(1)
        return
    _render(args[0])


func _render(path: String) -> void:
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
    # The sand under it.
    var sand := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(12, 12)
    var sand_material := StandardMaterial3D.new()
    sand_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    sand_material.albedo_color = Color(0.42, 0.5, 0.42)
    plane.material = sand_material
    sand.mesh = plane
    sand.position.y = -DEPTH - 0.05
    viewport.add_child(sand)

    var mesh := Models.made_mesh(Seagrass.MODEL)
    var noise := FastNoiseLite.new()
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    noise.frequency = 0.02
    noise.fractal_octaves = 3
    var noise_map := NoiseTexture2D.new()
    noise_map.seamless = true
    noise_map.generate_mipmaps = true
    noise_map.noise = noise
    await noise_map.changed
    var material := ShaderMaterial.new()
    material.shader = load("res://scenes/sea/view/seagrass.gdshader")
    material.set_shader_parameter("atlas", Models.made_texture(mesh))
    material.set_shader_parameter("noise_map", noise_map)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = mesh
    multimesh.instance_count = 1
    multimesh.set_instance_transform(
        0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * Seagrass.SIZE), Vector3(0, -DEPTH, 0))
    )
    multimesh.set_instance_custom_data(0, Color(0.15, DEPTH, 0, 0))
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.material_override = material
    view.extra_cull_margin = 3.0
    viewport.add_child(view)

    var sheet := Image.create(CELL * COLUMNS, CELL * 3, false, Image.FORMAT_RGBA8)
    for row in 3:
        if row == 0:
            camera.look_at_from_position(Vector3(0, -DEPTH + 0.9, 6.0), Vector3(0, -DEPTH + 0.6, 0))
        else:
            camera.look_at_from_position(Vector3(0, 1.5, 4.5), Vector3(0, -DEPTH, 0))
        var start := Time.get_ticks_msec() / 1000.0
        for frame in COLUMNS:
            if row == 2:
                # Mira at the surface, swimming over it from the left at 3 m/s.
                var now := Time.get_ticks_msec() / 1000.0 - start
                material.set_shader_parameter("mira", Vector3(-5.0 + now * 3.0, -DEPTH + 2.5, 0))
                material.set_shader_parameter("mira_velocity", Vector3(3.0, 0, 0))
            await create_timer(STEP).timeout
            await RenderingServer.frame_post_draw
            var image := viewport.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(frame * CELL, row * CELL))
    sheet.save_png(path)
    print("Wrote ", path)
    quit()
