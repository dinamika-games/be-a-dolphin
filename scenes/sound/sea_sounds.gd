class_name SeaSounds
extends Node3D

## What the sea sounds like (DESIGN.md, section 15), from the World as it is
## and its events; it has no part in the rules.
##
## * The beds (SoundBed): the open sea, the surf on the rocks near a coast,
##   the bura's wind, the jugo's wind and rain, the town by its waterfront,
##   the cicadas by day and the crickets at night near the land, the gulls
##   round a catch, and the hum of the sea under the water. Their levels are
##   `bed_levels`, from where Mira is, the time and the weather.
## * The events: each kind of World.event plays its effect (EVENTS), at its
##   place if it has one (louder the nearer to a player's dolphin, from its
##   side of the screen), or a sound of the HUD; the kinds in SILENT play
##   nothing on purpose. dev/rules/test_sounds.gd checks that every kind
##   the rules raise is in one of the two.
## * The boats under way near Mira hum with their engines (the nearest few,
##   at their places), a ferry passing near sounds its horn, the bells of a
##   town near her ring at noon and in the evening, the pod calls now and
##   then, and while she looks for somebody by listening (a vague target:
##   FindStep) a whistle comes from its side, louder the nearer.
## * The music follows the mood (`mood_of`): the day, the evening, the
##   night, a town near, and lively during an activity.
## Under the water (a dive, a cave) everything but the music is muffled.

## The effect of each kind of event: [file under sfx/, decibels, how far its
## pitch may vary, how many seconds of it to play (0: all)]. The file may be
## a list, one picked at random. A kind whose event has an "at" plays there.
const EVENTS := {
    "stroke": ["splash/splash_small_hand", -16.0, 0.15, 0.0],
    "partner_stroke": ["splash/splash_small_hand", -16.0, 0.15, 0.0],
    "leap": ["splash/splash_brela", -6.0, 0.1, 0.0],
    "splash": [["splash/splash_big", "splash/splash_pool_big"], -3.0, 0.1, 0.0],
    "pod_leap": ["splash/splash_fall", -6.0, 0.15, 0.0],
    "caught": [["splash/splash_fish_jump_1", "splash/splash_fish_jump_2"], -6.0, 0.1, 1.6],
    "fish_tossed": ["splash/splash_tiny", -4.0, 0.1, 0.0],
    "frenzy_catch": ["ui/pickup_soft", -4.0, 0.0, 0.0],
    "whistle": ["dolphin/bottlenose_whistles_clicks_noaa", 0.0, 0.05, 2.2],
    "click": ["dolphin/rissos_dolphin_clicks_noaa", -6.0, 0.05, 1.0],
    "ram": ["splash/splash_big", -2.0, 0.1, 0.0],
    "tagged": ["ui/pickup", -4.0, 0.05, 0.0],
    "tag_over": ["ui/reward_chime", -2.0, 0.0, 0.0],
    "chased": ["ui/reward_jingle", -2.0, 0.0, 0.0],
    "bite": ["ui/error", -2.0, 0.0, 0.0],
    "stung": ["ui/error", -4.0, 0.0, 0.0],
    "weever": ["ui/error", -4.0, 0.0, 0.0],
    "boat_hit": ["splash/splash_pool_big", -2.0, 0.05, 0.0],
    "boat_near": ["boats/ferry_horn_distant", -6.0, 0.05, 2.5],
    "bow_ride": ["ui/swoosh_up", -4.0, 0.05, 0.0],
    "dive": ["splash/splash_dive", -4.0, 0.05, 2.0],
    "surfaced": ["splash/splash_pool_big", -6.0, 0.1, 0.0],
    "cave_in": ["splash/splash_small_hand", -6.0, 0.1, 0.0],
    "cave_out": ["splash/splash_small_hand", -6.0, 0.1, 0.0],
    "breathed": ["splash/splash_tiny", -8.0, 0.1, 0.0],
    "breath_low": ["ui/error", -8.0, 0.0, 0.0],
    "gulls_gather": ["gulls/gulls_short", -8.0, 0.05, 4.0],
    "rescued": ["ui/reward_jingle", -2.0, 0.0, 0.0],
    "offer": ["ui/open", -4.0, 0.0, 0.0],
    "asked": ["ui/open", -4.0, 0.0, 0.0],
    "accepted": ["ui/confirm", -2.0, 0.0, 0.0],
    "picked_step": ["ui/select", -2.0, 0.0, 0.0],
    "chose": ["ui/confirm", -2.0, 0.0, 0.0],
    "mission_done": ["ui/mission_done", 0.0, 0.0, 0.0],
    "level": ["ui/level_up", 0.0, 0.0, 0.0],
    "reputation_step": ["ui/jingle_steel_02", 0.0, 0.0, 0.0],
    "standing_step": ["ui/jingle_steel_02", 0.0, 0.0, 0.0],
    "town_step": ["ui/jingle_steel_03", -2.0, 0.0, 0.0],
    "peace": ["ui/level_up", 0.0, 0.0, 0.0],
    "arrived": ["ui/jingle_steel_03", 0.0, 0.0, 0.0],
    "xp": ["ui/pickup_soft", -14.0, 0.05, 0.0],
    "reputation": ["ui/reward_chime", -8.0, 0.0, 0.0],
    "standing": ["ui/reward_chime", -8.0, 0.0, 0.0],
    "picked": ["ui/pickup", -2.0, 0.05, 0.0],
    "counted": ["ui/pickup", -4.0, 0.05, 0.0],
    "delivered": ["ui/reward_chime", -2.0, 0.0, 0.0],
    "found": ["ui/pickup_jingle", -4.0, 0.0, 0.0],
    "secret": ["ui/pickup_jingle", -2.0, 0.0, 0.0],
    "secret_bonus": ["ui/reward_jingle", 0.0, 0.0, 0.0],
    "dive_find": ["ui/pickup_jingle", -2.0, 0.0, 0.0],
    "cave_find": ["ui/pickup_jingle", -2.0, 0.0, 0.0],
    "show": ["ui/pickup", -6.0, 0.0, 0.0],
    "show_over": ["ui/reward_chime", -4.0, 0.0, 0.0],
    "fond": ["ui/reward_chime", -6.0, 0.0, 0.0],
    "cheer": ["ui/jingle_steel_03", -6.0, 0.0, 0.0],
    "town_cheer": ["ui/jingle_steel_03", -6.0, 0.0, 0.0],
    "ranger_badge": ["ui/reward_chime", -4.0, 0.0, 0.0],
    "heat": ["ui/error", -8.0, 0.0, 0.0],
    "fed_by_pod": ["ui/back", -2.0, 0.0, 0.0],
    "activity_ready": ["ui/open", -4.0, 0.0, 0.0],
    "activity_start": ["ui/swoosh_up", -2.0, 0.0, 0.0],
    "activity_given_up": ["ui/back", -4.0, 0.0, 0.0],
    "activity_over": ["ui/reward_jingle", -2.0, 0.0, 0.0],
    "ring": ["ui/select", -2.0, 0.0, 0.0],
    "weather": ["weather/thunder_distant", -10.0, 0.0, 6.0],
    "leap_together": ["ui/reward_chime", -2.0, 0.0, 0.0],
    "bumped": ["splash/splash_small_hand", -6.0, 0.1, 0.0],
    "current": ["ui/swoosh_up", -6.0, 0.1, 0.0],
    "boost": ["ui/pickup_jingle", -2.0, 0.0, 0.0],
    "boost_over": ["ui/back", -8.0, 0.0, 0.0],
    "asked_to_sleep": ["ui/open", -6.0, 0.0, 0.0],
    "slept": ["ui/jingle_steel_03", -4.0, 0.0, 0.0],
    "race_count": ["ui/select", -2.0, 0.0, 0.0],
    "race_go": ["ui/swoosh_up", -2.0, 0.0, 0.0],
    "race_ring": ["ui/select", -4.0, 0.0, 0.0],
    "race_finish": ["ui/reward_jingle", -2.0, 0.0, 0.0],
    "race_over": ["ui/mission_done", 0.0, 0.0, 0.0],
    "together_done": ["ui/level_up", 0.0, 0.0, 0.0],
    "turned_back": ["ui/back", -4.0, 0.0, 0.0],
}

## The kinds that play nothing, on purpose: the beds or the music already
## say it (rest, a chain's boats and gulls), or nobody near would hear it.
const SILENT := [
    "pod_sleeps",
    "pod_wakes",
    "rest",
    "rested",
    "cry",
    "shark",
    "hid",
    "grumble",
    "harbour_calm",
    "gulls_gone",
    "boat_to_gulls",
    "boat_tearing",
    "pod_scattered",
    "pod_mood",
    "pod_glum",
    "rangers_called",
    "rangers_slow",
    "bathers_leave",
    "storm_litter",
]

## These kinds lower the music for a moment (a jingle over it).
const DUCKING := [
    "mission_done",
    "level",
    "reputation_step",
    "standing_step",
    "peace",
    "arrived",
    "race_over",
    "together_done",
]

## The beds: their files (in turn) and their decibels at the level 1.
const BEDS := {
    "sea": [["waves/waves_calm_mljet", "waves/waves_soft_novigrad"], -14.0],
    "shore":
    [
        [
            "waves/waves_rocks_mediterranean",
            "waves/waves_rocks_small_greece",
            "waves/waves_rocks_brela_wharf",
            "waves/waves_dubrovnik_city_wall",
        ],
        -10.0
    ],
    "bura": [["weather/wind_bura"], -8.0],
    "jugo": [["weather/wind_howl"], -14.0],
    "rain": [["weather/rain_light", "weather/rain_on_sea", "weather/rain_light_rural"], -10.0],
    "breeze": [["weather/wind_light"], -20.0],
    "town":
    [
        [
            "town/harbour_small_greek",
            "town/town_square_dubrovnik",
            "town/kids_playing_by_sea",
            "town/town_street_zadar",
        ],
        -14.0
    ],
    "cicadas": [["insects/cicadas_crescendo", "insects/cicadas_dawn_hvar"], -18.0],
    "crickets": [["insects/crickets_mediterranean", "insects/crickets_night_split"], -16.0],
    "gulls": [["gulls/gulls_distant", "gulls/gulls_flock_croatia"], -14.0],
    "underwater": [["underwater/underwater_loop", "underwater/underwater_harbour_brela"], -6.0],
}

## The surf of the rocks is heard within this many metres of the coast.
const SHORE_REACH := 60.0
## The cicadas and the crickets, within this of the land.
const INSECTS_REACH := 90.0
## A town is heard this far past its reach (TownData.reach).
const TOWN_HEARD := 120.0
## The music of a town plays this far past its reach.
const TOWN_MUSIC := 60.0
## The gulls of a catch (Chains) are heard within this.
const GULLS_REACH := 90.0

## An effect at a place is heard at full within this many metres of a
## player's dolphin, and fades out at HEARD.
const NEAR := 12.0
const HEARD := 160.0
## How many effects at places play at the same time at most.
const VOICES := 12

## The engines of this many boats under way at most, within ENGINE_REACH.
const ENGINES := 3
const ENGINE_REACH := 150.0
## The engine of a boat by its length (metres): a ferry, a yacht, an outboard.
const ENGINE_FILES := [
    [30.0, "boats/ferry_engine_croatia"],
    [12.0, "boats/yacht_engine_adriatic"],
    [0.0, "boats/boat_outboard_constant"],
]
const ENGINE_DB := -6.0
## A ferry (this long at least) sounds its horn within this, once in a while.
const FERRY := 30.0
const HORN_REACH := 110.0
const HORN_EVERY := 90.0

## The bells of a town within this ring at noon and in the evening.
const BELLS_REACH := 700.0
const BELL_FILES := [
    "bells/church_bell_vela_luka",
    "bells/church_bell_smokvica",
    "bells/church_bell_omisalj",
    "bells/church_bell_sepurine",
]
const BELLS_AT := [0.5, 0.74]
const BELLS_FOR := 16.0

## The whistle of who is looked for (a vague target) every this many seconds,
## and from this far off (it is heard up to 400 m: the HUD's ring too).
const FIND_EVERY := 3.0
const FIND_HEARD := 400.0
## The pod calls now and then, when one of it swims within this.
const POD_CALL_REACH := 45.0
const POD_CALL_EVERY := Vector2(14.0, 30.0)
## A player's dolphin blows at most this often; one of the pod this near
## blows instead of calling, now and then.
const BLOW_EVERY := 6.0
const POD_BLOW_NEAR := 25.0

var _world: World = null
var _sea: Sea = null
var _beds: Dictionary = {}  # name -> SoundBed
var _voices: Array[AudioStreamPlayer3D] = []
var _next_voice := 0
var _engines: Array[AudioStreamPlayer3D] = []
var _engine_boats: Array[Creature] = []
var _horned: Dictionary = {}  # boat id -> world time
var _towns: Array[Dictionary] = []  # {"at", "reach", "bell"}
var _last_clock := -1.0
var _find_wait := 0.0
var _pod_wait := 10.0
## When each player's dolphin last blew (world time).
var _blown := [-100.0, -100.0]
var _gull_wait := 6.0
var _choose_engines := 0.0
## The mood of the music asked for last ("" before the first frame).
var _mood := ""


## Hear the World of `sea`.
func build(sea: Sea) -> void:
    _sea = sea
    _world = sea.world
    _towns = towns_of(_world)
    if Sounds.is_muted():
        return
    for name: String in BEDS:
        var files: Array[String] = []
        for file: String in BEDS[name][0]:
            files.append(file)
        var bed := SoundBed.new(files, float(BEDS[name][1]))
        add_child(bed)
        _beds[name] = bed
    for k in VOICES:
        var voice := _player_3d()
        _voices.append(voice)
    for k in ENGINES:
        var engine := _player_3d()
        _engines.append(engine)
        _engine_boats.append(null)


func _exit_tree() -> void:
    Sounds.set_underwater(false)
    for player in _voices + _engines:
        player.stop()
        player.stream = null


## The towns of the world: where, how far they reach, and their bell.
static func towns_of(world: World) -> Array[Dictionary]:
    var towns: Array[Dictionary] = []
    for town in world.data.towns:
        if not world.region.has_place(town.place):
            continue
        (
            towns
            . append(
                {
                    "at": world.region.place(town.place),
                    "reach": town.reach,
                    "bell": BELL_FILES[absi(hash(town.place)) % BELL_FILES.size()],
                }
            )
        )
    return towns


## Whether Mira is under the water (a dive, a cave).
static func is_under(world: World) -> bool:
    return world.dives.diving or world.caves.inside != null


## How loud each bed should be now (0 to 1), from where Mira is, the time and
## the weather.
static func bed_levels(world: World, towns: Array[Dictionary]) -> Dictionary:
    var at := world.swimmer.position
    var levels := {}
    for name: String in BEDS:
        levels[name] = 0.0
    if is_under(world):
        levels["underwater"] = 1.0
        return levels
    var weather := world.weather
    var bura := weather.strength if weather.kind == "bura" else 0.0
    var jugo := weather.strength if weather.kind == "jugo" else 0.0
    var coast := world.region.distance(at)
    var near_coast := 1.0 - smoothstep(4.0, SHORE_REACH, coast)
    levels["sea"] = 0.7 + 0.3 * maxf(bura, jugo)
    levels["shore"] = near_coast * (0.8 + 0.6 * maxf(bura, jugo))
    levels["bura"] = bura
    levels["jugo"] = jugo
    levels["rain"] = smoothstep(0.02, 0.5, jugo)
    # A light breeze out at sea when no wind blows hard, fading as one comes.
    levels["breeze"] = (1.0 - near_coast) * (1.0 - maxf(bura, jugo))
    var night := WeatherView.darkness(weather.clock)
    var land := 1.0 - smoothstep(8.0, INSECTS_REACH, coast)
    # The wind and the rain drown the insects.
    var calm := 1.0 - maxf(bura, jugo)
    levels["cicadas"] = land * (1.0 - night) * calm
    levels["crickets"] = land * night * calm
    var town := 0.0
    for spec in towns:
        var past := at.distance_to(spec["at"]) - float(spec["reach"])
        town = maxf(town, 1.0 - smoothstep(0.0, TOWN_HEARD, past))
    levels["town"] = town * (1.0 - 0.6 * night)
    var gulls := 0.0
    for creature in world.creatures:
        if creature.kind == "gull" and creature.present:
            var d := at.distance_to(creature.position)
            gulls = maxf(gulls, 1.0 - smoothstep(10.0, GULLS_REACH, d))
    levels["gulls"] = gulls * (1.0 - night)
    return levels


## The mood of the music now (a key of Sounds.MOODS).
static func mood_of(world: World, towns: Array[Dictionary]) -> String:
    if not world.activities.run.is_empty():
        return "lively"
    var night := WeatherView.darkness(world.weather.clock)
    if night > 0.6:
        return "night"
    var at := world.swimmer.position
    for spec in towns:
        if at.distance_to(spec["at"]) < float(spec["reach"]) + TOWN_MUSIC:
            return "town"
    if night > 0.05 or world.weather.clock > 0.68:
        return "evening"
    return "day"


## How loud an effect at `at` is (0 to 1) for the nearest of `swimmers`.
static func heard(at: Vector2, swimmers: Array[Vector2]) -> float:
    var nearest := INF
    for swimmer in swimmers:
        nearest = minf(nearest, at.distance_to(swimmer))
    var share := 1.0 - smoothstep(NEAR, HEARD, nearest)
    return share * share


## The engine of a boat this long.
static func engine_of(length: float) -> String:
    for pair: Array in ENGINE_FILES:
        if length >= float(pair[0]):
            return pair[1]
    return ENGINE_FILES[-1][1]


## Play the effect of an event.
func on_event(event: Dictionary) -> void:
    if Sounds.is_muted():
        return
    var kind := str(event["kind"])
    if not EVENTS.has(kind):
        return
    var spec: Array = EVENTS[kind]
    var file: String = spec[0] if spec[0] is String else (spec[0] as Array).pick_random()
    var volume := float(spec[1])
    var pitch := 1.0 + randf_range(-1.0, 1.0) * float(spec[2])
    var length := float(spec[3])
    match kind:
        "weather":
            # Thunder only when the jugo comes (it brings the rain).
            if _world.weather.kind != "jugo":
                return
        "frenzy_catch", "show":
            pitch = 1.0 + 0.06 * minf(float(event.get("combo", 1)), 8.0)
        "ring":
            pitch = 1.0 + 0.05 * maxf(0.0, 8.0 - float(event.get("left", 8)))
    if kind == "activity_over" and event.get("record", false):
        file = "ui/level_up"
    if kind == "whistle":
        # Mira's own whistle (by her name).
        file = Whistles.of(str(Talk.names()["mira"]))
        length = 0.0
    if kind in ["stroke", "partner_stroke"]:
        _maybe_blow(1 if kind == "partner_stroke" else 0, event)
    if kind in DUCKING:
        Sounds.duck()
    if event.has("at") and event["at"] is Vector2:
        play_at(file, event["at"], volume, pitch, length)
    else:
        Sounds.play(file, volume, pitch)


## A player's dolphin blows now and then as it strokes at the surface (each
## breath at most every BLOW_EVERY seconds; not under the water).
func _maybe_blow(player: int, event: Dictionary) -> void:
    if is_under(_world) or _world.time - float(_blown[player]) < BLOW_EVERY:
        return
    _blown[player] = _world.time
    var at: Vector2 = event.get("at", _world.swimmer.position)
    play_at(Whistles.blow(true), at, -10.0, randf_range(0.92, 1.08))


## Play an effect at a place of the world, louder the nearer to a player's
## dolphin; `length` seconds of it (0: all), from `from` seconds into it.
func play_at(
    file: String, at: Vector2, volume_db := 0.0, pitch := 1.0, length := 0.0, from := 0.0
) -> void:
    if not Sounds.effects_on():
        return
    var gain := heard(at, _swimmers())
    if gain < 0.01:
        return
    var stream := Sounds.effect(file)
    if stream == null:
        return
    var voice := _voices[_next_voice]
    _next_voice = (_next_voice + 1) % _voices.size()
    if voice.has_meta("fade"):
        (voice.get_meta("fade") as Tween).kill()
        voice.remove_meta("fade")
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = false
    voice.stream = stream
    voice.position = Vector3(at.x, 0.5, -at.y)
    var db := Sounds.EFFECTS_DB + volume_db + linear_to_db(gain)
    voice.volume_db = db
    voice.pitch_scale = pitch
    voice.play(from)
    if length > 0.0:
        var tween := create_tween()
        var fade := minf(0.5, length * 0.3)
        tween.tween_interval(maxf(0.0, length - fade) / pitch)
        tween.tween_property(voice, "volume_db", -60.0, fade / pitch)
        tween.tween_callback(voice.stop)
        voice.set_meta("fade", tween)


func draw(dt: float) -> void:
    if Sounds.is_muted():
        return
    var under := is_under(_world)
    Sounds.set_underwater(under)
    var levels := bed_levels(_world, _towns)
    for name: String in levels:
        (_beds[name] as SoundBed).level = levels[name]
    # The music changes at the end of a song, but at once in the first frame
    # (after the start screen's) and into an activity and out of it.
    var mood := mood_of(_world, _towns)
    if mood != _mood:
        Sounds.set_mood(mood, _mood == "" or "lively" in [mood, _mood])
        _mood = mood
    _choose_engines -= dt
    if _choose_engines <= 0.0:
        _choose_engines = 0.5
        _hum_engines()
    _place_engines()
    _ring_bells()
    _whistle_from_afar(dt)
    _pod_calls(dt)
    _gull_calls(dt)


func _swimmers() -> Array[Vector2]:
    var swimmers: Array[Vector2] = [_world.swimmer.position]
    if _sea.split != null:
        swimmers.append(_sea.split.partner.swimmer.position)
    return swimmers


func _player_3d() -> AudioStreamPlayer3D:
    var player := AudioStreamPlayer3D.new()
    player.bus = Sounds.EFFECTS_BUS
    # The loudness by the distance is ours (`heard`); Godot only pans it.
    player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
    player.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
    add_child(player)
    return player


## The nearest boats under way get the engines; a ferry near sounds its horn.
func _hum_engines() -> void:
    var at := _world.swimmer.position
    var near: Array[Creature] = []
    for creature in _world.creatures:
        if (
            creature.kind == "boat"
            and creature.present
            and creature.speed > 0.5
            and at.distance_to(creature.position) < ENGINE_REACH
        ):
            near.append(creature)
    near.sort_custom(
        func(a: Creature, b: Creature) -> bool:
            return at.distance_squared_to(a.position) < at.distance_squared_to(b.position)
    )
    near.resize(mini(near.size(), ENGINES))
    # A boat keeps its engine; the others take the free ones.
    for k in ENGINES:
        if _engine_boats[k] != null and not _engine_boats[k] in near:
            _engine_boats[k] = null
            _engines[k].stop()
    for boat in near:
        if boat in _engine_boats:
            continue
        var k := _engine_boats.find(null)
        _engine_boats[k] = boat
        var stream := Sounds.effect(engine_of(boat.length))
        if stream == null:
            continue
        if stream is AudioStreamOggVorbis:
            (stream as AudioStreamOggVorbis).loop = true
        _engines[k].stream = stream
        _engines[k].play(randf() * maxf(0.0, stream.get_length() - 5.0))
        if (
            boat.length >= FERRY
            and at.distance_to(boat.position) < HORN_REACH
            and _world.time - float(_horned.get(boat.id, -1000.0)) > HORN_EVERY
        ):
            _horned[boat.id] = _world.time
            play_at("boats/ferry_horn", boat.position, -2.0)


func _place_engines() -> void:
    var swimmers := _swimmers()
    for k in ENGINES:
        var boat := _engine_boats[k]
        if boat == null:
            continue
        var engine := _engines[k]
        engine.position = Vector3(boat.position.x, 0.5, -boat.position.y)
        var gain := heard(boat.position, swimmers) * clampf(boat.speed / 6.0, 0.3, 1.0)
        engine.volume_db = Sounds.EFFECTS_DB + ENGINE_DB + linear_to_db(maxf(gain, 0.0001))
        engine.pitch_scale = clampf(0.85 + boat.speed / 30.0, 0.85, 1.2)


## At noon and in the evening, the bells of the nearest town within reach.
func _ring_bells() -> void:
    var clock := _world.weather.clock
    var rang := false
    if _last_clock >= 0.0:
        for due: float in BELLS_AT:
            if _last_clock < due and clock >= due:
                rang = true
    _last_clock = clock
    if not rang:
        return
    var at := _world.swimmer.position
    var nearest := {}
    for spec in _towns:
        if (
            at.distance_to(spec["at"]) < BELLS_REACH
            and (nearest.is_empty() or at.distance_to(spec["at"]) < at.distance_to(nearest["at"]))
        ):
            nearest = spec
    if nearest.is_empty():
        return
    # The bells are far: heard as at the edge of the town nearest to her.
    var town_at: Vector2 = nearest["at"]
    var edge := town_at.move_toward(at, float(nearest["reach"]))
    var gain := 1.0 - smoothstep(0.0, BELLS_REACH, at.distance_to(edge))
    if gain < 0.05:
        return
    var toward := edge - at
    var place := at + toward.limit_length(NEAR)
    play_at(nearest["bell"], place, -4.0 + linear_to_db(gain), 1.0, BELLS_FOR)


## The whistle of who is looked for, from its side, louder the nearer.
func _whistle_from_afar(dt: float) -> void:
    if not _world.is_target_vague():
        _find_wait = 0.0
        return
    var target := _world.target()
    if target == Vector2.INF:
        return
    _find_wait -= dt
    if _find_wait > 0.0:
        return
    _find_wait = FIND_EVERY
    var at := _world.swimmer.position
    var to := target - at
    var loud := clampf(1.0 - to.length() / FIND_HEARD, 0.2, 1.0)
    # Heard from its side, at the loudness of its distance (not `heard`'s).
    var place := at + to.limit_length(NEAR)
    play_at(_whistle_at(target), place, -2.0 + linear_to_db(loud))


## The whistle of whoever is at a target (a character: their own; else one
## of the pod's).
func _whistle_at(target: Vector2) -> String:
    for id: String in _world.characters:
        var creature: Creature = _world.characters[id]
        if creature.position.distance_to(target) < 2.0:
            return Whistles.of(id, creature.looks)
    return Whistles.of("", int(target.x))


## Now and then one of the pod near Mira calls.
func _pod_calls(dt: float) -> void:
    _pod_wait -= dt
    if _pod_wait > 0.0 or is_under(_world):
        return
    _pod_wait = randf_range(POD_CALL_EVERY.x, POD_CALL_EVERY.y)
    var at := _world.swimmer.position
    for creature in _world.creatures:
        if (
            creature.kind == "dolphin"
            and creature.present
            and at.distance_to(creature.position) < POD_CALL_REACH
        ):
            var near := at.distance_to(creature.position) < POD_BLOW_NEAR
            if near and randf() < 0.4:
                play_at(Whistles.blow(true), creature.position, -12.0, randf_range(0.9, 1.1))
                return
            # Each its own whistle (Whistles); a sleeping pod only breathes.
            if creature.has_meta(PodSleep.ASLEEP):
                play_at(Whistles.blow(near), creature.position, -16.0, randf_range(0.9, 1.1))
                return
            play_at(
                Whistles.of(creature.id, creature.looks),
                creature.position,
                -8.0,
                randf_range(0.97, 1.03)
            )
            return


## A single gull now and then over a town by day.
func _gull_calls(dt: float) -> void:
    _gull_wait -= dt
    if _gull_wait > 0.0:
        return
    _gull_wait = randf_range(5.0, 14.0)
    var town := float((_beds["town"] as SoundBed).level)
    if town < 0.2 or WeatherView.darkness(_world.weather.clock) > 0.3:
        return
    var at := _world.swimmer.position
    var place := at + Vector2.from_angle(randf() * TAU) * randf_range(15.0, 40.0)
    play_at("gulls/gull_single_call", place, -8.0 + linear_to_db(town), randf_range(0.9, 1.1))
