extends RefCounted

## The answers to the choices under which a mission opens: a witness of the
## path check_missions.gd proves to exist (it searches every combination of
## the answers). play_mission.gd builds its world along it, so that a mission
## gated by a flag of a second answer is offered as in the game.


## The missions with a choice of two answers, in the catalog's order.
static func choice_missions(catalog: Array[Mission]) -> Array[Mission]:
    var result: Array[Mission] = []
    for mission in catalog:
        for step in mission.steps:
            if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
                result.append(mission)
                break
    return result


## {choice mission id: the answer, 0 or 1} of the first combination under
## which `target` and every mission of its `after` chain is allowed by the
## flags (requires_flags all set, excludes_flags none); {} if there is none.
static func answers(catalog: Array[Mission], target: Mission) -> Dictionary:
    var by_id := {}
    for mission in catalog:
        by_id[mission.id] = mission
    var chain: Array[Mission] = []
    var one := target
    while one != null and not chain.has(one):
        chain.append(one)
        one = by_id.get(one.after)
    var choices := choice_missions(catalog)
    for mask in 1 << choices.size():
        var flags := {}
        var picks := {}
        for k in choices.size():
            var pick := (mask >> k) & 1
            picks[choices[k].id] = pick
            for step in choices[k].steps:
                if step is ChoiceStep and (step as ChoiceStep).options.size() == 2:
                    flags[((step as ChoiceStep).options[pick] as ChoiceOption).flag] = true
        var allowed := true
        for mission in chain:
            for flag in mission.requires_flags:
                allowed = allowed and flags.has(flag)
            for flag in mission.excludes_flags:
                allowed = allowed and not flags.has(flag)
        if allowed:
            return picks
    return {}
