class_name RegionData
extends Resource

## A region of the sea as the game knows it (DESIGN.md, section 2): the coasts
## (from data/regions/<id>/coast.json), and here what lives in it.

@export var id := ""
@export var title := ""
## Where the pod lives and Mira starts.
@export var home := ""
## The quiet coves where Mira rests after a bite.
@export var coves: Array[String] = []
## Where the sharks come from.
@export var open_sea := ""
## The places by whose coasts the veterinarians wait, one each (World.vets).
@export var vets: Array[String] = []
@export var characters: Array[CharacterData] = []
## The other dolphins of the pod, who have no lines (DESIGN.md, section 3).
@export var pod_size := 8
## The other pods (Pods): pod -> the place it lives at, and how many it has
## besides its characters; pod -> what it is called (else Pods.TITLES).
@export var pod_homes: Dictionary[String, String] = {}
@export var pod_titles: Dictionary[String, String] = {}
@export var pod_members := 8
@export var grounds: Array[Ground] = []
@export var treasures: Array[Treasure] = []
## Blooms of mauve stingers: place -> how many jellyfish drift there.
@export var blooms: Dictionary[String, int] = {}
## Seahorses in the seagrass: place -> how many hold on to the grass there.
@export var seahorses: Dictionary[String, int] = {}
## Noble pen shells standing in the sand of the meadows: place -> how many.
@export var pen_shells: Dictionary[String, int] = {}
## Spiny lobsters walking on the shallow rocky bottom: place -> how many.
@export var lobsters: Dictionary[String, int] = {}
## Greater weevers buried in the sand of the shallows: place -> how many.
@export var weevers: Dictionary[String, int] = {}
## Red sea fans on the rocky bottom near the cliffs: place -> how many.
@export var gorgonians: Dictionary[String, int] = {}
## The sailing boats of the summer, which make bow waves and lose people overboard.
@export var sailing_routes: Array[String] = []
## The towns, with their houses and the piers of their harbours.
@export var towns: Array[TownData] = []
## The lighthouses.
@export var lighthouses: Array[LighthouseData] = []
## The sights with a model of their own (RegionSights).
@export var sights: Array[SightData] = []
## The migration routes (DESIGN.md, section 2): another region (its id) ->
## the place of this region where the route to it starts. Swimming out there
## is the journey; a region is reached through the regions between.
@export var exits: Dictionary[String, String] = {}
