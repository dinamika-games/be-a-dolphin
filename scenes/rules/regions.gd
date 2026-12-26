class_name Regions
extends RefCounted

## All the regions of the sea (DESIGN.md, section 2), as the rules need them
## while only one is loaded: which region a place or a character belongs to
## (the place ids are unique in the whole game: MISSIONS.md, "Regions and
## journeys"), which regions are open, and the way from one region to another
## by the migration routes (RegionData.exits).

const DIRECTORY := "res://data/regions"
## Mira's home waters: open from the start, where a new voyage begins.
const HOME := "losinj"

## The places of each region, by region id (from its coast.json, read once).
static var _places := {}
## The regions of each character id (a character may live in several).
static var _characters := {}
static var _ids := PackedStringArray()
## The exits of each region, by region id (read once: the way between regions
## is asked for every frame, and a region.tres not in use is loaded anew).
static var _exits := {}


## The ids of the regions (the folders of data/regions with a region.tres).
static func ids() -> PackedStringArray:
    if _ids.is_empty():
        for folder in DirAccess.get_directories_at(DIRECTORY):
            if ResourceLoader.exists(path_of(folder)):
                _ids.append(folder)
        # (In a fixed order: a character of several regions is first looked
        # for in the first.)
        _ids.sort()
    return _ids


static func path_of(region_id: String) -> String:
    return "%s/%s/region.tres" % [DIRECTORY, region_id]


static func data(region_id: String) -> RegionData:
    return load(path_of(region_id))


## The exits of a region (RegionData.exits), read once.
static func exits_of(region_id: String) -> Dictionary:
    if not _exits.has(region_id):
        _exits[region_id] = data(region_id).exits.duplicate()
    return _exits[region_id]


## The places of a region as its coast.json has them (before the rules move a
## place out of a narrow bay): id -> Vector2.
static func places_of(region_id: String) -> Dictionary:
    if not _places.has(region_id):
        var places := {}
        var path := "%s/%s/coast.json" % [DIRECTORY, region_id]
        if FileAccess.file_exists(path):
            var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
            if parsed is Dictionary:
                var found: Dictionary = (parsed as Dictionary).get("places", {})
                for place: String in found:
                    var at: Array = found[place]
                    places[place] = Vector2(float(at[0]), float(at[1]))
        _places[region_id] = places
    return _places[region_id]


## The region a place belongs to ("" if none).
static func of_place(place: String) -> String:
    for region_id in ids():
        if places_of(region_id).has(place):
            return region_id
    return ""


## The regions a character lives in: first those where it always is, then
## those it only visits (CharacterData.after, until: the gull of Susak flies
## to Dubrovnik once, but lives in Lošinj).
static func of_character(id: String) -> PackedStringArray:
    if _characters.is_empty():
        var visits := {}
        for region_id in ids():
            for character in data(region_id).characters:
                var visiting := character.after != "" or character.until != ""
                var table: Dictionary = visits if visiting else _characters
                var homes: PackedStringArray = table.get(character.id, PackedStringArray())
                homes.append(region_id)
                table[character.id] = homes
        for character_id: String in visits:
            var homes: PackedStringArray = _characters.get(character_id, PackedStringArray())
            homes.append_array(visits[character_id])
            _characters[character_id] = homes
    return _characters.get(id, PackedStringArray())


## The open regions: the home waters and those opened by the missions taken
## (Mission.opens_region, from when the mission is accepted). A region once
## opened stays open.
static func open(runner: MissionRunner) -> PackedStringArray:
    var result := PackedStringArray([HOME])
    for mission in runner.catalog:
        if mission.opens_region == "" or result.has(mission.opens_region):
            continue
        var taken := runner.is_done(mission.id)
        for run in runner.runs():
            taken = taken or run.mission == mission
        if taken:
            result.append(mission.opens_region)
    return result


## The region to swim to next on the way from one region to another, by the
## migration routes through open regions ("" if there is no way).
static func next_on_way(from_id: String, to_id: String, opened: PackedStringArray) -> String:
    if from_id == to_id:
        return ""
    # Breadth first from the goal, so that the first step from `from_id` is known.
    var reached := {to_id: ""}
    var queue: Array[String] = [to_id]
    while not queue.is_empty():
        var at: String = queue.pop_front()
        for other in ids():
            if reached.has(other) or not exits_of(other).has(at):
                continue
            if other != from_id and not opened.has(other):
                continue
            reached[other] = at
            if other == from_id:
                return at
            queue.append(other)
    return ""


## The region a mission step is played in, if not this one: the region of a
## place or a character the step names that this region does not have; ""
## when the step is played here (or names nothing of another region). A place
## comes first: Val, who visits two regions, is led to Komiža, in Vis.
static func of_step(world: World, step: MissionStep) -> String:
    var of_somebody := ""
    for property in step.get_property_list():
        if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
            continue
        var value: Variant = step.get(property["name"])
        var names: Array = []
        if value is String:
            names = [value]
        elif value is Array:
            names = value
        for name: Variant in names:
            # (The lines and the objective are text, not ids.)
            if not name is String or name == "" or " " in name:
                continue
            if world.region.has_place(name):
                continue
            if of_place(name) != "":
                return of_place(name)
            if of_somebody == "":
                of_somebody = _elsewhere(world, name)
    return of_somebody


## The region of a place or a character which is not in this world ("" if it
## is, or if it is neither).
static func _elsewhere(world: World, name: String) -> String:
    if world.region.has_place(name) or Visitors.is_here(world, name):
        return ""
    var region_id := of_place(name)
    if region_id != "":
        return region_id
    for home in of_character(name):
        if home != world.data.id:
            return home
    return ""
