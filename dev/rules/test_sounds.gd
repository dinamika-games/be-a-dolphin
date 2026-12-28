extends SceneTree

## The sounds of the sea (SeaSounds, Sounds; DESIGN.md, section 15): every
## file the code names exists; every song of assets/audio/music/ belongs to
## a mood; every kind of event the rules raise has an effect or is silent on
## purpose; the beds follow where Mira is, the time and the weather; the
## music follows the mood; an effect is louder the nearer.
## Run with `godot --headless --path . --script dev/rules/test_sounds.gd`.

const SOURCES := [
    "res://scenes/sound/sea_sounds.gd",
    "res://scenes/sound/sounds.gd",
    "res://scenes/sound/whistles.gd",
]

var failures := 0


func _initialize() -> void:
    _check_files()
    _check_songs()
    _check_imports()
    _check_events()
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    _check_beds(data)
    _check_moods(data)
    _check_heard()
    _check_engines()
    if failures == 0:
        print("PASS test_sounds")
    quit(1 if failures > 0 else 0)


## Every "group/name" the code names is a file in assets/audio/sfx/.
func _check_files() -> void:
    var named := RegEx.create_from_string('"([a-z_]+(?:/[a-z0-9_]+)+)"')
    var count := 0
    for source: String in SOURCES:
        var text := FileAccess.get_file_as_string(source)
        for found in named.search_all(text):
            var path := "%s/%s.ogg" % [Sounds.SFX_DIR, found.get_string(1)]
            count += 1
            _check(ResourceLoader.exists(path), "%s names a missing file: %s" % [source, path])
    _check(count > 50, "only %d files named in the sound code" % count)
    # Each dolphin's whistle (Whistles): every one there is, Nona's call.
    for k in range(1, Whistles.WHISTLES + 1):
        var whistle := "%s/%s.ogg" % [Sounds.SFX_DIR, Whistles.file(k)]
        _check(ResourceLoader.exists(whistle), "no whistle " + whistle)
    _check(Whistles.of("nona") == Whistles.NONA, "Nona has no four-note call")
    _check(Whistles.of("iva") != Whistles.of("brko"), "Iva and Brko whistle alike")


## Every song of a mood exists, and every song is in a mood.
func _check_songs() -> void:
    var in_moods := {}
    for mood: String in Sounds.MOODS:
        for song: String in Sounds.MOODS[mood]:
            in_moods[song] = true
            var path := "%s/%s.ogg" % [Sounds.MUSIC_DIR, song]
            _check(ResourceLoader.exists(path), "mood %s: no song %s" % [mood, path])
    for file in DirAccess.get_files_at(Sounds.MUSIC_DIR):
        if file.ends_with(".ogg"):
            _check(in_moods.has(file.get_basename()), "the song %s is in no mood" % file)
    for mood: String in ["menu", "day", "town", "evening", "night", "lively"]:
        _check(Sounds.MOODS.has(mood), "no mood " + mood)


## Every sound file under assets/audio/ is imported and loads: an import
## made while the file was still being written is kept as `valid=false`,
## and then the file "exists" but fails to load (it happened to
## satie_gymnopedie_2.ogg; the cure is to import it again).
func _check_imports() -> void:
    var count := 0
    for path in _files("res://assets/audio", ".ogg"):
        count += 1
        var remap := ConfigFile.new()
        _check(remap.load(path + ".import") == OK, "no import of " + path)
        _check(
            remap.get_value("remap", "valid", true),
            "the import of %s failed (valid=false); import it again" % path
        )
        _check(load(path) is AudioStream, "%s does not load as a sound" % path)
    _check(count > 100, "only %d sound files in assets/audio" % count)


## Every kind raised by `event("kind"` under scenes/ is in EVENTS or SILENT
## (not both), and every kind of EVENTS is raised somewhere.
func _check_events() -> void:
    var raised := {}
    var pattern := RegEx.create_from_string('event\\(\\s*"([a-z_]+)"')
    for path in _scripts("res://scenes"):
        var text := FileAccess.get_file_as_string(path)
        for found in pattern.search_all(text):
            raised[found.get_string(1)] = path
    _check(raised.size() > 50, "only %d kinds of events found" % raised.size())
    for kind: String in raised:
        var effect := SeaSounds.EVENTS.has(kind)
        var silent := kind in SeaSounds.SILENT
        _check(
            effect or silent,
            (
                "the event %s (%s) has no sound: add it to SeaSounds.EVENTS or SILENT"
                % [kind, raised[kind]]
            )
        )
        _check(not (effect and silent), "the event %s is in both EVENTS and SILENT" % kind)
    for kind: String in SeaSounds.EVENTS:
        _check(raised.has(kind), "SeaSounds.EVENTS has %s, which nothing raises" % kind)
    for kind: String in SeaSounds.SILENT:
        _check(raised.has(kind), "SeaSounds.SILENT has %s, which nothing raises" % kind)


func _check_beds(data: RegionData) -> void:
    var world := _world(data)
    var towns := SeaSounds.towns_of(world)
    _check(not towns.is_empty(), "Lošinj has no towns for the sounds")
    world.weather.kind = "calm"
    world.weather.strength = 0.0
    world.weather.clock = 0.5
    # Far out at sea at noon: the sea, no surf, no insects, no wind.
    var far := _farthest_from_coast(world)
    world.swimmer.position = far
    var out := SeaSounds.bed_levels(world, towns)
    _check(out["sea"] > 0.5, "no sea far out: %s" % out)
    _check(out["shore"] < 0.05, "the surf far out: %s" % out)
    _check(out["cicadas"] < 0.05, "cicadas far out: %s" % out)
    _check(out["bura"] == 0.0 and out["rain"] == 0.0, "wind or rain in the calm: %s" % out)
    _check(out["underwater"] == 0.0, "under the water at the surface: %s" % out)
    # By the coast at noon: the surf and the cicadas; at night the crickets.
    var near := _near_coast(world, 10.0)
    world.swimmer.position = near
    var coast := SeaSounds.bed_levels(world, towns)
    _check(coast["shore"] > 0.5, "no surf by the coast: %s" % coast)
    _check(coast["cicadas"] > 0.3, "no cicadas by the coast at noon: %s" % coast)
    _check(coast["crickets"] < 0.05, "crickets at noon: %s" % coast)
    world.weather.clock = 0.0
    var night := SeaSounds.bed_levels(world, towns)
    _check(night["crickets"] > 0.3, "no crickets by the coast at night: %s" % night)
    _check(night["cicadas"] < 0.05, "cicadas at night: %s" % night)
    # The bura: its wind, louder surf, no insects; the jugo: its rain.
    world.weather.clock = 0.5
    world.weather.kind = "bura"
    world.weather.strength = 1.0
    var bura := SeaSounds.bed_levels(world, towns)
    _check(bura["bura"] > 0.9, "no wind in the bura: %s" % bura)
    _check(bura["shore"] > coast["shore"], "the surf no louder in the bura: %s" % bura)
    _check(bura["cicadas"] < 0.05, "cicadas in the bura: %s" % bura)
    world.weather.kind = "jugo"
    var jugo := SeaSounds.bed_levels(world, towns)
    _check(jugo["rain"] > 0.9 and jugo["jugo"] > 0.9, "no rain or wind in the jugo: %s" % jugo)
    # In a town: the town; under the water: only the hum of the sea.
    world.weather.kind = "calm"
    world.weather.strength = 0.0
    world.swimmer.position = world.region.to_sea(towns[0]["at"])
    var town := SeaSounds.bed_levels(world, towns)
    _check(town["town"] > 0.5, "no town in the town: %s" % town)
    world.dives.diving = true
    var under := SeaSounds.bed_levels(world, towns)
    _check(under["underwater"] == 1.0, "no hum under the water: %s" % under)
    for name: String in under:
        if name != "underwater":
            _check(under[name] == 0.0, "%s under the water: %s" % [name, under])
    _check(SeaSounds.is_under(world), "a dive is not under the water")
    world.dives.diving = false
    for name: String in SeaSounds.BEDS:
        _check(out.has(name), "no level of the bed " + name)


func _check_moods(data: RegionData) -> void:
    var world := _world(data)
    var towns := SeaSounds.towns_of(world)
    world.swimmer.position = _farthest_from_coast(world)
    world.weather.clock = 0.5
    _check(SeaSounds.mood_of(world, towns) == "day", "not the day's music at noon at sea")
    world.weather.clock = 0.0
    _check(SeaSounds.mood_of(world, towns) == "night", "not the night's music at midnight")
    world.weather.clock = 0.72
    _check(SeaSounds.mood_of(world, towns) == "evening", "not the evening's music at 0.72")
    world.weather.clock = 0.5
    world.swimmer.position = world.region.to_sea(towns[0]["at"])
    _check(SeaSounds.mood_of(world, towns) == "town", "not the town's music in a town")
    world.activities.run = {"kind": Activities.RACE}
    _check(SeaSounds.mood_of(world, towns) == "lively", "not lively music in an activity")
    for mood: String in ["day", "night", "evening", "town", "lively"]:
        _check(Sounds.MOODS.has(mood), "mood_of gives %s, which has no songs" % mood)


func _check_heard() -> void:
    var at: Array[Vector2] = [Vector2.ZERO]
    _check(is_equal_approx(SeaSounds.heard(Vector2(3.0, 0.0), at), 1.0), "not full near")
    _check(SeaSounds.heard(Vector2(SeaSounds.HEARD + 1.0, 0.0), at) == 0.0, "heard too far")
    var last := 2.0
    for d in range(0, int(SeaSounds.HEARD), 10):
        var gain := SeaSounds.heard(Vector2(float(d), 0.0), at)
        _check(gain <= last, "louder farther at %d m" % d)
        last = gain
    # The nearer of two dolphins counts.
    var two: Array[Vector2] = [Vector2.ZERO, Vector2(100.0, 0.0)]
    _check(SeaSounds.heard(Vector2(100.0, 0.0), two) == 1.0, "the partner's dolphin not heard")


func _check_engines() -> void:
    _check(SeaSounds.engine_of(80.0) == "boats/ferry_engine_croatia", "a ferry not a ferry")
    _check(SeaSounds.engine_of(15.0) == "boats/yacht_engine_adriatic", "a yacht not a yacht")
    _check(SeaSounds.engine_of(5.0) == "boats/boat_outboard_constant", "a skiff not an outboard")


func _farthest_from_coast(world: World) -> Vector2:
    var best := Vector2.ZERO
    var best_d := -INF
    var half := world.region.half_size
    for i in 40:
        for j in 40:
            var p := Vector2(lerpf(-half.x, half.x, i / 39.0), lerpf(-half.y, half.y, j / 39.0))
            var d := world.region.distance(p)
            if d > best_d:
                best_d = d
                best = p
    return best


## A point at sea about `gap` metres from the coast, near the pod's home.
func _near_coast(world: World, gap: float) -> Vector2:
    var start := world.region.place(world.data.home)
    var best := start
    var best_miss := INF
    for k in 4000:
        var p := start + Vector2.from_angle(k * 2.399) * sqrt(float(k)) * 6.0
        var d := world.region.distance(p)
        if d > 0.0 and absf(d - gap) < best_miss:
            best_miss = absf(d - gap)
            best = p
    return best


func _scripts(directory: String) -> Array[String]:
    return _files(directory, ".gd")


func _files(directory: String, suffix: String) -> Array[String]:
    var found: Array[String] = []
    for file in DirAccess.get_files_at(directory):
        if file.ends_with(suffix):
            found.append(directory.path_join(file))
    for sub in DirAccess.get_directories_at(directory):
        found.append_array(_files(directory.path_join(sub), suffix))
    return found


func _world(data: RegionData) -> World:
    var world := World.new(data, MissionRunner.load_catalog(), 5)
    world.begin()
    world.talk.queue.clear()
    world.conversation = null
    return world


func _check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: " + message)
