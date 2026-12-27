extends SceneTree

## Look at the castaway close up, to judge how she treads water and waves: a
## sheet of frames over one second and a half, from the front, from the side
## and from above and afar as in the game (the rows), as she waits for help;
## the last row as Mira tows her (she holds on).
##
## Run:
##   $GODOT --path . --windowed --script dev/pictures/castaway_preview.gd -- <output.png>

const COLUMNS := 8
const CELL := 300
const WATER := Color(0.1, 0.45, 0.55)
const STEP := 0.19


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png>")
        quit(1)
        return
    _render(args[0])


func _render(path: String) -> void:
    var rows := 4
    var sheet := Image.create(CELL * COLUMNS, CELL * rows, false, Image.FORMAT_RGBA8)
    for row in rows:
        var viewport := SubViewport.new()
        viewport.size = Vector2i(CELL, CELL)
        viewport.own_world_3d = true
        viewport.msaa_3d = Viewport.MSAA_4X
        viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
        root.add_child(viewport)
        var environment := Environment.new()
        environment.background_mode = Environment.BG_COLOR
        environment.background_color = Color(0.75, 0.85, 0.95)
        environment.ambient_light_color = Color.WHITE
        environment.ambient_light_energy = 0.6
        var world_environment := WorldEnvironment.new()
        world_environment.environment = environment
        viewport.add_child(world_environment)
        var sun := DirectionalLight3D.new()
        sun.rotation = Vector3(-0.9, 0.5, 0.0)
        viewport.add_child(sun)
        # The sea, a little see-through, to show what is under the water.
        var sea := MeshInstance3D.new()
        var plane := PlaneMesh.new()
        plane.size = Vector2(8, 8)
        sea.mesh = plane
        var material := StandardMaterial3D.new()
        material.albedo_color = Color(WATER, 0.6)
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        sea.material_override = material
        viewport.add_child(sea)
        var camera := Camera3D.new()
        viewport.add_child(camera)
        # The model faces -Z (as every model in the game).
        match row:
            0, 3:
                camera.look_at_from_position(Vector3(0.15, 0.35, -1.5), Vector3(0, 0.0, 0))
            1:
                camera.look_at_from_position(Vector3(1.5, 0.35, 0.0), Vector3(0, 0.0, 0))
            2:
                camera.look_at_from_position(Vector3(0.0, 1.8, 1.1), Vector3(0, 0, 0))
        var person := Models.make("person", "", 1.2, Color.WHITE)
        viewport.add_child(person)
        var speed := 2.5 if row == 3 else 0.0
        for frame in COLUMNS:
            CreatureMotion.swim(person, "person", 3.0 + frame * STEP, speed)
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
