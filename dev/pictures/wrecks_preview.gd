extends SceneTree

## Look at the wrecks (Dives.SHAPES) with their finds as the game lays them
## (WaterModels.find_frame: on the sherds of Dives.FINDS, as large as
## Dives.LOOKS draws them), on flat sand at their height of the sand (sunk as
## Dives.SHAPES says): for each, from straight above (for the scale, the bow to
## the top), from above and aside, and from the side, low, along the sand (how
## deep it sits in it). Two wrecks a row. The sea round them in the game:
## take pictures in it with the start wreck:<place> (Sea.start_at).
##
## Run:
##   $GODOT --path . --windowed --display-driver x11 --script dev/pictures/wrecks_preview.gd -- \
##     <output.png> [model,model,...]

const PER_ROW := 2
const CELL := 300
const SKY := Color(0.62, 0.78, 0.9)
const SAND := Color(0.82, 0.76, 0.6)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [model,model,...]")
        quit(1)
        return
    var models: Array = Dives.SHAPES.keys()
    if args.size() > 1:
        models = Array(args[1].split(","))
    var viewports: Array[SubViewport] = []
    for model: String in models:
        for view: String in ["top", "aside", "side"]:
            viewports.append(_stage(model, view))
    var columns := PER_ROW * 3
    var rows := ceili(viewports.size() / float(columns))
    var sheet := Image.create(CELL * columns, CELL * rows, false, Image.FORMAT_RGBA8)
    await create_timer(1.5).timeout
    await RenderingServer.frame_post_draw
    for k in viewports.size():
        var image := viewports[k].get_texture().get_image()
        image.convert(Image.FORMAT_RGBA8)
        sheet.blit_rect(
            image, Rect2i(0, 0, CELL, CELL), Vector2i(k % columns * CELL, k / columns * CELL)
        )
    sheet.save_png(args[0])
    print("Wrote ", args[0])
    quit()


## The wreck `model` with its finds on sand, in a world of its own, seen from
## `view`.
func _stage(model: String, view: String) -> SubViewport:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL, CELL)
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = SKY
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.8, 0.82, 0.88)
    environment.ambient_light_energy = 0.7
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    viewport.add_child(world_environment)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-1.0, 0.5, 0.0)
    viewport.add_child(sun)
    var shape: Array = Dives.SHAPES[model]
    var half: Vector2 = shape[0]
    var size := maxf(half.x, half.y) * 2.0 + 3.0
    if view != "side":
        var plane := PlaneMesh.new()
        plane.size = Vector2(size * 3.0, size * 3.0)
        var sand := StandardMaterial3D.new()
        sand.albedo_color = SAND
        plane.material = sand
        var bed := MeshInstance3D.new()
        bed.mesh = plane
        viewport.add_child(bed)
    # Sunk as in the game: the sand at 0.
    var frame := Transform3D(Basis(), Vector3(0.0, -float(shape[2]), 0.0))
    var path := "%s/%s.glb" % [Models.DIRECTORY, model]
    if ResourceLoader.exists(path):
        var wreck: Node3D = (load(path) as PackedScene).instantiate()
        wreck.transform = frame.scaled_local(Vector3.ONE * Dives.scale_of(model))
        viewport.add_child(wreck)
    var finds: Array = Dives.FINDS.get(model, [])
    for k in finds.size():
        var look: String = finds[k][0]
        var find: Node3D = (
            (load("%s/%s.glb" % [Models.DIRECTORY, look]) as PackedScene).instantiate()
        )
        # On the sand, as Dives.populate has it.
        var local: Vector3 = finds[k][1]
        local.y = maxf(local.y, float(shape[2]))
        find.transform = WaterModels.find_frame(frame, local, float(Dives.LOOKS[look][0]), k * 1.7)
        viewport.add_child(find)
    var camera := Camera3D.new()
    viewport.add_child(camera)
    match view:
        "top":
            # From straight above, the bow (+z) to the top of the picture.
            camera.projection = Camera3D.PROJECTION_ORTHOGONAL
            camera.size = size
            camera.position = Vector3(0.0, 40.0, 0.0)
            camera.rotation = Vector3(-PI * 0.5, PI, 0.0)
        "aside":
            camera.fov = 45.0
            var away := size * 1.1
            camera.look_at_from_position(
                Vector3(away * 0.6, away * 0.8, away * 0.5), Vector3(0.0, 0.5, 0.0)
            )
        "side":
            # Along the sand, from the left (-x): what lies under 0 is in the sand.
            camera.projection = Camera3D.PROJECTION_ORTHOGONAL
            camera.size = size
            camera.position = Vector3(-40.0, size * 0.3, 0.0)
            camera.rotation = Vector3(0.0, -PI * 0.5, 0.0)
            var line := MeshInstance3D.new()
            var strip := BoxMesh.new()
            strip.size = Vector3(0.01, 0.04, size * 3.0)
            var red := StandardMaterial3D.new()
            red.albedo_color = Color(0.9, 0.1, 0.1)
            red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
            strip.material = red
            line.mesh = strip
            line.position = Vector3(-20.0, 0.0, 0.0)
            viewport.add_child(line)
    var label := Label.new()
    label.text = "%s (%s)" % [model.get_file(), view]
    label.add_theme_color_override("font_color", Color.BLACK)
    viewport.add_child(label)
    return viewport
