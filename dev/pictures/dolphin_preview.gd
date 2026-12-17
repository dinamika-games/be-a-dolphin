extends SceneTree

## Look at the dolphin close up, to judge its look and its gait: a sheet of
## frames of one bout of strokes, from the angle of the game (above and
## behind) and from the side, over the colour of the sea.
##
## Run:
##   $GODOT --path . --resolution 1920x1080 --script dev/pictures/dolphin_preview.gd -- \
##     <output.png> [far] [turn]
## `far` shows the far model; `turn` a turn to the right.

const COLUMNS := 8
const ROWS := 2
const STEP := 0.09
const CELL := 240
const WATER := Color(0.1, 0.42, 0.55)


func _initialize() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        push_error("Usage: -- <output.png> [far] [turn]")
        quit(1)
        return
    _render(args[0], args.has("far"), args.has("turn"))


func _render(path: String, far: bool, turning: bool) -> void:
    var picture := DolphinPicture.new(CELL * 2, not far)
    root.add_child(picture)
    var body := DolphinBody.new()
    body.lengths_per_second = 1.4
    body.turn = 1.0 if turning else 0.0
    body.stroke(4.0, 1.25)
    var sheet := Image.create(CELL * COLUMNS, CELL * ROWS, false, Image.FORMAT_RGBA8)
    sheet.fill(WATER)
    # Far: as small as in the distance; close: as Mira, but nearer, to see her well.
    var back := 40.0 if far else 4.0
    for column in COLUMNS:
        for row in ROWS:
            var at := Vector3(0.0, -SeaView.AWASH, 0.0)
            var yaw := 0.0 if row == 0 else PI * 0.5
            var camera := at + Vector3(0.0, back * 0.88, -back)
            if row == 1:
                camera = at + Vector3(0.0, 0.3, -back * 1.3)
            picture.show_dolphin(camera, at, 2.5, yaw, 0.0, 0.0, body, 0.0, WATER)
            await process_frame
            await RenderingServer.frame_post_draw
            var image := picture.get_texture().get_image()
            image.convert(Image.FORMAT_RGBA8)
            image.resize(CELL, CELL)
            var cell := Image.create(CELL, CELL, false, Image.FORMAT_RGBA8)
            cell.fill(WATER)
            cell.blend_rect(image, Rect2i(0, 0, CELL, CELL), Vector2i.ZERO)
            sheet.blit_rect(cell, Rect2i(0, 0, CELL, CELL), Vector2i(column * CELL, row * CELL))
        for k in 3:
            body.step(STEP / 3.0)
    sheet.save_png(path)
    print("Wrote ", path)
    quit()
