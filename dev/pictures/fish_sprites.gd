extends SceneTree

## The pictures of the fish for the HUD (HudFish), one of each kind, from its
## 3D model seen from the side, looking right, with a dark rim so that it
## stands out over the sea: assets/sprites/fish/<kind>.png. Render them again
## when a model of a fish changes, or a kind comes new:
##
##   $GODOT --path . --windowed --display-driver x11 \
##       --script dev/pictures/fish_sprites.gd -- --no-camera

const OUTPUT := "res://assets/sprites/fish/%s.png"
## The picture, and how many times larger it is rendered.
const CELL := Vector2i(192, 96)
const FINER := 4
## The rim round the fish (pixels of the picture).
const RIM := 3
const INK := Color(0.04, 0.13, 0.22)


func _initialize() -> void:
    _render()


func _render() -> void:
    var viewport := SubViewport.new()
    viewport.size = CELL * FINER
    viewport.own_world_3d = true
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color.WHITE
    environment.ambient_light_energy = 0.9
    var world := WorldEnvironment.new()
    world.environment = environment
    viewport.add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-70.0), 0.0)
    sun.light_energy = 0.9
    viewport.add_child(sun)
    # The models face +Z: seen from -X, they look right. A flatfish lies flat:
    # it is seen from above.
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    camera.far = 100.0
    viewport.add_child(camera)
    var view := MeshInstance3D.new()
    viewport.add_child(view)
    for kind: String in Fish.kinds:
        var mesh := Models.fish_mesh(kind)
        if mesh == null:
            continue
        view.mesh = mesh
        var box := mesh.get_aabb()
        var flat := kind == "flatfish"
        var middle := box.get_center()
        var high := box.size.x if flat else box.size.y
        camera.size = maxf(box.size.z * CELL.y / CELL.x, high) * 1.12
        var from := Vector3.UP if flat else Vector3.LEFT
        camera.look_at_from_position(
            middle + from * 10.0, middle, Vector3.RIGHT if flat else Vector3.UP
        )
        for k in 3:
            await process_frame
        await RenderingServer.frame_post_draw
        var image := viewport.get_texture().get_image()
        image.convert(Image.FORMAT_RGBA8)
        image.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
        var path := OUTPUT % kind
        _rimmed(image).save_png(path)
        print("Wrote ", path)
    quit()


## The picture on a dark copy of itself grown by RIM.
func _rimmed(image: Image) -> Image:
    var result := Image.create_empty(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
    for y in CELL.y:
        for x in CELL.x:
            var rim := 0.0
            for dy in range(-RIM, RIM + 1):
                for dx in range(-RIM, RIM + 1):
                    var at := Vector2i(x + dx, y + dy)
                    if Rect2i(Vector2i.ZERO, CELL).has_point(at):
                        var near := clampf(RIM + 0.5 - Vector2(dx, dy).length(), 0.0, 1.0)
                        rim = maxf(rim, image.get_pixelv(at).a * near)
            var over := image.get_pixel(x, y)
            result.set_pixel(x, y, Color(INK, rim).blend(over))
    return result
