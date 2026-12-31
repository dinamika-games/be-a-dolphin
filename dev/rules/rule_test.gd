extends SceneTree

## What every rule test is made of. A test counts what is wrong in `failures`,
## reads its arguments from `arguments` and ends with `finish`, once. So it runs
## in two ways, the same both times:
##
## * alone, as `godot --headless --path . --script dev/rules/test_boats.gd`:
##   the test is the main loop, and `finish` ends the program;
## * among others in one program (dev/fast/host.gd, for the fast tier of
##   dev/continuous_integration/precommit.py): starting the engine takes longer than
##   most tests, and the regions are read once for all of them. Then the test is
##   not the main loop: what needs the real tree asks `tree`.
##
## `quick` is set in the fast tier: a test too long for it does there only what
## it says at its top, and all of it when it is run alone.

signal finished

var failures := 0
## What was given after `--` (alone), or by the host.
var arguments := OS.get_cmdline_user_args()
var quick := false
## Set by the host: there are other tests after this one.
var hosted := false
var is_finished := false


## The end of the test: it must come, or the test did not get through (a
## script error leaves the function it happens in, and the test with it).
func finish() -> void:
    is_finished = true
    finished.emit()
    if not hosted:
        quit(1 if failures > 0 else 0)


## In the fast tier, takes out of a world what a test does not look at: the
## fish, the jellyfish, the lobsters, the traffic and the creatures but `keep`,
## the activities and the offers of missions. A step of it then takes a tenth
## of the time. Alone, the test runs in the whole sea.
func quieten(world: World, keep: Array[Creature] = []) -> void:
    if not quick:
        return
    world.creatures = keep
    world.fish.clear()
    world.shoals.clear()
    world.traffic.members.clear()
    world.drifters.jellies.clear()
    world.drifters.lobsters.clear()
    world.activities.closed = true
    # (Of the missions, those under way: the catalog is gone through each step.)
    var runs: Array[Mission] = []
    for run in world.runner.runs():
        runs.append(run.mission)
    world.runner.catalog = runs
    world.runner.resting.clear()
    world.runner.closed = true


## Instead of swimming a long way: puts Mira (and who follows her) `near` metres
## before where the arrow points, if she is farther than `beyond` from it.
## Returns whether it did (the invariants, begun before, would call it a jump).
## Whether there is a way there by water is the static checker's to say.
func skip_the_way(world: World, near: float, beyond: float = 10.0) -> bool:
    var to := world.target()
    if world.conversation != null or to == Vector2.INF:
        return false
    var way := world.swimmer.position - to
    if way.length() < near * 2.0 + beyond:
        return false
    world.swimmer.position = world.region.to_sea(to + way.normalized() * near, 2.0)
    for creature in world.creatures:
        if creature.has_meta("follows_mira"):
            creature.position = world.swimmer.position
    return true


## One step of a mission without a player: Mira is where the arrow points, at
## rest, and does there what the step asks for (she leaps for a LeapStep, heads
## as the boat for a BowRideStep); whoever asks something is answered with the
## answer on the side of `bank`. Returns whether she was moved (skip_the_way).
func follow_the_arrow(world: World, dt: float, bank: float = 1.0) -> bool:
    if world.conversation != null:
        # (A stroke every twenty steps: the bank picks, the stroke answers.)
        var strokes := 1 if int(world.conversation.time / dt) % 20 == 19 else 0
        world.step(dt, strokes, bank, false)
        return false
    var moved := skip_the_way(world, 0.0, 3.0)
    var swimmer := world.swimmer
    if moved:
        swimmer.speed = 0.0
    var stroke := 0
    for run in world.runner.runs():
        var step := run.current()
        if step is LeapStep and (step as LeapStep).is_near(world, run):
            swimmer.speed = 1.0
            stroke = 1 if swimmer.since_kick > 1.6 and not swimmer.is_leaping() else 0
        elif step is BowRideStep:
            swimmer.heading = world.character((step as BowRideStep).boat).heading
    world.step(dt, stroke, 0.0, false)
    return moved


## `--shard=i/n` of the arguments as [i, n]: the test does every n-th of its
## parts from the i-th on; [0, 1] without.
func shard_of_arguments() -> PackedInt32Array:
    for arg in arguments:
        if arg.begins_with("--shard="):
            var parts := arg.trim_prefix("--shard=").split("/")
            return PackedInt32Array([int(parts[0]), int(parts[1])])
    return PackedInt32Array([0, 1])


## The tree the autoloads are in, whichever way the test runs.
func tree() -> SceneTree:
    return Engine.get_main_loop() as SceneTree
