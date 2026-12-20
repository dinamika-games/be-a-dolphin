extends SceneTree

## Render the picture of the game's icon from the game's own models: Mira
## leaping from the turquoise sea of Lošinj, a green island behind her, the
## summer sky above. dev/icon/make_icon.py runs this and makes the icons of it.
##
## Run:
##   $GODOT --path . --resolution 1024x1024 --script dev/icon/render_icon.gd -- <output.png>

const SIZE := 1024


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png>")
        quit(1)
        return
    var viewport := SubViewport.new()
    viewport.size = Vector2i(SIZE, SIZE)
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_8X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)

    var sky := ProceduralSkyMaterial.new()
    sky.sky_top_color = Color(0.08, 0.3, 0.68)
    sky.sky_horizon_color = Color(0.45, 0.66, 0.88)
    sky.ground_horizon_color = Color(0.32, 0.52, 0.66)
    sky.ground_bottom_color = Color(0.02, 0.25, 0.4)
    sky.sun_angle_max = 20.0
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.sky.sky_material = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.76, 0.9)
    environment.ambient_light_energy = 0.5
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world := WorldEnvironment.new()
    world.environment = environment
    viewport.add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(-35.0), deg_to_rad(60.0), 0.0)
    sun.light_energy = 1.0
    viewport.add_child(sun)

    # The sea, shining.
    var sea := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(6000, 6000)
    sea.mesh = plane
    var water := StandardMaterial3D.new()
    water.albedo_color = Color(0.01, 0.24, 0.36)
    water.roughness = 0.12
    # Small waves, catching the sun.
    var waves := NoiseTexture2D.new()
    waves.seamless = true
    waves.as_normal_map = true
    waves.bump_strength = 4.0
    waves.width = 512
    waves.height = 512
    var noise := FastNoiseLite.new()
    noise.frequency = 0.03
    waves.noise = noise
    water.normal_enabled = true
    water.normal_texture = waves
    water.normal_scale = 0.6
    water.uv1_scale = Vector3(900, 900, 1)
    sea.material_override = water
    viewport.add_child(sea)
    # The island behind, green over pale rock.
    for part: Array in [
        [Vector3(-70, -2.0, 26), Vector3(60, 9, 26), Color(0.16, 0.32, 0.17)],
        [Vector3(-70, -2.6, 26), Vector3(64, 5.6, 28), Color(0.62, 0.58, 0.5)],
        [Vector3(-95, -2.0, -14), Vector3(40, 6, 20), Color(0.2, 0.36, 0.2)],
    ]:
        var hill := MeshInstance3D.new()
        hill.mesh = SphereMesh.new()
        hill.position = part[0]
        hill.scale = part[1]
        var ground := StandardMaterial3D.new()
        ground.albedo_color = part[2]
        ground.roughness = 0.9
        hill.material_override = ground
        viewport.add_child(hill)

    # Mira in her leap, her nose up, the water falling from her tail.
    var mira := DolphinModel.new(2.5, true)
    viewport.add_child(mira)
    for k in 40:
        mira.pose(Vector2.ZERO, 0.0, 0.0, 1.0, 6.0, 1.0 / 30.0)
    mira.position = Vector3(0, 1.25, 0)
    mira.rotation = Vector3(0.55, 0.0, 0.0)
    var drop_material := StandardMaterial3D.new()
    drop_material.albedo_color = Color(0.92, 0.97, 1.0, 0.75)
    drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    drop_material.roughness = 0.05
    drop_material.emission_enabled = true
    drop_material.emission = Color(0.35, 0.45, 0.5)
    var rng := RandomNumberGenerator.new()
    rng.seed = 3
    for k in 70:
        var drop := MeshInstance3D.new()
        var ball := SphereMesh.new()
        ball.radius = rng.randf_range(0.012, 0.035)
        ball.height = ball.radius * 2.0
        drop.mesh = ball
        drop.material_override = drop_material
        var t := rng.randf()
        # Falling from the tail in a thin arc, spreading as they fall.
        drop.position = Vector3(
            rng.randf_range(-0.1, 0.1) * (1.0 + t),
            0.05 + (1.0 - t) * 0.55,
            0.98 + t * 0.35 + rng.randf_range(-0.08, 0.08) * (0.5 + t)
        )
        viewport.add_child(drop)

    var camera := Camera3D.new()
    camera.fov = 30.0
    viewport.add_child(camera)
    camera.look_at_from_position(Vector3(4.8, 1.3, -0.95), Vector3(0, 1.18, 0.02))
    for k in 4:
        await process_frame
    await RenderingServer.frame_post_draw
    var image := viewport.get_texture().get_image()
    image.convert(Image.FORMAT_RGBA8)
    image.save_png(args[0])
    print("Wrote ", args[0])
    quit()
