class_name Sounds
extends Node
## The sound effects and the music (DESIGN.md, section 15): the autoload Audio,
## called through this class's static functions, which do nothing when it is
## not there (the tests, the checks of the scripts) or muted.
##
## The files are CC0 and public-domain recordings and renders in
## [code]assets/audio/[/code] (their sources in assets/audio/CREDITS.md):
## [code]sfx/<group>/<name>.ogg[/code] and [code]music/<name>.ogg[/code]. A
## missing file is skipped silently, so the game runs without them.
##
## Three buses under the master: "Music", "Effects" and "Ambience" (the beds of
## the sea, SoundBed). Under the water (a dive, a cave) the effects and the
## ambience are muffled by a low-pass filter (`underwater`).
##
## Play an effect with [code]Sounds.play("ui/confirm")[/code]; the sea plays
## its own beds and the effects at places (SeaSounds). The music plays the
## songs of a mood one after another in a shuffled order, quietly under the
## effects, and changes mood at the end of a song, or at once with a cross-fade
## when asked to (an activity starting). M switches the music off and on, N
## the effects; [code]-- --no-music[/code] starts without the music and
## [code]-- --mute[/code] without both. Headless (the tests, the bot runs)
## nothing is loaded or played.

const SFX_DIR := "res://assets/audio/sfx"
const MUSIC_DIR := "res://assets/audio/music"

const MUSIC_BUS := &"Music"
const EFFECTS_BUS := &"Effects"
const AMBIENCE_BUS := &"Ambience"

## How many effects without a place play at the same time at most.
const VOICES := 8
const EFFECTS_DB := -6.0
const MUSIC_DB := -15.0
## The pause between two songs, in seconds.
const MUSIC_GAP := 3.0
## A change of mood at once fades the song out over this many seconds.
const MUSIC_FADE := 2.5
## Under the water the effects and the beds are muffled down to this.
const UNDERWATER_CUTOFF := 900.0
## A jingle (a mission done, a level) lowers the music by this, briefly.
const DUCK_DB := -8.0
const DUCK_TIME := 2.0

## The songs of each mood (assets/audio/CREDITS.md, the track guide). Every
## song of assets/audio/music/ is in one at least (dev/rules/test_sounds.gd).
const MOODS := {
    "menu":
    [
        "os_escravos_de_jo",
        "joth_bossa_nova_8bit",
        "congusbongus_which_brand_of_mustard",
        "congusbongus_two_left_socks",
        "cleytonkauffman_buy_something_bossa",
        "tozan_tropical_fish_shop",
        "joplin_solace",
    ],
    "day":
    [
        "santa_lucia",
        "sidi_mara",
        "oj_jelena_jelena",
        "tozan_caribbean_steel_drums_2",
        "tozan_acoustic_style_3",
        "mintodog_cozy_puzzle_bossa",
        "antumdeluge_feel_good_island_loop",
        "iamoneabe_crystal_beach",
        "iamoneabe_starfishario",
        "albeniz_rumores_de_la_caleta",
        "tarrega_adelita",
    ],
    "town":
    [
        "karatestudios_bossa_town",
        "nbjdlukasabsolute_merchants_and_sea_salt",
        "cleytonkauffman_buy_something_bossa",
        "joplin_solace",
        "tozan_tropical_fish_shop",
        "tarrega_adelita",
        "oj_jelena_jelena",
    ],
    "evening":
    [
        "tarrega_lagrima",
        "tozan_acoustic_guitar_solo",
        "sidi_mara",
        "tozan_acoustic_style_3",
        "tsorthan_grove_blue_moon_beach",
    ],
    "night":
    [
        "satie_gymnopedie_1",
        "satie_gymnopedie_2",
        "satie_gymnopedie_3",
        "tsorthan_grove_midnight_sands",
        "tsorthan_grove_blue_moon_beach",
        "loyalty_freak_friends",
    ],
    "lively":
    [
        "funiculi_funicula",
        "spring_spring_mad_bossa",
        "tozan_caribbean_steel_drums_1",
        "tozan_caribbean_steel_drums_3",
        "wipics_tropical_loop",
    ],
}

## The autoload, once it is ready (null in the tests).
static var current: Sounds = null

var muted := false
var music_off := false
var effects_off := false
## The mood whose songs play (a key of MOODS), or "" for none.
var mood := ""

var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _streams: Dictionary = {}
var _music: AudioStreamPlayer
var _playlist: Array[String] = []
var _played := ""
var _gap := -1.0
var _fading := false
var _duck := 0.0
var _underwater := false
var _low_pass: AudioEffectLowPassFilter = null


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    # NOTE (mristin):
    # Headless (the tests, the bot runs), nobody hears anything, and streams
    # still playing when a test quits would show as leaks.
    var args := OS.get_cmdline_user_args()
    muted = "--mute" in args or DisplayServer.get_name() == "headless"
    music_off = "--no-music" in args
    if muted:
        return
    current = self
    _make_buses()
    for i in range(VOICES):
        var player := AudioStreamPlayer.new()
        player.volume_db = EFFECTS_DB
        player.bus = EFFECTS_BUS
        add_child(player)
        _players.append(player)
    _music = AudioStreamPlayer.new()
    _music.volume_db = MUSIC_DB
    _music.bus = MUSIC_BUS
    _music.finished.connect(func() -> void: _gap = MUSIC_GAP)
    add_child(_music)
    # A click for every button pressed, wherever it is (the start screen,
    # the dolphin maker, the dialogs).
    get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
    if current == self:
        current = null
    for player in _players:
        player.stop()
        player.stream = null
    if _music != null:
        _music.stop()
        _music.stream = null
    _streams.clear()


func _unhandled_input(event: InputEvent) -> void:
    if muted:
        return
    if event is InputEventKey and event.is_pressed() and not event.is_echo():
        var key := (event as InputEventKey).physical_keycode
        if key == KEY_M:
            music_off = not music_off
            _apply_switches()
        elif key == KEY_N:
            effects_off = not effects_off
            _apply_switches()


func _process(delta: float) -> void:
    if muted:
        return
    if _duck > 0.0:
        _duck = maxf(0.0, _duck - delta)
    if not _fading:
        var duck := DUCK_DB * clampf(_duck / 0.5, 0.0, 1.0)
        _music.volume_db = MUSIC_DB + duck
    if _gap >= 0.0:
        _gap -= delta
        if _gap < 0.0:
            _play_next_song()


## Whether nothing is heard at all (no autoload, headless, `-- --mute`).
static func is_muted() -> bool:
    return current == null


## Whether the effects are heard (not switched off with N).
static func effects_on() -> bool:
    return current != null and not current.effects_off


func _music_on() -> bool:
    return not muted and not music_off


## Play the effect once ("ui/confirm": sfx/ui/confirm.ogg), a few decibels
## louder or softer, its pitch varied a little (e.g., 0.95 to 1.05).
static func play(name: String, volume_db := 0.0, pitch := 1.0) -> void:
    if effects_on():
        current._play(name, volume_db, pitch)


func _play(name: String, volume_db: float, pitch: float) -> void:
    var stream := effect(name)
    if stream == null:
        return
    var player := _players[_next_player]
    _next_player = (_next_player + 1) % _players.size()
    player.stream = stream
    player.volume_db = EFFECTS_DB + volume_db
    player.pitch_scale = pitch
    player.play()


## The stream of an effect ("ui/confirm"), loaded once; null if there is no such file.
static func effect(name: String) -> AudioStream:
    if current == null:
        return null
    return current._stream("%s/%s.ogg" % [SFX_DIR, name])


## Play the songs of `mood` (a key of MOODS) from the end of this song on, or
## at once, fading this one out, if `now`.
static func set_mood(wanted: String, now := false) -> void:
    if current != null:
        current._set_mood(wanted, now)


func _set_mood(wanted: String, now: bool) -> void:
    if wanted == mood:
        return
    mood = wanted
    _playlist.clear()
    if not _music_on():
        return
    if not _music.playing and not _fading:
        _gap = -1.0
        _play_next_song()
    elif now and _music.playing and not _fading:
        _fading = true
        var tween := create_tween()
        tween.tween_property(_music, "volume_db", -60.0, MUSIC_FADE)
        tween.tween_callback(
            func() -> void:
                _fading = false
                _music.stop()
                _play_next_song()
        )


## Lower the music for a moment, under a jingle.
static func duck() -> void:
    if current != null:
        current._duck = DUCK_TIME


## Muffle the effects and the beds (a dive, a cave) or not.
static func set_underwater(under: bool) -> void:
    if current == null or under == current._underwater:
        return
    current._underwater = under
    for bus: StringName in [EFFECTS_BUS, AMBIENCE_BUS]:
        var index := AudioServer.get_bus_index(bus)
        AudioServer.set_bus_effect_enabled(index, 0, under)


func _make_buses() -> void:
    for bus: StringName in [MUSIC_BUS, EFFECTS_BUS, AMBIENCE_BUS]:
        if AudioServer.get_bus_index(bus) >= 0:
            continue
        AudioServer.add_bus()
        var index := AudioServer.bus_count - 1
        AudioServer.set_bus_name(index, bus)
        AudioServer.set_bus_send(index, &"Master")
        if bus != MUSIC_BUS:
            var low_pass := AudioEffectLowPassFilter.new()
            low_pass.cutoff_hz = UNDERWATER_CUTOFF
            AudioServer.add_bus_effect(index, low_pass)
            AudioServer.set_bus_effect_enabled(index, 0, false)


func _apply_switches() -> void:
    AudioServer.set_bus_mute(AudioServer.get_bus_index(EFFECTS_BUS), not effects_on())
    AudioServer.set_bus_mute(AudioServer.get_bus_index(AMBIENCE_BUS), not effects_on())
    if _music_on():
        if not _music.playing and _gap < 0.0:
            _play_next_song()
    else:
        _music.stop()
        _gap = -1.0


func _stream(path: String) -> AudioStream:
    if not _streams.has(path):
        _streams[path] = load(path) if ResourceLoader.exists(path) else null
    return _streams[path]


func _play_next_song() -> void:
    if not _music_on() or not MOODS.has(mood):
        return
    if _playlist.is_empty():
        for song: String in MOODS[mood]:
            _playlist.append(song)
        _playlist.shuffle()
        # Not the same song twice in a row.
        if _playlist.size() > 1 and _playlist[0] == _played:
            _playlist.append(_playlist.pop_front())
    var song: String = _playlist.pop_front()
    var stream := _stream("%s/%s.ogg" % [MUSIC_DIR, song])
    if stream == null:
        _gap = MUSIC_GAP
        return
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = false
    _played = song
    _music.stream = stream
    _music.volume_db = MUSIC_DB
    _music.play()


func _on_node_added(node: Node) -> void:
    if node is BaseButton:
        var button := node as BaseButton
        button.pressed.connect(func() -> void: play("ui/click", -2.0))
        button.mouse_entered.connect(
            func() -> void:
                if not button.disabled:
                    play("ui/select", -10.0)
        )
