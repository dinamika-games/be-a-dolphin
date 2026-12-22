class_name CaveData
extends Resource

## A sea cave in the cliffs (DESIGN.md, section 4, "Caves"): a small maze of
## passages under the land, which Mira finds her way through by her sonar.
## A few branches, short dead ends, and something to find at the end: never
## a trap. The caves of a region are data/regions/<region>/caves/*.tres.
##
## The passages are nodes joined by links, in metres from the mouth as Mira
## sees the cave when she swims in: x to her right, y in. Each node is as wide
## as its radius (a chamber where it is wide), each link as its narrower end.

@export var id := ""
@export var name := ""
## The mouth: a point at sea a few metres off the cliff, and the way into the
## cave (degrees from the north, clockwise).
@export var mouth := Vector2.ZERO
@export var facing := 0.0
## Mira dives in from this experience level on (the longer caves open later).
@export var level := 1
## The nodes: x to the right, y in, z the radius (metres).
@export var nodes := PackedVector3Array()
## The links, two node indices each.
@export var links := PackedInt32Array()
## The nodes that open to the sea (the first is the mouth; a second is the
## way through to the other side of the cape).
@export var mouths := PackedInt32Array([0])
## The nodes where light falls through cracks in the roof.
@export var lights := PackedInt32Array()
## What the cave holds: at which node, and what (Caves.FINDS: conger,
## lobsters, lost, air, through; jegi, where Jegi lives).
@export var find_nodes := PackedInt32Array()
@export var find_kinds := PackedStringArray()
## The treasure (a RegionData.treasures id) that is the lost thing ("lost")
## of this cave: Mira takes it in her beak and brings it to its keeper.
@export var treasure := ""
