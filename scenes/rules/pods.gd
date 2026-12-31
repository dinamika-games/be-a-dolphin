class_name Pods
extends RefCounted

## The three pods of the Kvarner (DESIGN.md, section 3, "The three pods"):
## Mira's island pod, the cliff pod of the channel of Osor and the far pod of
## the open sea beyond Susak. Long ago they were one; in a hard winter, when
## the sardines failed, they quarrelled over the last shoal, a calf of the far
## pod died in a net while they fought, and they split. Now the sardines are
## few again, and each pod says the others take its fish.
##
## What the island pod thinks of Mira is her reputation (Reputation). What the
## other two think of her is her standing with each, in five steps, earned by
## their missions; when both trust her, she can call the three pods together,
## and they make peace (the mission "The great gathering"). After it, some of
## each pod swim in the others' waters.

# i18n(pod): what another pod thinks of the player (shown as "The cliff pod: Trusted!")
const NAMES := ["Stranger", "Known", "Welcome", "Trusted", "Friend"]
## The points at which each step starts.
const STARTS := [0, 10, 30, 60, 100]
## Mira's own pod (her standing with it is her reputation).
const OWN := "island"
## The pods of Lošinj and what each is called, for the view, which does not
## know the region (scenes/sea/hud.gd). The rules take the pods of the region's
## data instead (`others`, `title`: RegionData.pod_homes and pod_titles).
const OTHERS := ["cliff", "far"]
const ALL := ["island", "cliff", "far"]
# i18n: the name of a pod of dolphins (at the start of a line)
const TITLES := {"island": "Nona's pod", "cliff": "The cliff pod", "far": "The far pod"}
## The same inside a sentence ("+5 with the cliff pod").
# i18n: the name of a pod of dolphins inside a sentence ("+5 with the cliff pod")
const IN_SENTENCE := {"island": "Nona's pod", "cliff": "the cliff pod", "far": "the far pod"}
## After the peace, this share of each pod comes to swim by the others.
const VISITING := 0.5

## The other pods of the region (RegionData.pod_homes), in their order.
var others: Array[String] = []
## Her standing with each of the other pods, in points (also with the pods of
## other regions, as saved).
var points := {}
var at_peace := false
## The members of each pod (without the characters), as spawned.
var members := {}
## What each pod is called (RegionData.pod_titles, else TITLES).
var _titles: Dictionary = {}


## Take the other pods from the region's data, and put their members in the
## sea, around their homes (Mira's own pod is in it already).
func populate(world: World) -> void:
    others.clear()
    for pod: String in world.data.pod_homes:
        others.append(pod)
        if not points.has(pod):
            points[pod] = 0
    _titles = TITLES.duplicate()
    _titles.merge(world.data.pod_titles, true)
    members[OWN] = []
    for creature in world.creatures:
        if creature.kind == "dolphin" and creature.id == "" and not creature.temporary:
            members[OWN].append(creature)
    for pod: String in world.data.pod_homes:
        var home := world.region.place(world.data.pod_homes[pod])
        members[pod] = []
        for k in world.data.pod_members:
            var at := world.region.to_sea(
                home + Vector2.from_angle(world.rng.randf() * TAU) * 40.0, 6.0
            )
            var dolphin := world.spawn_dolphin(at)
            dolphin.temporary = false
            dolphin.pod = pod
            # A few calves and young ones in every pod.
            if k % 4 == 3:
                dolphin.length = world.rng.randf_range(1.2, 1.6)
                dolphin.calf = true
            members[pod].append(dolphin)


## Mira's own pod and the other pods of the region.
func all_pods() -> Array[String]:
    var result: Array[String] = [OWN]
    result.append_array(others)
    return result


## What a pod is called.
func title(pod: String) -> String:
    return str(_titles.get(pod, pod))


## Her step with a pod (1 to 5); with her own pod, her reputation step.
func step(pod: String, reputation_step: int = 1) -> int:
    if not points.has(pod):
        return reputation_step
    var result := 1
    for k in STARTS.size():
        if int(points[pod]) >= int(STARTS[k]):
            result = k + 1
    return result


func step_name(pod: String) -> String:
    return NAMES[step(pod) - 1]


## The share of the way from this step to the next, in [0, 1].
func bar(pod: String) -> float:
    var now := step(pod)
    if now >= STARTS.size():
        return 1.0
    var start := int(STARTS[now - 1])
    return clampf(float(int(points[pod]) - start) / (int(STARTS[now]) - start), 0.0, 1.0)


## Whether her standing with every other pod is at least `needed`.
func all_at_least(needed: int) -> bool:
    for pod: String in others:
        if step(pod) < needed:
            return false
    return true


## Whether the next story mission waits for this one: "News from the south"
## waits for the great gathering, and that for the trust of every pod, so for
## the numbered missions of each pod that does not trust Mira enough yet.
## (With the white shell of any errand, nothing said that the story went on
## there; a player did small errands for an hour and a half instead.)
static func lead_to_story(runner: MissionRunner, offer: Mission) -> bool:
    var next := runner.next_story()
    if next == null or offer.story:
        return false
    var id := next.after
    while id != "" and not runner.is_done(id):
        var before := runner.by_id(id)
        if before == null:
            return false
        if offer == before:
            return true
        if offer.number > 0 and offer.pod != "" and before.pod != "":
            if offer.pod == before.pod and offer.number < before.number:
                return true
            if before.pod == "all" and offer.pod != "all" and runner.pods != null:
                if runner.pods.step(offer.pod) < before.standing:
                    return true
        id = before.after
    return false


## What a mission of a pod earns: its points go to that pod (to every pod for
## "all", and the pods make peace), the experience to Mira, and half the points
## to her reputation (her own pod is proud of the peacemaker).
func reward(world: World, mission: Mission) -> void:
    var pods: Array[String] = [mission.pod]
    if mission.pod == "all":
        pods = all_pods()
    var own := mission.reputation_points if pods.has(OWN) else mission.reputation_points / 2
    world.reward(mission.xp, own, mission.title)
    for pod in pods:
        give(world, pod, mission.reputation_points)
    if mission.pod == "all" and not at_peace:
        at_peace = true
        _visit(world)
        world.event("peace")


## Points of standing with a pod (not her own: that is her reputation).
func give(world: World, pod: String, amount: int) -> void:
    if pod == OWN or amount <= 0:
        return
    var before := step(pod) if points.has(pod) else 1
    points[pod] = int(points.get(pod, 0)) + amount
    world.event("standing", {"pod": pod, "amount": amount})
    if step(pod) > before:
        world.event("standing_step", {"pod": pod, "name": step_name(pod)})


## After the peace: some of each pod make their home in the waters of the next.
func _visit(world: World) -> void:
    var pods := all_pods()
    for k in pods.size():
        var pod: String = pods[k]
        var next: String = pods[(k + 1) % pods.size()]
        var next_home := world.region.place(world.data.pod_homes.get(next, world.data.home))
        var group: Array = members.get(pod, [])
        for n in int(group.size() * VISITING):
            var dolphin: Creature = group[n]
            dolphin.home = world.region.to_sea(next_home + Vector2.from_angle(n * 1.7) * 50.0, 6.0)


func to_dict() -> Dictionary:
    return {"points": points.duplicate(), "peace": at_peace}


func from_dict(saved: Dictionary, world: World) -> void:
    var got: Dictionary = saved.get("points", {})
    for pod: Variant in got:
        points[str(pod)] = int(got[pod])
    at_peace = bool(saved.get("peace", false))
    if at_peace:
        _visit(world)
