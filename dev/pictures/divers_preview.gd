extends SceneTree

## Pictures of the snorkellers and the scuba divers as they swim (DiverMotion,
## Divers.gait): each gait of one figure at four moments of its stroke, from
## the side (top row) and from above (bottom row), one gait per column group.
##
## Run (a window opens for a moment):
##   $GODOT --path . --windowed --display-driver x11 \
##       --script dev/pictures/divers_preview.gd -- <out.png> [figure] [gaits]
## figure: a file of assets/models/divers/ or swimmers/ without .glb
## (diver_scuba_blue, swimmer_woman_02);
## gaits: comma-separated (Divers.GAITS_OF), else all of the figure's kind;
## --dressed: in the game's shader.

const PHASES := [0.0, 0.25, 0.5, 0.75]


func _initialize() -> void:
    _run()


func _run() -> void:
    var args := OS.get_cmdline_user_args()
    var out := args[0] if args.size() > 0 else "divers.png"
    var figure := args[1] if args.size() > 1 else "diver_scuba_blue"
    var kind := Divers.kind_of(figure)
    var gaits: Array = Divers.GAITS_OF[kind]
    if args.size() > 2:
        gaits = Array(args[2].split(","))
    var world := Node3D.new()
    root.add_child(world)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.42, 0.5, 0.56)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.75, 0.78, 0.85)
    environment.ambient_light_energy = 0.8
    var environment_node := WorldEnvironment.new()
    environment_node.environment = environment
    world.add_child(environment_node)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.9, 0.5, 0.0)
    world.add_child(sun)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    world.add_child(camera)
    var scene: PackedScene = load(Divers.path_of(figure))
    var models: Array[Node3D] = []
    var rigs: Array[Dictionary] = []
    var count := gaits.size() * PHASES.size()
    var spacing := 2.3
    for k in count:
        var model: Node3D = scene.instantiate()
        if "--dressed" in args:
            # In the game's look (diver.gdshader), as if just under the surface.
            Divers.dress(model)
        world.add_child(model)
        models.append(model)
        rigs.append({} if kind in Swimmers.CLIP_KINDS else DiverMotion.rig(model))
    camera.size = spacing * PHASES.size() * 0.75
    var pictures: Array[Image] = []
    for g in gaits.size():
        for view in 2:
            for f in 3:
                for p in PHASES.size():
                    var k := g * PHASES.size() + p
                    var model := models[k]
                    var gait: String = gaits[g]
                    if kind in Swimmers.CLIP_KINDS:
                        # The pack's own clip, at four moments.
                        var player := model.find_child("AnimationPlayer", true, false)
                        (player as AnimationPlayer).play(gait)
                        (player as AnimationPlayer).seek(
                            PHASES[p] * (player as AnimationPlayer).current_animation_length, true
                        )
                    else:
                        var pose := Divers.gait_pose(gait, PHASES[p], PHASES[p] * 2.0, rigs[k])
                        var turns := DiverMotion.compute(rigs[k], pose, Divers.has_fins(kind))
                        DiverMotion.apply(
                            rigs[k],
                            turns,
                            {},
                            1.0,
                            Divers.hips(Divers.pitch_of(gait), pose.get("roll", 0.0))
                        )
                    model.visible = true
                    model.position = Vector3((p - (PHASES.size() - 1) * 0.5) * spacing, 0.0, 0.0)
                    # Facing +X (the camera looks at their left side), or from above.
                    model.rotation = Vector3(0.0, PI * 0.5, 0.0)
                for other in models.size():
                    if other / PHASES.size() != g:
                        models[other].visible = false
                if view == 0:
                    camera.look_at_from_position(Vector3(0.0, 0.3, 12.0), Vector3(0.0, 0.3, 0.0))
                else:
                    camera.look_at_from_position(Vector3(0.0, 12.0, 0.01), Vector3.ZERO)
                await process_frame
            await RenderingServer.frame_post_draw
            var image := root.get_texture().get_image()
            pictures.append(image)
            print("%s %s" % [gaits[g], "side" if view == 0 else "top"])
    var size := pictures[0].get_size()
    var half := Vector2i(size.x, size.y / 2)
    var sheet := Image.create(size.x, half.y * pictures.size(), false, pictures[0].get_format())
    for k in pictures.size():
        sheet.blit_rect(pictures[k], Rect2i(Vector2i(0, size.y / 4), half), Vector2i(0, half.y * k))
    sheet.save_png(out)
    print("Saved ", out)
    quit()
