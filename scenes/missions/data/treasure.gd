class_name Treasure
extends Resource

## A thing to find and bring to someone (DESIGN.md, sections 4 and 9): a piece
## of litter for the yellow boat, an amphora for the divers of the museum. It
## lies at a place of the region and shows from a reputation step on.

@export var id := ""
@export var name := ""
@export var place := ""
## Who keeps it (a character id).
@export var recipient := ""
@export var reputation := 1
@export var xp := 15
@export var reputation_points := 4
## The true sentence of its page in the pod's book.
@export var fact := ""
