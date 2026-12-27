extends SceneTree

## Look at the made animals of the missions as they move (CreatureMotion,
## swimmer.gdshader): a sheet of frames, a row for each, from above and
## behind, as the game's camera sees them.
##
## Run:
##   $GODOT --path . --windowed --display-driver x11 --script dev/pictures/creatures_preview.gd -- \
##     <output.png> [seconds between frames]

const COLUMNS := 6
const CELL := 220
## Each animal: its kind and id (as the regions give them) and its length.
const ANIMALS := [
    ["gull", "vranka", 0.8],
    ["gull", "sokolica", 1.0],
    ["turtle", "perla", 0.8],
    ["fish", "medi", 2.4],
    ["fish", "devil_ray", 3.0],
    ["fish", "sunfish", 1.8],
    ["fish", "kirnja", 1.1],
    ["fish", "tuna", 2.2],
    ["fish", "fin_whale", 20.0],
]

var _holders: Array[Node3D] = []
var _clock := 0.0


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [seconds]")
        quit(1)
        return
    var viewports: Array[SubViewport] = []
    for animal: Array in ANIMALS:
        viewports.append(_stage(animal))
    var every := float(args[1]) if args.size() > 1 else 0.25
    var sheet := Image.create(CELL * COLUMNS, CELL * viewports.size(), false, Image.FORMAT_RGBA8)
    await process_frame
    for column in COLUMNS:
        var until := _clock + every
        while _clock < until:
            await process_frame
            _clock += 1.0 / 30.0
            for k in _holders.size():
                CreatureMotion.swim(_holders[k], ANIMALS[k][0], _clock, 1.0)
        await RenderingServer.frame_post_draw
        for row in viewports.size():
            var image := viewports[row].get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            sheet.blit_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
    sheet.save_png(args[0])
    quit()


func _stage(animal: Array) -> SubViewport:
    var viewport := SubViewport.new()
    viewport.size = Vector2i(CELL, CELL)
    viewport.own_world_3d = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color(0.3, 0.55, 0.65)
    environment.ambient_light_color = Color(0.7, 0.75, 0.8)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    viewport.add_child(world_environment)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.9, 0.6, 0.0)
    viewport.add_child(sun)
    var length: float = animal[2]
    var holder := Models.make(animal[0], animal[1], length, Color.WHITE)
    viewport.add_child(holder)
    _holders.append(holder)
    var camera := Camera3D.new()
    camera.fov = 40.0
    viewport.add_child(camera)
    # Behind (+Z: the models face -Z) and above, a little to the side.
    camera.look_at_from_position(Vector3(length * 0.6, length * 1.1, length * 1.3), Vector3.ZERO)
    return viewport
