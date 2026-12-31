extends RefCounted

## What a test of the fast tier found right, kept from one run to the next: a
## test that only looks at files (a text in its box, the coast of a region)
## finds the same as long as they are the same. Kept under a hash of all the
## test looks at, its own script included; only what passed is kept, so what
## failed is looked at, and fails, in every run. Alone, a test keeps nothing.
##
##     var passed := Passed.new("text_fit_de", Passed.key_of(FILES))
##     if not passed.has(item): ... passed.add(item)
##     passed.save()

const DIRECTORY := "res://.cache/rules/passed"

var _name: String
var _key: String
var _before := {}
var _now := {}


func _init(name: String, key: String) -> void:
    _name = name
    _key = key
    var file := FileAccess.open("%s/%s" % [DIRECTORY, name], FileAccess.READ)
    if file == null:
        return
    if file.get_line() == _key:
        while not file.eof_reached():
            _before[file.get_line()] = true
        _before.erase("")


## The hash of these files and of the engine.
static func key_of(files: PackedStringArray) -> String:
    var hashes := PackedStringArray([str(Engine.get_version_info()["hash"])])
    for path in files:
        hashes.append(FileAccess.get_sha256(path))
    return "|".join(hashes).sha256_text()


func has(item: String) -> bool:
    if not _before.has(item):
        return false
    _now[item] = true
    return true


func add(item: String) -> void:
    _now[item] = true


## Keeps what was found right in this run (and no more what is gone).
func save() -> void:
    if _now == _before:
        return
    DirAccess.make_dir_recursive_absolute(DIRECTORY)
    var path := "%s/%s" % [DIRECTORY, _name]
    var file := FileAccess.open(path + ".new", FileAccess.WRITE)
    file.store_line(_key)
    file.store_string("\n".join(_now.keys()))
    file.close()
    DirAccess.rename_absolute(path + ".new", path)
    # (precommit.py removes it again if there was a script error.)
    print("@fast kept " + path.trim_prefix("res://"))
