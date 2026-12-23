class_name TownData
extends Resource

## A town of a region (DESIGN.md, section 2): its place (the place of the
## region it stands by), how many houses it has and how far around they stand
## (their plan is data/regions/<region>/towns.json: Towns), and the stone
## piers of its harbour (Region: this many, along its coast within this reach,
## in metres of the game).

@export var place := ""
@export var houses := 20
@export var reach := 90.0
@export var piers := 1
@export var pier_reach := 70.0
