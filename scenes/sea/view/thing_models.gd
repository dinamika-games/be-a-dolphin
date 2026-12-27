class_name ThingModels
extends RefCounted

## The things in the sea (DESIGN.md, section 15): the litter adrift, the
## treasures and the things of the missions, from their made models, or a
## simple shape built here until one exists (the creatures and the boats:
## Models).

const BAG_SHADER := preload("res://scenes/sea/view/bag.gdshader")

## How much larger than made (36 cm) the bags are drawn, to be seen from afar.
const LITTER_SIZE := 2.5

## The litter adrift: the file, how it moves (a "bag" in bag.gdshader, "film"
## lying flat on the water in film.gdshader, "side" a bottle or cup on its
## side rolling in floater.gdshader, "flat" a rigid flat piece rocking in it)
## and how long it is drawn (metres: larger than made, to be seen from afar).
const LITTERS := [
    ["plastic_bag", "bag", 0.9],
    ["bottle", "side", 0.8],
    ["garbage_01_water_bottle", "side", 0.8],
    ["garbage_02_green_bottle", "side", 0.85],
    ["garbage_03_detergent_bottle", "side", 0.8],
    ["garbage_04_shampoo_bottle", "side", 0.7],
    ["garbage_05_red_cup", "side", 0.5],
    ["garbage_06_snack_wrapper", "film", 0.7],
    ["garbage_07_torn_bag", "film", 1.1],
    ["garbage_08_crate_fragment", "flat", 0.6],
    ["garbage_09_bottle_cap", "flat", 0.22],
    ["garbage_10_six_pack_rings", "film", 0.9],
]

const FILM_SHADER := preload("res://scenes/sea/view/film.gdshader")

const FLOATER_SHADER := preload("res://scenes/sea/view/floater.gdshader")

## The treasures which have a model of their own: the file, its scale (a bell
## of 30 cm is made larger, so that it can be seen from afar), whether it
## lies on its side and, for an upright one, how deep it sits (metres; else 8 %
## of its scale, as the bell).
const TREASURES := {
    "amphora": ["amphora", 1.0, true],
    "bell": ["ship_bell", 2.0, false],
    "anchor": ["anchor", 1.0, true],
    "box": ["sailor_box", 2.0, false],
    # The coins of chapter 3 (2-3 cm), drawn as large as a plate, and only
    # a few millimetres thick as made: just under the water, tilted out of it.
    "issa_coin": ["missions/issa_coin", 20.0, false, 0.04],
    "korkyra_coin": ["missions/korkyra_coin", 20.0, false, 0.04],
    "ragusa_coin": ["missions/ragusa_coin", 20.0, false, 0.04],
}

## The models of the missions 42 to 200 (M1 to M44) and those asked after them
## lie in assets/models/missions/ (its README.md), under the names of the prompts.
## The things of the missions which have a model (a CollectStep's `thing`):
## the file and its scale (the duck of 12 cm is drawn 1 m long, to be seen
## from afar). They float upright, their bottom at the water line.
const MISSION_THINGS := {
    "toy_duck": ["missions/toy_duck", 8.0],
    # The helmet, the mask and the float of chapter 2.
    "diving_helmet": ["missions/diving_helmet", 3.0],
    "diving_mask": ["missions/diving_mask", 4.0],
    "float": ["missions/farm_float", 2.0],
    # The finds of chapter 3 (the buoy: the marker's).
    "greek_amphora": ["missions/greek_amphora", 2.0],
    "clay_lamp": ["missions/clay_lamp", 10.0],
    "kayak_paddle": ["missions/kayak_paddle", 0.8],
    "brass_compass": ["missions/brass_compass", 6.0],
    "quiet_zone_buoy": ["marker_buoy", 1.5],
    # The fish crate on Oki's door, the stonemasons' boxes of Vrnik.
    "crate": ["missions/fish_crate", 1.5],
    "chisel_box": ["missions/chisel_box", 1.5],
}

## The shiny things for Oki on the sand (a "shiny" thing; which one, by its
## id): the file and its scale.
const SHINY := [["missions/lost_spoon", 4.0], ["missions/lost_ring", 10.0]]


## A thing in the sea: a plastic bag, or a treasure (`id`) glinting on the
## water: its model if it has one (TREASURES), else a terracotta jar.
static func thing(kind: String, id := "") -> Node3D:
    var root := Node3D.new()
    if kind == "treasure" and TREASURES.has(id):
        var path := "%s/%s.glb" % [Models.DIRECTORY, TREASURES[id][0]]
        if ResourceLoader.exists(path):
            var model: Node3D = (load(path) as PackedScene).instantiate()
            var size: float = TREASURES[id][1]
            model.scale = Vector3.ONE * size
            if TREASURES[id][2]:
                # Lying in the water on its side, half above it.
                model.rotation = Vector3(0.0, 0.6, 1.35)
                model.position = Vector3(0.45 * size, -0.25 * size, 0.0)
            else:
                # Upright and tilted, its top above the water.
                model.rotation = Vector3(0.3, 0.6, 0.2)
                var sink: float = TREASURES[id][3] if TREASURES[id].size() > 3 else 0.08 * size
                model.position = Vector3(0.0, -sink, 0.0)
            root.add_child(model)
            var glint := Models.shape_part(
                Models.sphere_mesh(),
                Color(1, 0.95, 0.6),
                Vector3(0, 0.12, 0),
                Vector3(0.1, 0.1, 0.1),
                root
            )
            (glint.material_override as StandardMaterial3D).emission_enabled = true
            (glint.material_override as StandardMaterial3D).emission = Color(1, 0.9, 0.4)
            return root
    if MISSION_THINGS.has(kind):
        var path := "%s/%s.glb" % [Models.DIRECTORY, MISSION_THINGS[kind][0]]
        if ResourceLoader.exists(path):
            var model: Node3D = (load(path) as PackedScene).instantiate()
            var size: float = MISSION_THINGS[kind][1]
            model.scale = Vector3.ONE * size
            # Sitting a little in the water, turned a little, as a thing adrift.
            # The sink (1 % of the size): the made things have their bottom at
            # their origin, as the duck.
            model.position = Vector3(0.0, -0.01 * size, 0.0)
            model.rotation = Vector3(0.0, float(absi(hash(id)) % 628) / 100.0, 0.0)
            root.add_child(model)
            _rock_adrift(model)
            return root
    if kind == "shiny":
        var which: Array = SHINY[absi(hash(id)) % SHINY.size()]
        var shiny_path := "%s/%s.glb" % [Models.DIRECTORY, which[0]]
        if ResourceLoader.exists(shiny_path):
            # On the sand, turned any way.
            var found: Node3D = (load(shiny_path) as PackedScene).instantiate()
            found.scale = Vector3.ONE * float(which[1])
            found.position = Vector3(0.0, -0.6, 0.0)
            found.rotation.y = float(absi(hash(id)) % 628) / 100.0
            root.add_child(found)
            # A glint on it, as on a treasure: under the water the metal shows
            # little more than the sky it mirrors, and it must be found.
            var sparkle := Models.shape_part(
                Models.sphere_mesh(),
                Color(1, 1, 0.95),
                Vector3(0, -0.52, 0),
                Vector3(0.08, 0.08, 0.08),
                root
            )
            (sparkle.material_override as StandardMaterial3D).emission_enabled = true
            (sparkle.material_override as StandardMaterial3D).emission = Color(1.0, 1.0, 0.9)
            return root
        # A lost spoon or ring on the sand, glinting.
        var glint := Models.shape_part(
            Models.sphere_mesh(),
            Color(0.9, 0.92, 0.95),
            Vector3(0, -0.6, 0),
            Vector3(0.35, 0.06, 0.12),
            root
        )
        var shine := glint.material_override as StandardMaterial3D
        shine.metallic = 1.0
        shine.roughness = 0.15
        shine.emission_enabled = true
        shine.emission = Color(1.0, 1.0, 0.9) * 0.6
        return root
    if kind == "litter":
        var model := _litter(id)
        if model != null:
            root.add_child(model)
            return root
        Models.shape_part(
            Models.sphere_mesh(),
            Color(0.92, 0.95, 1.0, 0.8),
            Vector3(0, -0.1, 0),
            Vector3(0.7, 0.15, 0.5),
            root
        )
    else:
        Models.shape_part(
            Models.sphere_mesh(),
            Color(0.8, 0.5, 0.25),
            Vector3(0, -0.4, 0),
            Vector3(0.45, 0.9, 0.45),
            root
        )
        var glint := Models.shape_part(
            Models.sphere_mesh(),
            Color(1, 0.95, 0.6),
            Vector3(0, 0.2, 0),
            Vector3(0.25, 0.25, 0.25),
            root
        )
        (glint.material_override as StandardMaterial3D).emission_enabled = true
        (glint.material_override as StandardMaterial3D).emission = Color(1, 0.9, 0.4)
    return root


## A piece of litter (one of LITTERS: `id` picks which, any text: the same,
## the same one) adrift on the water, moving with it; null until its model
## exists.
static func _litter(id: String) -> Node3D:
    var which: Array = LITTERS[hash(id) % LITTERS.size()]
    var path := "%s/%s.glb" % [Models.DIRECTORY, which[0]]
    if not ResourceLoader.exists(path):
        return null
    var how: String = which[1]
    var model: Node3D = (load(path) as PackedScene).instantiate()
    var turn := float(hash(id) % 628) * 0.01
    if how == "bag":
        model.scale = Vector3.ONE * LITTER_SIZE
        # Flat on the water, its handles to one side, just under the surface.
        model.rotation = Vector3(-PI * 0.45, turn, 0.0)
        model.position = Vector3(0.0, -0.12, 0.0)
        _shade_litter(model, BAG_SHADER, {})
        return model
    var box := AABB()
    var meshes := model.find_children("*", "MeshInstance3D", true, false)
    for k in meshes.size():
        var part := meshes[k] as MeshInstance3D
        var its := part.transform * part.mesh.get_aabb()
        box = its if k == 0 else box.merge(its)
    var scale: float = which[2] / maxf(box.size[box.get_longest_axis_index()], 0.001)
    var middle := box.get_center()
    model.scale = Vector3.ONE * scale
    var turned := Basis(Vector3.UP, turn)
    var shader: Shader = FILM_SHADER if how == "film" else FLOATER_SHADER
    var settings := {}
    if how == "film":
        # Flat on the water, just under the surface.
        var radius := maxf(box.size.x, box.size.z) * 0.5
        settings = {
            "radius": radius,
            "lengthwise": 1.0 if box.size.z > box.size.x else 0.0,
            "billow_length": radius * 1.3,
        }
        model.basis = turned.scaled(model.scale)
        model.position = Vector3(0.0, -0.02, 0.0)
    elif how == "side":
        # On its side (its length, made upright, along the water), half under.
        settings = {"middle": middle, "roll_axis": Vector3.UP, "pitch_axis": Vector3.RIGHT}
        model.basis = (turned * Basis(Vector3.BACK, PI * 0.5)).scaled(model.scale)
        model.position = -(model.basis * middle) + Vector3(0.0, -0.02, 0.0)
    else:
        # Lying flat, its top at the surface.
        settings = {
            "middle": middle,
            "roll_axis": Vector3.RIGHT,
            "pitch_axis": Vector3.BACK,
            "roll": 0.15,
            "pitch": 0.1,
        }
        model.basis = turned.scaled(model.scale)
        model.position = Vector3(0.0, -box.end.y * scale * 0.4, 0.0)
    _shade_litter(model, shader, settings)
    return model


## A made mission thing afloat upright (MISSION_THINGS) rocks on the swell
## (floater.gdshader): it rolls about its length and pitches across it, about
## the middle of its bottom, gently (its bobbing is given to its node).
static func _rock_adrift(model: Node3D) -> void:
    var box := AABB()
    var meshes := model.find_children("*", "MeshInstance3D", true, false)
    for k in meshes.size():
        var part := meshes[k] as MeshInstance3D
        var its := part.transform * part.mesh.get_aabb()
        box = its if k == 0 else box.merge(its)
    var lengthwise := box.size.z >= box.size.x
    var middle := box.get_center()
    middle.y = box.position.y
    _shade_litter(
        model,
        FLOATER_SHADER,
        {
            "middle": middle,
            "roll_axis": Vector3.BACK if lengthwise else Vector3.RIGHT,
            "pitch_axis": Vector3.RIGHT if lengthwise else Vector3.BACK,
            "roll": 0.14,
            "pitch": 0.08,
        }
    )


## Gives every part of a piece of litter `shader` (its colours from the
## atlas as made) with `settings`, and no shadow.
static func _shade_litter(model: Node3D, shader: Shader, settings: Dictionary) -> void:
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            for key: String in settings:
                material.set_shader_parameter(key, settings[key])
            part.set_surface_override_material(surface, material)
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
