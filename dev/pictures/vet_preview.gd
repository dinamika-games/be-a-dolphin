extends SceneTree

## Pictures of the veterinarians as they move (VetMotion): each waiting,
## kneeling down, holding Mira as they kneel, getting up and
## waving, from the front and from the side, in a row.
##
## Run (a window opens for a moment):
##   $GODOT --path . --windowed --script dev/pictures/vet_preview.gd -- <out.png> [figure]

## The moments: the state, the seconds into it, and the length of the treatment.
const MOMENTS := [
    ["wait", 0.0, 0.0],
    ["treat", 0.9, 9.0],
    ["treat", 3.5, 9.0],
    ["treat", 8.2, 9.0],
    ["wave", 0.55, 0.0],
    ["wave", 0.8, 0.0],
]


func _initialize() -> void:
    _run()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out := args[0] if args.size() > 0 else "vets.png"
    var figure := args[1] if args.size() > 1 else "01"
    var world := Node3D.new()
    root.add_child(world)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.42, 0.45, 0.5)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.7, 0.75, 0.85)
    environment.ambient_light_energy = 0.7
    var environment_node := WorldEnvironment.new()
    environment_node.environment = environment
    world.add_child(environment_node)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.8, 0.6, 0.0)
    world.add_child(sun)
    var camera := Camera3D.new()
    world.add_child(camera)
    var scene: PackedScene = load("res://assets/models/veterinarian_%s.glb" % figure)
    var models: Array[Node3D] = []
    for k in MOMENTS.size():
        var model: Node3D = scene.instantiate()
        model.position = Vector3((k - (MOMENTS.size() - 1) * 0.5) * 1.3, 0.0, 0.0)
        world.add_child(model)
        models.append(model)
    var pictures: Array[Image] = []
    for view in 2:
        camera.look_at_from_position(Vector3(0.0, 1.0, 9.0), Vector3(0.0, 0.8, 0.0))
        camera.fov = 42.0
        for f in 4:
            # (Posed every frame, as in the sea: the skeletons update once in the tree.)
            for k in MOMENTS.size():
                var moment: Array = MOMENTS[k]
                VetMotion.pose(models[k], moment[0], moment[1], moment[2])
                # From the front, and from her left side.
                models[k].rotation.y = 0.0 if view == 0 else -PI * 0.5
            await process_frame
        await RenderingServer.frame_post_draw
        pictures.append(root.get_texture().get_image())
    var size := pictures[0].get_size()
    var sheet := Image.create(size.x, size.y * 2, false, pictures[0].get_format())
    for k in 2:
        sheet.blit_rect(pictures[k], Rect2i(Vector2i.ZERO, size), Vector2i(0, size.y * k))
    sheet.save_png(out)
    print("Saved ", out)
    quit()
