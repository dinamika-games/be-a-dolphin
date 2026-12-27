class_name CreatureMotion
extends RefCounted

## How the made models move as they swim, fly and float, part by part (the
## models themselves: Models).


## Moves the parts of a made model as it swims: Kora's front flippers beat
## slowly, the faster the faster she swims, the rear ones steer; Jegi sways; the
## shark sweeps its tail; the gull glides and flaps now and then; the vulture soars.
## A stand-in, which has no such parts, stays as it is.
static func swim(holder: Node3D, kind: String, time: float, speed: float) -> void:
    if holder.get_child_count() == 0:
        return
    var model := holder.get_child(0) as Node3D
    match kind:
        "turtle":
            var phase := time * (1.2 + speed * 0.8)
            var beat := sin(phase) * (0.35 + minf(speed, 2.0) * 0.15)
            _turn(model, "Front_Flipper_L", Vector3(0.0, beat * 0.3, beat))
            _turn(model, "Front_Flipper_R", Vector3(0.0, -beat * 0.3, -beat))
            _turn(model, "Rear_Flipper_L", Vector3(0.0, sin(phase - 1.0) * 0.15, 0.0))
            _turn(model, "Rear_Flipper_R", Vector3(0.0, -sin(phase - 1.0) * 0.15, 0.0))
            _turn(model, "Head_and_Neck", Vector3(sin(phase * 0.5) * 0.05, 0.0, 0.0))
            # The made turtles of the missions (Perla) name them otherwise.
            for side: String in ["left", "right"]:
                _lift(model, "flipper_front_" + side, beat, beat * 0.3)
                _lift(model, "flipper_back_" + side, 0.0, sin(phase - 1.0) * 0.15)
        "eel":
            model.rotation.y = PI + sin(time * (1.5 + speed)) * 0.12
        "octopus":
            # The arms curl slowly, each a little after the other, about the
            # axis across each arm (made model or stand-in alike).
            for k in 8:
                _curl(model, "arm_%d" % (k + 1), sin(time * 0.9 + k * 0.8) * 0.25)
        "gull":
            # It glides on still wings, held a little up, and flaps for a
            # moment every few seconds; wings up is +Z for the right one.
            var cycle := fmod(time + float(holder.get_instance_id() % 97) * 0.13, 5.0)
            var flap := 0.12
            if cycle < 1.2:
                flap = sin(cycle * TAU * 3.0) * 0.6 + 0.1
            _turn(model, "Wing_L", Vector3(0.0, 0.0, -flap))
            _turn(model, "Wing_R", Vector3(0.0, 0.0, flap))
            # The made birds of the missions (the shag, the falcon).
            _lift(model, "wing_left", flap)
            _lift(model, "wing_right", flap)
        "fish":
            # The made animals of the missions, by their parts (those of one
            # piece swim in swimmer.gdshader): the devil ray flies with its
            # wings, the seal paddles, the sunfish sculls with its two fins.
            var own := float(holder.get_instance_id() % 101) * 0.37
            var stroke := sin(time * (1.1 + speed * 0.3) + own)
            for side: String in ["left", "right"]:
                _lift(model, "wing_" + side, stroke * 0.4)
                _lift(model, "flipper_" + side, stroke * 0.25, stroke * 0.35)
            _turn(model, "tail", Vector3(0.0, sin(time * 1.7 + own) * 0.25, 0.0))
            var scull := sin(time * (2.2 + speed * 0.5) + own) * 0.4
            _turn(model, "dorsal_fin", Vector3(0.0, 0.0, scull), true)
            _turn(model, "anal_fin", Vector3(0.0, 0.0, scull), true)
        "vulture":
            # It soars on the wind of the cliffs, wings a little up, and beats
            # them slowly only now and then.
            var cycle := fmod(time + float(holder.get_instance_id() % 89) * 0.21, 12.0)
            var lift := 0.1
            if cycle < 1.6:
                lift = sin(cycle * TAU * 1.2) * 0.4 + 0.1
            _turn(model, "Wing_L", Vector3(0.0, 0.0, -lift))
            _turn(model, "Wing_R", Vector3(0.0, 0.0, lift))
        "shark":
            # The tail sweeps, the body follows a little.
            var sweep := time * (2.0 + speed * 0.35)
            _turn(model, "Caudal_Fin", Vector3(0.0, sin(sweep) * 0.45, 0.0))
            model.rotation.y = PI + sin(sweep - 0.6) * 0.06
        "person":
            # The castaway treads water and waves (or holds on to Mira).
            CastawayMotion.pose(model, time, speed)
        "boat":
            # The sails of a sailing boat flutter in the wind: they turn a
            # little about their luffs (where their origins lie, on the mast
            # and the forestay), the jib quicker than the mainsail.
            var gust := float(holder.get_instance_id() % 83) * 0.17
            for sail: Array in [["mainsail", 1.3, 0.04], ["jib", 2.1, 0.07]]:
                var part := model.find_child(sail[0], true, false) as Node3D
                if part != null:
                    var flutter: float = (
                        sin(time * sail[1] + gust) + 0.4 * sin(time * sail[1] * 3.7 + gust)
                    )
                    part.rotation.y = flutter * sail[2]


## A boat rocks on the swell, a short boat more than a long one, and less under
## way, each in its own rhythm; and leans into its turns.
static func rock(view: Node3D, creature: Creature, time: float) -> void:
    var steady := clampf(6.0 / maxf(creature.length, 1.0), 0.25, 1.2)
    steady *= lerpf(1.0, 0.5, clampf(creature.speed / 5.0, 0.0, 1.0))
    var swell := time * 1.1 + float(absi(hash(creature.id)) % 100) * 0.37
    view.rotation.z = -creature.bank * 0.05 + sin(swell) * 0.07 * steady
    view.rotation.x = sin(swell * 0.71 + 1.9) * 0.025 * steady


## Curls an arm (on its pivot) by `angle` about the axis across it, keeping
## the direction it points to.
static func _curl(model: Node3D, part: String, angle: float) -> void:
    var pivot := model.find_child(part + "_Pivot", true, false) as Node3D
    if pivot == null:
        pivot = _pivot(model, part)
        if pivot == null:
            return
    if not pivot.has_meta("rest"):
        var arm := pivot.get_child(0) as MeshInstance3D
        var along := pivot.transform.basis * (arm.transform * arm.get_aabb().get_center())
        along.y = 0.0
        pivot.set_meta("rest", pivot.transform.basis)
        pivot.set_meta(
            "across",
            Vector3.UP.cross(along).normalized() if along.length() > 0.001 else Vector3.RIGHT
        )
    var rest: Basis = pivot.get_meta("rest")
    var across: Vector3 = pivot.get_meta("across")
    pivot.transform.basis = Basis(across, angle) * rest


## Turns a part of a made model (on its pivot, put there the first time);
## `upright` for a fin on the back or the belly, which turns where it meets
## the body above or below.
static func _turn(model: Node3D, part: String, rotation: Vector3, upright := false) -> void:
    var pivot := model.find_child(part + "_Pivot", false, false) as Node3D
    if pivot == null:
        pivot = _pivot(model, part, upright)
        if pivot == null:
            return
    pivot.rotation = rotation


## Lifts a wing or a flipper on one side of a made model by `angle` (up, on
## either side alike: by which side it is on), and sweeps it forward by `sweep`.
static func _lift(model: Node3D, part: String, angle: float, sweep := 0.0) -> void:
    var pivot := model.find_child(part + "_Pivot", false, false) as Node3D
    if pivot == null:
        pivot = _pivot(model, part)
        if pivot == null:
            return
    var side := signf(pivot.position.x) if pivot.position.x != 0.0 else 1.0
    pivot.rotation = Vector3(0.0, -side * sweep, side * angle)


## The parts of a made model have their origin in the middle of the model; a
## flipper turns about where it meets the body: the edge of its box nearest the
## middle, put once under a pivot there.
static func _pivot(model: Node3D, part: String, upright := false) -> Node3D:
    var mesh := model.find_child(part, true, false) as MeshInstance3D
    if mesh == null:
        return null
    var box := mesh.transform * mesh.get_aabb()
    var centre := box.get_center()
    var at := centre
    if upright:
        # A fin on the back or the belly: at its edge nearest the middle.
        at.y = box.position.y if centre.y > 0.0 else box.end.y
    elif absf(centre.x) > box.size.x * 0.3:
        # A side part: at its inner edge.
        at.x = box.position.x if centre.x > 0.0 else box.end.x
    else:
        # A part at the front or the back: at its edge nearest the middle.
        at.z = box.position.z if centre.z > 0.0 else box.end.z
    var pivot := Node3D.new()
    pivot.name = part + "_Pivot"
    pivot.position = at
    var parent := mesh.get_parent()
    parent.add_child(pivot)
    mesh.reparent(pivot, true)
    return pivot
