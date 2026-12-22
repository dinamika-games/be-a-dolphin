class_name Mission
extends Resource

## A mission (DESIGN.md, section 5), as data: who gives it, when it opens, what
## they say, and its steps. The runner (MissionRunner) knows no mission.

@export var id := ""
## The order of the story missions; errands have 0.
@export var number := 0
@export var chapter := 1
@export var title := ""
## A story mission (a gold shell) or an errand (a white shell).
@export var story := true
## Who gives it (a character id), and the reputation step it needs.
@export var giver := ""
@export var reputation := 1
## A mission of a pod (Pods): its points go to that pod ("all": to every pod),
## and it needs this step of Mira's standing with it (with "all": with every
## other pod). The missions of a pod come in the order of their numbers.
@export var pod := ""
@export var standing := 1
## A mission (by its id) that must be done before this one is offered.
@export var after := ""
## The lines of the offer, and the answers.
@export var offer: Array[String] = []
@export var accept := "I'll do it!"
@export var decline := "Not now."
@export var steps: Array[MissionStep] = []
## What Mira earns.
@export var xp := 40
@export var reputation_points := 15
## Errands can be done again, after this many seconds.
@export var again_after := 0.0
## Starts by itself, without a conversation (the first mission).
@export var starts_by_itself := false
