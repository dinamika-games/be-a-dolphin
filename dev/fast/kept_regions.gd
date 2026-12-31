extends RefCounted

## The regions as Region makes them, kept on the disk for the fast tests:
## making all seven takes some twenty seconds at 800 MHz (a third of it for the
## cracks of Lošinj's coast alone), reading them back half a second. Each is
## kept by LandStore under a key of all it is made from (its coast, its data,
## the code of Region and the engine), so a change of any of them makes it anew.
##
## One made while a script did not compile may be wrong (without its piers, say)
## under a right key: precommit.py removes what was kept in a run with such an error
## ("@fast kept").
##
## Every variable of Region is kept, whatever it is called; one of a kind that
## cannot be kept is an error, not left out. dev/rules/test_kept_regions.gd
## compares a region read back with one just made.

const KeptRegion := preload("res://dev/fast/kept_region.gd")
const DIRECTORY := "res://.cache/rules/regions"
## The variables of KeptRegion, none of Region's.
const OF_KEPT_REGION: Array[String] = ["remembers", "ways", "reached", "extras", "is_new", "_asked"]
## What a region is made by, besides its own files.
const MADE_BY: Array[String] = [
    "res://scenes/rules/region.gd",
    "res://scenes/missions/data/region_data.gd",
    "res://scenes/missions/data/town_data.gd",
    "res://dev/fast/kept_regions.gd",
    "res://dev/fast/kept_region.gd",
]


## Lets every world take the kept regions (Region.reuse); returns how many had
## to be made anew. With `only`, just these.
static func share(only: PackedStringArray = Regions.ids()) -> int:
    Region.reuse = true
    var made := 0
    for id in only:
        var region := read(id)
        if region == null:
            region = Region._load_region(id)
            write(region)
            region = read(id)
            made += 1
        Region._loaded[id] = region
    return made


## Keeps the ways found in this run (KeptRegion) for the next.
static func save_ways() -> void:
    var before := LandStore.directory
    LandStore.directory = DIRECTORY
    for id: String in Region._loaded:
        var region := Region._loaded[id] as KeptRegion
        if region == null or not region.is_new:
            continue
        var kept := LandStore.read(id + "_ways", key_of(id))
        var ways: Dictionary = kept[0] if not kept.is_empty() else {}
        var reached: Dictionary = kept[1] if not kept.is_empty() else {}
        var extras: Dictionary = kept[2] if not kept.is_empty() else {}
        reached.merge(region.reached)
        if not region.extras.is_empty():
            extras = region.extras
        LandStore.write(id + "_ways", key_of(id), [region.ways_to_keep(ways), reached, extras])
    LandStore.directory = before


static func key_of(id: String) -> String:
    var files: Array[String] = []
    for file: String in ["coast.json", "region.tres"]:
        files.append(FileAccess.get_md5("%s/%s/%s" % [Region.DIRECTORY, id, file]))
    return LandStore.key_of([files, Engine.get_version_info()["string"]], MADE_BY)


## The region as it was made, or null if it is not kept (any more).
static func read(id: String) -> Region:
    var before := LandStore.directory
    LandStore.directory = DIRECTORY
    var kept := LandStore.read(id, key_of(id))
    var ways := LandStore.read(id + "_ways", key_of(id))
    LandStore.directory = before
    if kept.is_empty():
        return null
    var values: Dictionary = kept[0]
    var region := KeptRegion.new()
    for name: String in values:
        var value: Variant = values[name]
        match name:
            "land":
                region.land = Image.create_from_data(
                    value[0], value[1], false, Image.FORMAT_L8, value[2]
                )
            "piers":
                for pier: Array in value:
                    region.piers.append(Region.Pier.new(pier[0], pier[1], pier[2]))
            _:
                if value is Array:
                    (region.get(name) as Array).assign(value)
                else:
                    region.set(name, value)
    if not ways.is_empty():
        region.ways = ways[0]
        region.reached = ways[1]
        region.extras = ways[2]
    # (The grid of the ways cannot be stored, and is quickly made.)
    region._build_nav()
    return region


static func write(region: Region) -> void:
    var before := LandStore.directory
    LandStore.directory = DIRECTORY
    LandStore.write(region.id, key_of(region.id), [values_of(region)])
    print("@fast kept %s/%s.bin" % [LandStore.directory.trim_prefix("res://"), region.id])
    LandStore.directory = before


## Every variable of a region by its name, as it can be stored; the grid of the
## ways (`_nav`) follows from the distances and is left to Region._build_nav.
static func values_of(region: Region) -> Dictionary:
    var result := {}
    for property in region.get_property_list():
        if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
            continue
        var name: String = property["name"]
        if region is KeptRegion and name in OF_KEPT_REGION:
            continue
        var value: Variant = region.get(name)
        if value is Image:
            var image: Image = value
            assert(name == "land" and image.get_format() == Image.FORMAT_L8)
            result[name] = [image.get_width(), image.get_height(), image.get_data()]
        elif name == "piers":
            result[name] = region.piers.map(
                func(pier: Region.Pier) -> Array: return [pier.root, pier.out, pier.kind]
            )
        elif value is Object:
            if name != "_nav":
                push_error("Region.%s cannot be kept: say how in kept_regions.gd" % name)
        else:
            result[name] = value
    return result
