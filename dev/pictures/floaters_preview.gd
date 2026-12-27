extends SceneTree

## Look at the things that float and move with the water, close up: the farm
## float of a mission (ThingModels.thing), the wall of the ghost net of the Kornati
## (Models.make) and a mussel farm, as a sight hangs it (RegionSights.HANGING).
## A sheet of frames, a row for each, seen from low over a half clear sea.
##
## Run:
##   $GODOT --path . --windowed --display-driver x11 --script dev/pictures/floaters_preview.gd -- \
##     <output.png> [seconds between frames]

const COLUMNS := 5
const CELL := 320
const SKY := Color(0.62, 0.78, 0.9)
const SEA := Color(0.08, 0.38, 0.5, 0.55)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [seconds]")
        quit(1)
        return
    var viewports: Array[SubViewport] = [
        _stage(ThingModels.thing("float", "a"), 6.0, 0.4),
        _stage(Models.make("net", "ghost_net_2", 14.0, Color.WHITE), 18.0, -1.0),
        _stage(_mussel_farm(), 26.0, -0.6),
    ]
    var every := float(args[1]) if args.size() > 1 else 0.5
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


func _mussel_farm() -> Node3D:
    var model: Node3D = (
        (load("%s/missions/mussel_farm.glb" % Models.DIRECTORY) as PackedScene).instantiate()
    )
    model.scale = Vector3.ONE * 0.8
    WaterModels.moving_net(model, true, RegionSights.HANGING["missions/mussel_farm"])
    return model


## A view of `thing` afloat, in a world of its own, from `away` metres, the
## camera looking at `height`.
func _stage(thing: Node3D, away: float, height: float) -> SubViewport:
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
    surface.size = Vector2(80, 80)
    var sea := StandardMaterial3D.new()
    sea.albedo_color = SEA
    sea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    sea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    surface.material = sea
    var water := MeshInstance3D.new()
    water.mesh = surface
    viewport.add_child(water)
    viewport.add_child(thing)
    var camera := Camera3D.new()
    camera.fov = 40.0
    viewport.add_child(camera)
    camera.look_at_from_position(Vector3(away * 0.5, away * 0.35, away), Vector3(0, height, 0))
    return viewport
