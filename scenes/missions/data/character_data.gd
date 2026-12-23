class_name CharacterData
extends Resource

## Somebody of the sea who talks to Mira (DESIGN.md, section 3): a dolphin of
## the pod, an animal, a boat. The id is stable forever: the saves and the
## missions refer to it.

@export var id := ""
@export var name := ""
## dolphin, turtle, eel, boat, gull
@export var kind := "dolphin"
## Where it lives (a place of the region).
@export var home := ""
## A boat sails along these places, around and around.
@export var route: Array[String] = []
@export var length := 2.6
## The width of a boat's hull, in metres (0: a third of its length).
@export var beam := 0.0
@export var colour := Color(0.42, 0.5, 0.58)
## The nick in its dorsal fin (0 to 4), for the dolphins.
@export var nick := 0
@export var calf := false
## The pod of a dolphin (Pods: "island" is Mira's), whether it leads it, and
## its looks (PodLooks; -1: drawn from its id).
@export var pod := "island"
@export var leads := false
@export var looks := -1
## Its speed when cruising and at the most, in metres per second.
@export var cruise := 5.0
@export var top := 10.0
## What it says when it has no mission for Mira, by her reputation step: the
## first line whose step she has reached, from the end.
## A visitor (Visitors): in this region only from when the mission `after`
## is taken, and no longer once the mission `until` is done (mission ids;
## empty: always). Stina and Zora come north to Lošinj, the ghost net of Mala
## Proversa leaves the sea when the divers have cut it.
@export var after := ""
@export var until := ""
@export var greetings: Array[String] = []
@export var greeting_steps: Array[int] = []


func greeting(reputation_step: int) -> String:
    var result := ""
    for k in greetings.size():
        var needed := greeting_steps[k] if k < greeting_steps.size() else 1
        if reputation_step >= needed:
            result = greetings[k]
    return result
