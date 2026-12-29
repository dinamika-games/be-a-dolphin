class_name LandStore
extends RefCounted

## The land of a region as made the last time (Islands), kept on the disk of
## the player: making it takes a slow computer more than a minute, reading it
## a second. One file for a region, with a key of all that the land is made
## from (`key_of`): when any of it has changed, the land is made anew and the
## file written over. The files can be deleted at any time.

const DIRECTORY := "user://land"

## Where the files are (a test keeps its own).
static var directory := DIRECTORY


## The key of what the land is made from: the values given, and the code that
## makes it (`scripts`; an exported game has no sources, but its version).
static func key_of(made_from: Array, scripts: Array[String]) -> String:
    var hashing := HashingContext.new()
    hashing.start(HashingContext.HASH_MD5)
    hashing.update(var_to_bytes(made_from))
    var code := [
        str(ProjectSettings.get_setting("application/config/version")), OS.has_feature("editor")
    ]
    for script in scripts:
        code.append(FileAccess.get_md5(script))
    hashing.update(var_to_bytes(code))
    return hashing.finish().hex_encode()


## What was kept for the region under this key, or an empty array.
static func read(region_id: String, key: String) -> Array:
    var path := "%s/%s.bin" % [directory, region_id]
    if not FileAccess.file_exists(path):
        return []
    var file := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
    if file == null or file.get_length() < 8 or file.get_pascal_string() != key:
        return []
    var kept: Variant = file.get_var()
    return kept if kept is Array else []


static func write(region_id: String, key: String, made: Array) -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory))
    var path := "%s/%s.bin" % [directory, region_id]
    # Written aside and then renamed, so that no other run reads half a file.
    var aside := "%s.%d" % [path, OS.get_process_id()]
    var file := FileAccess.open_compressed(aside, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
    if file == null:
        push_warning("LandStore: cannot write %s" % aside)
        return
    file.store_pascal_string(key)
    file.store_var(made)
    file.close()
    DirAccess.rename_absolute(
        ProjectSettings.globalize_path(aside), ProjectSettings.globalize_path(path)
    )
