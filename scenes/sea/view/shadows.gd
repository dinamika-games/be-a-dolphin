class_name Shadows
extends Node3D

## The shadows without a shadow map (the GPUs the game aims at cannot afford
## one over the water, and it would not reach through the water): the birds'
## on the water (BirdShadows) and the swimmers' on the sea bed (BedShadows),
## given every frame by the scene.

## How far from Mira the swimmers cast their shadows on the sea bed (metres).
const BED_REACH := 45.0

var _birds := BirdShadows.new()
var _bed := BedShadows.new()
## The sea bed's depth (Seagrass.bed_depth).
var _seagrass: Seagrass = null


func build(seagrass: Seagrass) -> void:
    _seagrass = seagrass
    add_child(_birds)
    add_child(_bed)


## The shadows of the frame: Mira (`mira`, the view of `world.swimmer`), the
## views of the creatures near her (`views`: Creature -> Node3D) and the
## vultures in the air.
func draw(world: World, mira: Node3D, views: Dictionary, vultures: Array[Node3D]) -> void:
    _birds.clear()
    _bed.clear()
    var at := world.swimmer.position
    _bed.add(
        mira.global_position,
        -world.swimmer.heading,
        2.6 * world.experience.growth(),
        -_seagrass.bed_depth(at)
    )
    for creature: Creature in views:
        var view := views[creature] as Node3D
        if creature.kind == "gull":
            # A gull flies above its spot (Models.gull); on the water its
            # shadow lies hidden under it.
            var model := view.get_node("Model") as Node3D
            _birds.add(model.global_position, -creature.heading, 1.3)
            continue
        if creature.kind == "person":
            continue
        if creature.position.distance_squared_to(at) > BED_REACH * BED_REACH:
            continue
        _bed.add(
            view.global_position,
            -creature.heading,
            creature.length,
            -_seagrass.bed_depth(creature.position)
        )
    for vulture in vultures:
        _birds.add(vulture.global_position, vulture.global_rotation.y, 2.6)
    _birds.show_them()
    _bed.show_them()
