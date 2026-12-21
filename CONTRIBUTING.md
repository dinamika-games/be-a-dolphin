# Contributing

Thank you for helping with Be a Dolphin!
The game is designed in [DESIGN.md](DESIGN.md); the prototype of the open sea around Lošinj, with the missions of chapter 1, is built (DESIGN.md, section 18).
This guide explains how to set up the development tools, run the game, check the code and test the movements.

## Setting up

```
git lfs install
git lfs pull
python3 -m venv venv
venv/bin/pip install -r dev/requirements.txt
```

The models live in `scenes/vision/<model>/model/`, each with a JSON of its source, its SHA-256, its input and its output, and its license:

* RTMO-t (`scenes/vision/rtmo/`) finds the persons in the whole picture,
* RTMPose-t (`scenes/vision/rtmpose/`) follows the player in a box around their last pose,
* YOLOX Body-Head-Hand nano (`scenes/vision/yolox/`) finds the heads and the hands.

If a model is a text file of about 130 bytes, Git LFS did not pull it: run `git lfs pull`.

You also need Godot 4.6.2 .NET and the .NET 8 SDK; point `GODOT` to the Godot binary:

```
export GODOT=<path to>/Godot_v4.6.2-stable_mono_linux.x86_64
dotnet build BeADolphin.sln
$GODOT --headless --path . --import
```

## Running the game

```
$GODOT --path .                          # with the camera; goes on with the saved voyage
$GODOT --path . -- --no-camera           # with the keyboard only
$GODOT --path . scenes/tests/test_menu/test_menu.tscn   # the test scenes
```

The test scenes (`scenes/tests/`, as in *Bird Dog*) are the sea set up for one thing, through the settings exported by `scenes/sea/sea.gd` (`new_voyage`, `saves`, `autopilot`, `pace`, `start_at`, `shows_hud`) rather than through options on the command line: a new voyage, the bot playing by itself, and the sea started right in front of the jellyfish, a seahorse, a pen shell, a lobster, the sea fans, Oki, the fishing boat, the sailing boat, the ferry, the castaway, the ghost net, the cliffs of Cres, the rocky shore, the harbour of Veli Lošinj and Mira fainting (`vet`) (`start_at`: a place, a character, `jelly`, `seahorse`, `pen_shell`, `lobster`, `gorgonian`, or `coast:<place>` for the coast nearest to a place); none of them saves. `scenes/tests/rocks_test/` turns the boulders of the coast around up close. The test menu starts each in its own process (with the same options, e.g. `-- --no-camera`), and the checks start every one of them (the step `smoke`).

The keyboard always works: Space (or Up) is a superman, held down it holds the superman up; Left and Right bank (and pick an answer in a conversation); Esc saves and quits.
The options of the vision (`--players=`, `--log-pose`, `--record=<file>`, `--frames`) are those of `scenes/vision/vision.gd`.
The voyage is saved in `user://voyage.json` (on Linux `~/.local/share/godot/app_userdata/Be a Dolphin/`) after each mission, each rest and each level.

To look at the game without playing it, `dev/pictures/screenshot.gd` takes screenshots (see the comment at its top; on a virtual display if you have `xvfb-run`, otherwise a window opens for a moment):

```
$GODOT --path . --windowed --resolution 1920x1080 --script dev/pictures/screenshot.gd -- \
  res://scenes/tests/sea_test/autopilot_test.tscn shot 5,30 --no-camera
```

## How the game is built

* `scenes/rules/` are the rules, with no drawing: `World` holds the whole game at sea and advances it with `step(dt, supermans, bank, holding)`; `Swimmer` (Mira's strokes, glide, bank and leap), `Hunger`, `Experience`, `Reputation`, `Creature` (everyone else, with a simple brain), `Fish` and `Shoal`, `TagGame`, `Conversation`, `Region` (the land, the distances to the coast, the depth and the way by water) and `Bot` (a player for the autopilot and the checks).
* `scenes/missions/` runs the missions as data, as in *Bird Dog*: `MissionRunner` knows no mission; the steps (`scenes/missions/steps/`) are typed resources with `begin`, `update` and `target`; the data classes are in `scenes/missions/data/`.
* `scenes/sea/` draws it: `sea.tscn` (the camera, the water, the sea bed, the islands, the dolphins and everyone else) and the HUD.
* `data/regions/<region>/region.tres` is what lives in a region (the characters, the shoals, the treasures, the coves); `data/missions/*.tres` are the story missions (by number) and the errands. Edit them in the Godot inspector or as text; the ids are stable forever, since the saves refer to them.

## The coasts of a region

`dev/map/make_region.py` makes `data/regions/<region>/coast.json` from the coastline of OpenStreetMap (© OpenStreetMap contributors, ODbL; see `data/regions/LICENSE`): it downloads the coastline of the region's box from the Overpass API once into `.cache/map/`, joins it into islands, scales it down eight times, simplifies it, and places the places of the missions (by their longitude and latitude in the script) in the sea in front of their coast.

```
python3 dev/map/make_region.py --region losinj
```

## The models of the animals and the boats

The animals, the boats and the things other than the dolphins are simple shapes built in `scenes/sea/view/models.gd` until their models exist. A model goes into `assets/models/<name>.glb` (in metres, +Y up, the front to +Z, its parts as separate objects named as in the prompts), with the names in `Models.FILES`; the game picks it up instead of the shape and scales it to the creature's length. Made so far: `kora_turtle`, `jegi_conger`, `blue_shark`, `gull`, `griffon_vulture`, `research_boat` (the yellow boat), `fishing_boat`, `sailing_boat`, `ferry`, `castaway`, `ghost_net`, `marker_buoy`, the wrecks (`roman_wreck`, `steamship_wreck`), the treasures (`amphora`, `ship_bell`, `anchor`, `sailor_box`), the litter (`plastic_bag`, `bottle`, `garbage_01_water_bottle` to `garbage_10_six_pack_rings`), the houses (`stone_house`, `stone_house_2` to `_4`, `harbour_house_1` to `_5`, `house_row`), the bell towers (`bell_tower` to `_4`), the piers (`pier`, `pier_2` to `_6`), the lighthouses (`lighthouse_2` to `_6`), `swing_bridge`, the crevices (`eel_crevice`, `eel_crevice_2` to `_4`, `_6`), the octopuses (`octopus`, Oki, and `octopus_2` to `_6`, rigged: see below) and `cliff_set`. A model whose origin is not at its waterline has its height in `Models.WATERLINES`. `Models.swim` moves their parts (Kora's flippers, the shark's tail, the wings, the sails) about pivots where the parts meet the body; Godot makes the lower-poly levels of detail of every model on import and draws them when the model is small on the screen.

The castaway (the child fallen overboard, `castaway.glb`) is rigged by `dev/rig/rig_castaway.py` from its unrigged source in `dev/rig/source/` (17 bones; each vertex bound to the nearest bones of its part of the body) and moved by `CastawayMotion`: treading water (sculling hands, a slow kick, the head bobbing at the surface), waving now and then, and holding on when Mira tows the child. The wave is real motion: an average cycle of trial 143_25 of the CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu, free for any use), retargeted to the rig by `dev/rig/wave_from_mocap.py` into `assets/motions/castaway_wave.json`. To look at it from the front, the side and above, and towed:

```
python3 dev/rig/rig_castaway.py dev/rig/source/castaway.glb assets/models/castaway.glb
python3 dev/rig/wave_from_mocap.py dev/rig/source/cmu_143_25.bvh assets/motions/castaway_wave.json
$GODOT --path . --windowed --script dev/pictures/castaway_preview.gd -- castaway.png
```

A shark's bite and a mauve stinger's sting hurt Mira (`Care`: her health, shown under her reputation, comes back slowly, faster as she rests). Out of health she faints: the screen goes dark, and she wakes in the water before the nearest veterinarian (one at each of `RegionData.vets`, standing on stone stairs down into the water: `Vets`), who kneels and holds her, treats her and lets her swim off out to sea, waving. `dev/rules/test_vet.gd` checks the veterinarians' places, a sting, fainting, waking by the nearest one, being held and healed; the test scene `vet_test` starts with Mira fainting.

The veterinarians (`veterinarian_01.glb` to `_11`, eleven people) are made from their generated sources in `dev/rig/source/veterinarians/` by `dev/rig/vet_rig.py`. The generator coloured them by projecting three photographs (front, left side, back) but gave every triangle the front or the back one, smearing the sides; the script maps each triangle into the photograph that sees it best (depth buffers, the side one mirrored for the right side). It rebinds what the generator bound to the wrong part of the body (the hips to the hands hanging by them: nearest bone capsules, strays by their neighbours, and test poses in which a part is turned, whose torn triangles go), and adds the bones of the fingers (the mittens of the models: the four fingers together at the knuckles and the middle joints, and the thumb). `VetMotion` moves them from motion capture (CMU trials 23_03, kneeling down to comfort someone, and 141_16, waving hello, by `dev/rig/vet_from_mocap.py` into `assets/motions/vet.json`), retargeted bone by bone by the least turn from the posed parent (no twist); the fingers curl as measured of relaxed hands (Neff and Seidel 2006), flat on her as they stroke her and open as they wave, trailing the hand; the wave is played at half the capture's speed (people wave at 1.5 to 3 Hz: Panteris et al. 2020). To look at them, and to make them anew:

```
python3 dev/rig/vet_rig.py dev/rig/source/veterinarians assets/models
python3 dev/rig/vet_from_mocap.py dev/rig/source/cmu_23_03.bvh dev/rig/source/cmu_141_16.bvh assets/motions/vet.json
$GODOT --path . --windowed --script dev/pictures/vet_preview.gd -- vets.png 05
```

The wrecks lie on the sea bed (`Sea.WRECKS`: the Roman ship off the outer coast in 9 m of water, the bow of the steamship off Srakane in 17 m), with the old anchor and the sailor's box beside them (`Sea.BESIDE_WRECKS`), drawn as the bed is, through the water (`sunken.gdshader`), each under a yellow marker buoy that rocks on the waves (`buoy.gdshader`); two more buoys mark the ends of each set net. The amphora and the ship's bell float as treasures with their models (`Models.TREASURES`). The litter is twelve kinds of plastic (`Models.LITTERS`: each piece picked by its place in the list of things, each drawn larger than made, to be seen from afar), moving with the water in layers of vertex animation (after Crysis, GPU Gems 3 ch. 16, and Abzu), each piece in its own rhythm by where it floats. A bag moves as thin film does (`bag.gdshader`): its middle nearly still and its edges free, it breathes in and out, a billow runs along it like a wave along a flag, its handles flutter and the whole bag rocks. The flat film (the snack wrapper, the torn bag, the six-pack rings: `film.gdshader`) lies on the water and drapes over a small swell; a billow runs along it like a wave along a flag, pulled back along the wave so that it bunches, its corners and torn edges flutter, and it turns slowly; it rises from the water and never sinks under it (the water does not move with it). The rigid pieces (the bottles and the cup on their side, the piece of crate and the cap flat: `floater.gdshader`) roll and pitch about their middle as the swell passes. To look at them all close up (a sheet of frames): `$GODOT --path . --windowed --display-driver x11 --script dev/pictures/litter_preview.gd -- litter.png`.

The nets move with the water (`net.gdshader`, by the position of each vertex alone): the set nets of the fishermen (`net.glb`, off the places in `Sea.NETS`) hang from their floats and flutter like flags, waves running along them, bellied out by the current; the ghost net (`ghost_net.glb`) is a heap that stirs a little.

The fish (`Models.FISH_FILES`: one mesh each) are drawn many at once (a `MultiMesh` per kind) with `scenes/sea/view/fish.gdshader`, which bends the body in a wave toward the tail (up and down for the flatfish) and gives every fish its own shade, brightness and mottling, a darker back, a paler belly and a silver glint in the sun, so that no two fish of a shoal look alike. To look at every kind:

```
$GODOT --path . --resolution 1920x1080 --script dev/pictures/fish_preview.gd -- fish.png
```

## The small life of the sea

`Drifters` (`scenes/rules/drifters.gd`) holds the rules of the small life: jellyfish in their blooms (they sting Mira when she swims into them, never while she leaps), seahorses and pen shells in the meadows, lobsters on the rocky floor (they face Mira and flee backward with a flip of the tail when she comes too fast), and the sea fans on the cliffs. Where they live is in the region's data (`blooms`, `seahorses`, `pen_shells`, `lobsters`, `gorgonians`: a place and how many). `SmallLife` (`scenes/sea/view/small_life.gd`) draws them, each kind as one `MultiMesh` with a shader of its own; they live under the water, so they are drawn over it, veiled toward the colour of the sea by hand.

* **The jellyfish** (`JellyRig`, `jellyfish.gdshader`) are rigged at their tentacles: the rig finds the eight long tentacles and the four oral arms of the model and cuts each into ten segments. For the nearest six jellies, the tentacles are chains of points in the water (Verlet, with drag toward the flow, keeping their length and bending only a little): the water flows down from the beating bell, rolls in a ring vortex below it, swirls in slow eddies, and is pushed aside by Mira's wake. The offsets go to the shader in a float texture; the other jellies wave procedurally. Tentacles thinner than a pixel and a half are drawn that wide, fainter in proportion, so that they stay unbroken lines instead of dots (the width of a pixel at each jelly is computed on the CPU).
* **The lobsters** (`LobsterRig`, `lobster.gdshader`) are rigged at their ten legs: the rig splits the model into its pieces (the legs reach the floor, the feelers are in front, the tail behind) and the shader walks the legs in a wave from back to front, each pair half a step after the other side, folds the knees, sways the feelers and flips the tail.
* **The sea fans** (`gorgonian.gdshader`) are the one model, made different by the shader: every fan is cut to its own wavy outline around its foot, bowed and twisted, swaying, in one of four colours (red, purple, red with yellow tips, yellow); 3 to 5 fans grow from one foot into a colony.

To look at the jellyfish (still, or in Mira's wake) and at a lobster walking and fleeing:

```
$GODOT --path . --resolution 1920x1080 --script dev/pictures/jelly_preview.gd -- jelly.png [wake]
$GODOT --path . --resolution 1920x1080 --script dev/pictures/lobster_preview.gd -- lobster.png
```

To start the game right in front of one of them, open its test scene (see above).

* **The seagrass** (`Seagrass`, `seagrass.gdshader`): patches of Posidonia (`posidonia_patch.glb`) grow where the sea bed is painted as a meadow (the same noise and depths as `sea_bed.gdshader`), on a grid gathered around Mira as she swims. They sway the way grass does in games, in the vertex shader (GPU Gems, "Rendering Countless Blades of Waving Grass"; GPU Gems 3, ch. 16): every vertex goes with the flow by the square of how far along its leaf it is (the model's second UV), and as much lower, so the leaves hardly stretch. The flow is the to-and-fro of the waves travelling across the meadow, the current with its gusts (a moving noise), a flutter of each leaf, and Mira's wake. The near patches have half their leaves; the far ones only some (`Seagrass.leaves_of`, by a number of each leaf that `dev/rig/rig_posidonia.py` writes into the model's colours) and sway the cheap way, with the waves and the current alone. To look at a patch swaying, from the side, from above, and with Mira passing over it: `$GODOT --path . --windowed --script dev/pictures/seagrass_preview.gd -- seagrass.png`.
* **The sand** of the bed is rippled: the normal map of `sand_ripples.glb` tiled over it and lit by the sun, in the shallows only. **Pebbles** (`pebbles.glb`) lie in some squares of the sandy shallows near Mira.

## The octopuses

The octopuses (`octopus.glb` for Oki, `octopus_2` to `_6` living in the crevices of the rocky bottom, `SmallLife`) are rigged by `dev/rig/rig_octopus.py` from their unrigged sources in `dev/rig/source/`: a `body` at the middle of the crown of the arms, the `head` (the mantle and the eyes) and 24 bones along each arm. The centre line of an arm is found from its surface (the distance of every vertex from the root over the surface, cut into slices, smoothed and spaced evenly), so that curled tips get curled lines; each vertex is bound to the two bones around its place along the line.

```
for f in octopus octopus_2 octopus_3 octopus_4 octopus_5 octopus_6; do
  (cd dev/rig && python3 rig_octopus.py source/$f.glb ../../assets/models/$f.glb)
done
```

`OctopusMotion` moves them, after what is known of how octopuses move (a review of the literature, 2026-12-21):

* **Crawling has no gait.** Levy, Flash & Hochner (2015, *Current Biology* 25:1195) found no rhythm in how the arms of *O. vulgaris* take turns: an arm holds on with its suckers and pushes the body by growing longer ("pushing by elongation"), not by pulling; the arms on the side away from where it goes push, and the body may face any way while it crawls (Levy & Hochner 2017, a review). In the game an arm holds on at a point of the floor and stretches or shrinks as the body moves; past 1.15 to 1.3 of its length (a push grows an arm by 10 to 25 %), or squeezed, or swung too far, it lets go, lifts and reaches to hold on ahead, each arm when it will. The arms in front feel their way more, the ones behind push more (Bennice et al. 2025, *Scientific Reports*, 3,907 arm actions of wild octopuses). The speed wanders (the pushes are uneven): a cruise of about 4.5 cm/s, as Huffard (2006, *J. Exp. Biol.* 209:3697) measured 7 cm/s on average (21 at most) for a smaller species. The body turns slowly, at most 40°/s, and bobs a little as arms let go and hold on.
* **An arm reaches by a bend running from its base to its tip** (Gutfreund et al. 1996; Yekutieli et al. 2005, *J. Neurophysiol.* 94:1443): behind the bend the arm is straight and stiff, ahead of it the arm keeps its curl; the bend takes some 0.6 to 1.2 s. A step and an arm feeling about do this.
* **At rest** the tips (the last quarter or third) curl and wriggle a little, out of step; now and then (every 4 to 12 s) an arm in front reaches out, feels about for 2 to 4 s and comes back. The mantle breathes (a period of 2.6 s, swelling by 4.5 %; the literature gives about 20 to 30 breaths a minute, an estimate).
* **Startled** (Hanlon & Messenger, *Cephalopod Behaviour*), it flattens, draws its arms in with their tips coiled and goes pale; it hides when Mira rushes near, as Oki does (`World._step_shy`), and comes out slowly.

The octopuses in the crevices each have a den at a crevice's mouth: they rest there, crawl a few metres out to forage, rest, and go home. They stand on the sea bed as `sea_bed.gdshader` draws it (`SmallLife.bed_y`: the depth of the rules and the shader's noise), and are drawn over the water, veiled by it (`octopus.gdshader`), as the rest of the small life is. To look at one close up, crawling, resting and hiding (a sheet of frames):

```
$GODOT --path . --windowed --display-driver x11 --script dev/pictures/octopus_preview.gd -- octopus.png octopus_4 0.25
```

## The shoals

The fish of a shoal school as boids (`Shoal.school`): each keeps apart from its nearest neighbours, swims along with them and toward them, and the shoal follows a leader which roams its home. When Mira comes near, the fish that see her take fright; the fright spreads to their neighbours as by diffusion and fades over a few seconds, so that a wave of panic runs through the shoal, it bursts apart to the sides of her path (the "fountain") and closes again behind her.

## The coasts and the crowd

Mira never swims onto the land: every step is checked on the land itself (4 metres) and, finer, a metre out from the coast as drawn (`Region.coast_distance`, `Swimmer.SHORE_ROOM`; where she is nearer already, she may only swim farther out), and she slides along the coast as the boats of *Bird Dog* do (`Swimmer._slide`); the others move by `Region.move_by_water` and keep clear of each other and of Mira (`Crowd`). `dev/rules/test_coast.gd` swims her at the coasts from sixty places, steered in six ways, and fails if she ever touches the land or gets stuck:

```
$GODOT --headless --path . --script dev/rules/test_coast.gd
```

Oki the octopus is shy: when Mira comes near fast, Oki turns pale and hides, and does not talk until calm again. `dev/rules/test_oki.gd` lets the bot do Oki's errand and checks that a rushing Mira makes Oki hide (the step `shy` of the checks):

```
$GODOT --headless --path . --script dev/rules/test_oki.gd
```

## The coast and the land

The coast of the rules is a line straight for tens of metres; it is not drawn as such (`Islands`):

* The land is drawn inside the coast moved 3 m inland, triangulated with the coast every 2 m (so that the triangles follow it into the narrow coves; those still partly off the land are cut to it).
* From the edge of the land a rocky shore runs out to a ragged edge, which wanders up to 2.5 m in and 3 m out with noise (coves and points), and a cliff with overhangs and ledges drops from it into the sea. Mira never comes nearer than 4 m, so she never swims into it, and the rules and the missions don't change.
* `CoastRocks` lays some 14,000 boulders along every coast: big blocks on the edge of the land, smaller ones at the foot of the cliff. They are six shapes made when the sea opens (a divided sphere pushed by noise, broken by cut planes into fracture faces and layered ledges), each drawn many times by a `MultiMesh` per shape and 60 m tile (small, so that Godot picks the level of detail of the far tiles).
* `rock.gdshader` (the cliffs and the boulders) maps a scanned limestone from the three sides at two scales, and adds the warm and grey patches, the lichen on the tops, the dark band of the spray, the wet shine, the algae and the light of the waves under the water, and the foam at the water line. `land.gdshader` blends scanned dry stony ground, grass with maquis and the limestone by the slope, the height and the distance to the coast. The fine relief fades out with the distance, where it would only flicker, and the smooth noise comes from one seamless texture (`Islands.noise_map`), which is much cheaper than computing it.

* The trees and the shrubs (`Trees`) are made models: Aleppo pines, holm oaks, cypresses, olives and the maquis (`aleppo_pine.glb` and the others, with the variants `aleppo_pine_2.glb` to `_6` of each kind, the leaves on alpha cards, swaying in `tree.gdshader`), some twenty thousand of them; each tree is one of its kind's models, by where it grows (`Trees.variants`). Within 70 m of the camera and in front of it, a tree is its model (gathered into one `MultiMesh` per model as the camera moves); farther, it is a picture of its model on one quad facing the camera (`tree_impostor.gdshader`), from `assets/models/tree_impostors.png`, one picture per model. Bake the pictures again when a tree is added or changes: `$GODOT --path . --windowed --script dev/pictures/bake_tree_impostors.gd`. So that a crown looks as full and round as in the offline renders of its model, and not as a heap of flat cards, `tree.gdshader` follows what games do (a review, 2026-12-21): the normals of the foliage bend halfway to the ellipsoid of the crown (spherical normals, as SpeedTree and the Unreal and Polycount practice do), the depth in the crown and its underside shut out the light (in place of a baked occlusion, as SpeedTree's per-vertex AO), the leaves let the sun through from behind (Sousa, *GPU Gems 3* ch. 16, Crysis) and hardly shine (a card facing up mirrored the sky as grey), each tree is a little lighter or darker (per instance), and the cards are kept more fully in the smaller mipmaps so that a crown does not thin out with distance (B. Golus, "Anti-aliased Alpha Test", 2017; I. Castaño, "Computing Alpha Mipmaps", 2010). Foliage made see-through other than by a cut-out (some variants) is cut out too. The pictures are baked with the same shader, so the far trees match the near ones.

* The sights by the sea (`Sights`, `scenes/sea/view/sights.gd`) are made models, each model one multimesh in chunks of 400 m: the chapels (`coastal_chapel_1` to `_3`) and the ruins of stone houses (`abandoned_stone_ruin_*`) on the land away from the towns, the bunkers of the old army (`jna_bunker_*`) on the headlands, the pebble beaches (`mediterranean_beach_*`) in the coves where the coast is low, the stone stairs (`stone_harbour_stairs_*`) down into the water of the harbours, and the small wooden boats (`wooden_gajeta_1`, `wooden_pasara_1`, `_2`) moored off the towns and the beaches, rocking on the swell (`boat.gdshader`). The trees keep off them.
* The towns (`Islands._build_towns`): the harbour houses stand side by side along the quay, facing the sea (`Islands.HARBOUR`, mixed at random, each as wide as it is made), the stone houses climb the slope behind them (`Islands.HOUSES`), and a bell tower rises behind the middle of every harbour, one of four by the name of the town (`Islands.BELL_TOWERS`).
* The piers of the harbours are laid by the rules (`Region.PIER_TOWNS`, `Region.PIER_KINDS`): square out from the coast near each town, where the water is open ahead and beside them, clear of the places and of each other. They are land to the swimmers (`Region.is_land`), who slide along them, but not to the distances and the way by water. The view draws each kind's model (`Islands.PIERS`) with its deck a metre above the water, a low one stretched down to the sea bed.
* The lighthouses (`Islands.LIGHTHOUSES`) stand on the capes, at the mouth of Veli Lošinj and on small rocks; the swing bridge of Osor (`Islands.SWING_BRIDGE`, closed) spans the narrowest water between Cres and Lošinj. They are only seen; the canal is closed to the rules.
* The crevices of the rocky bottom (`SmallLife.CREVICES`) lie where the sea fans and the lobsters live, a few at each place, where the sea is shallow enough to see them and deep enough to cover them, their mouths to the open sea.
* The high cliffs (`Cliffs`) are the made cliff set: blocks of limestone 20 m wide and deep, 31 m high, along the west coast of Cres (`cres_cliffs`) and, lower, with a cave, at Jegi's coast (`Cliffs.STRETCHES`). The blocks overlap every 13 m along the coast, each turned a little and of its own width and height, so that the wall wanders instead of lining up like bricks; their faces stand 3.5 m out from the coast, short of where Mira swims, so the rules do not change. The land behind them and the rocky shore inside them are raised to their tops (`Cliffs.lift`) and fall off inland, so that the cliff is the edge of a plateau, and the shore is pulled back from the mouth of the cave. They are drawn with their own texture turned to the limestone of the coast (`cliff.gdshader`, two texture reads; the triplanar `rock.gdshader` cost some 10 ms more on these large faces).
* The reed fences of Susak (`reed_fence.glb`) stand on the sand above its beaches, along the coast.

The scanned textures are CC0 from [Poly Haven](https://polyhaven.com) (see `assets/textures/LICENSE.md`), at 1k: the colour (`_diff_`) and the normals (`_nor_`, OpenGL).

## The camera

The camera (`ChaseCamera`) follows Mira from behind and above, and keeps out of the land and the cliffs as the cameras of games keep out of walls; when it went into the blocks of the cliffs, their faces cut by its near plane showed as long grey shards. It follows what the literature does (a review, 2026-12-21):

* The camera is a sphere larger than the corners of its near plane (`RADIUS` 0.6 m; the near plane at 0.3 m and 58° reaches 0.45 m), so that no wall crosses the near plane: casting a ray lets one through (E. Undersander, "Accurate Collision Zoom for Cameras", Game Developer, 2013).
* Where it may be is known without physics, as a distance field: out over the water past the rocky shore (`Region.coast_distance`, the exact distance to the rings of the islands near the coast; `Region.distance` is kept on a 16 m grid, too coarse for this) and clear of the ground plans of the blocks of the cliffs (`Cliffs.clearance`). The cliffs are taller than the camera and the rest of the coast lower, so it is a question on the plane of the sea.
* Before a wall comes between, it swings round Mira the least it must, also where she will be in 0.4 s, up to showing her from the side or the front (whiskers: J. Nesky, "50 Game Camera Mistakes", GDC 2014; Cinemachine's Deoccluder, "preserve camera height/distance"); it keeps to the side it swings to and holds a swing for 0.6 s, so that it does not flicker; it looks for a new swing every fourth step unless the one it has is blocked (M. Haigh-Hutchinson, *Real-Time Cameras*, 2009: cameras need not decide every frame).
* If no swing clears it, it comes in along its boom fast and goes back out slowly once clear for a while (asymmetric damping with a dwell: Cinemachine's Damping / Damping When Occluded, Fortnite's pull and push settings), rising as it comes in, up to looking down at Mira from above.
* Last, never damped, it is pushed out of the rock if it is still in it.
* Mira may be nearer the coast than the camera should (she keeps 1 m out from the coast, `Swimmer.SHORE_ROOM`, and the shore is drawn up to 3 m out): the camera may then be as near the coast as she is (Cinemachine's "minimum distance from target"). The blocks of the cliffs are set back onto the land of the rules, so that she never swims into one.

`dev/rules/test_camera.gd` lets Mira swim at the cliffs, at ordinary coasts and in the narrowest waters (the canal of Osor, the harbour of Mali Lošinj) in many ways, and checks every step against the blocks as placed (their boxes in 3D): the camera never nearer to one than the corners of its near plane, Mira never hidden by one, the camera out past the shore and never jumping; it also counts how often the rigid camera of before went into a block, and how long the camera takes:

```
$GODOT --headless --path . --script dev/rules/test_camera.gd
```

## The frame rate

The game must keep 30 frames a second on a weak integrated card (an Intel UHD 630) at 4K. It is drawn at 1920 x 1080 and scaled up as a whole (`window/stretch/mode="viewport"`); the 3D is drawn into a view of its own (`Sea.view`) and put on the screen through FXAA (`fxaa.gdshader`), which smooths the jagged edges for under a millisecond (MSAA costs the weak card a quarter of a frame and more); when frames come too slowly, the 3D is drawn with fewer lines (`Sea._keep_frame_rate`). The sea covers the screen, so its shaders are cheap on purpose (unshaded, noise from a texture, no shadows), the haze hides everything past 800 m and nothing is drawn beyond it, the land is drawn in tiles, and the animals only within 320 m. Measure before and after a change to the look, with the GPU time of the viewport (`RenderingServer.viewport_get_measured_render_time_gpu`); other programs using the graphics card make the numbers noisy.

## Playing every mission

`dev/missions/play_missions.gd` lets the bot play the whole of chapter 1 headless, much faster than real time, with the errands between the story missions, and prints how long each mission took and how many supermans it needed; it fails when a mission cannot be finished or takes far too long (DESIGN.md, section 16):

```
$GODOT --headless --path . --script dev/missions/play_missions.gd -- --pace=typical   # or few, many; --seed=N
```

## The dolphin models

The dolphins are two models of one rig: `scenes/sea/dolphin/dolphin.glb` (detailed, for Mira and anyone near) and `dolphin_far.glb` (light, for the distance).
Their unrigged sources are in `dev/rig/source/`; `dev/rig/rig_dolphin.py` adds the bones and the skin weights:

```
python3 dev/rig/rig_dolphin.py dev/rig/source/dolphin.glb scenes/sea/dolphin/dolphin.glb
python3 dev/rig/rig_dolphin.py dev/rig/source/dolphin_far.glb scenes/sea/dolphin/dolphin_far.glb
```

The gait (`scenes/sea/dolphin/dolphin_body.gd`) follows the studies of swimming dolphins cited at its top.
To look at the dolphin close up, from the angle of the game and from the side, over one bout of strokes:

```
$GODOT --path . --resolution 1920x1080 --script dev/pictures/dolphin_preview.gd -- preview.png [far] [turn]
```

## The icon and the packages

The icon of the game is rendered from its own models: Mira leaping from the sea of Lošinj (`dev/icon/render_icon.gd`). `dev/icon/make_icon.py` renders it, cuts it to a rounded square and writes `icon.png` (the window and Linux), `icon.ico` (the Windows executable), `icon.icns` (the macOS app) and `dev/packaging/web/favicon.ico` (for a web page of the game: Godot cannot export a C# game to the web):

```
GODOT=$GODOT venv/bin/python -I dev/icon/make_icon.py
```

`export_presets.cfg` exports the game for Linux, Windows and macOS into `build/` (ignored by Git), with the icons; it needs the export templates of Godot 4.6.2 .NET (Editor → Manage Export Templates). The coasts (`data/regions/*/coast.json`) are not resources, so the presets include them explicitly. On Windows the camera needs the extension next to the executable (`addons/CameraServerExtension/`), as in Baugenossen's `dev/package.py`.

On Linux, install an export for yourself with its launcher in the applications menu (`dev/packaging/linux/be-a-dolphin.desktop`, with the paths filled in) and the icon in the icon theme:

```
dev/packaging/linux/install.sh [<folder of the export>]   # default: build/linux; into ~/.local/share
dev/packaging/linux/install.sh --uninstall
```

## Checks

`dev/continuous_integration/precommit.py` runs every check; CI runs the same.
While we prototype, run only the formatting, lint and typing:

```
venv/bin/python dev/continuous_integration/precommit.py --prototype              # check
venv/bin/python dev/continuous_integration/precommit.py --prototype --overwrite  # fix the formatting first
venv/bin/python dev/continuous_integration/precommit.py                          # also LFS, the import, the sea on the autopilot and every mission
```

## The movement test

`dev/movement/movement_test.py` shows whether the vision sees the supermans and the elbow banks of a player lying on the floor (DESIGN.md, sections 5 and 17).

1. Put the camera on the floor or a low stool, about 2 m in front of where the head will be, looking along the floor.
2. The player lies on the belly on a mat, head towards the camera, hands at the temples and elbows out.
3. Run:

   ```
   venv/bin/python dev/movement/movement_test.py
   ```

It reads the body in two ways side by side, to find out which works better (`dev/movement/meters.py`):

* **pose** (green): the lift of the lower shoulder and the roll of the elbows (or the shoulders), from RTMO and RTMPose-t;
* **head+hands** (orange): the lift of the lower hand (or the head) and the roll of the line between the hands, from YOLOX.

On the left is the mirrored camera picture with the skeleton, a fin on each elbow, the boxes of YOLOX (the chosen head and hands thick), and for each way its resting line (thin) and the line to lift above (thick, white while above).
On the right, for each way: the counted strokes, the lift, Mira's speed and gait, and the bank (left side higher → turn right).
At the bottom, the lifts and the banks over the last 10 s, each over its own threshold (so 1 is the threshold for both), with a line at each stroke.

* `--camera N` picks another camera; `--rtmo-every N` runs RTMO every N frames (0: only when the player is lost).
* `--log` writes the poses as JSONL (numbers only) to `recordings/`; `--frames` also saves the video next to it.
  **Record only people who agreed, and for children their parents too. Never commit recordings**: git ignores `recordings/`.
* `--replay recordings/<name>.jsonl` replays a log (with its video, if there is one); `--fast` replays without a window and prints a summary.
  Every threshold of `dev/movement/meters.py` is an option, for the pose as it is and for the head and the hands with `hh-` in front (e.g., `--stroke-up 0.12 --hh-stroke-up 0.3`), so a recording can be replayed with other thresholds.
* Keys: q or Esc quits, r resets the meters, space pauses a replay.

## The map of the worlds

`dev/map/make_map.py` draws the Adriatic and the Aegean from Natural Earth (public domain) into `dev/map/adriatic_aegean.svg`, with the worlds of `data/worlds.json`; see DESIGN.md, section 11.
