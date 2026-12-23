class_name SightData
extends Resource

## A sight of a region with a model of its own (RegionSights): a landmark seen
## from the sea (the Arena of Pula, the bell tower of Rovinj), a thing on the
## shore (the dinosaur footprints of Brijuni) or in the water (a mussel farm).

## The model: assets/models/<model>.glb.
@export var model := ""
## By the coast nearest this place ...
@export var place := ""
## ... this far inland of it (metres; negative: out at sea, floating).
@export var inland := 20.0
## ... and this far along the coast, to the left looking at the sea (metres).
@export var along := 0.0
## How long its longest side is drawn (metres), and its turn from facing the sea.
@export var size := 20.0
@export var turn := 0.0
## How deep it stands in the ground (metres).
@export var sink := 0.5
