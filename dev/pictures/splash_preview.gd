extends SceneTree

## Pictures of a splash of the sea (Splashes) as the camera of the game sees
## it, on a plain sheet of water: one for each age asked.
##
## Run (with a window: the viewport must render):
##   $GODOT --path . --windowed --resolution 1920x1080 \
##     --script dev/pictures/splash_preview.gd -- <prefix> <seconds,seconds,...> \
##     [--strength=1.6] --no-camera
## It writes <prefix>_<seconds>.png for each age.


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    var strength := 1.6
    for arg in args:
        if arg.begins_with("--strength="):
            strength = float(arg.get_slice("=", 1))
    _shoot(args[0], args[1].split(","), strength)


func _shoot(prefix: String, times: PackedStringArray, strength: float) -> void:
    var water := MeshInstance3D.new()
    var sheet := PlaneMesh.new()
    sheet.size = Vector2(200.0, 200.0)
    water.mesh = sheet
    var colour := StandardMaterial3D.new()
    colour.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    colour.albedo_color = Color(0.13, 0.5, 0.58)
    water.material_override = colour
    root.add_child(water)
    var camera := Camera3D.new()
    root.add_child(camera)
    camera.fov = 58.0
    camera.look_at_from_position(
        Vector3(0.0, ChaseCamera.UP, ChaseCamera.BACK), Vector3(0.0, 0.0, -ChaseCamera.AHEAD)
    )
    var dolphin := DolphinModel.new(2.5, true)
    root.add_child(dolphin)
    dolphin.pose(Vector2(0.0, 0.8), 0.0, 0.0, 0.0, 4.0, 0.1)
    var splashes := Splashes.new()
    root.add_child(splashes)
    var noise := NoiseTexture2D.new()
    noise.seamless = true
    var fast := FastNoiseLite.new()
    fast.frequency = 0.02
    noise.noise = fast
    splashes.build(noise)
    await noise.changed
    splashes.splash(Vector2.ZERO, strength, 0.0)
    var age := 0.0
    for time in times:
        splashes.draw(float(time) - age)
        age = float(time)
        await process_frame
        await RenderingServer.frame_post_draw
        root.get_texture().get_image().save_png("%s_%s.png" % [prefix, time])
    quit()
