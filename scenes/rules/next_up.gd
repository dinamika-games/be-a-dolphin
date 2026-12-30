class_name NextUp
extends RefCounted

## What the player may do next when no mission is running: a child did not know
## where to go once a mission was done. The screen (Hud) shows it where the
## missions stand otherwise, with a golden arrow to the place. In this order:
##
## * whoever has something for Mira: the story (a gold shell) first, then the
##   nearest;
## * the route to another region, if the story or a mission goes on there;
## * the nearest fish.

## Look again after this long (seconds).
const LOOK_EVERY := 0.4

## Where to go (Vector2.INF: nothing to show), and who waits there (or null).
var target := Vector2.INF
var giver: Creature = null
## What to do, and how (either may be "").
var text := ""
var hint := ""

var _looked := -INF


func step(world: World) -> void:
    if world.time >= _looked and world.time - _looked < LOOK_EVERY:
        if giver != null:
            target = giver.position
        return
    _looked = world.time
    target = Vector2.INF
    giver = null
    text = ""
    hint = ""
    if is_free(world):
        _look(world)


## Whether Mira swims about with nothing to do.
static func is_free(world: World) -> bool:
    return (
        world.phase == World.Phase.SWIM
        and world.game == null
        and world.conversation == null
        and not world.tag.running
        and not world.activities.is_running()
        and world.runner.runs().is_empty()
        and world.target() == Vector2.INF
    )


func _look(world: World) -> void:
    var offers := world.talk.open_offers(world)
    if not offers.is_empty():
        giver = world.character(str(offers[0]["giver"]))
        target = giver.position
        var who := world.talk.name_of(world, str(offers[0]["giver"]))
        # TRANSLATORS: Somebody has a mission for the player; {who} is a name.
        text = Grammar.format(
            TranslationServer.translate("Waiting for you: {who}. Follow the golden arrow!"),
            {"who": who}
        )
        if float(offers[0]["distance"]) < Talk.TALK_NEAR * 2.0:
            hint = TranslationServer.translate("You are there! Rest a little, and you will talk.")
        return
    target = Journey.story_exit(world)
    if target == Vector2.INF:
        target = Journey.errand_exit(world)
    if target != Vector2.INF:
        text = TranslationServer.translate(
            "The story goes on in another sea. Follow the golden arrow!"
        )
        return
    var shoal := FishGrounds.nearest(world, "", world.swimmer.position)
    if shoal != null:
        target = shoal.anchor
        text = TranslationServer.translate(
            "Nobody needs you now. Follow the golden arrow to the fish!"
        )
