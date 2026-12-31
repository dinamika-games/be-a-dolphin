class_name TagGame
extends RefCounted

## A game of tag (DESIGN.md, section 4): whoever is "it" chases the others; a
## lunge close to another dolphin tags it, and then that one is it. The others
## adapt, as in every friendly race: they stay just out of reach of a slow
## Mira, and catch a fast one only now and then.

## A lunge tags this near (plus Mira's lunge step).
const REACH := 6.0
## The dolphin just tagged cannot tag back for this long.
const NO_TAG_BACK := 3.0
## A rival who is it catches Mira at most this often.
const CATCH_EVERY := 18.0
## Once it may catch her, it swims this much faster than Mira; before, it only
## trails her.
const CHASE_PACE := 1.25
## Then it does not slow down as it comes near: whoever follows swims at a speed
## by the gap to where it keeps (Creature.Mode.FOLLOW), so with nothing to keep
## it stayed some 6 m behind her, and never caught her.
const CHASE_KEEP := -100.0
## The rivals flee this far ahead of Mira, and chase this close.
const FLEE_GAP := 14.0
## Farther than this from who is it, they only idle on: they stay in the game,
## and near its place, instead of fleeing on for hundreds of metres.
const FLED := FLEE_GAP * 2.5
const FLED_SPEED := 1.5

var running := false
var players: Array[Creature] = []
## Who is it: one of the players, or null for Mira.
var it: Creature = null
var mira_is_it := false
var time_left := 0.0
var tags_by_mira := 0
var times_mira_tagged := 0

var _no_tag_back := 0.0
var _since_caught := 0.0


func start(rivals: Array[Creature], seconds: float) -> void:
    running = true
    players = rivals
    it = null
    mira_is_it = true
    time_left = seconds
    tags_by_mira = 0
    times_mira_tagged = 0
    _no_tag_back = 0.0
    _since_caught = 0.0
    _mark()


func stop() -> void:
    running = false
    for player in players:
        player.it = false
        player.waiting = false
        player.keep = 0.0
    players = []


## Steps the game; returns true when it just ended.
func step(dt: float, swimmer: Swimmer) -> bool:
    if not running:
        return false
    time_left -= dt
    _no_tag_back = maxf(0.0, _no_tag_back - dt)
    _since_caught += dt
    var mira := swimmer.position
    var pace := maxf(swimmer.metres_per_second(), 3.0)
    for player in players:
        if mira_is_it:
            # Flee, just out of reach of Mira as she swims now.
            player.mode = Creature.Mode.FLEE
            player.target = mira
            player.top = clampf(pace * 0.8, 2.5, 11.0)
            if player.position.distance_to(mira) > FLED:
                player.top = FLED_SPEED
        elif player == it:
            player.mode = Creature.Mode.FOLLOW
            player.target = mira
            var may_catch := _no_tag_back <= 0.0 and _since_caught >= CATCH_EVERY
            player.keep = CHASE_KEEP if may_catch else 0.0
            player.top = pace * CHASE_PACE if may_catch else clampf(pace * 1.05, 3.0, 12.0)
            if may_catch and player.position.distance_to(mira) < 3.0:
                mira_is_it = true
                it = null
                times_mira_tagged += 1
                _since_caught = 0.0
                _no_tag_back = NO_TAG_BACK
                _mark()
        else:
            player.mode = Creature.Mode.FLEE
            player.target = it.position if it != null else mira
            player.top = 7.0 if player.position.distance_to(player.target) < FLED else FLED_SPEED
    if time_left <= 0.0:
        stop()
        return true
    return false


## Mira lunged with `reach` metres of reach: tags the nearest player in reach.
func lunge(swimmer: Swimmer, reach: float) -> bool:
    if not running or not mira_is_it or _no_tag_back > 0.0:
        return false
    for player in players:
        if player.position.distance_to(swimmer.position) < REACH + reach:
            tags_by_mira += 1
            mira_is_it = false
            it = player
            _no_tag_back = NO_TAG_BACK
            _mark()
            return true
    return false


## Where the arrow points: the nearest player when Mira is it, else away from it.
func target(mira: Vector2) -> Vector2:
    if mira_is_it:
        var best := Vector2.INF
        for player in players:
            if best == Vector2.INF or player.position.distance_to(mira) < best.distance_to(mira):
                best = player.position
        return best
    return Vector2.INF


func _mark() -> void:
    for player in players:
        player.it = player == it
