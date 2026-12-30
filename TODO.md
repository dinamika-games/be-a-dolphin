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

## 11. From playing it (2026-12-29)

- [x] **"Diving in..." needs a spinner or a progress bar**: while the sea
  loads, show that something is happening, e.g. a dolphin swimming from
  left to right across the loading screen.
  *Done:* the sea was made in one blocking `Sea._ready` (~20 s, 13 s of it
  the land of Lošinj), so no frame was drawn. Now a `LoadingCover`
  (scenes/start/loading_cover.gd) stays over the scene change: shader waves
  (loading_waves.gdshader), the dolphin of the sprite sheet swimming across
  and leaping with splashes, shader air bubbles and a wake behind it
  (loading_bubbles.gdshader), and 20 glassy pearls of progress
  (loading_pearls.gdshader; the time against the last load of the region). The long loops call `LoadingCover.tick()`,
  which draws a frame by hand (`RenderingServer.force_draw`) at most 20 times
  a second. The region and the big triangulation run on a worker thread
  meanwhile. It is also shown on a journey to the next region.
- [x] **Hand and head detection with YOLOX**: the webcam overlay looks
  cool, but the body pose is not reliable enough. Detect the hands and the
  head with a YOLOX detector instead and drive the controls from them.
  Also: show two lines, one for swimming (both hands above it), one higher
  for jumping, with an icon at both ends and the words "Swim" and "Jump".
  *Done (2026-12-29):* the controls come from the head and hand boxes of
  YOLOX (`HandMeter`); the pose models no longer run. Both hands above the
  swim line are a superman, above the jump line a leap (`World.step` jumps);
  the hands' tilt banks; a missed hand counts for 0.4 s, then the head lifts.
  The camera panel draws the head, the hands and the two lines (the same
  numbers as the decision) with dolphins and words, per player. Tested on
  made-up boxes (tests/BeADolphin.Tests, the precommit step `vision`); the
  thresholds are first guesses to tune in front of the camera.
- [x] **"Keep the sea clean" overflows its text box**: make sure every text
  is fully visible in its box, in every language, and make that a contract
  (a check that fails when a text does not fit).
  *Done:* the remark's card did not grow by its speaker's name, so a
  two-line remark ran out under it. Now every HUD text is laid out by
  TextFit (scenes/sea/text_fit.gd): a line shrinks, a paragraph wraps,
  shrinks a little, then its card grows (remarks, conversations, the
  question pushing the answer cards down, the break, two-line toasts and
  objectives). dev/rules/test_text_fit.gd (in the translations step)
  measures every text of the template in all 15 languages, longest forms,
  long names, wide numbers, in the boxes it is drawn in, by the same
  function.
- [x] **The missions are not clear**: the left fin / right fin mission is
  super confusing: what are we supposed to do? Explain more: what to do,
  how, and why, in more text.
  *Done:* under the first objective, a hint on a dark band says how to do
  it with the body (`MissionStep.hint_text`: each kind of step has its own,
  e.g. a follow: "Stay close. To turn left, lift your right elbow…"; a
  step's `hint` overrides it; under the game of tag too; TextFit.HINT, in
  test_text_fit). Missions 1–14 offer what to do, where and how (mission 2:
  the elbows are the fins, which one turns where); the vague objectives of
  the rest say where to swim ("Swim back to Stina and tell her."). All in
  the 14 languages.
- [x] **The dolphin goes too fast**: a new player was totally lost at the
  beginning. Slow the dolphin down at the start (the first levels), so a
  child can find the way, and let it grow faster with the levels.
  *Done (2026-12-29):* Mira's top speed is 60 % of the old 14 m/s at level 1
  (8.4 m/s), 10 % more a level up to 110 % at level 6, then 2 % a level as
  before, up to 138 % at level 20 (`Experience.speed_at`); two players race
  at 100 %. In a cave she swims as fast as at level 5 at the least, so that a
  breath reaches the finds. The static checker now walks each mission at the
  level the story before gives (errands: the story they wait for, their pod
  chain and their reputation step) and fails a stay-near or bow ride whose
  boat is faster than Mira can follow there (a mutation in test_checker).
  bot_times.json is stale for the first chapter (bots not run).

## 12. From playing it again (2026-12-29)

- [ ] **The hand and head detector must run in a separate thread**: the game
  must not wait for the vision at all.
  *Now:* YOLOX itself has its own thread (`VisionService.DetectorLoop`), but
  the work around it is on the main thread: `OnFrameChanged` reads the camera
  picture back from the graphics card (`CameraTexture.GetImage`), converts it
  and copies its bytes for each frame the detector asks for; `SearchCamera`
  opens the camera there, too. Measure these first, then move off the main
  thread all that can be. Check as well that the detector (2 threads, below
  normal priority) does not take the cores from the drawing on a slow
  computer.
- [x] **The loading screen must never stutter.**
  *Done (2026-12-29):* the sea is made on another thread (`SeaMaker`), and the
  main thread has only the frames of `LoadingCover`. What the graphics card
  must do on the drawing thread (new shaders, the water) waits until the
  dolphin is out of the picture. Measured (Lošinj): no frame over 80 ms while
  it is seen. A load takes 47 s, against 32 s without the loading screen.
- [x] **The dolphin 20 % slower**: the player is still overwhelmed.
  *Done (2026-12-29):* the full speed (`Swimmer.TOP_SPEED`) is 11.2 m/s, was
  14: 6.7 m/s at level 1, 12.3 at level 6; two players race slower, too. A
  meal lasts five minutes instead of four (`Hunger.LASTS`), so it carries her
  as far. Two missions became too long for the static checker: the gull of
  Susak flies faster (3.6 m/s), and the seahorse count ends in Čikat, without
  the 2 km back to the yellow boat. The bots were not run (bot_times.json is
  stale).
- [x] **The deep sea is too dark**, almost black: make it a clear, friendly
  blue.
  *Done (2026-12-29):* a lighter `deep` in water.gdshader, and the deep below
  it alike (sea_bed.gdshader, sea.gd). The black was mostly the night and the
  dusk: the night's exposure is 0.6, was 0.42, its moon, its ambient light and
  the tint of its sea are brighter, and the water clears round Mira at dusk,
  too (`WeatherView`). Looked at off Nona's home at noon, at dusk, at night
  and in the jugo.
- [ ] **The head swims, the hands steer**: how fast the head goes up and down
  is how hard she swims (as the hands in Ergo Chaos), and she speeds up slowly.
  *Built (2026-12-29), to be tried in front of the camera:* `HandMeter.Effort`
  is the mean speed of the head over 2.5 s, in head heights, at whatever height
  she lies; `Swimmer.boost` follows it by 0.12 a second (8 s to full speed). The
  head over the swim line is a stroke (it catches, tags, says yes), over the
  jump line a leap. A hand at the height of the head steers to the other side; a hand
  not seen rests on the floor; with both up, their tilt steers. A weak hand
  (score 0.15 to 0.35) counts only where a hand just was.
  * Each game logs numbers of the vision (user://vision, `VisionLog`, no
    pictures); dev/vision/read_vision_log.py sums them up. Tune the thresholds
    of `HandSettings` by it.
  * Left: section 13.

## 13. Loose ends of the new controls and the new loading (2026-12-30)

One after the other, in this order (each may change what the next one looks at):

- [x] **The loading in the other cases**: a journey to another region, and two
  players' own game (the split screen), made on the other thread (`SeaMaker`).
  Look at pictures against a sea made without the loading screen, for errors
  and for stutters.
  *Done (2026-12-30):* tried a journey (Lošinj to Istria), the arrival in each
  other region, a race (Lošinj), a mission together (Vis) and a saved voyage in
  Korčula: no errors, and the same sea as without the loading screen. Istria,
  Dubrovnik and Šibenik stopped the dolphin for 80 to 120 ms now and then:
  the other thread now waits for the graphics card after each large thing and
  gives way to a late frame (`LoadingCover.settle`, `tick`), and the textures of
  the mission models are compressed in video memory as the others are. The
  main thread's own work is now at most 57 ms in a frame while the dolphin is
  seen; on a busy computer a frame still waits longer for a free core.
  Left: with the window hidden or the screen locked, the frames come once a
  second, and the loading nearly stands still.
- [x] **The times of the missions** with the slow build-up of the speed: the
  static checker (`check_missions.gd`) over all missions, the whole-story chain
  (shard 7) included.
  *Done (2026-12-30):* the checker knew the lower top speed, but not the slow
  build-up; now it takes Mira's pace from `Swimmer` itself (`mira_pace.gd`:
  51 % of her top speed under the typical bot, 68 % before). Ten missions came
  out over 900 s and four ran out of food: eleven missions have shorter ways
  (MISSIONS.md), and three fishing grounds are new. All 204 pass, the longest
  at 860 s. No bot has played them yet.
- [x] **The rule tests that ran out of time**: caves, guard_and_tag,
  two_players, together; run to their end, and fix what the new speed broke.
  *Done (2026-12-30):* guard_and_tag, two_players and together pass as they
  are. In the caves the slower Mira no longer came to the lost thing of the
  cave `outer` and back on one breath: a breath lasts 125 s now (100 before),
  as far as at the old speed (`Caves.BREATH`), and all the caves pass.
- [x] **DESIGN.md** (and CONTRIBUTING.md) still describe the old controls: the
  head swims, the hands steer to the other side, the tail follows the head, the
  vision log, the loading on another thread, the food indicator.
  *Done (2026-12-30):* both describe the game as it is now (DESIGN.md mostly in
  section 11; CONTRIBUTING.md in "The camera controls" and "The loading
  screen"). Left to decide: 28 story missions are estimated at over 8 minutes,
  and the typical bot does about 8 supermans a minute on a straight way, more
  than the 10 to 25 a mission of DESIGN.md, section 12.
- [x] **The translations** of the 20 new hints in the 14 other languages.
  *Done (2026-12-30):* all 20 in each language, left and right checked against
  the English, and every text fits its box. In Italian, Spanish and Turkish a
  "stroke" was a stroke of the arms; it is a beat of the tail now, as in French.
  Left: no native speaker has read them.
- [ ] **The full precommit check**, the bot runs included (`bot_times.json` is
  stale). The run of 2026-12-29 failed in three steps, fixed on 2026-12-30
  without a bot run, so a new full run has to confirm it:
  - `mission_spots`: the built worlds held play for up to 99 s of experience
    cards; the bot circled at the cave mouths at full speed; the checker took a
    gather for a straight walk from group to group.
  - `shy`: Oki's test began at level 1, 2 km away, too far at the new speed.
  - `missions`: tiny pushes put Pipo on the land (a fault of the game), and one
    program could not play the whole story in time (now ten parts).

## 14. From playing it (2026-12-30)

- [x] **Weaker winds**: a quarter weaker; swimming against them is too hard.
  *Done:* the bura pushes 0.3 m/s instead of 0.4 (`Weather.BURA_PUSH`; the jugo
  does not push), and a current holds her back a quarter less (`Currents.AGAINST`).
- [x] **Currents**: check that they are there and can be seen.
  *Done:* five in every region, plain to see when there, but the nearest one of
  Lošinj was 1.9 km from home. Now two lie within 600 m of home in each region.
- [x] **Fog under the water**: things below the surface fade in with the
  distance instead of appearing out of nowhere.
  *Done:* `sea_fog.gdshaderinc`; each view tells it how far it draws.
- [x] **The tail moves more**: visibly up and down, and following the
  player's head much more closely.
  *Done:* `DolphinBody.LED_HEAVE` 0.15 → 0.26, and it follows twice as quickly.
- [x] **The fish in the glints**: over each wanted fish, its own picture (the
  3D model seen from the side) in the golden glow, instead of a plain glint.
  *Done:* `assets/sprites/fish/`, `HudFish.draw_glints`.
- [x] **Names on the map**: the towns and the important places, so that the
  player knows where to go ("go to Ilovik").
  *Done:* `HudMapNames`.
- [x] **The story while loading**: the story of the fighting pods in the upper
  half of the loading screen, with prompts to generate its pictures.
  *Done:* six lines in all languages (`LoadingCover.STORY`). To do: the pictures,
  by `~/Downloads/be-a-dolphin/prompts/STORY_PROMPTS.md`, into
  `assets/sprites/story/`.
- [x] **Long movements of the neck**: short, jerky ones must not count: the
  line for swimming becomes a thick band to go above and below.
  *Done:* only a pass through the whole band counts (`HandSettings.BandMiddle`...).
  To do: tune its thickness by the vision logs of the next games.
- [x] **Stairs in the middle of the sea**: some vets stand on stairs away from
  the land. A static check, under 10 s, that all stairs touch the shore.
  *Done:* three vets stood off the land, six more partly, and some stairs of the
  quays; all put right. `dev/rules/test_stairs.gd`, precommit step `stairs`.
- [x] **Currents on the map**: draw them so that they are noticed; so far they
  were only a row of tiny pale arrows.
  *Done:* a bright band with arrows flowing along it (`HudBoosts._draw_lane`).
