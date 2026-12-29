# TODO: closer to GTA2's depth

The list of what is still missing for a sea as rich as GTA2's city (2026-12-27).
Each item is built as a system of the rules (`scenes/rules/`), so the bot and
the headless tests see it too, with a rule test (`dev/rules/test_*.gd`, in
`precommit.py`), its state saved (WorldSave), its news on the screen (HUD
toasts) and a paragraph in CONTRIBUTING.md. As everywhere: for children aged
7–10, nothing earned is ever lost, and nothing punishes; others only like Mira
more or less.

Done items are marked [x].

## 1. Systems that react to each other

- [x] **The pod's mood** (`PodMood`): the island pod is glad or glum (0–100,
  drifting back to the middle). Tag, rescues, shows, chasing sharks off and
  litter cheer it; being fed by the pod, bites and boats tearing through it
  sadden it. Glad, it plays: its young join her earlier, and dolphins leap
  beside her shows (each one a deed of the show). Glum, it keeps to its home
  and Luna says why. A face by the portrait shows it.
- [x] **The rangers** (`Rangers`): the marine park's patrol boat. They grow
  fond of Mira for litter, cut nets, rescues and chasing sharks off. They
  react to the others: a boat tearing past the pod brings them, and that boat
  slows down for a while; cross fishermen calm down faster when the rangers
  come by. Fond, they hand her a badge (experience) when she visits them.
- [x] **The towns' opinions** (`Townsfolk`): every town of a region thinks of
  Mira on its own, as GTA2's gangs did (Stranger, Known, Liked, Loved). Each
  town has a taste: a fishing town loves a clean sea and hates snatched fish,
  a summer town loves shows, an old town loves treasures. A deed counts for
  the towns near it; a town that likes her cheers from its waterfront.

## 2. Chain reactions

- [x] **Chains** (`Chains`): one event sets off the next, each link an event
  of its own that the other systems hear:
  - a shoal Mira scares (a lunge into it) draws gulls; the gulls draw the
    nearest fishing boat; the boat's fishermen grumble if she snatches fish
    there (Harbour's heat);
  - a boat tearing past the pod scatters it (the pod's mood sinks), which
    brings the rangers, who slow the boat down;
  - chasing a shark off makes the nearest town cheer at once (and in item 5,
    a shark sends the bathers and divers near it out of the water);
  - the end of a bura washes litter into the sea, and the rangers ask for help.

## 3. Repeatable scored activities with leaderboards

- [x] **Activities** (`Activities`) at starts in every region, each a ring on
  the water to swim into, played again and again:
  - races against the clock through rings laid along the way by water;
  - herding: push a shoal into a bay before the time runs out;
  - wave riding: the longest ride on a bow wave;
  - frenzy ("rampage"): as many fish as possible in a minute, with a combo.
- [x] **Leaderboards** (`Leaderboards`): the best five of each activity, with the
  players' names, kept across the sessions of the machine, so siblings can
  beat each other; every finished run is rewarded, a record more.

## 4. Things to find all over the map

- [x] **Secrets** (`Secrets`): dozens of hidden things in every region, laid
  where finding them takes looking: by capes, under arches, in coves, far out;
  every tenth found is a bonus. "Secrets 12/40" in the book.
- [x] **Diving to the wrecks** (`Dives`): circling slowly over a wreck takes
  Mira down; she has a breath bar, and the wreck's finds (an amphora, a
  ship's bell, a porthole...) can only be picked up below; she comes up by
  herself when her breath runs low.
  Sixteen wrecks (the fourteen of `SHIPWRECK_PROMPTS.md`, 2026-12-29), two or
  three a region, each with its finds named on the screen.

## 5. Busier crowds

- [x] **Traffic** (`Traffic`): people with routines of their own, by the time
  of day: kayaks paddling from beach to beach, bathers by the beaches, dive
  boats with divers at the dive spots and motor boats between the towns by
  day; fishing boats with their lamps going out at dusk, and night divers.

## 7. Two players

- [x] **Who swims, before each dive**: one or two, on the start screen; a
  voyage of one takes a friend (who makes a dolphin first), a voyage of two
  may swim alone, the second dolphin kept.
- [x] **The camera panel split** with a line, each half in its player's
  colour with its name and skeleton, as in Bird Dog and Steppe Rescue.
- [x] **The camera panel never covers a dolphin** (`PanelPlace`), as in
  Steppe Rescue and Baugenossen.
- [x] **The rest of DESIGN.md section 10** (`Together`, `World.partner`):
  the second player's own level cards, rams and tags by the second player,
  the missions' "near"-steps counting either dolphin, the leap together,
  two rams from both sides chasing a shark off at once, two dolphins herding
  faster. (No bot as a second player: not wanted.)

## 8. Missions that branch more

- [x] **Groups give work** (`Mission.group`, `requires_liking`): the
  fishermen, the sailors, the rangers and the towns offer errands of their
  own, open once they like Mira enough; doing one makes that group like her
  more.
- [x] **Rival offers**: two groups may ask for the same thing in opposite
  ways (the fishermen want a shoal by their nets, the rangers want it in the
  reserve); taking one closes the other for a while (`Mission.rival`), and
  either way the work pays.
- [x] **The job board**: the screen lists every open offer of every group at
  once, with who gives it and where, so the players pick whom to work for.

## 9. Things to switch between and the night

- [x] **Currents** (`Currents`): lanes of fast water in every region to ride
  along (hardly pushing against), drawn as streaming chevrons and foam on the
  water and arrows on the map.
- [x] **Boosts** (`Boosts`): glowing bubbles to pick up, swift (gold: faster,
  longer glides) and sonar (violet: the secrets seen from far, beams over
  them), a minute each, coming back after a while; icons with draining rings.
- [x] **The pod sleeps at night** (`PodSleep`): in its bay from late evening;
  by it, Luna asks Mira to sleep too: the night passes, everyone wakes fed,
  and a card suggests a break. Swimming on is always allowed.

## 10. Two players as a game of its own, and loose ends (2026-12-28)

- [x] **Two-player mode as a different game on the same engine**: at the
  start the players choose one player (then new / load a session, as now)
  or two players. Two players have no experience points, nothing is saved
  as progress, and they pick one of two games:
  1. a **race** between the two dolphins;
  2. a **mission together**: they choose a mission and both work toward
     its goal.
  The two players stay in the region of the chosen race or mission: when a
  dolphin hits the region's edge it is turned back, and a text says that
  she should not swim too far away from the region.
  Built (`TwoPlayerGame`, `Session.pair`, `HudGame`; `test_two_players`):
  the start screen asks how many play first; the old choice of who swims
  before each dive is gone (a voyage is one player's). The race runs on the
  region's race courses, again and again, the wins counted; 172 missions
  can be played together, each in its region.
- [x] **Slow precommit steps**: `guard_and_tag` and `caves` time out inside
  the full parallel precommit run but pass on their own; `caves` alone took
  1869 s, over its 1800 s limit. (The new systems of item 9 measured at
  0.6 % of a game step, so they are not the cause.) Find why they are slow
  and make them fit, without changing their results.
  Done. The cause: every world the tests build loaded its region's coast
  anew (`Region.load_region` rasterizes it, 8 to 13 s for Lošinj): a third
  of `test_caves` (73 worlds, 416 s of 1178 s) and a quarter of
  `test_guard_and_tag` (19 worlds); the rest is the whole world stepping
  (creatures and their crowding over half, fish, boats; the systems of item
  9 some 3 %). Both are one program each, and in the full run every step
  shares 6 cores of 2 threads, each at about half its speed alone. The
  timeout counts from the program's start, not its wait for a slot. Now
  both set `Region.reuse` (the region is read only once loaded) and run in
  3 shards side by side (`-- --shard=i/n`; the caves' share of frames
  touching a wall summed in `precommit.py`). Timed side by side under the
  same load: `caves` 1178 s → at most 432 s a shard, `guard_and_tag`
  687 s → 286 s. Results the same: all 73 + 19 worlds end at the same
  time, place, heading, random state and counters, every printed line the
  same, the share 23 % either way.
- [x] **Failed load of `satie_gymnopedie_2.ogg`**: the logs show the music
  file failing to load. Find out why and fix it. *Done:* the Ogg itself was
  fine (it decodes whole with ffmpeg; 3:15, Vorbis 48 kHz). The editor had
  imported it while it was still being written (the cached `source_md5`
  was that of an empty file), so its `.import` read `valid=false` with no
  `path`, and it went into 09833c6 that way. `ResourceLoader.exists()`
  still says yes, so `test_sounds` missed it, but `load()` fails. A plain
  `--import` doesn't redo a failed import, so the `.import` was rewritten
  like its siblings (same uid) and imported again; now it loads.
  `test_sounds` checks that every `.ogg` under `assets/audio/` has an
  import without `valid=false` and loads as an `AudioStream`. No other
  sound or other `.import` in the repo had the fault.
