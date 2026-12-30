extends RefCounted

## The steps of experience a player has picked by the time a built world
## begins (play_mission.gd, play_missions.gd --from, fuzz_spots.gd,
## profile_step.gd, test_oki.gd). Those worlds give Mira the experience of the
## missions before at once; a player picked a step at each new level (Talk), so
## none is left to pick. Left to pick, the cards of up to fourteen levels came
## up one after the other, 7 s each, and Mira only drifted meanwhile: most of
## the time of a fuzz run went by before it began.


## Picks every step still to pick, the one picked least so far each time (the
## cards offer the two least picked, so that every step comes round).
static func pick_all(world: World) -> void:
    var experience := world.experience
    while experience.to_pick > 0:
        var least: String = Experience.STEPS[0]
        for step: String in Experience.STEPS:
            if int(experience.picks[step]) < int(experience.picks[least]):
                least = step
        experience.pick(least)
    world.apply_body()
