extends SceneTree

## Bakes the pictures of the trees and the shrubs which the islands show far
## from the camera (Trees, tree_impostor.gdshader): each model (Trees.variants) from the
## side, a little from above as the camera sees them, lit by the summer sun
## and the sky as in the sea, on a see-through ground, side by side in
## assets/models/tree_impostors.png. Bake again when a model of a tree changes.
##
## Run (a window opens for a moment):
##   $GODOT --path . --windowed --script dev/pictures/bake_tree_impostors.gd

## Each picture is drawn this many times bigger, then made smaller (smoother).
const SUPER := 2


func _initialize() -> void:
    _run()


func _run() -> void:
    var cell := Trees.CELL * SUPER
    var viewport := SubViewport.new()
    viewport.size = cell
    viewport.own_world_3d = true
    viewport.transparent_bg = true
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    root.add_child(viewport)
    var environment := Environment.new()
    environment.background_mode = Environment.BG_CLEAR_COLOR
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.62, 0.74, 0.88)
    environment.ambient_light_energy = 0.6
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var world_environment := WorldEnvironment.new()
    world_environment.environment = environment
    viewport.add_child(world_environment)
    # The sun from the front, a little to the side and high: the pictures
    # face the camera, whichever way it looks, so they show the lit side.
    var sun := DirectionalLight3D.new()
    sun.rotation = Vector3(-0.75, 0.5, 0.0)
    sun.light_energy = 1.05
    sun.light_color = Color(1.0, 0.97, 0.9)
    viewport.add_child(sun)
    var camera := Camera3D.new()
    camera.projection = Camera3D.PROJECTION_ORTHOGONAL
    viewport.add_child(camera)

    var sheet := Image.create(
        Trees.CELL.x * Trees.variants().size(), Trees.CELL.y, false, Image.FORMAT_RGBA8
    )
    for kind in Trees.variants().size():
        var mesh := Trees.model(kind)
        var frame := Trees.frame(mesh)
        var tree := MeshInstance3D.new()
        tree.mesh = mesh
        viewport.add_child(tree)
        # Straight from the side: the quads stand upright.
        var middle := frame.get_center()
        camera.size = frame.size.y
        camera.look_at_from_position(
            Vector3(middle.x, middle.y, 60.0), Vector3(middle.x, middle.y, 0.0)
        )
        camera.near = 1.0
        camera.far = 120.0
        for k in 4:
            await process_frame
        await RenderingServer.frame_post_draw
        var picture := viewport.get_texture().get_image()
        picture.convert(Image.FORMAT_RGBA8)
        _bleed(picture)
        picture.resize(Trees.CELL.x, Trees.CELL.y, Image.INTERPOLATE_LANCZOS)
        sheet.blit_rect(
            picture, Rect2i(Vector2i.ZERO, Trees.CELL), Vector2i(Trees.CELL.x * kind, 0)
        )
        tree.free()
    var path := ProjectSettings.globalize_path(Trees.PICTURES)
    sheet.save_png(path)
    print("Baked ", path)
    quit()


## The see-through pixels get the colour of the picture's leaves, so that
## the smaller pictures (and their mipmaps) have no dark rims.
func _bleed(picture: Image) -> void:
    var sum := Color(0, 0, 0, 0)
    var count := 0
    for y in picture.get_height():
        for x in picture.get_width():
            var colour := picture.get_pixel(x, y)
            if colour.a > 0.5:
                sum += colour
                count += 1
    var average := sum / maxf(1.0, count)
    for y in picture.get_height():
        for x in picture.get_width():
            var colour := picture.get_pixel(x, y)
            if colour.a < 0.5:
                picture.set_pixel(x, y, Color(average.r, average.g, average.b, colour.a))
