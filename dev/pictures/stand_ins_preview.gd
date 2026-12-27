extends SceneTree

## Look at the made things that replaced the last stand-ins, as the game places
## them (ThingModels.thing): the fish crate and the chisel box adrift, the three
## coins glinting, the spoon and the ring on the sand (the sea half clear), and
## the propeller of the faint card, close up. A cell for each, close and low.
##
## Run:
##   $GODOT --path . --windowed --display-driver x11 --script dev/pictures/stand_ins_preview.gd -- \
##     <output.png>

const COLUMNS := 4
const CELL := 320
const SKY := Color(0.62, 0.78, 0.9)
const SEA := Color(0.08, 0.38, 0.5, 0.45)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png>")
        quit(1)
        return
    var propeller := Node3D.new()
    var model := (
        (load("%s/%s.glb" % [Models.DIRECTORY, FaintCard.PROPELLER]) as PackedScene).instantiate()
    )
    propeller.add_child(model)
    propeller.position.y = 1.5
    propeller.rotation.y = 0.6
    var viewports: Array[SubViewport] = [
        _stage(ThingModels.thing("crate", "a"), 4.0, 0.0),
        _stage(ThingModels.thing("chisel_box", "a"), 4.5, 0.0),
        _stage(ThingModels.thing("treasure", "issa_coin"), 3.0, 0.0),
        _stage(ThingModels.thing("treasure", "korkyra_coin"), 3.0, 0.0),
        _stage(ThingModels.thing("treasure", "ragusa_coin"), 3.0, 0.0),
        _stage(ThingModels.thing("shiny", "a"), 3.0, -0.6),
        _stage(ThingModels.thing("shiny", "b"), 2.0, -0.6),
        _stage(propeller, 3.0, 1.5),
    ]
    var rows := ceili(viewports.size() / float(COLUMNS))
    var sheet := Image.create(CELL * COLUMNS, CELL * rows, false, Image.FORMAT_RGBA8)
    await create_timer(1.0).timeout
    await RenderingServer.frame_post_draw
    for k in viewports.size():
        var image := viewports[k].get_texture().get_image()
        image.convert(Image.FORMAT_RGBA8)
        sheet.blit_rect(
            image, Rect2i(0, 0, CELL, CELL), Vector2i(k % COLUMNS * CELL, k / COLUMNS * CELL)
        )
    sheet.save_png(args[0])
    quit()


## A view of `thing` in a world of its own, from `away` metres, the camera
## looking at `height`.
func _stage(thing: Node3D, away: float, height: float) -> SubViewport:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL, CELL)
    viewport.own_world_3d = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    # A sky for the metal to mirror, as in the game (WeatherView).
    environment.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_material := ProceduralSkyMaterial.new()
    sky_material.ground_bottom_color = SKY
    sky_material.ground_horizon_color = SKY
    sky.sky_material = sky_material
    environment.sky = sky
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
    camera.look_at_from_position(Vector3(away * 0.5, away * 0.6, away), Vector3(0, height, 0))
    return viewport
