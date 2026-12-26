extends RefCounted

## The homes the missions done before a mission moved, as play_mission.gd
## builds the world (_move_homes) and as the game moves them: GuideStep.stay
## makes the place somebody was led to their home (Pero lives by Lokrum after
## "Pero in the harbour"); who a FindStep hid goes home after the mission. Before a story
## mission the story missions before it are done; before an errand, every
## other mission.


## name -> place.
static func of(catalog: Array[Mission], mission: Mission) -> Dictionary:
    var homes := {}
    for one in catalog:
        if one == mission:
            continue
        if mission.story and (not one.story or one.number >= mission.number):
            continue
        for step in one.steps:
            if step is GuideStep and (step as GuideStep).stay:
                for id in (step as GuideStep).companions:
                    homes[id] = (step as GuideStep).place
    return homes
