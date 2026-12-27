class_name WaterModels
extends RefCounted

## The made models in and on the water that move with it or are seen through
## it (DESIGN.md, section 15): the nets, the marker buoys, the wrecks and the
## crevices of the bottom (the creatures and the boats: Models).

const BUOY_SHADER := preload("res://scenes/sea/view/buoy.gdshader")

const SUNKEN_SHADER := preload("res://scenes/sea/view/sunken.gdshader")


## A yellow marker buoy with a flag (marker_buoy.glb), floating at its
## waterline and rocking on the waves (buoy.gdshader); null until it exists.
static func marker_buoy() -> Node3D:
    var model := _with_shader("marker_buoy", BUOY_SHADER)
    if model != null:
        model.position.y = -Models.WATERLINES["marker_buoy"]
    return model


## A wreck (roman_wreck.glb, steamship_wreck.glb: its keel at 0), drawn as
## the sea bed is, through the water (sunken.gdshader); null until it exists.
static func sunken(file: String) -> Node3D:
    return _with_shader(file, SUNKEN_SHADER)


## A model of assets/models/ with `shader` on every surface, given the colour
## texture of the surface's material as `atlas`.
static func _with_shader(file: String, shader: Shader) -> Node3D:
    var path := "%s/%s.glb" % [Models.DIRECTORY, file]
    if not ResourceLoader.exists(path):
        return null
    var model: Node3D = (load(path) as PackedScene).instantiate()
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            part.set_surface_override_material(surface, material)
        part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return model


## Gives every part of `model` (a made model, under the water) `shader`,
## drawn over the water (render priority 1), its colours from the atlas of the
## part as made: the water would hide it otherwise.
static func over_water(model: Node3D, shader: Shader) -> void:
    for found in model.find_children("*", "MeshInstance3D", true, false):
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.get_active_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = shader
            material.render_priority = 1
            if made != null:
                material.set_shader_parameter("atlas", made.albedo_texture)
            part.set_surface_override_material(surface, material)
        # (An override of the whole part would win over the surfaces'.)
        part.material_override = null


## A fishing net, as made (20 m long, its floats at the top), hanging in the
## water from its floats and moving with it.
static func fishing_net() -> Node3D:
    var path := "%s/net.glb" % Models.DIRECTORY
    if not ResourceLoader.exists(path):
        return null
    var model: Node3D = (load(path) as PackedScene).instantiate()
    moving_net(model, true)
    model.position.y = -Models.WATERLINES["net"]
    var holder := Node3D.new()
    holder.add_child(model)
    return holder


## The parts of a made net drawn with net.gdshader, which moves them with the
## water: `hanging` from its floats (a fishing net, a mussel farm's line) or a
## heap (a ghost net); `settings` the shader's others (how far it flutters).
## Its top, bottom and length are the whole model's, so that its parts move
## together.
static func moving_net(model: Node, hanging: bool, settings := {}) -> void:
    var parts := model.find_children("*", "MeshInstance3D", true, false)
    var box := AABB()
    for k in parts.size():
        var its := (parts[k] as MeshInstance3D).mesh.get_aabb()
        box = its if k == 0 else box.merge(its)
    for found in parts:
        var part := found as MeshInstance3D
        for surface in part.mesh.get_surface_count():
            var made := part.mesh.surface_get_material(surface) as BaseMaterial3D
            var material := ShaderMaterial.new()
            material.shader = preload("res://scenes/sea/view/net.gdshader")
            material.set_shader_parameter("atlas", made.albedo_texture)
            if made.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
                material.set_shader_parameter("alpha_cut", made.alpha_scissor_threshold)
            if made.emission_enabled:
                material.set_shader_parameter("glow", made.emission.r)
            material.set_shader_parameter("hanging", hanging)
            material.set_shader_parameter("top", box.end.y)
            material.set_shader_parameter("bottom", box.position.y)
            material.set_shader_parameter("half_length", box.size.x * 0.5)
            material.set_shader_parameter("height", box.end.y)
            for key: String in settings:
                material.set_shader_parameter(key, settings[key])
            part.set_surface_override_material(surface, material)
