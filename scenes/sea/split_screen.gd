class_name SplitScreen
extends Node

## Two players (DESIGN.md, section 10): the second player's dolphin (Partner,
## Niko by default) in the sea of the first, swum from the right half of the
## camera picture (or the arrows), and the screen split one above the other:
## Mira's view above, the partner's below, each half the full width with its
## own chase camera. Over the lower half, the partner's name, level and
## hunger; across the middle, a thin line.

## The cameras of the halves: a little narrower up and down than the camera
## of one player (Sea), so that the halves, twice as wide as they are high,
## still show the sea to the horizon without bending it.
const FOV := 42.0
## The strip of the partner: where, and how wide its bars are.
const STRIP := Vector2(30.0, 570.0)
const BAR := 280.0

var partner: Partner = null
var controls: SwimControls = null
var model: DolphinModel = null
var camera := Camera3D.new()
var view := SubViewport.new()

var _sea: Sea = null
var _chase: ChaseCamera = null
var _overlay := Control.new()


## Make the second dolphin of the session's second player and its half of
## the screen (call after the sea and Mira's view are built).
func build(sea: Sea, player: Dictionary, cliffs: Cliffs, vision: Node) -> void:
    _sea = sea
    partner = sea.world.join_partner()
    controls = SwimControls.new(vision, 1, 2)
    model = DolphinLook.model(player, Swimmer.LENGTH)
    sea.add_child(model)
    _chase = ChaseCamera.new(sea.world.region, cliffs, partner.swimmer.heading)
    camera.fov = FOV
    camera.far = sea.camera.far
    camera.near = sea.camera.near
    view.world_3d = sea.get_viewport().find_world_3d()
    view.msaa_3d = Viewport.MSAA_DISABLED
    view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    add_child(view)
    view.add_child(camera)
    camera.current = true


## The picture of the lower half (under the HUD), smoothed as Mira's is.
func show_picture(layer: CanvasLayer, material: Material) -> void:
    var picture := TextureRect.new()
    picture.texture = view.get_texture()
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_SCALE
    picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    picture.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    picture.anchor_top = 0.5
    picture.offset_top = 0.0
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picture.material = material
    layer.add_child(picture)


## The partner's strip and the line between the halves, on the HUD's layer.
func show_overlay(layer: CanvasLayer) -> void:
    _overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
    _overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _overlay.draw.connect(_draw_overlay)
    layer.add_child(_overlay)


## Where a point of the world shows on the screen in the lower half.
func to_screen(point: Vector3) -> Vector2:
    var screen := _sea.get_viewport().get_visible_rect().size
    var half := Vector2(screen.x, screen.y * 0.5)
    return camera.unproject_position(point) * half / Vector2(view.size) + Vector2(0.0, half.y)


func on_input(event: InputEvent) -> void:
    controls.on_input(event)


## Step the partner by what the second player did.
func step(dt: float) -> void:
    controls.drive(partner.swimmer)
    partner.step(
        _sea.world,
        dt,
        controls.take_supermans(_sea.world.conversation),
        controls.bank(),
        controls.holding(),
        controls.take_jumps()
    )


## Draw the partner and follow it with the lower camera.
func draw(dt: float) -> void:
    var swimmer := partner.swimmer
    model.scale = Vector3.ONE * partner.experience.growth()
    model.body.follow(controls.head_lift(), dt)
    model.pose(
        swimmer.position,
        swimmer.heading,
        swimmer.bank,
        swimmer.height,
        swimmer.metres_per_second(),
        dt
    )
    _chase.follow(
        swimmer.position, swimmer.heading, swimmer.forward() * swimmer.metres_per_second(), dt
    )
    camera.position = _chase.position
    camera.look_at(_chase.looks_at, Vector3.UP)
    _overlay.queue_redraw()


func stroke() -> void:
    model.stroke()


func _draw_overlay() -> void:
    var size := _overlay.get_viewport_rect().size
    var middle := size.y * 0.5
    _overlay.draw_rect(Rect2(0.0, middle - 3.0, size.x, 6.0), Color(0.05, 0.12, 0.2, 0.9))
    _overlay.draw_rect(Rect2(0.0, middle - 1.0, size.x, 2.0), Color(0.97, 0.95, 0.88, 0.8))
    var font := ThemeDB.fallback_font
    var who: String = Talk.names()["niko"]
    var text := Grammar.format(
        tr("{name}, level {level}"), {"name": who, "level": partner.experience.level}
    )
    # (Two players' own game has no levels: TwoPlayerGame.)
    var game := _sea.world.game != null
    if game:
        text = who
    var at := Vector2(STRIP.x, middle + STRIP.y - size.y * 0.5)
    text = Languages.directed(text)
    _overlay.draw_string_outline(
        font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 8, Color(0, 0, 0, 0.6)
    )
    _overlay.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
    var hungry := partner.hunger.is_hungry()
    _bar(
        Rect2(at + Vector2(0.0, 14.0), Vector2(BAR, 14.0)),
        partner.hunger.full,
        Color(1.0, 0.55, 0.4) if hungry else Color(0.95, 0.92, 0.8)
    )
    if not game:
        _bar(Rect2(at + Vector2(0.0, 36.0), Vector2(BAR, 14.0)), partner.experience.bar(), Hud.SKY)
    else:
        HudGame.draw_partner_arrow(_overlay, _sea)


func _bar(rect: Rect2, share: float, colour: Color) -> void:
    _overlay.draw_rect(rect.grow(2.0), Color(0, 0, 0, 0.45))
    _overlay.draw_rect(Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y)), colour)
