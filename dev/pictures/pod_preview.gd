extends SceneTree

## A picture of a hundred dolphins of the three pods (PodLooks), side by side
## in rows of ten, each one its own: the island pod, the cliff pod and the
## far pod, from the leader to the calves, swimming (DolphinBody).
##
## Run (a window opens for a moment):
##   $GODOT --path . --windowed --script dev/pictures/pod_preview.gd \
##       -- <out.png> [how many] [columns]

const PODS := ["island", "cliff", "far"]


func _initialize() -> void:
    _run()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out := args[0] if args.size() > 0 else "pods.png"
    var count := int(args[1]) if args.size() > 1 else 100
    var columns := int(args[2]) if args.size() > 2 else 10
    var world := Node3D.new()
    root.add_child(world)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.1, 0.36, 0.5)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.7, 0.78, 0.88)
    environment.ambient_light_energy = 0.8
    var environment_node := WorldEnvironment.new()
    environment_node.environment = environment
    world.add_child(environment_node)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.9, 0.4, 0.0)
    world.add_child(sun)
    var camera := Camera3D.new()
    world.add_child(camera)
    var rng := RandomNumberGenerator.new()
    rng.seed = 7
    var dolphins: Array[DolphinModel] = []
    var rows := ceili(float(count) / columns)
    for k in count:
        var pod: String = PODS[k * PODS.size() / count]
        var length := rng.randf_range(1.2, 3.2)
        var leads := k % (count / PODS.size()) == 0
        if leads:
            length = 3.2
        var looks := k * 7919
        var body := PodLooks.body(pod, length, looks, leads)
        var dolphin := DolphinModel.new(length, true, Color.GRAY, body, PodLooks.traits(pod, looks))
        world.add_child(dolphin)
        dolphin.set_meta(
            "at",
            Vector2(
                (k % columns - (columns - 1) * 0.5) * 3.6, ((rows - 1) * 0.5 - k / columns) * 1.5
            )
        )
        dolphins.append(dolphin)
    camera.fov = 40.0
    var width := columns * 3.6
    camera.look_at_from_position(
        Vector3(0.0, 20.0, width * 0.62 + rows * 0.9), Vector3(0.0, 20.0, 0.0)
    )
    for f in 8:
        for dolphin in dolphins:
            dolphin.pose(Vector2.ZERO, 0.0, 0.0, 0.0, 4.0, 1.0 / 30.0)
            var at: Vector2 = dolphin.get_meta("at")
            # Side on: heading east, so the snout points to the right.
            dolphin.position = Vector3(at.x, at.y + 20.0, 0.0)
            dolphin.rotation = Vector3(0.0, -PI * 0.5, 0.0)
        await process_frame
    await RenderingServer.frame_post_draw
    root.get_texture().get_image().save_png(out)
    print("Wrote ", out)
    quit()
