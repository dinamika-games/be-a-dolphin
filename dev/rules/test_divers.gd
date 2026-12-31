extends "res://dev/rules/rule_test.gd"

## The snorkellers and the scuba divers keep their distance from Mira
## (Divers.steer, Divers.accelerate, Divers.keep_off; only to look at, but
## their behaviour is checked without drawing): a dolphin heading for one at
## speed makes it dodge sideways out of her way, so that she passes it wider
## than if it stayed; one resting near makes it swim away; far off, it is
## calm and drifts no faster than it cruises; it comes back to its anchor
## from too far; a diver also dodges out of her depth; she swimming away
## alarms nobody; and none is ever pushed onto the land, in any region, even
## when it wants to swim straight at the coast. The figures of the traffic
## are of the right kind, and every gait poses (the strokes of the capture
## load, with their periods). The swimmers too: a child in armbands is never
## without a grown-up, and with a baby or armbands a group keeps to the
## shallows of every region; a child keeps beside its parent.
## In the fast tier (`quick`), only every third swims at the coast (for 40 s, not
## 120) and out of the water.
## Run with `godot --headless --path . --script dev/rules/test_divers.gd`.

const DT := 1.0 / 30.0
const REGIONS := ["losinj", "istria", "kornati", "sibenik", "korcula", "vis", "dubrovnik"]
## How much wider than straight through she must pass each kind (metres; one
## in armbands, on a mattress or wading with a baby is slow: Divers.keep_clear
## keeps her off them).
const WIDER := {
    "scuba": 2.0,
    "snorkel": 2.0,
    "child": 1.2,
    "swimmer": 2.0,
    "kid": 1.2,
    "armbands": 0.9,
    "mattress": 0.9,
    "carer": 0.9,
}

## region id -> World (_laid_world).
var _worlds := {}


func _initialize() -> void:
    for kind: String in Divers.KEEP:
        _check_dodge(kind)
        _check_resting(kind)
        _check_calm(kind)
        _check_leash(kind)
        _check_passing(kind)
    _check_depth_dodge()
    _check_touch()
    _check_shark()
    _check_swim_out()
    _check_coasts()
    _check_figures()
    _check_strokes()
    _check_groups()
    _check_shallows()
    _check_beside()
    if failures == 0:
        print("PASS test_divers")
    finish()


## Mira swims at 5 m/s straight through where one floats.
func _check_dodge(kind: String) -> void:
    var depth := -5.0 if kind == "scuba" else 0.0
    var at := Vector3(0.0, depth, 0.0)
    var velocity := Vector3.ZERO
    var mira_velocity := Vector3(5.0, 0.0, 0.0)
    var mira := Vector3(-35.0, depth, 0.0)
    var closest := INF
    var sideways := 0.0
    for k in 14 * 30:
        var steering := Divers.steer(
            kind, at, Vector3(0.0, depth, 0.0), at, mira, mira_velocity, 1.0
        )
        velocity = Divers.accelerate(velocity, steering["want"], steering["threat"], DT)
        if kind != "scuba":
            velocity.y = 0.0
        at += velocity * DT
        mira += mira_velocity * DT
        closest = minf(closest, at.distance_to(mira))
        sideways = maxf(sideways, absf(at.z) + absf(at.y - depth))
    _check(
        closest >= float(WIDER[kind]),
        "%s: Mira passed %.1f m from it (wanted %.1f)" % [kind, closest, WIDER[kind]]
    )
    _check(sideways > 1.0, "%s did not dodge sideways (%.1f m)" % [kind, sideways])


func _check_resting(kind: String) -> void:
    var at := Vector3(0.0, -4.0 if kind == "scuba" else 0.0, 0.0)
    var mira := at + Vector3(2.5, 0.0, 0.0)
    var steering := Divers.steer(kind, at, at, at, mira, Vector3.ZERO, 1.0)
    var want: Vector3 = steering["want"]
    _check(float(steering["threat"]) > 0.8, "%s: Mira 2.5 m off does not alarm it" % kind)
    _check(want.x < -0.5 * want.length(), "%s does not swim away from Mira resting near" % kind)
    _check(
        want.length() > float(Divers.CRUISE[kind]), "%s swims away no faster than it cruises" % kind
    )


func _check_calm(kind: String) -> void:
    var at := Vector3(0.0, -4.0 if kind == "scuba" else 0.0, 0.0)
    var wander := at + Vector3(4.0, 0.0, 3.0)
    var steering := Divers.steer(
        kind, at, at, wander, at + Vector3(60.0, 0.0, 0.0), Vector3(3.0, 0.0, 0.0), 1.0
    )
    var want: Vector3 = steering["want"]
    _check(float(steering["threat"]) == 0.0, "%s alarmed by Mira 60 m off" % kind)
    _check(
        want.length() <= float(Divers.CRUISE[kind]) + 0.001,
        "%s drifts faster than it cruises" % kind
    )
    _check(want.dot(wander - at) > 0.0, "%s does not drift where it wanders" % kind)


func _check_leash(kind: String) -> void:
    var at := Vector3(Divers.LEASH + 8.0, -4.0 if kind == "scuba" else 0.0, 0.0)
    var anchor := Vector3(0.0, at.y, 0.0)
    var steering := Divers.steer(
        kind, at, anchor, at, at + Vector3(80.0, 0.0, 0.0), Vector3.ZERO, 1.0
    )
    _check((steering["want"] as Vector3).x < 0.0, "%s does not come back to its anchor" % kind)


## Mira swims past and away: nobody is alarmed.
func _check_passing(kind: String) -> void:
    var at := Vector3(0.0, -4.0 if kind == "scuba" else 0.0, 0.0)
    var mira := at + Vector3(12.0, 0.0, 0.0)
    var steering := Divers.steer(kind, at, at, at, mira, Vector3(5.0, 0.0, 0.0), 1.0)
    _check(float(steering["threat"]) < 0.05, "%s alarmed by Mira swimming away" % kind)


## A diver at Mira's depth dodges down out of it (or up if she is below).
func _check_depth_dodge() -> void:
    var at := Vector3(0.0, -5.0, 0.0)
    var level := Divers.steer("scuba", at, at, at, at + Vector3(3.0, 0.0, 0.0), Vector3.ZERO, 1.0)
    _check((level["want"] as Vector3).y < 0.0, "a diver does not dodge down out of Mira's depth")
    var below := Divers.steer("scuba", at, at, at, at + Vector3(3.0, -2.0, 0.0), Vector3.ZERO, 1.0)
    _check((below["want"] as Vector3).y > 0.0, "a diver does not dodge up from Mira below")


## A shark near: each flees straight away from it, as fast as it swims (a
## diver rising); nothing near, nobody flees.
func _check_shark() -> void:
    for kind: String in Divers.KEEP:
        var at := Vector3(0.0, -5.0 if kind == "scuba" else 0.0, 0.0)
        var shark := Vector3(10.0, -0.35, 4.0)
        var want := Divers.flee(kind, at, shark, false, Vector3.ZERO, Vector3.INF)
        var away := Vector3(at.x - shark.x, 0.0, at.z - shark.z).normalized()
        var flat := Vector3(want.x, 0.0, want.z)
        _check(
            flat.normalized().dot(away) > 0.99, "%s does not flee straight from the shark" % kind
        )
        _check(
            flat.length() >= float(Divers.BURST[kind]) - 0.001, "%s flees slower than it can" % kind
        )
        _check(kind != "scuba" or want.y > 0.0, "a diver does not rise from a shark")
        _check(
            Divers.flee(kind, at, Vector3.INF, false, Vector3.ZERO, Vector3.INF) == Vector3.ZERO,
            "%s flees from no shark" % kind
        )


## Sent out of the water by a shark, every bather of every region reaches the
## shore (climbs out) and every diver comes up beside the dive boat, in time,
## swimming the way the view does (flee, accelerate, keep_off).
func _check_swim_out() -> void:
    var swimmers := 0
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var world := _laid_world(data)
        var region := world.region
        var boat := Vector3.INF
        for creature in world.creatures:
            if creature.get_meta("traffic", "") == "traffic_dive_boat":
                boat = Vector3(creature.position.x, 0.0, -creature.position.y)
        for member in world.traffic.members:
            var creature: Creature = member["creature"]
            if creature.kind not in ["bather", "diver"]:
                continue
            swimmers += 1
            if quick and swimmers % 3 != 1:
                continue
            # (A bather as the slowest of those out at sea: on a mattress.)
            var kind := "scuba" if creature.kind == "diver" else "mattress"
            var at := Vector3(
                creature.position.x, -5.0 if kind == "scuba" else 0.0, -creature.position.y
            )
            var shark := at + Vector3(20.0, 0.0, 0.0)
            var velocity := Vector3.ZERO
            var out := false
            var dt := 1.0 / 15.0
            for k in int(Divers.LEAVING_LONGEST / dt):
                var flat := Vector2(at.x, -at.z)
                var shore := -region.away_from_coast(flat)
                var want := Divers.flee(
                    kind, at, shark, true, Vector3(shore.x, 0.0, -shore.y), boat
                )
                velocity = Divers.accelerate(velocity, want, 1.0, dt)
                var step := Divers.keep_off(region, at, velocity * dt)
                at += step
                velocity = step / dt
                if kind == "scuba":
                    at.y = minf(at.y, -0.4)
                    var by_boat := (
                        Vector2(boat.x - at.x, boat.z - at.z).length() < Divers.OUT_AT_BOAT
                    )
                    out = by_boat and at.y > -Divers.UNDER_SURFACE * 0.75 - 0.3
                else:
                    out = region.distance(Vector2(at.x, -at.z)) < Divers.OUT_AT_SHORE
                if out:
                    break
            _check(
                out,
                "%s: %s did not get out of the water in time" % [id, creature.get_meta("traffic")]
            )


## Mira caught up with one (she swims faster than any of them): never inside.
func _check_touch() -> void:
    var data: RegionData = load("res://data/regions/losinj/region.tres")
    var world := World.new(data, MissionRunner.load_catalog(), 1)
    var spot := world.region.to_sea(world.region.place(world.data.home), 40.0)
    var mira := Vector3(spot.x, 0.0, -spot.y)
    for kind: String in Divers.KEEP:
        for offset: Vector3 in [Vector3.ZERO, Vector3(0.5, 0.0, 0.2), Vector3(-1.0, 0.0, 0.9)]:
            var at := Divers.keep_clear(world.region, mira + offset, mira, kind)
            var flat := Vector3(at.x - mira.x, 0.0, at.z - mira.z)
            _check(
                flat.length() >= Divers.TOUCH - 0.01,
                "%s left %.2f m from Mira" % [kind, flat.length()]
            )


## Each bather and diver of the traffic, wanting to swim straight at the
## coast for two minutes, never comes onto the land nor nearer than half the
## clearance (unless it began nearer).
func _check_coasts() -> void:
    var swimmers := 0
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var world := _laid_world(data)
        var region := world.region
        for member in world.traffic.members:
            var creature: Creature = member["creature"]
            if creature.kind not in ["bather", "diver"]:
                continue
            swimmers += 1
            if quick and swimmers % 3 != 1:
                continue
            var start := creature.position
            var at := Vector3(start.x, 0.0, -start.y)
            var nearest := minf(region.distance(start), Divers.CLEAR * 0.5)
            var velocity := Vector3.ZERO
            for k in (40 if quick else 120) * 15:
                var flat := Vector2(at.x, -at.z)
                var shore := -region.away_from_coast(flat) * 1.5
                velocity = Divers.accelerate(
                    velocity, Vector3(shore.x, 0.0, -shore.y), 1.0, 1.0 / 15.0
                )
                var step := Divers.keep_off(region, at, velocity / 15.0)
                at += step
                velocity = step * 15.0
                var d := region.distance(Vector2(at.x, -at.z))
                if d < nearest - 0.25:
                    _check(
                        false,
                        (
                            "%s: %s pushed to %.1f m off the coast"
                            % [id, creature.get_meta("traffic"), d]
                        )
                    )
                    break


## The world of a region as it is laid, made once (the checks only look).
func _laid_world(data: RegionData) -> World:
    if not _worlds.has(data.id):
        _worlds[data.id] = World.new(data, MissionRunner.load_catalog(), 1)
    return _worlds[data.id]


func _check_figures() -> void:
    var creature := Creature.new()
    for looks in 50:
        creature.looks = looks * 7919
        creature.kind = "diver"
        _check(
            Divers.kind_of(Divers.figure_of(creature)) == "scuba", "a diver drawn as a snorkeller"
        )
        creature.kind = "bather"
        _check(
            Divers.kind_of(Divers.figure_of(creature)) != "scuba", "a bather drawn as a scuba diver"
        )


func _check_strokes() -> void:
    for stroke: String in ["breast", "crawl", "flutter", "back"]:
        var period := DiverMotion.period(stroke)
        _check(period > 0.2 and period < 4.0, "the %s's period %.2f s" % [stroke, period])
    # People swim the breast stroke at about 0.5 to 0.9 cycles a second.
    _check(
        DiverMotion.period("breast") > 1.0 and DiverMotion.period("breast") < 2.2,
        "the breast stroke is not a human pace"
    )
    for kind: String in Divers.GAITS_OF:
        for gait: String in Divers.GAITS_OF[kind]:
            _check(Divers.stroke_of(gait).size() == 2, "%s has no stroke" % gait)


## Every group of a bather: no scuba diver, a child never alone (with armbands
## or not), every figure installed; all the kinds come up.
func _check_groups() -> void:
    var creature := Creature.new()
    creature.kind = "bather"
    var seen := {}
    for looks in 400:
        creature.looks = looks * 7919 + 13
        var files := Swimmers.group_of(creature)
        var kinds: Array[String] = []
        for file in files:
            kinds.append(Divers.kind_of(file))
            seen[Divers.kind_of(file)] = true
            _check(ResourceLoader.exists(Divers.path_of(file)), "%s is not installed" % file)
        _check("scuba" not in kinds, "a bather drawn as a scuba diver")
        if "armbands" in kinds or "kid" in kinds:
            _check(kinds[0] == "swimmer", "a child without a grown-up: %s" % [files])
        for k in range(1, kinds.size()):
            _check(kinds[k] in ["kid", "armbands"], "a grown-up as a companion: %s" % [files])
    for kind: String in Swimmers.SWIMMERS:
        _check(seen.has(kind), "no bather is ever a %s" % kind)
    for kind: String in Swimmers.SWIMMERS:
        for file: String in Swimmers.SWIMMERS[kind]:
            _check(Divers.kind_of(file) == kind, "%s is not of kind %s" % [file, kind])


## A group with a child in armbands or a baby starts in the shallows of
## every region's bathing places, at sea.
func _check_shallows() -> void:
    for id: String in REGIONS:
        var data: RegionData = load("res://data/regions/%s/region.tres" % id)
        var world := _laid_world(data)
        var region := world.region
        for member in world.traffic.members:
            var creature: Creature = member["creature"]
            if creature.kind != "bather":
                continue
            var spot := Swimmers.shallow_spot(region, creature.position)
            var d := region.distance(spot)
            _check(
                d <= Swimmers.SHALLOW and d >= Divers.CLEAR,
                "%s: %s's shallows %.1f m off the coast" % [id, creature.get_meta("traffic"), d]
            )


## A child beside its parent who swims off steadily: it keeps up, within the
## leash and a little.
func _check_beside() -> void:
    for kind: String in ["kid", "armbands"]:
        var parent := Vector3.ZERO
        var at := Vector3(1.9, 0.0, 0.0)
        var velocity := Vector3.ZERO
        var farthest := 0.0
        for k in 60 * 30:
            parent += Vector3(0.0, 0.0, -0.2) * DT
            var slot := parent + Vector3(1.9, 0.0, 0.0)
            var steering := Divers.steer(
                kind,
                at,
                slot,
                slot,
                parent + Vector3(80.0, 0.0, 0.0),
                Vector3.ZERO,
                1.0,
                Swimmers.BESIDE
            )
            velocity = Divers.accelerate(velocity, steering["want"], steering["threat"], DT)
            at += velocity * DT
            farthest = maxf(farthest, at.distance_to(slot))
        _check(
            farthest < Swimmers.BESIDE + 1.0,
            "a %s fell %.1f m behind its parent" % [kind, farthest]
        )


func _check(ok: bool, what: String) -> void:
    if not ok:
        failures += 1
        print("FAIL: ", what)
