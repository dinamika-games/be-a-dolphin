class_name HudMapNames
extends RefCounted

## The names on the map of the HUD (Hud): the towns, the islands, the capes and
## the bays that people talk about, so that the player knows where to go ("Swim
## to Ilovik"). A name stands by its place; one off the map stands at the map's
## edge with a small arrow towards it: the place a mission leads to (golden),
## and the nearest towns. Names that would cover another are left out, the
## mission's place first, then the towns.

## The places with a name besides the towns (Townsfolk.TITLES).
# i18n: a name on the small map of the sea: an island, a cape, a bay (as on Croatian maps)
const NAMES := {
    "rovenska": "Rovenska",
    "cikat": "Čikat",
    "krivica": "Krivica",
    "srakane": "Srakane",
    "cres_cliffs": "Cres",
    "kamenjak": "Kamenjak",
    "porer": "Porer",
    "verudela": "Verudela",
    "lim_mouth": "Lim",
    "telascica": "Telašćica",
    "mala_proversa": "Mala Proversa",
    "levrnaka": "Levrnaka",
    "piskera": "Piškera",
    "vrulje": "Vrulje",
    "mana_crowns": "Mana",
    "ravni_zakan": "Ravni Žakan",
    "zut": "Žut",
    "lavsa": "Lavsa",
    "krka_mouth": "Krka",
    "prukljan": "Prukljan",
    "stiniva": "Stiniva",
    "brusnik": "Brusnik",
    "bisevo_blue": "Biševo",
    "svetac": "Svetac",
    "ravnik": "Ravnik",
    "palagruza": "Palagruža",
    "soline": "Soline",
    "lokrum": "Lokrum",
    "badija": "Badija",
    "vrnik": "Vrnik",
    "przina": "Pržina",
    "viganj": "Viganj",
    "osjak": "Ošjak",
    "proizd": "Proizd",
    "pupnatska_luka": "Pupnatska Luka",
}
## A place this near a mission's target gives it its name (metres).
const TARGET_WITHIN := 260.0
## So many of the nearest towns off the map stand at its edge.
const AT_EDGE := 3
const TOWN_SIZE := 18
const PLACE_SIZE := 15
const EDGE_SIZE := 15
const PLACE := Color(0.9, 0.97, 1.0)
const FAR := Color(0.82, 0.9, 0.96, 0.9)
## Kept free: round Mira in the middle, the north and the corners below (the
## secrets found; the sun, the moon and the wind).
const MIRA := 13.0
const NORTH := Vector2(42.0, 26.0)
const SECRETS := Vector2(150.0, 28.0)
const SKY := Vector2(48.0, 48.0)

## The names of this region: place -> [text, whether a town].
var _names := {}
var _region: Region = null
var _locale := ""
## The rectangles taken in this frame.
var _taken: Array[Rect2] = []


## Its name on the map, or "".
static func name_of(place: String) -> String:
    if Townsfolk.TITLES.has(place):
        return Townsfolk.title_of(place)
    return str(TranslationServer.translate(NAMES[place])) if NAMES.has(place) else ""


## The named place nearest to `at` within `reach`, or "".
static func nearest(region: Region, at: Vector2, reach: float) -> String:
    var best := ""
    for place: String in region.places:
        if not (Townsfolk.TITLES.has(place) or NAMES.has(place)):
            continue
        var off := region.place(place).distance_to(at)
        if off < reach:
            reach = off
            best = place
    return best


## `scale`: pixels per metre; `target`: where the mission leads, or INF.
func draw(hud: Hud, world: World, middle: Vector2, scale: float, target: Vector2) -> void:
    _look_up(world.region)
    var map := Hud.MAP
    _taken = [
        Rect2(middle - Vector2.ONE * MIRA, Vector2.ONE * MIRA * 2.0),
        Rect2(Vector2(map.end.x - NORTH.x, map.position.y), NORTH),
        Rect2(Vector2(map.position.x, map.end.y - SECRETS.y), SECRETS),
        Rect2(map.end - SKY, SKY),
    ]
    var mira := world.swimmer.position
    var wanted := ""
    if target != Vector2.INF:
        wanted = nearest(world.region, target, TARGET_WITHIN)
    var order: Array[Array] = []
    for place: String in _names:
        var is_town: bool = _names[place][1]
        var rank := 0 if place == wanted else (1 if is_town else 2)
        order.append([rank, world.region.place(place).distance_to(mira), place])
    order.sort()
    var at_edge := 0
    for entry in order:
        var place: String = entry[2]
        var text: String = _names[place][0]
        var is_town: bool = _names[place][1]
        var is_wanted := place == wanted
        var to := world.region.place(place) - mira
        var point := middle + Vector2(to.x, -to.y) * scale
        if map.grow(-6.0).has_point(point):
            var size := TOWN_SIZE if is_town or is_wanted else PLACE_SIZE
            var colour := Hud.GOLD if is_wanted else (Color.WHITE if is_town else PLACE)
            if _write_by(hud, text, point, size, colour) and is_town:
                hud.draw_rect(Rect2(point - Vector2(3.0, 3.0), Vector2(6.0, 6.0)), Hud.INK)
                hud.draw_rect(Rect2(point - Vector2(2.0, 2.0), Vector2(4.0, 4.0)), colour)
        elif is_wanted or (is_town and at_edge < AT_EDGE):
            if _write_at_edge(hud, text, middle, point, Hud.GOLD if is_wanted else FAR):
                at_edge += 0 if is_wanted else 1


## The name above its point, or below, right or left of it, where it is free;
## then the same farther off (Mira may be right there).
func _write_by(hud: Hud, text: String, point: Vector2, size: int, colour: Color) -> bool:
    var box := _size_of(text, size)
    for corner: Vector2 in [
        Vector2(-box.x * 0.5, -box.y - 5.0),
        Vector2(-box.x * 0.5, 6.0),
        Vector2(8.0, -box.y * 0.5),
        Vector2(-box.x - 8.0, -box.y * 0.5),
        Vector2(-box.x * 0.5, -box.y - 20.0),
        Vector2(-box.x * 0.5, 20.0),
        Vector2(22.0, -box.y * 0.5),
        Vector2(-box.x - 22.0, -box.y * 0.5),
    ]:
        if _write(hud, text, Rect2(_inside(point + corner, box), box), size, colour):
            return true
    return false


## The name at the edge of the map, on the way to its point, with an arrow.
func _write_at_edge(hud: Hud, text: String, middle: Vector2, point: Vector2, colour: Color) -> bool:
    var inner := Hud.MAP.grow(-9.0)
    var way := (point - middle).normalized()
    var half := inner.size * 0.5
    var reach := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
    var tip := middle + way * reach
    var box := _size_of(text, EDGE_SIZE)
    # In from the arrow, the box's own half towards the middle of the map.
    var inwards := Vector2(way.x * (box.x * 0.5 + 12.0), way.y * (box.y * 0.5 + 12.0))
    var at := _inside(tip - inwards - box * 0.5, box)
    if not _write(hud, text, Rect2(at, box), EDGE_SIZE, colour):
        return false
    var side := Vector2(-way.y, way.x) * 5.0
    hud.draw_colored_polygon(
        PackedVector2Array([tip + way * 7.0, tip - way * 3.0 + side, tip - way * 3.0 - side]),
        colour
    )
    return true


func _write(hud: Hud, text: String, rect: Rect2, size: int, colour: Color) -> bool:
    for other in _taken:
        if other.intersects(rect):
            return false
    _taken.append(rect.grow(2.0))
    hud.write(rect.position + Vector2(0.0, rect.size.y * 0.78), text, size, colour)
    return true


func _inside(corner: Vector2, box: Vector2) -> Vector2:
    var map := Hud.MAP.grow(-3.0)
    return corner.clamp(map.position, map.end - box)


func _size_of(text: String, size: int) -> Vector2:
    var wide := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
    return Vector2(wide, size * 1.2)


## The names of the region in the language of now (once for each).
func _look_up(region: Region) -> void:
    var locale := TranslationServer.get_locale()
    if region == _region and locale == _locale:
        return
    _region = region
    _locale = locale
    _names.clear()
    for place: String in region.places:
        var text := name_of(place)
        if text != "":
            _names[place] = [text, Townsfolk.TITLES.has(place)]
