extends "res://dev/rules/rule_test.gd"

## Every script of the game and of dev/ compiles (the types are checked: the
## warnings are errors), and every scene loads with all that it uses. In one
## program: the script check of precommit.py starts the engine for each.
##
## (A script the autoloads use was compiled as the engine started: an error in
## it is printed there, and the script cannot be instantiated here either.)
## Run with `godot --headless --path . --script dev/rules/test_scripts.gd`
## (`-- --shard=i/n` for every n-th of them).

const DIRECTORIES: Array[String] = ["res://scenes", "res://dev"]


func _initialize() -> void:
    var files: Array[String] = []
    for directory in DIRECTORIES:
        _gather(directory, files)
    files.sort()
    var shard := shard_of_arguments()
    var scripts := 0
    var scenes := 0
    for k in files.size():
        if k % shard[1] != shard[0]:
            continue
        if files[k].ends_with(".gd"):
            scripts += 1
            var script: GDScript = load(files[k])
            if script == null or not script.can_instantiate() and not script.is_abstract():
                _fail("%s does not compile" % files[k])
        else:
            scenes += 1
            var scene: PackedScene = load(files[k])
            if scene == null or not scene.can_instantiate():
                _fail("%s does not load" % files[k])
    print("%d scripts and %d scenes load, %d failures" % [scripts, scenes, failures])
    if files.size() < 200:
        _fail("only %d scripts and scenes found" % files.size())
    if failures == 0:
        print("PASS test_scripts")
    finish()


func _gather(directory: String, files: Array[String]) -> void:
    for file in DirAccess.get_files_at(directory):
        if file.ends_with(".gd") or file.ends_with(".tscn"):
            files.append(directory + "/" + file)
    for inner in DirAccess.get_directories_at(directory):
        _gather(directory + "/" + inner, files)


func _fail(message: String) -> void:
    failures += 1
    print("FAIL: " + message)
