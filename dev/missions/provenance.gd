extends RefCounted

## What a bot result was measured on, so that a result from another coast, or
## other rules, or another version of the mission is known to be stale rather
## than guessed at: a short hash of each region's coast.json, of the scripts of
## the rules the bot plays by, and of the mission's file. play_mission.gd
## prints it with every result and writes it with `--record-time`; check_missions.gd
## compares bot_times.json with the files as they are now.

## The scripts the bot's results depend on (besides the map and the mission).
const RULES := [
    "res://scenes/rules/bot.gd",
    "res://scenes/rules/region.gd",
    "res://scenes/rules/creature.gd",
    "res://scenes/rules/swimmer.gd",
    "res://scenes/rules/world.gd",
    "res://scenes/rules/shoal.gd",
    "res://scenes/rules/hunger.gd",
    "res://scenes/missions/mission_runner.gd",
]
const STEPS := "res://scenes/missions/steps"


static func now(mission: Mission) -> Dictionary:
    return {"map": maps(), "rules": rules(), "mission": of_mission(mission)}


## {region id: hash of its coast.json}.
static func maps() -> Dictionary:
    var result := {}
    for region_id in Regions.ids():
        result[region_id] = _short(
            FileAccess.get_md5("res://data/regions/%s/coast.json" % region_id)
        )
    return result


static func rules() -> String:
    var paths: Array[String] = []
    paths.assign(RULES)
    for file in DirAccess.get_files_at(STEPS):
        if file.ends_with(".gd"):
            paths.append("%s/%s" % [STEPS, file])
    paths.sort()
    var all := ""
    for path in paths:
        all += FileAccess.get_md5(path)
    return _short(all.md5_text())


static func of_mission(mission: Mission) -> String:
    return _short(FileAccess.get_md5(mission.resource_path))


## Why a result measured on `then` is stale for `mission` now, "" if it is not:
## its regions' coasts (those of `region_ids`), the rules, or the mission.
static func stale(then: Dictionary, mission: Mission, region_ids: Array[String]) -> String:
    var current := now(mission)
    var why: Array[String] = []
    if str(then.get("rules", "")) != current["rules"]:
        why.append("the rules")
    if str(then.get("mission", "")) != current["mission"]:
        why.append("the mission")
    var maps_then: Dictionary = then.get("map", {})
    for region_id in region_ids:
        if str(maps_then.get(region_id, "")) != str(current["map"].get(region_id, "?")):
            why.append("the coast of %s" % region_id)
    return ", ".join(why)


static func _short(md5: String) -> String:
    return md5.substr(0, 12)
