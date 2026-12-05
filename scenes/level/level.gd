class_name Level
extends Node2D

## A level (DESIGN.md, section 4): the briefing, the swim along the stream to
## the goal, and the arrival. The level is data (data/levels/*.json): its
## stretches, its things on the way, and the lines of the friends.
##
## Run a level directly with `-- --level=<n>` (1 is the first), and without
## the camera with `-- --no-camera`. With `-- --autopilot`, the level plays
## itself: a superman every few seconds, steering towards the stream ahead.

enum Phase { BRIEFING, SWIM, ARRIVED }

const LEVELS_DIRECTORY := "res://data/levels"
const SPLASH_TIME := 0.7
## A superman counts as a go-on only this long after a card appeared (the guidelines 6.7, "settle").
const SETTLE := 1.5
## How near (in metres) something on the surface must be to touch Mira.
const TOUCH := 1.1
## A leap arc is this far before a net: a superman there leaps even when slow.
const ARC_REACH := 9.0
## The stream pulls a learner towards its middle this strongly in the first world.
const LEARNER_PULL := 1.0
## Mira starts this far into the stream, so that the water reaches under the camera.
const START := 15.0

const PALETTES := {
    "pula_brijuni":
    {
        "sky_top": Color(0.45, 0.68, 0.9),
        "sky_low": Color(0.85, 0.9, 0.95),
        "coast": Color(0.55, 0.62, 0.55),
        "water": Color(0.1, 0.42, 0.55),
        "stream": Color(0.75, 0.95, 1.0),
    },
}


class Item:
    extends RefCounted
    var kind := ""
    var z := 0.0
    var x := 0.0
    var width := 1.0
    var phase := 0.0
    var alive := true
    ## The shoal of a sardine (to count whole shoals), or the tries at a net.
    var group := -1
    var tries := 0


class Splash:
    extends RefCounted
    var x := 0.0
    var z := 0.0
    var age := 0.0
    var size := 1.0


class Moment:
    extends RefCounted
    var z := 0.0
    var who := ""
    var text := ""
    var shown := false


static var current_level := 0

var data: Dictionary = {}
var track: Track = null
var swimmer := Swimmer.new()
var items: Array[Item] = []
var splashes: Array[Splash] = []
var moments: Array[Moment] = []
var palette: Dictionary = PALETTES["pula_brijuni"]
var controls: SwimControls = null
var phase := Phase.BRIEFING
var phase_time := 0.0
var swim_time := 0.0
var sardines_total := 0
var sardines_eaten := 0
var shoals_total := 0
var shoals_whole := 0
## The line of a friend showing now (who, text), and how long it still shows.
var line_who := ""
var line_text := ""
var line_left := 0.0
var stars := 0

var _shoal_eaten: Dictionary = {}  # group -> eaten count
var _shoal_size: Dictionary = {}  # group -> fish count
var _was_leaping := false
var _autopilot := false
var _autopilot_wait := 0.0

@onready var view: SeaView = $SeaView
@onready var hud: Hud = $HudLayer/Hud


static func level_files() -> PackedStringArray:
    var files := PackedStringArray()
    for file in DirAccess.get_files_at(LEVELS_DIRECTORY):
        if file.ends_with(".json"):
            files.append(file)
    files.sort()
    return files


func _ready() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--level="):
            current_level = int(arg.trim_prefix("--level=")) - 1
        elif arg == "--autopilot":
            _autopilot = true
    var files := level_files()
    current_level = clampi(current_level, 0, files.size() - 1)
    var text := FileAccess.get_file_as_string(LEVELS_DIRECTORY + "/" + files[current_level])
    data = JSON.parse_string(text)
    palette = PALETTES.get(str(data.get("world", "")), PALETTES["pula_brijuni"])
    track = Track.from_stretches(data["stretches"], hash(files[current_level]))
    _load_items()
    for moment_variant: Variant in data.get("moments", []):
        var spec: Dictionary = moment_variant
        var moment := Moment.new()
        moment.z = float(spec["at"])
        moment.who = tr(str(spec["who"]))
        moment.text = tr(str(spec["text"]))
        moments.append(moment)
    controls = SwimControls.new(get_node_or_null("/root/Vision/Service"))
    swimmer.z = START
    swimmer.x = track.middle_at(START)
    view.level = self
    hud.level = self


func _load_items() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(str(data.get("title", "")))
    var shoal := 0
    for spec_variant: Variant in data.get("items", []):
        var spec: Dictionary = spec_variant
        var kind := str(spec["kind"])
        var z := float(spec["at"])
        var across := float(spec.get("x", 0.0))
        if kind == "sardines":
            # A shoal: a line of fish along the stream, maybe swinging to a side.
            var count := int(spec.get("count", 8))
            var swing := float(spec.get("swing", 0.0))
            for k in count:
                var fish := Item.new()
                fish.kind = "sardine"
                fish.z = z + k * 2.5
                fish.x = track.middle_at(fish.z) + across + swing * sin(k * 0.5)
                fish.phase = rng.randf() * TAU
                fish.group = shoal
                items.append(fish)
            _shoal_size[shoal] = count
            _shoal_eaten[shoal] = 0
            sardines_total += count
            shoals_total += 1
            shoal += 1
            continue
        var item := Item.new()
        item.kind = kind
        item.z = z
        item.width = float(spec.get("width", 8.0))
        item.phase = rng.randf() * TAU
        # Everything is placed across from the middle of the stream.
        item.x = across + track.middle_at(z)
        items.append(item)
    var nona := Item.new()
    nona.kind = "nona"
    nona.z = track.length - 12.0
    nona.x = track.middle_at(nona.z)
    items.append(nona)
    items.sort_custom(func(a: Item, b: Item) -> bool: return a.z > b.z)


## The living items between the two distances, far to near.
func items_between(near: float, far: float) -> Array[Item]:
    var result: Array[Item] = []
    for item in items:
        if item.alive and item.z >= near and item.z <= far:
            result.append(item)
    return result


func _unhandled_input(event: InputEvent) -> void:
    controls.on_input(event)
    if event.is_action_pressed("ui_cancel"):
        get_tree().quit()


func _process(delta: float) -> void:
    phase_time += delta
    var supermans := controls.take_supermans() + _autopilot_supermans(delta)
    match phase:
        Phase.BRIEFING:
            if supermans > 0 and phase_time > SETTLE:
                _set_phase(Phase.SWIM)
        Phase.SWIM:
            _swim(delta, supermans)
        Phase.ARRIVED:
            swimmer.step(delta, track, 0.0, false, LEARNER_PULL)
            if supermans > 0 and phase_time > SETTLE * 2.0:
                current_level = (current_level + 1) % level_files().size()
                get_tree().reload_current_scene()
    for splash in splashes:
        splash.age += delta
    splashes = splashes.filter(func(s: Splash) -> bool: return s.age < SPLASH_TIME)
    line_left = maxf(0.0, line_left - delta)


func _set_phase(value: Phase) -> void:
    phase = value
    phase_time = 0.0


func _swim(delta: float, supermans: int) -> void:
    swim_time += delta
    for k in supermans:
        swimmer.kick(_at_leap_arc())
        _splash(swimmer.x, swimmer.z, 0.5)
    var pull := LEARNER_PULL * float(data.get("pull", 0.0))
    var bank := controls.bank()
    if _autopilot:
        var ahead := swimmer.z + 12.0
        var wanted := (track.middle_at(ahead) - swimmer.x) / 12.0
        bank = clampf((wanted - swimmer.heading) * 4.0 + wanted / Swimmer.TURN, -1.0, 1.0)
    swimmer.step(delta, track, bank, controls.holding(), pull)
    if _was_leaping and not swimmer.is_leaping():
        _splash(swimmer.x, swimmer.z, 1.2)
    _was_leaping = swimmer.is_leaping()
    _touch()
    for moment in moments:
        if not moment.shown and swimmer.z >= moment.z:
            moment.shown = true
            say(moment.who, moment.text)
    if swimmer.z >= track.length - 15.0:
        _arrive()


## The supermans of the autopilot: two to start, then one every few seconds, and at every leap arc.
func _autopilot_supermans(delta: float) -> int:
    if not _autopilot:
        return 0
    _autopilot_wait -= delta
    if phase != Phase.SWIM:
        if _autopilot_wait <= 0.0:
            _autopilot_wait = 2.0
            return 1
        return 0
    if (
        _autopilot_wait <= 0.0
        or (_at_leap_arc() and not swimmer.is_leaping() and _autopilot_wait < 2.0)
    ):
        _autopilot_wait = 4.0 if swimmer.speed > 0.6 else 1.6
        return 1
    return 0


func _at_leap_arc() -> bool:
    for item in items:
        if (
            item.alive
            and item.kind == "net"
            and item.z > swimmer.z
            and item.z - swimmer.z < ARC_REACH
        ):
            return true
    return false


func _touch() -> void:
    var high := swimmer.height > 0.5
    for item in items:
        if not item.alive or absf(item.z - swimmer.z) > 2.0:
            continue
        var near := absf(item.x - swimmer.x) < TOUCH
        match item.kind:
            "sardine":
                if near and not high:
                    item.alive = false
                    sardines_eaten += 1
                    _shoal_eaten[item.group] = int(_shoal_eaten[item.group]) + 1
                    if int(_shoal_eaten[item.group]) == int(_shoal_size[item.group]):
                        shoals_whole += 1
                        swimmer.add_boost(0.25)  # the feast
            "streamlet":
                if absf(item.x - swimmer.x) < 2.0:
                    item.alive = false
                    swimmer.add_boost(0.4)
            "jellyfish", "buoy":
                if near and not high:
                    swimmer.bump()
            "net":
                if (
                    swimmer.z >= item.z - 0.5
                    and absf(item.x - swimmer.x) < item.width * 0.5
                    and not high
                ):
                    swimmer.bump()
                    swimmer.z = item.z - 4.0
                    item.tries += 1
                    if item.tries >= 2:
                        item.alive = false
                        say(
                            tr("A fisherman"),
                            tr("Oh, sorry, little one! I'll lift the net for you.")
                        )
                    else:
                        say(tr("Nona"), tr("Leap over the net: lift high at the arc!"))


func _splash(x: float, z: float, size: float) -> void:
    var splash := Splash.new()
    splash.x = x
    splash.z = z
    splash.size = size
    splashes.append(splash)


func say(who: String, text: String) -> void:
    line_who = who
    line_text = text
    line_left = 6.0


func _arrive() -> void:
    var share := float(sardines_eaten) / maxf(1.0, float(sardines_total))
    stars = 1 + (1 if share >= 0.5 else 0) + (1 if share >= 0.8 else 0)
    _set_phase(Phase.ARRIVED)
