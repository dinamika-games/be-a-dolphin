extends RefCounted

## Whether each step can be done at all, for check_missions.gd: each kind of
## step reduces to a few inequalities and counts on the data and the rules
## (speeds, distances, room), checked without simulating. They prove the step
## doable as far as the rules go; how the bot and the creatures steer there
## is for fuzz_spots.gd and the rule tests (dev/rules/test_guard_and_tag.gd).
##
## The checks:
## * Guide: the companions swim (a speed), stop near enough Mira to be within
##   the radius when she arrives, and make the turns of the water they are led
##   through (a boat's turning circle against the narrowest of the leg).
## * Follow: the leader moves at all (a still boat, eel, octopus or net has no
##   cruise), waits within reach, and makes the turns.
## * Stay near: Mira keeps up with who she stays near, at the level the story
##   before gives (an error past KEEP_UP_MOST of her top speed there, a note
##   past the bot's pace); `within` is larger than their body.
## * Leap: room around the place to gather speed for a leap.
## * Herd and find: the radius and the reach are not finer than the rules
##   steer to; the herd itself is played by its rules (herd_walk.gd).
## * Tag: there are rivals, a time, and open water around the place to flee in.
## * Guard: the sharks can come from the open sea, circle the place in water,
##   and a bite leaves Mira a cove to rest in, reachable.
## * Rescue to a boat: it is a boat. Bow ride: the boat sails, and no faster
##   than its bow wave can carry Mira at her level (KEEP_UP_MOST).
## * Cave: the find is within a breath, there and back.

## How near a follower stops behind Mira (World.follow_mira keeps 6 m), and
## what the bot leaves between her and the place when it arrives.
const FOLLOW_KEEP := 6.0
const ARRIVAL_SLACK := 4.0
## A creature turns this fast unless it is a boat (Creature.turn_rate; a
## boat 25 degrees a second, a ship of 20 m or more 10: Creature.from_data).
const TURN := 80.0
const BOAT_TURN := 25.0
const SHIP_TURN := 10.0
const SHIP := 20.0
## Kinds that stay where they are without a route (Creature.from_data).
const STILL_KINDS := ["eel", "octopus", "net", "boat"]
## Who Mira stays near or follows moves no faster than this (her way under
## the bot, MissionWalk.MIRA_CRUISE, times Walk.pace: MiraPace), or she falls behind;
## never faster than this share of her top speed at her level (a bow wave
## carries her 0.1 of her top speed faster than the boat: Boats._ride).
const MIRA_KEEPS_UP := 9.0
const KEEP_UP_MOST := 0.9
## A leap needs Mira at Swimmer.LEAP_FROM of her top speed: a run of this
## many metres in open water.
const LEAP_RUN := 12.0
## Rivals in tag flee up to about this far (TagGame.FLEE_GAP * 2.5); this
## share of the water around the place must be open.
const FLEE_ROOM := 35.0
const OPEN_SHARE := 0.6
## The sharks circle this far from the place (Sharks.send: keep), are this
## long, and the arriving shark comes along the way from the open sea.
const SHARK_CIRCLE := Sharks.CIRCLE
const SHARK_LENGTH := Sharks.LENGTH

const Records := preload("res://dev/missions/walk_records.gd")
const MiraPace := preload("res://dev/missions/mira_pace.gd")
const HerdWalk := preload("res://dev/missions/herd_walk.gd")


## Adds the problems and notes of one step (its legs already walked: the
## narrowest water of its legs with others in Walk.narrowest).
static func check(map: RefCounted, walk: Records.Walk, step: MissionStep, where: String) -> void:
    var info: Records.RegionInfo = map.call("region_info", walk.region)
    var region := info.region
    var characters := info.characters
    var problems := walk.problems
    var notes := walk.notes
    var narrowest := walk.narrowest
    if step is GuideStep:
        var s := step as GuideStep
        if s.speed <= 0.5:
            problems.append(
                "%s: the companions are led at %.1f m/s: they never come" % [where, s.speed]
            )
        var longest := 0.0
        for id in s.companions:
            var spec: CharacterData = characters.get(id)
            if spec == null:
                continue
            longest = maxf(longest, spec.length)
            _turns(notes, where, spec, s.speed, narrowest)
        # They stop FOLLOW_KEEP behind her, side by side when several.
        var trailing := (
            FOLLOW_KEEP + longest * 0.5 + 3.0 * sqrt(s.companions.size()) + ARRIVAL_SLACK
        )
        if s.radius < trailing:
            var message := "%s: the radius %.0f m is less than how far the companions trail"
            notes.append(message % [where, s.radius] + " behind Mira (%.0f m)" % trailing)
    elif step is FollowStep:
        var s := step as FollowStep
        var spec: CharacterData = characters.get(s.leader)
        if spec != null:
            if spec.cruise <= 0.0 or (spec.kind in STILL_KINDS and spec.route.is_empty()):
                problems.append(
                    (
                        "%s: the leader %s never moves (a %s without a route)"
                        % [where, s.leader, spec.kind]
                    )
                )
            if s.keep_within < spec.length * 0.5 + ARRIVAL_SLACK:
                notes.append(
                    "%s: keep_within %.0f m is within the leader's body" % [where, s.keep_within]
                )
            _turns(notes, where, spec, spec.cruise, narrowest)
    elif step is StayNearStep:
        var s := step as StayNearStep
        var spec: CharacterData = characters.get(s.character)
        if spec != null:
            if not s.route.is_empty():
                _keeps_up(walk, where, s.character, spec.cruise)
                var keeps := MIRA_KEEPS_UP * walk.pace
                if spec.cruise > keeps:
                    notes.append(
                        (
                            "%s: %s sails at %.1f m/s; Mira keeps up with %.1f under the bot"
                            % [where, s.character, spec.cruise, keeps]
                        )
                    )
            if s.within < spec.length * 0.5 + Swimmer.NOSE + 1.0:
                notes.append(
                    "%s: within %.0f m is inside %s's body" % [where, s.within, s.character]
                )
    elif step is LeapStep:
        var s := step as LeapStep
        var at := region.place(s.place) if region.has_place(s.place) else Vector2.INF
        if s.within < LEAP_RUN:
            notes.append("%s: within %.0f m leaves no run-up for a leap" % [where, s.within])
        if at != Vector2.INF and _open_share(region, at, LEAP_RUN) < 0.75:
            notes.append(
                "%s: no open water around %s to gather speed for a leap" % [where, s.place]
            )
    elif step is HerdStep:
        var s := step as HerdStep
        if s.radius < Shoal.HERD_REACH * 0.5:
            notes.append(
                "%s: the radius %.0f m is finer than a herded shoal is steered" % [where, s.radius]
            )
        if region.has_place(s.from) and region.has_place(s.to):
            HerdWalk.walk(
                region, region.place(s.from), region.place(s.to), s.radius, where, problems, notes
            )
    elif step is FindStep:
        var s := step as FindStep
        if s.found_within < Creature.REACHED:
            notes.append(
                "%s: found within %.0f m is finer than Mira steers" % [where, s.found_within]
            )
    elif step is TagStep:
        _tag(region, characters, step as TagStep, where, problems, notes)
    elif step is GuardStep:
        _guard(map, info, step as GuardStep, where, problems, notes)
    elif step is RescueStep:
        var s := step as RescueStep
        var spec: CharacterData = characters.get(s.to_character)
        if s.to_character != "" and spec != null and spec.kind != "boat":
            notes.append("%s: they are towed to %s, who is no boat" % [where, s.to_character])
    elif step is BowRideStep:
        var s := step as BowRideStep
        var spec: CharacterData = characters.get(s.boat)
        if spec != null and spec.cruise <= 0.0:
            problems.append("%s: the boat %s does not sail (no cruise)" % [where, s.boat])
        elif spec != null:
            _keeps_up(walk, where, s.boat, spec.cruise)
    elif step is CollectStep:
        if (step as CollectStep).count < 1:
            problems.append("%s: nothing to collect" % where)


## Who Mira must stay with moves at `cruise`: no faster than she can at the
## level the story before gives (Experience.speed_at), or the step cannot be done.
static func _keeps_up(walk: Records.Walk, where: String, who: String, cruise: float) -> void:
    if cruise > KEEP_UP_MOST * walk.top:
        walk.problems.append(
            (
                "%s: %s moves at %.1f m/s; Mira's top speed at level %d is %.1f m/s"
                % [where, who, cruise, walk.level, walk.top]
            )
        )


## The find of a cave, `metres` inside, is within a breath.
static func breath(walk: Records.Walk, s: CaveStep, metres: float, where: String) -> void:
    if not lasts_in_cave(walk.level, metres):
        walk.problems.append(
            (
                "%s: the %s is %.0f m inside %s: a breath does not last there and back"
                % [where, s.find, metres, s.cave]
            )
        )


## Whether a breath takes Mira `metres` into a cave before she turns back by
## herself (Caves._breathe), at the pace of the bot, from rest, at `level`.
static func lasts_in_cave(level: int, metres: float) -> bool:
    var top := Swimmer.TOP_SPEED * maxf(1.0, Experience.speed_at(level)) * Caves.SPEED
    var there := MiraPace.start() + metres / (top * MiraPace.cruise())
    var back := metres / (top * Caves.BACK_SPEED)
    return there + back * Caves.SPARE + Caves.SPARE_SECONDS < Caves.BREATH


## A companion or leader makes the turns of the water it swims: its turning
## circle (speed / turn rate) within the narrowest water of the leg.
static func _turns(
    notes: Array[String], where: String, spec: CharacterData, speed: float, narrowest: float
) -> void:
    var turn := TURN
    if spec.kind == "boat":
        turn = SHIP_TURN if spec.length >= SHIP else BOAT_TURN
    var circle := speed / deg_to_rad(turn)
    if circle > narrowest:
        notes.append(
            (
                "%s: %s turns in a circle of %.0f m at %.1f m/s; the water is %.0f m to the coast"
                % [where, spec.id, circle, speed, narrowest]
            )
        )


static func _tag(
    region: Region,
    characters: Dictionary,
    s: TagStep,
    where: String,
    problems: Array[String],
    notes: Array[String]
) -> void:
    if s.rivals.is_empty():
        problems.append("%s: a tag without rivals" % where)
    if s.seconds <= 0.0:
        problems.append("%s: a tag of no time" % where)
    for id in s.rivals:
        var spec: CharacterData = characters.get(id)
        if spec != null and spec.kind != "dolphin":
            notes.append("%s: the rival %s is a %s" % [where, id, spec.kind])
    if region.has_place(s.place):
        var share := _open_share(region, region.place(s.place), FLEE_ROOM)
        if share < OPEN_SHARE:
            notes.append(
                (
                    "%s: only %.0f %% of the water within %.0f m of %s is open to flee in"
                    % [where, share * 100.0, FLEE_ROOM, s.place]
                )
            )


static func _guard(
    map: RefCounted,
    info: Records.RegionInfo,
    s: GuardStep,
    where: String,
    problems: Array[String],
    notes: Array[String]
) -> void:
    var region := info.region
    var data := info.data
    if not region.has_place(s.place):
        return
    var at := region.place(s.place)
    # (The sharks circle round the nearest point whose circle is at sea.)
    var centre := Sharks.circle_centre(region, at)
    if (
        region.has_place(data.open_sea)
        and map.call("_reach", info, at, region.place(data.open_sea)) == "no"
    ):
        problems.append("%s: no way by water from the open sea for the sharks" % where)
    var ashore := 0
    for k in 24:
        var point := centre + Vector2.from_angle(k * TAU / 24.0) * SHARK_CIRCLE
        if region.distance(point) < SHARK_LENGTH:
            ashore += 1
    if ashore > 0:
        notes.append(
            (
                (
                    "%s: the sharks' circle (%.0f m round %s, %.0f m off it)"
                    + " runs into the coast at %d of 24 points"
                )
                % [where, SHARK_CIRCLE, s.place, centre.distance_to(at), ashore]
            )
        )
    var cove_ok := false
    for cove in data.coves:
        if region.has_place(cove) and map.call("_reach", info, at, region.place(cove)) != "no":
            cove_ok = true
    if not cove_ok:
        problems.append("%s: a bite leaves Mira no cove to rest in that she can reach" % where)


## The share of the points within `radius` of a place that are at sea, some
## way from the coast.
static func _open_share(region: Region, at: Vector2, radius: float) -> float:
    var open := 0
    var all := 0
    for ring in 3:
        var r := radius * (ring + 1) / 3.0
        for k in 16:
            all += 1
            if region.distance(at + Vector2.from_angle(k * TAU / 16.0 + ring) * r) > 2.0:
                open += 1
    return float(open) / all
