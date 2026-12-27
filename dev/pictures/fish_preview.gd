extends SceneTree

## Look at the made fish close up, to judge their looks and their swimming:
## a row for each kind, four of them side by side (each with its own look,
## fish.gdshader), in two moments a fifth of a second apart; or, with
## `variants`, its model and its variants (FishViews) side by side.
##
## Run:
##   $GODOT --path . --resolution 1920x1080 --script dev/pictures/fish_preview.gd \
##       -- <output.png> [variants]

const FISH_SHADER := preload("res://scenes/sea/view/fish.gdshader")
const CELL := 360
const WATER := Color(0.1, 0.45, 0.55)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png>")
        quit(1)
        return
    var kinds: Array[String] = []
    for kind: String in Models.FISH_FILES + Models.FISH_ELSEWHERE.keys():
        if Models.fish_mesh(kind) != null:
            kinds.append(kind)
    var sheet := Image.create(CELL * 2, CELL * kinds.size() / 2, false, Image.FORMAT_RGBA8)
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL, CELL / 2)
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
    camera.look_at_from_position(Vector3(0.25, 0.75, 1.0), Vector3(0, -0.05, 0))
    var to_sun := Basis.from_euler(Vector3(-0.8378, 2.618, 0)) * Vector3(0, 0, 1)
    var variants := args.has("variants")
    for row in kinds.size():
        var kind := kinds[row]
        var mesh := Models.fish_mesh(kind)
        var views: Array[MultiMeshInstance3D] = []
        if variants:
            var models: Array[Mesh] = [mesh]
            for n in range(2, 7):
                var variant := Models.made_mesh("%s/%s_%02d" % [FishViews.VARIANTS, kind, n])
                if variant != null:
                    models.append(variant)
            for k in models.size():
                views.append(_one(models[k], mesh, kind, to_sun, k, models.size()))
            for view in views:
                viewport.add_child(view)
            await _shoot(viewport, sheet, row)
            for view in views:
                view.queue_free()
            continue
        var material := ShaderMaterial.new()
        material.shader = FISH_SHADER
        material.set_shader_parameter("atlas", Models.made_texture(mesh))
        material.set_shader_parameter("head", mesh.get_aabb().end.z)
        material.set_shader_parameter("tail", mesh.get_aabb().position.z)
        material.set_shader_parameter("flatfish", kind == "flatfish")
        material.set_shader_parameter("to_sun", to_sun)
        var multimesh := MultiMesh.new()
        multimesh.transform_format = MultiMesh.TRANSFORM_3D
        multimesh.use_custom_data = true
        multimesh.mesh = mesh
        multimesh.instance_count = 4
        var scale := 0.5 / mesh.get_aabb().size.z
        for k in 4:
            var basis := Basis(Vector3.UP, PI / 2.0).scaled_local(Vector3.ONE * scale)
            multimesh.set_instance_transform(k, Transform3D(basis, Vector3(0, 0, -0.45 + k * 0.3)))
            multimesh.set_instance_custom_data(k, Color(k * 0.29 + 0.07, 0.6, 0, 0))
        var view := MultiMeshInstance3D.new()
        view.multimesh = multimesh
        view.material_override = material
        viewport.add_child(view)
        await _shoot(viewport, sheet, row)
        view.queue_free()
    sheet.save_png(args[0])
    print("Wrote ", args[0])
    quit()


## The row of a kind, in two moments.
func _shoot(viewport: SubViewport, sheet: Image, row: int) -> void:
    for moment in 2:
        await create_timer(0.2).timeout
        await RenderingServer.frame_post_draw
        var image := viewport.get_texture().get_image()
        image.convert(Image.FORMAT_RGBA8)
        var cell := row * 2 + moment
        sheet.blit_rect(
            image,
            Rect2i(0, 0, CELL, CELL / 2),
            Vector2i((cell % 2) * CELL, (cell / 2) * (CELL / 2))
        )


## One fish of model `mesh`, the `k`th of `count` in a row, sized by its
## kind's own model (`own`), as FishViews sizes it.
func _one(
    mesh: Mesh, own: Mesh, kind: String, to_sun: Vector3, k: int, count: int
) -> MultiMeshInstance3D:
    var material := ShaderMaterial.new()
    material.shader = FISH_SHADER
    material.set_shader_parameter("atlas", Models.made_texture(mesh))
    material.set_shader_parameter("head", mesh.get_aabb().end.z)
    material.set_shader_parameter("tail", mesh.get_aabb().position.z)
    material.set_shader_parameter("flatfish", kind == "flatfish")
    material.set_shader_parameter("to_sun", to_sun)
    var multimesh := MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = mesh
    multimesh.instance_count = 1
    var scale := 0.36 / own.get_aabb().size.z
    var basis := Basis(Vector3.UP, PI / 2.0).scaled_local(Vector3.ONE * scale)
    var z := -0.5 + float(k) / maxf(count - 1, 1) * 1.0
    multimesh.set_instance_transform(0, Transform3D(basis, Vector3(0, 0, z)))
    multimesh.set_instance_custom_data(0, Color(0.5, 0.6, 0, 0))
    var view := MultiMeshInstance3D.new()
    view.multimesh = multimesh
    view.material_override = material
    return view
