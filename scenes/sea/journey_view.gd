class_name JourneyView
extends CanvasLayer

## The journeys between the regions on the screen (Journey, DESIGN.md section
## 2): which region the sea opens in, and the passage from one region to the
## next. Swimming out on a route, the deep blue of the open sea comes over the
## screen with the name of the route while the next region is made (the sea
## opens again with `Journey.pending`), and it clears over the new region with
## its name.

## The blue of the open sea, and how long it takes to come over the screen and to clear.
const DEEP := Color(0.02, 0.12, 0.24)
const COME := 0.9
const CLEAR := 2.2

var _cover := ColorRect.new()
var _title := Label.new()
var _left := 0.0
var _coming := false


## The world the sea plays: the one arriving from a journey; else the saved
## session's, in its region; else a new voyage in the home waters (or in the
## region of what a test scene starts in front of, Sea.start_at).
static func make_world(sea: Sea, arriving: Dictionary) -> World:
    var catalog := MissionRunner.load_catalog()
    if sea.session.two_players:
        # Two players' own game, in the region they chose (no journeys).
        return TwoPlayerGame.make_world(
            sea.session.game, catalog, int(Time.get_unix_time_from_system())
        )
    if not arriving.is_empty():
        return Journey.arrive(arriving, catalog)
    var saved := sea.session.world if not sea.new_voyage else {}
    var region_id := Journey.region_of(saved) if not saved.is_empty() else Regions.HOME
    if sea.start_at != "" and Journey.region_to_start_at(sea.start_at) != Regions.HOME:
        region_id = Journey.region_to_start_at(sea.start_at)
    var world := World.new(Regions.data(region_id), catalog, int(Time.get_unix_time_from_system()))
    if not saved.is_empty() and Journey.region_of(saved) == region_id:
        world.from_dict(saved)
    return world


## Mira has reached the start of a route: save the session as it will be in
## the next region, cover the screen and open the sea again there.
static func depart(sea: Sea, to_id: String) -> void:
    var journey := Journey.depart(sea.world, to_id)
    if sea.split != null:
        journey["partner"] = sea.split.partner.to_dict()
    Journey.pending = journey
    if sea.saves and sea.bot == null:
        sea.session.world = journey["world"]
        if journey.has("partner"):
            sea.session.partner = journey["partner"]
        sea.session.save()
    var view := JourneyView.new()
    var title := sea.tr(Journey.ROUTE_TITLE) % sea.tr(Regions.data(to_id).title)
    view.cover(title)
    sea.add_child(view)
    # Then the dolphin of the loading cover swims while the next region is made.
    sea.get_tree().create_timer(COME).timeout.connect(
        func() -> void:
            LoadingCover.open(sea.get_tree(), title, to_id)
            sea.get_tree().create_timer(0.05).timeout.connect(sea.get_tree().reload_current_scene)
    )


func _init() -> void:
    layer = 50
    _cover.color = DEEP
    _cover.set_anchors_preset(Control.PRESET_FULL_RECT)
    _cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_cover)
    _title.set_anchors_preset(Control.PRESET_FULL_RECT)
    _title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _title.add_theme_font_size_override("font_size", 64)
    _title.add_theme_constant_override("outline_size", 12)
    _title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
    add_child(_title)
    _cover.modulate.a = 0.0
    _title.modulate.a = 0.0


## Cover the screen with the open sea and the route's name (leaving).
func cover(text: String) -> void:
    _title.text = text
    _coming = true
    _left = COME


## Clear the screen over the region arrived in, with its name.
func clear(text: String) -> void:
    _title.text = text
    _coming = false
    _left = CLEAR
    _cover.modulate.a = 1.0
    _title.modulate.a = 1.0


func _process(delta: float) -> void:
    _left = maxf(0.0, _left - delta)
    if _coming:
        _cover.modulate.a = 1.0 - _left / COME
        _title.modulate.a = _cover.modulate.a
    else:
        _cover.modulate.a = _left / CLEAR
        # The name stays a little longer than the blue.
        _title.modulate.a = minf(1.0, _left / CLEAR * 2.0)
        if _left <= 0.0:
            queue_free()
