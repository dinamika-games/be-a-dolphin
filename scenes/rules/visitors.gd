class_name Visitors
extends RefCounted

## The characters who are in a region only for a while (CharacterData.after
## and `until`; MISSIONS.md, "Flags"): a dolphin of another region who comes on
## a visit (Stina and Zora in Lošinj, from when their mission is taken), or a
## thing that leaves the sea (the ghost net of Mala Proversa, once cut). While
## out of the region they are not in the sea (Creature.present), offer nothing,
## and a step that names them is played where they are (Regions.of_step).


## Whether the character of this spec is in the region now.
static func is_open(runner: MissionRunner, spec: CharacterData) -> bool:
    if spec.until != "" and runner.is_done(spec.until):
        return false
    if spec.after == "" or runner.is_done(spec.after):
        return true
    for run in runner.runs():
        if run.mission.id == spec.after:
            return true
    return false


## Whether somebody of this id is in this world now (a visitor out of it is not).
static func is_here(world: World, id: String) -> bool:
    if not world.characters.has(id):
        return false
    for spec in world.data.characters:
        if spec.id == id:
            return is_open(world.runner, spec)
    return true


## Put the visitors in the sea or take them out, as their missions say: only
## when that changes, so that the steps which hide and show somebody (a find,
## a cave) are left alone meanwhile.
static func update(world: World) -> void:
    var known: Dictionary = world.get_meta("visitors", {})
    for spec in world.data.characters:
        if spec.after == "" and spec.until == "":
            continue
        var open := is_open(world.runner, spec)
        if known.get(spec.id, not open) != open:
            world.character(spec.id).present = open
        known[spec.id] = open
    world.set_meta("visitors", known)
