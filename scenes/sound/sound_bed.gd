class_name SoundBed
extends Node

## A bed of sound that goes on for as long as it is wanted: the waves, the
## wind, the town, the cicadas (SeaSounds). The recordings are 20 to 90 s
## long, with short fades at both ends (assets/audio/CREDITS.md), so the bed
## plays one of its files and, before it ends, cross-fades into the next (its
## files in turn), never with a gap or a click. Its level (0 to 1) follows
## `level` smoothly; at 0 it stops, and costs nothing.

## The cross-fade from one file into the next, in seconds.
const CROSS := 4.0
## The level follows what is wanted at this rate (a share of the way a second).
const FOLLOW := 1.5

## The level wanted, 0 to 1 (louder than 1 is allowed, up to +6 dB).
var level := 0.0

var _files: Array[String] = []
var _volume_db := 0.0
var _now := 0.0
var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _next_file := 0
## How far the cross-fade into the active player is: 0 just begun, 1 done.
var _cross := 1.0


## A bed of `files` (as Sounds.effect names them: "waves/waves_calm_mljet"),
## `volume_db` at the level 1.
func _init(files: Array[String], volume_db: float) -> void:
    _files = files
    _volume_db = volume_db
    _next_file = randi() % maxi(1, files.size())


func _ready() -> void:
    for k in 2:
        var player := AudioStreamPlayer.new()
        player.bus = Sounds.AMBIENCE_BUS
        player.volume_db = -80.0
        add_child(player)
        _players.append(player)


func _exit_tree() -> void:
    for player in _players:
        player.stop()
        player.stream = null


func _process(delta: float) -> void:
    if Sounds.is_muted():
        return
    _now = move_toward(_now, level, maxf(FOLLOW * delta * absf(level - _now), 0.2 * delta))
    var active := _players[_active]
    if _now < 0.002:
        for player in _players:
            if player.playing:
                player.stop()
        return
    if not active.playing:
        # Begin somewhere in a file, so that the bed does not always start alike.
        _start(active, true)
        _cross = 1.0
    var length := active.stream.get_length() if active.stream != null else 0.0
    if length > CROSS * 2.0 and active.get_playback_position() > length - CROSS:
        _active = 1 - _active
        _start(_players[_active], false)
        _cross = 0.0
    _cross = minf(1.0, _cross + delta / CROSS)
    var gain := minf(_now, 2.0)
    _players[_active].volume_db = _db(gain * sin(_cross * PI * 0.5))
    _players[1 - _active].volume_db = _db(gain * cos(_cross * PI * 0.5))
    if _cross >= 1.0 and _players[1 - _active].playing:
        _players[1 - _active].stop()


func _start(player: AudioStreamPlayer, anywhere: bool) -> void:
    var stream := Sounds.effect(_files[_next_file])
    _next_file = (_next_file + 1) % _files.size()
    if stream == null:
        return
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = false
    player.stream = stream
    var from := 0.0
    if anywhere:
        from = randf() * maxf(0.0, stream.get_length() - CROSS * 3.0)
    player.play(from)


func _db(gain: float) -> float:
    return _volume_db + linear_to_db(maxf(gain, 0.0001))
