extends "res://dev/rules/rule_test.gd"

## The world built just before a mission (dev/missions/built_world.gd) offers
## it at once: its gates open as the story goes, whoever gives it is there.
## The fast tier's share of `play_mission.gd --setup-only`, which builds the
## worlds of all the missions: here (`quick`) every n-th, and the first and the
## last story mission.
## Run with `godot --headless --path . --script dev/rules/test_setups.gd`.

const BuiltWorld := preload("res://dev/missions/built_world.gd")
const QUICK_EVERY := 12


func _initialize() -> void:
    Region.reuse = true
    var catalog := MissionRunner.load_catalog()
    var stories: Array = catalog.filter(func(mission: Mission) -> bool: return mission.story)
    var built := 0
    for k in catalog.size():
        var mission := catalog[k]
        var must: bool = mission == stories[0] or mission == stories[-1]
        if quick and k % QUICK_EVERY != 0 and not must:
            continue
        built += 1
        var why := BuiltWorld.why_shut(BuiltWorld.make(mission, "witness", 1), mission)
        if why != "":
            failures += 1
            print("FAIL: %s is not offered: %s" % [mission.id, why])
    print("%d worlds of %d missions built, %d failures" % [built, catalog.size(), failures])
    if failures == 0:
        print("PASS test_setups")
    finish()
