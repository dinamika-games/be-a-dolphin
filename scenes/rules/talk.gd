class_name Talk
extends RefCounted

## The talking at sea (DESIGN.md, section 5): the shells above whoever has a
## mission for Mira, stopping near somebody to hear their offer or their
## greeting, the lines said in bubbles one conversation after the other, the
## cards of a new level, and what an answer does.

## Talking starts this near somebody, after this long without a superman.
const TALK_NEAR := 11.0
const TALK_AFTER := 2.0
## Somebody greets again after this many seconds.
const GREET_EVERY := 90.0

## When each one last spoke (and each remark kept from repeating): id -> time.
var talked_to: Dictionary = {}
## The conversations waiting their turn.
var queue: Array[Conversation] = []


## Advance the conversation under way (opening the next one waiting, or the
## cards of a new level); returns whether Mira is talking (she glides on).
func step(world: World, dt: float, supermans: int, player_bank: float) -> bool:
    if world.conversation == null and not queue.is_empty():
        world.conversation = queue.pop_front()
        world.swimmer.boost *= 0.3
    if (
        world.conversation == null
        and world.experience.to_pick > 0
        and world.phase == World.Phase.SWIM
        and not world.tag.running
    ):
        _offer_pick(world, world.experience)
    if (
        world.conversation == null
        and world.partner != null
        and world.partner.experience.to_pick > 0
        and world.phase == World.Phase.SWIM
        and not world.tag.running
    ):
        _offer_pick(world, world.partner.experience, true)
    if world.conversation == null:
        return false
    # The partner's cards are the second player's (answer_partner).
    if not world.conversation.for_partner:
        world.conversation.step(dt, supermans, player_bank)
    if world.conversation.is_over():
        _close(world)
    return true


## Somebody says lines; Mira stops to listen (a modal conversation).
func say(world: World, speaker: String, lines: Array[String]) -> void:
    var talk := Conversation.new()
    talk.speaker = speaker
    talk.speaker_name = name_of(world, speaker)
    for line in lines:
        talk.lines.append(Grammar.format(tr(line), names()))
    queue.append(talk)


func offer(world: World, mission: Mission) -> void:
    var talk := Conversation.new()
    talk.purpose = "offer"
    talk.mission = mission
    talk.speaker = mission.giver
    talk.speaker_name = name_of(world, mission.giver)
    for line in mission.offer:
        talk.lines.append(Grammar.format(tr(line), names()))
    if not mission.starts_by_itself:
        talk.answers = PackedStringArray([tr(mission.decline), tr(mission.accept)])
    talked_to[mission.giver] = world.time
    queue.append(talk)
    world.event("offer", {"title": mission.title})


## A choice of a mission under way (ChoiceStep): the speaker asks, and Mira
## picks one of the two answers.
func ask(world: World, choice: ChoiceStep, run: MissionRun) -> void:
    var talk := Conversation.new()
    talk.purpose = "choice"
    talk.choice = choice
    talk.run = run
    talk.speaker = choice.speaker
    talk.speaker_name = name_of(world, choice.speaker)
    for line in choice.lines:
        talk.lines.append(Grammar.format(tr(line), names()))
    talk.answers = choice.answers()
    if choice.speaker != "":
        talked_to[choice.speaker] = world.time
    queue.append(talk)
    world.event("asked", {"title": run.mission.title})


## The shells above the characters, by what they offer now.
func update_shells(world: World) -> void:
    var step := world.reputation.step()
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        creature.shell = world.runner.shell_of(id, step)


## Every offer open now, by whom it is given (TODO.md, item 8: the job
## board): [{"giver", "title", "group", "story", "distance"}], those of the
## story (a gold shell) first, then the nearest. It reads the shells the world
## set this step (Talk.update_shells).
func open_offers(world: World) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    var step := world.reputation.step()
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        if creature.shell == "" or not creature.present:
            continue
        var mission := world.runner.offer_from(id, step)
        if mission == null:
            continue
        (
            result
            . append(
                {
                    "giver": id,
                    "title": mission.title,
                    "group": mission.group,
                    "story": creature.shell == "story",
                    "distance": creature.position.distance_to(world.swimmer.position),
                }
            )
        )
    result.sort_custom(
        func(a: Dictionary, b: Dictionary) -> bool:
            if a["story"] != b["story"]:
                return bool(a["story"])
            return float(a["distance"]) < float(b["distance"])
    )
    return result


## Stopping near somebody with a shell, or somebody who greets, starts a conversation.
func maybe_talk(world: World) -> void:
    # Not while somebody is talking, nor with a conversation waiting its turn
    # (an offer waiting would be made twice).
    if (
        world.conversation != null
        or not queue.is_empty()
        or world.phase != World.Phase.SWIM
        or world.tag.running
    ):
        return
    if _take_on_sight(world) or world.swimmer.since_kick < TALK_AFTER:
        return
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        if (
            not creature.present
            or creature.position.distance_to(world.swimmer.position) > TALK_NEAR
        ):
            continue
        if creature.hiding > 0.0:
            continue
        var mission := world.runner.offer_from(id, world.reputation.step())
        if mission != null and mission.taken_within <= 0.0:
            offer(world, mission)
            return
        # A greeting, once in a while, by what its pod thinks of Mira.
        if world.time - float(talked_to.get(id, -1000.0)) > GREET_EVERY:
            talked_to[id] = world.time
            var spec := character_data(world, id)
            var greeting := ""
            if spec != null:
                greeting = spec.greeting(world.pods.step(spec.pod, world.reputation.step()))
            if greeting != "":
                world.remark(id, Grammar.format(tr(greeting), names()))
            return


## Take a mission that asks nothing (Mission.taken_within) as soon as Mira is
## near enough to its giver; returns whether one was taken.
func _take_on_sight(world: World) -> bool:
    for id: String in world.characters:
        var creature: Creature = world.characters[id]
        if not creature.present or creature.shell == "":
            continue
        var mission := world.runner.offer_from(id, world.reputation.step())
        if (
            mission != null
            and creature.position.distance_to(world.swimmer.position) < mission.taken_within
        ):
            world.runner.accept(mission, world)
            return true
    return false


func character_data(world: World, id: String) -> CharacterData:
    for spec in world.data.characters:
        if spec.id == id:
            return spec
    return null


func name_of(world: World, id: String) -> String:
    if id == "":
        return ""
    var spec := character_data(world, id)
    return tr(spec.name) if spec != null else id


## The words of the texts about the players: their names and the first
## player's pronouns (Session.words: {mira}, {niko}, {she}, {She}, {her}, {hers}).
static func names() -> Dictionary:
    return Session.words()


## The second player's strokes and bank answer the cards of the partner's
## new level (Partner.step calls this every step while somebody talks).
func answer_partner(world: World, dt: float, supermans: int, bank: float) -> void:
    var talk := world.conversation
    if talk == null or not talk.for_partner:
        return
    talk.step(dt, supermans, bank)
    if talk.is_over():
        _close(world)


## A new level of `experience` (Mira's, or the partner's: `for_partner`): two
## of the four steps, on cards, each with who teaches it.
func _offer_pick(world: World, experience: Experience, for_partner := false) -> void:
    var talk := Conversation.new()
    talk.purpose = "pick"
    talk.for_partner = for_partner
    talk.speaker = ""
    talk.speaker_name = ""
    var line := (
        tr("Level {level}! {niko} is faster and more agile. Pick what to learn:")
        if for_partner
        else tr("Level {level}! {mira} is faster and more agile. Pick what to learn:")
    )
    talk.lines.append(Grammar.format(line, names().merged({"level": experience.level})))
    var options: Array = Experience.STEPS.duplicate()
    # The two least picked, so that every step comes round.
    options.sort_custom(
        func(a: String, b: String) -> bool:
            return int(experience.picks[a]) < int(experience.picks[b])
    )
    var first := str(options[world.rng.randi_range(0, 1)])
    var second := str(options[2 if first == str(options[0]) else 0])
    for option: String in [first, second]:
        talk.answers.append(option)
    world.conversation = talk


func _close(world: World) -> void:
    var talk := world.conversation
    world.conversation = null
    match talk.purpose:
        "offer":
            if talk.answers.is_empty() or talk.chosen == 1:
                world.runner.accept(talk.mission, world)
                world.event("accepted", {"title": talk.mission.title})
        "choice":
            talk.choice.picked(talk.run, talk.chosen)
        "sleep":
            if talk.chosen == 1:
                world.pod_sleep.sleep(world)
        "pick":
            if talk.for_partner and world.partner != null:
                world.partner.experience.pick(talk.answers[talk.chosen])
                world.partner.apply_body()
            else:
                world.experience.pick(talk.answers[talk.chosen])
                world.apply_body()
            world.event(
                "picked_step", {"step": talk.answers[talk.chosen], "partner": talk.for_partner}
            )
