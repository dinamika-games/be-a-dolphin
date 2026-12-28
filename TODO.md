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
- [ ] The rest of DESIGN.md section 10: level cards, rams and tags by the
  second player, "near"-steps for either dolphin, the leap together, the bot
  as a second player.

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
