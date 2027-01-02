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
## A group that gives the errand (TODO.md, item 8): "fishermen", "sailors",
## "rangers" or a town (its place); done, the group likes Mira more.
@export var group := ""
## The group must like her this much first (World.liking: 0 not at all, 1
## fond, 2 more, 3 most).
@export var requires_liking := 0
## A mission (by its id) that asks for the opposite (the fishermen want the
## shoal by their nets, the rangers want it in the reserve): taking one closes
## the other for MissionRunner.RIVAL_REST seconds; each names the other, or
## one names the other and the runner pairs them.
@export var rival := ""
## A mission (by its id) that must be done before this one is offered; for a
## story mission too (it waits for it).
@export var after := ""
## The flags of the choices (ChoiceStep) that must all be set for the mission
## to be offered, and those of which none may be. A mission whose gate is
## false is not offered; a story mission whose gate is false is passed over.
@export var requires_flags: Array[String] = []
@export var excludes_flags: Array[String] = []
## The region (an id of data/regions/) that is open from when the mission is
## accepted (DESIGN.md, section 2). Not used yet: one region is loaded.
@export var opens_region := ""
## The region an errand is offered in ("" in any): for a giver who lives in
## two regions (Stina, Zora and Bodo in the Kornati and at Šibenik), so that
## each region's errands are offered there.
@export var region := ""
## The weather the sea turns to while the mission runs ("bura", "jugo",
## "night" or ""): Weather.step turns to it.
@export var weather := ""
## The lines of the offer, and the answers.
@export var offer: Array[String] = []
# i18n: the player's answer that takes a mission (short)
@export var accept := "I'll do it!"
# i18n: the player's answer that leaves a mission for later (short)
@export var decline := "Not now."
@export var steps: Array[MissionStep] = []
## What Mira earns.
@export var xp := 40
@export var reputation_points := 15
## Errands can be done again, after this many seconds.
@export var again_after := 0.0
## Starts by itself, without a conversation (the first mission).
@export var starts_by_itself := false
## Above 0: no offer and no question, the mission is taken as soon as Mira is
## this near its giver (in metres), stopped or not (Talk.maybe_talk). For a
## meeting that is the whole mission: the sailors see her and cheer.
@export var taken_within := 0.0
