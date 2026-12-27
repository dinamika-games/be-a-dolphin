extends SceneTree

## Look at every piece of litter (ThingModels.LITTERS) close up, to judge how it
## moves with the water: a sheet of frames, a row for each, seen from low
## over a plain, half clear sea surface.
##
## Run:
##   $GODOT --path . --windowed --display-driver x11 --script dev/pictures/litter_preview.gd -- \
##     <output.png> [seconds between frames]

const COLUMNS := 6
const CELL := 220
const SKY := Color(0.62, 0.78, 0.9)
const SEA := Color(0.08, 0.38, 0.5, 0.75)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [seconds]")
        quit(1)
        return
    var viewports: Array[SubViewport] = []
    for k in ThingModels.LITTERS.size():
        viewports.append(_stage(k))
    var every := float(args[1]) if args.size() > 1 else 0.3
    var sheet := Image.create(CELL * COLUMNS, CELL * viewports.size(), false, Image.FORMAT_RGBA8)
    await create_timer(0.5).timeout
    for column in COLUMNS:
        await create_timer(every).timeout
        await RenderingServer.frame_post_draw
        for row in viewports.size():
            var image := viewports[row].get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
    sheet.save_png(args[0])
    quit()


## A view of the `k`th piece of litter afloat, in a world of its own.
func _stage(k: int) -> SubViewport:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL, CELL)
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = SKY
    environment.ambient_light_color = Color(0.7, 0.75, 0.8)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    viewport.add_child(world_environment)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.9, 0.6, 0.0)
    viewport.add_child(sun)
    var surface := PlaneMesh.new()
    surface.size = Vector2(20, 20)
    var sea := StandardMaterial3D.new()
    sea.albedo_color = SEA
    sea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    sea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    surface.material = sea
    var water := MeshInstance3D.new()
    water.mesh = surface
    viewport.add_child(water)
    # Litter is picked by a hash of its id: find an id for each.
    var id := ""
    for attempt in 10000:
        if hash(str(attempt)) % ThingModels.LITTERS.size() == k:
            id = str(attempt)
            break
    var piece := ThingModels.thing("litter", id)
    viewport.add_child(piece)
    var camera := Camera3D.new()
    camera.fov = 40.0
    var size: float = ThingModels.LITTERS[k][2]
    viewport.add_child(camera)
    camera.look_at_from_position(Vector3(0.0, size * 0.9, size * 1.9), Vector3.ZERO)
    return viewport
