class_name DrawnSize
extends RefCounted

## How big the game draws its pictures before they are stretched over the
## screen: smaller on a slow computer. The loading screen (LoadingCover) and
## the sea (Sea) each go down these widths while their frames come too slowly,
## and the settings remember where they ended (Languages.settings_path), so
## that a slow computer starts small the next time.

## The widths, widest first; the height follows the shape of the screen
## (16:9: 1080, 900, 720, 576, 450 and 360 lines).
const WIDTHS: Array[int] = [1920, 1600, 1280, 1024, 800, 640]
const LAST := 5
const SECTION := "drawn_size"


## The size of a picture that is `full` large at the widest, at `level` of WIDTHS.
static func of(full: Vector2, level: int) -> Vector2i:
    var share := float(WIDTHS[level]) / WIDTHS[0]
    return Vector2i(maxi(2, roundi(full.x * share)), maxi(2, roundi(full.y * share)))


## The level that `what` ("loading" or "sea") was drawn at last on this computer.
static func remembered(what: String) -> int:
    var settings := ConfigFile.new()
    if settings.load(Languages.settings_path) != OK:
        return 0
    return clampi(int(settings.get_value(SECTION, what, 0)), 0, LAST)


static func remember(what: String, level: int) -> void:
    var settings := ConfigFile.new()
    settings.load(Languages.settings_path)
    settings.set_value(SECTION, what, level)
    settings.save(Languages.settings_path)
