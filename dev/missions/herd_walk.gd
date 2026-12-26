extends RefCounted

## A herd, played by its rules without the bot (for step_checks.gd): the shoal
## of the step (Shoal.step, the rule) pushed by a Mira of a few lines who
## swims where the step sends her (HerdStep.target: behind the shoal as seen
## from the next corner of its way, and once there on to the corner), at a
## herding pace, along the coast where it is in the way. It shows, in a few
## thousand steps, what only bot runs showed before:
## * the shoal pushed into a cape, or pinned against a coast so that it creeps
##   along it (the hunts from the fishing grounds, the Srakane): "sticks";
## * where Mira's place behind the shoal is ashore, so she pushes from the
##   nearest water instead (a note: the shoal goes on if it can, slower).
## The herd also takes this long, at the rules' speeds.

## The step of the walk (seconds); the shoal moves Shoal.HERD_SPEED * DT.
const DT := 0.25
## The shoal sticks when its way to the place grew no shorter by this much in
## this long (seconds).
const HEADWAY := 5.0
const STUCK_S := 60.0
## No herd takes longer (seconds): the walk stops there.
const LONGEST_S := 900.0
## Mira's place counts as ashore nearer the coast than this.
const ASHORE := 1.0
## Mira swims at this pace while herding (metres per second: about the
## shoal's own, she pushes and waits), and goes on to the corner this near
## her place behind it (HerdStep.target).
const MIRA_PACE := 4.0
const THERE := 12.0


## Seconds the herd takes, or INF if it sticks (problems, notes as the checker's).
static func walk(
    region: Region,
    from: Vector2,
    to: Vector2,
    radius: float,
    where: String,
    problems: Array[String],
    notes: Array[String],
    straight := false
) -> float:
    var shoal := Shoal.new()
    shoal.anchor = from
    shoal.herded = true
    var corner := Vector2.INF
    var corner_from := Vector2.INF
    var time := 0.0
    var best := region.way_length(from, to)
    var best_at := 0.0
    var ashore_at := Vector2.INF
    var ashore_s := 0.0
    var mira := region.to_sea(HerdStep.behind_of(from, HerdStep.next_corner(region, from, to)), 2.0)
    while shoal.anchor.distance_to(to) >= radius:
        if corner_from == Vector2.INF or shoal.anchor.distance_to(corner_from) > HerdStep.WAY_AGAIN:
            corner_from = shoal.anchor
            # (`straight`: pushed straight at the place, as the rule once did;
            # for test_checker.gd only.)
            corner = to if straight else HerdStep.next_corner(region, shoal.anchor, to)
        var behind := HerdStep.behind_of(shoal.anchor, corner)
        if region.distance(behind) < ASHORE:
            if ashore_at == Vector2.INF:
                ashore_at = shoal.anchor
            ashore_s += DT
        var aim := corner if mira.distance_to(behind) < THERE else behind
        if mira.distance_to(aim) > 0.1:
            var ahead := (
                mira + (aim - mira).normalized() * minf(MIRA_PACE * DT, mira.distance_to(aim))
            )
            mira = region.move_by_water(mira, ahead, Swimmer.NOSE)
        shoal.step(DT, region, mira)
        time += DT
        # (The way is asked again only now and then: it is the dear part.)
        if fmod(time, 5.0) < DT:
            var left := region.way_length(shoal.anchor, to)
            if left < best - HEADWAY:
                best = left
                best_at = time
            elif time - best_at > STUCK_S:
                problems.append(
                    (
                        (
                            "%s: the shoal sticks at %s, %.0f m from the place: pushed from behind,"
                            % [where, _fmt(shoal.anchor), left]
                        )
                        + " it made no headway for %.0f s" % STUCK_S
                    )
                )
                return INF
        if time > LONGEST_S:
            problems.append(
                (
                    "%s: the shoal is still %.0f m from the place after %.0f s"
                    % [where, region.way_length(shoal.anchor, to), LONGEST_S]
                )
            )
            return INF
    if ashore_at != Vector2.INF:
        notes.append(
            (
                "%s: Mira's place behind the shoal is ashore for %.0f s, first with the shoal at %s"
                % [where, ashore_s, _fmt(ashore_at)]
            )
        )
    return time


static func _fmt(at: Vector2) -> String:
    return "(%.0f, %.0f)" % [at.x, at.y]
