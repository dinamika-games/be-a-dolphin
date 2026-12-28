class_name Session
extends RefCounted

## A session (DESIGN.md, section 14): one voyage of one or two children, kept
## in a file of its own (user://sessions/<id>.json). It holds the players'
## dolphins (each one's name, whether she or he, its body, its look and the
## nick in its fin), the sea as it was left (WorldSave) and the second
## dolphin's own hunger and experience (Partner).
##
## The start screen (scenes/start/) lists the sessions, makes new ones and
## deletes them; the sea plays `Session.current` and saves into it. Without a
## current session (the test scenes) the texts name Mira and call her "she".
##
## Two players play a game of their own (DESIGN.md, section 10; TwoPlayerGame),
## not a voyage: their session (`pair`) keeps only their two dolphins, in a
## file of its own (PAIR_FILE, not listed with the voyages), and the game they
## chose (`game`); none of the sea is ever saved into it.

const DIRECTORY := "user://sessions"
## The one save of the game before the sessions; taken over as a session once.
const OLD_SAVE := "user://voyage.json"
## The format of the files; bump it and convert the old ones on load.
const FORMAT := 1
## The file of the two players' dolphins, in the sessions' directory (not a
## .json: `all` lists only the voyages).
const PAIR_FILE := "two_players.pair"
## The longest name of a dolphin.
const MAX_NAME := 16
## The default names of the two players (DESIGN.md, section 3).
const DEFAULT_NAMES := ["Mira", "Niko"]

## The session being played (set by the start screen), or null.
static var current: Session = null
## Where the sessions are kept (the tests keep theirs elsewhere).
static var directory := DIRECTORY

## The name of its file.
var id := ""
## When it was made and when it was played last (Unix seconds).
var created := 0.0
var played := 0.0
## The dolphins of the players (one or two): see `new_player`.
var players: Array[Dictionary] = []
## The sea as it was left (WorldSave), empty for a new session.
var world: Dictionary = {}
## The second dolphin as it was left (Partner), empty for one player.
var partner: Dictionary = {}
## How many of the players swim this time (chosen before each dive on the
## start screen; 0: all of them). A session of two may swim with the first
## player alone: the second dolphin waits, kept as it was, for the next time.
var swimming := 0
## The two players' game (`pair`): their dolphins only, never the sea.
var two_players := false
## The game the two players chose (TwoPlayerGame: "kind", "region", "mission").
var game := {}


## A player's dolphin: its name, whether female, the nick in its fin (0 to 4),
## and its look (DolphinLook: the body and the traits of its skin).
static func new_player(index: int) -> Dictionary:
    return {
        "name": DEFAULT_NAMES[clampi(index, 0, 1)],
        "female": index == 0,
        "nick": 0,
        "look": {},
    }


## A new session of these players, not saved yet.
static func make(dolphins: Array[Dictionary]) -> Session:
    var session := Session.new()
    session.created = Time.get_unix_time_from_system()
    session.played = session.created
    # The time to the millisecond, and a few random letters: never the same twice.
    session.id = "%d_%04d" % [int(session.created * 1000.0), randi() % 10000]
    for player in dolphins:
        session.players.append(player.duplicate(true))
    session.swimming = session.players.size()
    return session


## The session of the two players' game: their two dolphins as they made them
## last time (or the default ones), and no game chosen yet.
static func pair() -> Session:
    var session := Session.new()
    session.two_players = true
    session.id = "two_players"
    var path := "%s/%s" % [directory, PAIR_FILE]
    var saved: Variant = (
        JSON.parse_string(FileAccess.get_file_as_string(path))
        if FileAccess.file_exists(path)
        else null
    )
    if saved is Dictionary:
        session.players = from_dict(saved).players
    while session.players.size() < 2:
        var player := new_player(session.players.size())
        player["look"] = DolphinLook.starting(session.players.size())
        session.players.append(player)
    session.players.resize(2)
    session.swimming = 2
    return session


## All the sessions saved, the last played first.
static func all() -> Array[Session]:
    _take_over_old_save()
    var result: Array[Session] = []
    var dir := DirAccess.open(directory)
    if dir == null:
        return result
    for file: String in dir.get_files():
        if file.ends_with(".json"):
            var session := open(file.trim_suffix(".json"))
            if session != null:
                result.append(session)
    result.sort_custom(func(a: Session, b: Session) -> bool: return a.played > b.played)
    return result


## The session saved under this id, or null.
static func open(session_id: String) -> Session:
    var path := "%s/%s.json" % [directory, session_id]
    if not FileAccess.file_exists(path):
        return null
    var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not saved is Dictionary:
        push_warning("The session %s cannot be read" % path)
        return null
    var session := from_dict(saved)
    session.id = session_id
    return session


static func from_dict(saved: Dictionary) -> Session:
    var session := Session.new()
    session.created = float(saved.get("created", 0.0))
    session.played = float(saved.get("played", session.created))
    for player: Variant in saved.get("players", []):
        if player is Dictionary:
            var dolphin := new_player(session.players.size())
            dolphin.merge(player, true)
            dolphin["name"] = str(dolphin["name"]).strip_edges().left(MAX_NAME)
            dolphin["female"] = bool(dolphin["female"])
            dolphin["nick"] = clampi(int(dolphin["nick"]), 0, 4)
            session.players.append(dolphin)
    if session.players.is_empty():
        session.players.append(new_player(0))
    session.world = saved.get("world", {})
    session.partner = saved.get("partner", {})
    session.swimming = int(saved.get("swimming", 0))
    return session


func to_dict() -> Dictionary:
    return {
        "format": FORMAT,
        "created": created,
        "played": played,
        "players": players,
        "world": world,
        "partner": partner,
        "swimming": swimming,
    }


## Change the players' dolphins (their names, ♀ or ♂, looks and nicks), as
## many as there are; the sea and the progress stay as they are.
func change_players(dolphins: Array[Dictionary]) -> void:
    for k in mini(players.size(), dolphins.size()):
        for key: String in ["name", "female", "nick", "look"]:
            if dolphins[k].has(key):
                players[k][key] = (
                    dolphins[k][key].duplicate(true)
                    if dolphins[k][key] is Dictionary
                    else dolphins[k][key]
                )
        players[k]["name"] = str(players[k]["name"]).strip_edges().left(MAX_NAME)


## The flags of the choices made in this voyage (ChoiceStep): they are kept
## with the missions in the sea as it was left (WorldSave, MissionRunner).
func flags() -> PackedStringArray:
    var missions: Dictionary = world.get("missions", {})
    var result := PackedStringArray()
    for flag: Variant in missions.get("flags", []):
        result.append(str(flag))
    return result


func player_count() -> int:
    return players.size()


## How many swim this time: 1, or 2 if the session has a second dolphin.
func swimming_count() -> int:
    if two_players:
        return 2
    if swimming <= 0:
        return players.size()
    return clampi(swimming, 1, players.size())


## Let `count` players swim this time; a second player who has no dolphin yet
## gets the default one (the start screen lets them make it first).
func swim(count: int) -> void:
    while players.size() < count:
        var player := new_player(players.size())
        player["look"] = DolphinLook.starting(players.size())
        players.append(player)
    swimming = clampi(count, 1, players.size())


## The name of a player ("Mira" if it was left empty).
func name_of(index: int) -> String:
    if index >= players.size():
        return DEFAULT_NAMES[clampi(index, 0, 1)]
    var name := str(players[index]["name"]).strip_edges()
    return name if name != "" else DEFAULT_NAMES[clampi(index, 0, 1)]


func is_female(index: int) -> bool:
    return index >= players.size() or bool(players[index]["female"])


## Write it whole to a new file first, then move that over the old one.
func save() -> bool:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
    played = Time.get_unix_time_from_system()
    var path := "%s/%s.json" % [directory, id]
    if two_players:
        # Only the two dolphins: the game is played, never saved.
        path = "%s/%s" % [directory, PAIR_FILE]
        var file := FileAccess.open(path, FileAccess.WRITE)
        if file == null:
            return false
        file.store_string(JSON.stringify({"format": FORMAT, "players": players}, "  "))
        file.close()
        return true
    var temporary := path + ".new"
    var file := FileAccess.open(temporary, FileAccess.WRITE)
    if file == null:
        push_warning("Cannot write the session to %s" % temporary)
        return false
    file.store_string(JSON.stringify(to_dict(), "  "))
    file.close()
    return (
        DirAccess.rename_absolute(
            ProjectSettings.globalize_path(temporary), ProjectSettings.globalize_path(path)
        )
        == OK
    )


## Delete the session for good.
static func remove(session_id: String) -> void:
    var path := ProjectSettings.globalize_path("%s/%s.json" % [directory, session_id])
    if FileAccess.file_exists(path):
        DirAccess.remove_absolute(path)
    if current != null and current.id == session_id:
        current = null


## The words of the texts about the players: `{mira}` (the first player's
## name), `{niko}` (the second's), and the first player's pronouns: `{she}`,
## `{She}`, `{her}` (her or him) and `{hers}` (her or his, as in "{hers} fin").
static func words() -> Dictionary:
    var female := current == null or current.is_female(0)
    return {
        "mira": current.name_of(0) if current != null else TranslationServer.translate("Mira"),
        "niko": current.name_of(1) if current != null else TranslationServer.translate("Niko"),
        "she": TranslationServer.translate("she") if female else TranslationServer.translate("he"),
        "She": TranslationServer.translate("She") if female else TranslationServer.translate("He"),
        "her": TranslationServer.translate("her") if female else TranslationServer.translate("him"),
        "hers":
        (
            TranslationServer.translate("her", "possessive")
            if female
            else TranslationServer.translate("his")
        ),
    }


## The game before the sessions kept one voyage (OLD_SAVE): it becomes the
## first session, of Mira, once.
static func _take_over_old_save() -> void:
    if directory != DIRECTORY or not FileAccess.file_exists(OLD_SAVE):
        return
    var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(OLD_SAVE))
    if saved is Dictionary:
        var mira: Array[Dictionary] = [new_player(0)]
        var session := make(mira)
        session.world = saved
        if not session.save():
            return
    DirAccess.rename_absolute(
        ProjectSettings.globalize_path(OLD_SAVE),
        ProjectSettings.globalize_path(OLD_SAVE + ".taken_over")
    )
