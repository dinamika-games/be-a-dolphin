class_name Leaderboards
extends RefCounted

## The leaderboards of the activities (TODO.md, item 3; Activities): the best
## five runs of each, with the name of the dolphin who swam them, kept in one
## file for every session of the machine, so that brothers and sisters can
## beat each other's records. A race is best fastest, everything else
## highest.

const FILE := "user://records.json"
## How many runs a leaderboard keeps.
const KEPT := 5

## Where the records are kept (the tests keep theirs elsewhere); "" keeps
## them only in memory, as the runs without a session do (the bot, the test
## scenes), which must not fill the children's leaderboards.
static var file := FILE
static var _memory := {}


## The leaderboard of an activity: [{"name", "score", "when"}], the best first.
static func board(key: String) -> Array:
    return (_load().get(key, []) as Array).duplicate(true)


## Put a run on the leaderboard of `key`; returns its place (1 the best), or
## 0 when it is not among the best KEPT.
static func add(key: String, name: String, score: float, lower_is_better: bool) -> int:
    var all := _load()
    var runs: Array = all.get(key, [])
    var run := {"name": name, "score": score, "when": Time.get_unix_time_from_system()}
    runs.append(run)
    runs.sort_custom(
        func(a: Dictionary, b: Dictionary) -> bool:
            if lower_is_better:
                return float(a["score"]) < float(b["score"])
            return float(a["score"]) > float(b["score"])
    )
    var place := runs.find(run) + 1
    runs = runs.slice(0, KEPT)
    all[key] = runs
    _save(all)
    return place if place <= KEPT else 0


static func clear() -> void:
    _save({})


static func _where() -> String:
    if file == FILE and Session.current == null:
        return ""
    return file


static func _load() -> Dictionary:
    var path := _where()
    if path == "":
        return _memory.duplicate(true)
    if not FileAccess.file_exists(path):
        return {}
    var text := FileAccess.get_file_as_string(path)
    var parsed: Variant = JSON.parse_string(text)
    return parsed if parsed is Dictionary else {}


static func _save(all: Dictionary) -> void:
    var path := _where()
    if path == "":
        _memory = all.duplicate(true)
        return
    var out := FileAccess.open(path, FileAccess.WRITE)
    if out == null:
        push_warning("Leaderboards: cannot write %s" % path)
        return
    out.store_string(JSON.stringify(all))
