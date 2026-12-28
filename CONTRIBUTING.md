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
$GODOT --path .                          # with the camera; the start screen (the sessions)
$GODOT --path . -- --no-camera           # with the keyboard only
$GODOT --path . scenes/tests/test_menu/test_menu.tscn   # the test scenes
```

The test scenes (`scenes/tests/`, as in *Bird Dog*) are the sea set up for one thing, through the settings exported by `scenes/sea/sea.gd` (`new_voyage`, `saves`, `players`, `autopilot`, `pace`, `start_at`, `shows_hud`) rather than through options on the command line: a new voyage, the bot playing by itself, and the sea started right in front of the jellyfish, a seahorse, a pen shell, a lobster, the sea fans, Oki, the fishing boat, the sailing boat, the ferry, the castaway, the ghost net, the cliffs of Cres, the rocky shore, the harbour of Veli Lošinj and Mira fainting (`vet`) (the times of day and the weathers have their own: `evening_test`, `night_test`, `lighthouse_night_test`, `bura_test` and `jugo_test`, through the settings `clock` and `weather`, which hold the time and the weather; `start_at`: a place, a character, `jelly`, `seahorse`, `pen_shell`, `lobster`, `gorgonian`, or `coast:<place>` for the coast nearest to a place, in whichever region has it, or `route:<region>` to swim along the route to a region); none of them saves. The Istria scenes start at the Brijuni, Pula's Arena, Rovinj, the dinosaur footprints, Porer, the mussel farm of Lim, Jadra, Perla, Banjole, Volme (in the bay of Paltana) and the bot playing in Istria; the Kornati scenes at Telašćica, Kirnja, Sali, the crowns of Mana, Mala Proversa and the bot playing there; the Šibenik scenes at the fortress of St Nicholas, the town, the mussel farm, Krapanj, the pier of Grebaštica (`pier:5`) and the bot playing there; the Vis scenes at Komiža, the Blue Cave, Medi, Stiniva, Palagruža and the bot playing there; the Dubrovnik scenes at the walls, the lake of Mljet, Ston, Gruž and the bot playing there (the menu scrolls); "Journey" swims the old route from Lošinj to Istria. `scenes/tests/rocks_test/` turns the boulders of the coast around up close. The test menu starts each in its own process (with the same options, e.g. `-- --no-camera`), and the checks start every one of them (the step `smoke`).

The game starts on the start screen (`scenes/start/start.tscn`, `StartScreen`): the sessions (`Session`, `scenes/rules/session.gd`), each a voyage of one or two players in a file of its own, `user://sessions/<id>.json` (on Linux `~/.local/share/godot/app_userdata/Be a Dolphin/sessions/`; the old `user://voyage.json` becomes a session once), with their dolphins (name, ♀ or ♂, body, look and fin nick), the sea as it was left and the second dolphin. A new session asks how many play and lets each player make a dolphin (`DolphinMaker`, shown live by `DolphinStage`; the looks are `DolphinLook`: one of the young bodies of the pods, the traits of `pod_dolphin.gdshader` and the nick, cut out of the fin by the shader). The sea plays `Session.current` (run on its own, the session played last) and saves into it after each mission, each rest and each level; Esc saves and goes back to the start screen. `dev/rules/test_sessions.gd` checks saving, listing, opening and deleting sessions, the players' words in the texts, and the second dolphin. `scenes/tests/start_test/` is the start screen with sessions of its own (`user://test_sessions`).

The texts name the first player with `{mira}` and the second with `{niko}`, and say `{she}`, `{She}`, `{her}` (her or him) and `{hers}` (her or his) of the first player (`Talk.names`, `Session.words`): never "Mira" or "she" for the player in a text, in the code or in the missions. `World.remark` fills them in by itself.

With two players (`players = 2`, or a session of two; `scenes/tests/sea_test/two_players_test.tscn`), the vision splits the camera picture into halves (`VisionService.SetPlayerCount`), the second player swims a dolphin of their own (`Partner`, `scenes/rules/partner.gd`: own hunger and experience, the catches count for both, carried back when farther than 140 m from Mira), and the screen is split one above the other (`SplitScreen`, each half with its own chase camera).

The keyboard always works: Space (or Up) is a superman, held down it holds the superman up; Left and Right bank (and pick an answer in a conversation); Esc saves and goes back to the start screen. With two players, the player on the left (the upper half of the screen) swims with W, A and D, the one on the right with Space and the arrows.
The options of the vision (`--players=`, `--log-pose`, `--record=<file>`, `--frames`) are those of `scenes/vision/vision.gd`.

To look at the game without playing it, `dev/pictures/screenshot.gd` takes screenshots (see the comment at its top; on a virtual display if you have `xvfb-run`, otherwise a window opens for a moment):

```
$GODOT --path . --windowed --resolution 1920x1080 --script dev/pictures/screenshot.gd -- \
  res://scenes/tests/sea_test/autopilot_test.tscn shot 5,30 --no-camera
```

## How the game is built

* `scenes/rules/` are the rules, with no drawing: `World` holds the whole game at sea and advances it with `step(dt, supermans, bank, holding)`; `Swimmer` (Mira's strokes, glide, bank and leap), `Hunger`, `Experience`, `Reputation`, `Creature` (everyone else, with a simple brain), `Fish` and `Shoal`, `TagGame`, `Conversation`, `Region` (the land, the distances to the coast, the depth and the way by water) and `Bot` (a player for the autopilot and the checks).
* `Weather` (`scenes/rules/weather.gd`) is the time of day and the weather in the rules (saved; a mission brings its own, `Mission.weather`); the bura pushes Mira (`Swimmer.drift`). `WeatherView` (`scenes/sea/view/weather_view.gd`) makes the look of it: the sun or the moon, the sky, the haze, the exposure (the night is dark by a low exposure, which darkens every shader alike) and the shader globals of `project.godot` (`[shader_globals]`: `to_sun`, `sun_colour`, `sky_colour`, `daylight`, `night`, `light_gain`, `sea_tint`, `scene_light`, `swell`, `whitecaps`, `wind`, `mira_at`, `mira_clear`) that the water, the sea bed, the life under the water, the fish, the far trees and the houses read; an unshaded shader takes the light of the time of day by multiplying with `scene_light` (`under_water()` does it for those that include it). `NightLights` (`scenes/sea/view/night_lights.gd`) draws the lamps of the waterfronts, the lighthouses' beams, the boats' lights and the plankton, all added to the picture (no lights of the renderer); a light of the night multiplies by `light_gain` to stay bright under the low exposure. `dev/rules/test_weather.gd` checks the clock, the free weather, the weather of the missions, the push of the bura and the saving.
* `Harbour` (`scenes/rules/harbour.gd`) is what the people of the harbours think of Mira (saved): it hears every `World.event` (`Harbour.notice`) and keeps the fondness of the fishermen and of the sailors, the fishermen's heat (up to three marks, which fade by themselves) and the show by the boats (leaps by a boat under way and bow rides in a combo, scored, the best kept). Fond fishermen toss her a fish by their boat, cross ones keep it; fond sailors cheer. The HUD shows the heat and the show under the map. `dev/rules/test_harbour.gd` checks it (precommit step `harbour`).
* The shadows without a shadow map (`Shadows`, `scenes/sea/view/shadows.gd`): `BirdShadows` (`bird_shadows.gd`, `bird_shadow.gdshader`) lays a soft bird on the water under each gull and vulture in the air, cast along `to_sun`; `BedShadows` (`bed_shadows.gd`, `bed_shadow.gdshader`) a soft oval on the sea bed under Mira and what swims within `Shadows.BED_REACH` of her, along the sun bent by the water, drawn before the water so that it veils them. The surf of the coasts is laid over what is drawn after the water (the life of the sea bed, the pebbles, the rock under the arches) by `under_water()`, from the shader globals `sea_distances`, `sea_noise` and `sea_half_size`.
* The stairs and the ladders down into the water: the ragged edge of the shore is pulled back where they come down (`Islands._carved`, from `Sights.stairs`, `Islands.more_stairs` = `Vets.stairs_of`) and the boulders keep off them (`CoastRocks._on_stairs`). `Ladders` (`scenes/sea/view/ladders.gd`) are steel ladders on both sides near the end of each pier (up the head of the T pier, not along the wall of `pier_5`) and a few along each town's quay (`Sights.ladders`), each the made `missions/pier_ladder.glb` (one multimesh; a ladder up a quay higher or lower than the model is stretched to it, its feet 1.8 m deep).
* `scenes/missions/` runs the missions as data, as in *Bird Dog*: `MissionRunner` knows no mission; the steps (`scenes/missions/steps/`) are typed resources with `begin`, `update` and `target`; the data classes are in `scenes/missions/data/`.
* `scenes/sea/` draws it: `sea.tscn` (the camera, the water, the sea bed, the islands, the dolphins and everyone else) and the HUD.
* `data/regions/<region>/region.tres` is what lives in a region (the characters, the shoals, the treasures, the coves, the towns with their piers, the lighthouses, the sights such as Pula's Arena, and `exits`: where the migration route to each neighbouring region starts); `data/missions/*.tres` are the story missions (by number) and the errands. Edit them in the Godot inspector or as text; the ids are stable forever, since the saves refer to them. The ids of the places and characters are unique across all the regions.

## The regions and the journeys

One region is loaded at a time (`World` is built from one `RegionData`). `Regions` (`scenes/rules/regions.gd`) knows them all: which region a place or a character is in, which regions are open (Lošinj, and every region a mission done or running `opens_region`), and the way from region to region over their `exits`.

* **A step in another region is "away"** (`MissionRunner`): it does not begin; the arrow points to the start of the route there and the objective reads "The old route to Istria and Brijuni". It begins when Mira arrives.
* **Visitors** (`Visitors`, `scenes/rules/visitors.gd`): a character of a region with `after` (a mission id) is there only while that mission runs and after it, and one with `until` only until that one is done (the sponge divers in Sali, the ghost net of Mala Proversa, Zora and Stina in Lošinj); `World.step` shows and hides them. Where a story waits elsewhere, a visitor who is not there does not count. A giver who lives in two regions (Stina, Zora, Bodo, Vranka, Lada) offers in each only the errands of that region (`Mission.region`). A visitor has luck of its own (its own random numbers), so that adding one does not change where everything else starts.
* **The journey** (`Journey`, `scenes/rules/journey.gd`): when Mira, swimming freely (no conversation, nothing carried, no tag), comes within 30 m of the start of a route to an open region (after having been 80 m away from it, so she does not bounce back on arrival), the world is saved (`WorldSave`), the other region's world is made from it, and Mira arrives at the start of the route back, facing in. The missions keep their steps, time, reputation and everything else; the homes moved by missions in a region not loaded are kept (`homes_elsewhere` in the save). In the game (`JourneyView`) the screen fades to deep blue with the route's name, the scene reloads with the other region, and the save remembers the region.
* `start_at = "route:istria"` (a test scene) starts swimming towards the route there, opened.

To add a region: add it to `REGIONS` in `make_region.py` (its box, scale, islands, places; with `"rocks"` for islets the coastline lacks, `"close": "box"` when the mainland runs out of the box), its towns to `make_towns.py` (with `"region"`), write `region.tres` (as Istria's), add the exit to the neighbour's `exits` (and a `route_<region>` place in both), and the test scenes. Then check the ways by water between its places (`dev/missions/ways.gd`): a table of how far each place is from each other one, which should be about symmetric; a way much shorter than the line between two places, or very different there and back, is a strait too narrow for the way (it keeps 14 m from the coast) that `way()` cannot pass, and it then falls back to the straight line over the land.

```
$GODOT --headless --path . --script dev/missions/ways.gd -- --region=kornati
```

## The coasts of a region

`dev/map/make_region.py` makes `data/regions/<region>/coast.json` from the coastline of OpenStreetMap (© OpenStreetMap contributors, ODbL; see `data/regions/LICENSE`): it downloads the coastline of the region's box from the Overpass API once into `.cache/map/`, joins it into islands, scales it down (Lošinj eight times, Istria twelve: a mission should take minutes), simplifies it, and places the places of the missions (by their longitude and latitude in the script) in the sea in front of their coast.

```
python3 dev/map/make_region.py --region losinj
python3 dev/map/make_region.py --region istria
python3 dev/map/make_region.py --region kornati
python3 dev/map/make_region.py --region sibenik
python3 dev/map/make_region.py --region vis
python3 dev/map/make_region.py --region dubrovnik
python3 dev/map/make_region.py --region korcula
```

A mainland cut by the box (Istria) is closed round the outside of the box (`"close": "box"`), not straight across, which would leave a triangle of sea inland. An islet the coastline lacks (Porer) is a ring of `"rocks"`. The named islands are kept however small. At 1:12 a strait of a few hundred metres is a few metres wide: `"open"` widens it (the coast within a radius of a point is pushed out to a ragged circle; Mala Proversa, the channel of St Anthony), `"drop"` leaves out the islets that contain the given points (the mouth of Telašćica), and `"pinch"` closes the creeks and cuts the capes narrower than so many metres (a swimmer could not turn in such a creek, and the way by water, sampled on a grid of 16 m, does not see such a cape). An island far from the others is `"move"`d nearer before it is cut by the box (Svetac and Brusnik, by Vis), and one out of the box altogether is downloaded by itself and set down nearer (`"extra"`: Palagruža); `"channels"` cuts a channel too thin for the scale along its axis, as wide as the way by water needs (Soline, into the lakes of Mljet), and `"exact"` places are left where they are rather than moved out to sea (in the lake). With `"open_near"` (Istria) a widening touches only the coast near it; without it (the Kornati, Šibenik) every ring is simplified again, as they were made. The way by water goes from cell to cell of its grid (`Region.GRID`, 16 m from the corner of the box), each at least 14 m from the coast, and never diagonally past the land: the mouth of the bay of Paltana (Banjole and Volme) is widened along such a chain of cells. A place is moved out to 25 m from the coast at least, or as far as its third number says (Volme, in a bay narrower than 50 m). When a region's box grows (Šibenik, for Grebaštica), keep its middle and grow its half size by whole cells of 16 m: then nothing placed in metres moves (the caves, the lighthouses) and the grid of the way stays where it was, so the old ways through the narrow straits stay open.

## The towns of a region

`dev/map/make_towns.py` makes `data/regions/<region>/towns.json` from the buildings of OpenStreetMap (ODbL, as the coasts): it downloads each town's buildings from the Overpass API once into `.cache/map/towns_<box>.json` (it needs the coastline that `make_region.py` downloaded) and lays the town out in the metres of the game. The coast of the game is eight times shorter than the real one but the houses are real size, so a town is a condensed waterfront:

* The houses that see the sea (the front row: within 45 m of it, nothing between) keep their real order along the shore, mapped onto the coast of the game by where they are along it and spread 2.6 times along it from the town's middle (`SPREAD`), each where the row has room (side by side, a long footprint split into houses of about 8 m), their fronts 5 m in from the coast.
* The landmarks stand nearest the place their real footprint maps to (as far up from the sea as they really are, a fifth), turned along their real long axis, their front to the sea; the rows behind are sampled from the real buildings, each at its place along the shore and the farther up the slope the farther it is from the sea.
* Each house is the model of the kit of the town's style (`KITS`: Lošinj's harbour houses, the stone village houses, Susak's houses) whose width and storeys (in its name, `_w8_s3`) best match its footprint (storeys from `building:levels`, else from its size), scaled ±12 % to its width, in the colour of `building:colour` or of the town's palette (`PALETTES`). Everything stays 3.5 m in from the coast and clear of everything else.

```
python3 -I dev/map/make_towns.py --region losinj
python3 -I dev/map/make_towns.py --region istria
python3 -I dev/map/make_towns.py --region kornati
python3 -I dev/map/make_towns.py --region sibenik
python3 -I dev/map/make_towns.py --region vis
python3 -I dev/map/make_towns.py --region dubrovnik
python3 -I dev/map/make_towns.py --region korcula
```

The towns outside Lošinj are built from the kits made for them (2026-12-27, one atlas shared by all three, `KITS` in `dev/map/make_towns.py`): the Istrian kit (`istrian_house_*`, plastered and repainted by `*_plaster_mask.png`) for Pula and Rovinj (style `istrian`) and for Fažana, Medulin, Banjole, Volme and the harbour of Brijuni (`istrian_village`, lower, with Lošinj's village houses behind); the Dalmatian kit of bare stone (`dalmatian_house_*`) for Šibenik, Vis, Dubrovnik and Gruž (`dalmatian`) and for Sali, Zlarin, Prvić, Krapanj, Grebaštica, Komiža, Pomena, Ston, Lopud, Cavtat, Lumbarda, Vela Luka and Orebić (`dalmatian_village`); Korčula's own (`korcula_house_*`, with Dalmatian houses among them, and `korcula_wall_tower` as a landmark at two round towers of its walls). Their landmarks stand as sights of the regions (`RegionSights`): Pula's Arena and Rovinj's St Euphemia; Šibenik's fortress of St Nicholas, its cathedral and the mussel farm of the Krka; the tower of Komiža, the walls of Dubrovnik, Lovrijenac, the monastery of Mljet and the oyster lines of Ston; St Mark's cathedral of Korčula and the Franciscan monastery of Badija (`data/regions/korcula/region.tres`). After a change to the kits, run `python3 -I dev/map/make_towns.py --region <region>` for each region (it reads the buildings cached in `.cache/map/`).

The models (in metres, +Y up, the front to +Z, the origin on the ground in the middle of the footprint, the walls 0.5 m below it; one atlas each) were made from the prompts in `~/Downloads/be-a-dolphin/towns/` (the pack `adriatic-losinj-architecture-28-assets`, with front, side, back and top previews of each):

* The kit (`assets/models/towns/`), each with `<model>_plaster_mask.png` (white where the plaster is, which `house.gdshader` paints in the house's colour; Susak's keep their own colours): Lošinj's harbour houses `losinj_house_w6_s3` (679 triangles), `_w8_s3` (1,244), `_w8_s4` (1,586), `_w10_s3` (2,253), `_w12_s4` (2,853), `_w14_s2` (a boat shed, 704) and `losinj_house_corner_w9_s3` (1,412); the village houses `village_house_w6_s1` (198), `_w7_s2` (438), `_w9_s2` (with a pergola, 1,038), `_w9_s2_stair` (546), `_w12_s2` (a double house, 876), `_w6_s2_attached` (438) and `_w5_s1_shed` (90); Susak's `susak_house_w5_s1` (198), `_w6_s2` (546), `_w8_s2` (606), `susak_house_pair_w12_s2` (876) and `susak_house_row3_w18_s2` (1,314).
* The landmarks (`assets/models/landmarks/`): `veli_losinj_st_anthony_church` (with its bell tower, 2,108), `veli_losinj_kula` (2,541), `rovenska_st_nicholas` (1,960), `mali_losinj_mala_gospa` (2,609), `osor_cathedral_and_bell_tower` (2,516), `nerezine_franciscan_monastery` (3,565), `susak_st_nicholas` (1,960), `unije_st_andrew` (1,960) and `ilovik_sts_peter_and_paul` (2,059). Their shapes are approximations of the real buildings (the towers' tops especially), their turn a guess along the real footprint.

`Towns` merges each model's parts into one mesh: a town draws one multimesh per model of the kit and one mesh per landmark.

The atlases of the pack are grids of 5 × 5 flat swatches, one per material (the eight plasters, the stone, the trim, the roof, the shutters, the wood, the glass, the iron...: `KEYS` in the pack's `source/build.py`, in that order, row by row), each face of a model mapped onto a whole swatch. So `house.gdshader` takes from the atlas only what a pixel is made of. The look comes from seamless photographic textures laid on at the scale of the world (`assets/textures/towns/`), with the weather added in the shader: damp and dirt at the foot of the walls, rain streaks, faded blotches, the shade under the eaves (`Towns._eave`: where the roof's swatch comes lowest), a plinth on most houses, stone quoins on the corners of some (not on the models whose box is not their shape, `Towns.NOT_BOXES`), a warm light thrown up from the ground into the shade, and a little difference from house to house. The foot of the wall, the plinth and the shade of the lanes are measured from the ground where the wall meets it (the second map of `Towns.ground_map`), since a house on a slope stands on its lowest corner and is sunk deeper on its upper side. The glass reflects the sky. The textures are `Towns.DETAILS`:

* `plaster`, `stone` (the stone, the paving, the plinths) and `roof` (the curved tiles): `plaster_albedo.png`, `limestone_albedo.png` and `roof_tiles_albedo.png` (1024², 2 m × 2 m of wall or roof, seamless, made from the prompts in `~/Downloads/be-a-dolphin/towns/textures_prompts.md`; the pack `adriatic-town-textures`). Without one of them, it is the texture cut from the older models of the game: `plaster_kit.jpg` (`coastal_chapel_2`'s plaster), `limestone_kit.jpg` (`coastal_chapel_1`'s limestone) and `roof_tiles_kit.jpg` (a seamless crop of the tiles of `stone_house`'s atlas, 5.2 m × 2.3 m).
* Their mean colours are measured when they load, so a new texture only changes the detail. The colour of each house stays its own.

## The models of the animals and the boats

The animals, the boats and the things other than the dolphins are simple shapes built in `scenes/sea/view/models.gd` (the animals and the boats, `Models`), `thing_models.gd` (the litter, the treasures and the things of the missions, `ThingModels`) and `water_models.gd` (the nets, the marker buoys, the wrecks and the crevices, `WaterModels`) until their models exist; `creature_motion.gd` (`CreatureMotion`) moves them. A model goes into `assets/models/<name>.glb` (in metres, +Y up, the front to +Z, its parts as separate objects named as in the prompts), with the names in `Models.FILES`; the game picks it up instead of the shape and scales it to the creature's length. Made so far: `kora_turtle`, `jegi_conger`, `blue_shark`, `gull`, `griffon_vulture`, `research_boat` (the yellow boat), `fishing_boat`, `sailing_boat`, `ferry`, `castaway`, `ghost_net`, `marker_buoy`, the wrecks (`roman_wreck`, `steamship_wreck`), the treasures (`amphora`, `ship_bell`, `anchor`, `sailor_box`), the litter (`plastic_bag`, `bottle`, `garbage_01_water_bottle` to `garbage_10_six_pack_rings`), the houses (`stone_house`, `stone_house_2` to `_4`, `harbour_house_1` to `_5`, `house_row`; replaced by the towns of OpenStreetMap, see "The towns of a region"), the bell towers (`bell_tower` to `_4`), the piers (`pier`, `pier_2` to `_6`), the lighthouses (`lighthouse_2` to `_6`), `swing_bridge`, the crevices (`eel_crevice`, `eel_crevice_2` to `_4`, `_6`), the octopuses (`octopus`, Oki, and `octopus_2` to `_6`, rigged: see below) and `cliff_set`. The ferries and the sailing boats of the pack `adriatic-ferries-and-sailboats-20-assets` lie in `assets/models/boats/` (`ferry_01_double_ended_island_ro_ro` to `ferry_10_dayliner_catamaran`, `sailboat_01_cruising_sloop` to `sailboat_10_sport_trimaran`; 1,100 to 4,000 triangles, one atlas each, the waterline at their origin), one for each of the boats `ferry_01` to `ferry_10` and `sailing_3` to `sailing_12` of the region (each on a route of its own, with the width of its hull, `beam`); their parts are merged into one mesh (`Models.merged_mesh`, one draw call), so their sails do not flutter. A model whose origin is not at its waterline has its height in `Models.WATERLINES`. `CreatureMotion.swim` moves their parts (Kora's flippers, the shark's tail, the wings, the sails; of the made animals of the missions, by the names of their parts: the wings of the shag and the falcon, Perla's flippers, Medi's, the devil ray's wings and tail, the sunfish's two fins) about pivots where the parts meet the body; the made animals of one piece (the grouper, the tuna, the fin whale: `Models.SWIMMERS`) swim with their whole body in `swimmer.gdshader`, the whale up and down. The things of the missions rock on the swell (`floater.gdshader`), the wall of the ghost net of the Kornati and the mussel farms (`RegionSights.HANGING`) hang from their floats and move with the water as a fishing net does (`net.gdshader`). To look at them moving close up: `dev/pictures/creatures_preview.gd` and `dev/pictures/floaters_preview.gd` (run as `litter_preview.gd`, below); Godot makes the lower-poly levels of detail of every model on import and draws them when the model is small on the screen.

The castaway (the child fallen overboard, `castaway.glb`) is rigged by `dev/rig/rig_castaway.py` from its unrigged source in `dev/rig/source/` (17 bones; each vertex bound to the nearest bones of its part of the body) and moved by `CastawayMotion`: treading water (sculling hands, a slow kick, the head bobbing at the surface), waving now and then, and holding on when Mira tows the child. The wave is real motion: an average cycle of trial 143_25 of the CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu, free for any use), retargeted to the rig by `dev/rig/wave_from_mocap.py` into `assets/motions/castaway_wave.json`. To look at it from the front, the side and above, and towed:

```
python3 dev/rig/rig_castaway.py dev/rig/source/castaway.glb assets/models/castaway.glb
python3 dev/rig/wave_from_mocap.py dev/rig/source/cmu_143_25.bvh assets/motions/castaway_wave.json
$GODOT --path . --windowed --script dev/pictures/castaway_preview.gd -- castaway.png
```

A boat under way that runs into Mira (the ellipse of its waterline, from its length and `beam`; not while she leaps, nor while she talks with somebody) sends her straight to the veterinarian (`Care.BOAT_HURTS`), and she is warned of a boat coming at her (`Boats`); a boat under way is not pushed aside by her, nor does a boat at rest steer away from her (one waiting for a child fallen overboard). A boat on its route counts a place as passed when it comes no nearer to it for a minute (a place by the shore that a big ship cannot reach). `dev/rules/test_boats.gd` checks the routes, a hit, a boat at rest, a leap, the warning, and the bot keeping out of their way. Bitten, she swims by herself to the nearest cove along the way by water (`World._flee_next`, around the capes and quays), and rests where she is if she hasn't reached it in a minute (`World.FLEE_LONGEST`): the game never holds the player longer. A shark's bite and a mauve stinger's sting hurt Mira (`Care`: her health, shown under her reputation, comes back slowly, faster as she rests). Out of health she faints: the screen goes dark, and she wakes in the water before the nearest veterinarian (one at each of `RegionData.vets`, standing on stone stairs down into the water: `Vets`), who kneels and holds her, treats her and lets her swim off out to sea, waving. `dev/rules/test_vet.gd` checks the veterinarians' places, a sting, fainting, waking by the nearest one, being held and healed; the test scene `vet_test` starts with Mira fainting.

The water sports (`Watersports`, `scenes/sea/view/watersports.gd`; the pack `be-a-dolphin-watersports-10-rigged-assets` in `assets/models/watersports/`: `watersports_towboat`, `water_skier_01`, `_02`, `wakeboarder_01`, `_02`, `windsurfer_01` to `_05`, rigged, about 3,000 triangles each). The ski boats are boats of the rules (`ski_boat_losinj`, `ski_boat_korcula`, `ski_boat_sibenik`, `wakeboard_boat_istria`, `wakeboard_boat_dubrovnik`), towing up and down a straight lane between two places (`*_ski_*` in `dev/map/make_region.py`) at the speeds of the guides (10 and 9 m/s); under way they cut Mira as every boat does, and their bow wave carries her. `dev/rules/test_boats.gd` checks that each lane keeps 25 m from the coast and 60 m from every other place of its region (where the missions send her). The view adds the rider: on the boat's track, a rope's length (15 m) behind the tow point (the low eye for a skier, the tower for a wakeboarder), cutting across the wake and back (every 6 s, every 8 s), rolling into the cut as the sideways pull asks, leaning back from the rope; a straight rope is drawn from the handle to the boat (the skinned rope of the models bends). The rider sinks when the boat slows, and goes home at night. The windsurfers are only to look at (the rules know nothing of them): three at each `*_windsurf` place (Čikat, Premantura, Viganj, Jadrija), sailing a loop across the wind (the beam reach), the bura or the jugo as these blow, else the maestral from the north-west, mirrored on the other tack so that the sailor stands to windward, hanging out with the rig. The lean of riders and windsurfers is real motion: no free capture of water sports exists, so it is the nearest one, CMU trial 19_04 (a person dragged by the hand who leans away, 8 to 21 degrees, swaying), measured in the frame of the pull by `dev/rig/tow_from_mocap.py` into `assets/motions/tow.json` and played forwards and backwards. To look at them: the test scenes `watersports_test.tscn` (the ski boat of Čikat) and `windsurf_test.tscn` (Viganj).

```
python3 dev/rig/tow_from_mocap.py dev/rig/source/cmu_19_04.bvh assets/motions/tow.json
```

The snorkellers and the scuba divers (`Divers`, `scenes/sea/view/divers.gd`; the pack `be-a-dolphin-10-rigged-divers` in `assets/models/divers/`: five scuba divers `diver_scuba_*`, three grown-up snorkellers `diver_snorkel_red`, `_striped`, `_naturalist` and two children in vests `diver_snorkel_child_*`, one 21-bone skeleton, coloured per vertex, drawn over the water with `diver.gdshader`) are only to look at: the traffic's bathers (`Traffic`) are drawn as snorkellers (two in five children), its divers at the wreck as scuba divers; the rules keep their hours and the shark that sends them out, the view where and how they swim (Sea draws no view of its own for them). Each wanders slowly about the place the rules give it, a diver between the bed and the surface, and keeps its distance from Mira (`Divers.steer`): it watches her (turning to face her, the head following her); when she comes nearer than some metres, or heads for it fast (foreseen 3.5 s ahead), it dodges, sideways out of her path and away, quickly, a diver also out of her depth, a snorkeller with the crawl; never onto the land (`Divers.keep_off`), and never so near that she touches it (`Divers.keep_clear`). A shark within 45 m sends everyone off at full speed, looking back at it, a diver also rising (`Divers.flee`); when the rules send them out of the water, the bathers swim to the nearest shore and the divers up beside the dive boat before they go (at most 150 s). Calm at a distance, the divers show her the OK sign, point her out or photograph her, and the children tread water and wave; a grown-up snorkeller now and then duck-dives to look at the bottom; the divers breathe out every 4.5 s, a burst of bubbles rising to the surface (`bubble.gdshader`). The strokes are real motion (`DiverMotion`): no free capture of diving or snorkelling exists (a search of the CMU, HDM05, SFU, Bandai Namco, 100STYLE databases; SwimXYZ is synthetic), so they are the CMU swimmers, subjects 125 and 126 (`dev/rig/source/cmu_swim/`), who swam the strokes prone on a stool: `dev/rig/divers_from_mocap.py` cuts the breast stroke, the crawl and the crawl's flutter kick into cycles, averages them (53, 34 and 125 cycles) and writes the directions of the bones in the frame of the hips to `assets/motions/divers.json`; `DiverMotion` turns each bone to its direction from the hips out (as `VetMotion`), mixed per bone with the pack's own clips (the folded arms of the glide, the hover, the float, treading water, the gestures). The divers frog-kick with the breast stroke's legs and dart off with the flutter kick, widened twice about its mean and brought in line with the body (the stool cut the subjects' kicks short and let their legs hang), the ankles and the fin blades stretched along the shins; the children swim the breast stroke with their heads up. `dev/rules/test_divers.gd` checks the dodging (she passes wider than straight through, a diver leaves her depth), the calm and the return to the anchor, the flight from a shark and the swim out in every region, the coasts of every region, the figures and the strokes. To look at them: the test scenes `snorkel_test.tscn` and `divers_test.tscn`, and the gaits:

```
$GODOT --path . --windowed --display-driver x11 --script dev/pictures/divers_preview.gd -- divers.png diver_scuba_blue
$GODOT --path . --windowed --display-driver x11 --script dev/pictures/divers_dodge.gd -- dodge snorkel_test 8 1.0 --no-camera
python3 dev/rig/divers_from_mocap.py dev/rig/source/cmu_swim assets/motions/divers.json
```

The veterinarians (`veterinarian_01.glb` to `_11`, eleven people) are made from their generated sources in `dev/rig/source/veterinarians/` by `dev/rig/vet_rig.py`. The generator coloured them by projecting three photographs (front, left side, back) but gave every triangle the front or the back one, smearing the sides; the script maps each triangle into the photograph that sees it best (depth buffers, the side one mirrored for the right side). It rebinds what the generator bound to the wrong part of the body (the hips to the hands hanging by them: nearest bone capsules, strays by their neighbours, and test poses in which a part is turned, whose torn triangles go), and adds the bones of the fingers (the mittens of the models: the four fingers together at the knuckles and the middle joints, and the thumb). `VetMotion` moves them from motion capture (CMU trials 23_03, kneeling down to comfort someone, and 141_16, waving hello, by `dev/rig/vet_from_mocap.py` into `assets/motions/vet.json`), retargeted bone by bone by the least turn from the posed parent (no twist); the fingers curl as measured of relaxed hands (Neff and Seidel 2006), flat on her as they stroke her and open as they wave, trailing the hand; the wave is played at half the capture's speed (people wave at 1.5 to 3 Hz: Panteris et al. 2020). To look at them, and to make them anew:

```
python3 dev/rig/vet_rig.py dev/rig/source/veterinarians assets/models
python3 dev/rig/vet_from_mocap.py dev/rig/source/cmu_23_03.bvh dev/rig/source/cmu_141_16.bvh assets/motions/vet.json
$GODOT --path . --windowed --script dev/pictures/vet_preview.gd -- vets.png 05
```

The wrecks lie on the sea bed (`Sea.WRECKS`: the Roman ship off the outer coast in 9 m of water, the bow of the steamship off Srakane in 17 m), with the old anchor and the sailor's box beside them (`Sea.BESIDE_WRECKS`), drawn as the bed is, through the water (`sunken.gdshader`), each under a yellow marker buoy that rocks on the waves (`buoy.gdshader`); two more buoys mark the ends of each set net. The amphora and the ship's bell float as treasures with their models (`ThingModels.TREASURES`). The litter is twelve kinds of plastic (`ThingModels.LITTERS`: each piece picked by its place in the list of things, each drawn larger than made, to be seen from afar), moving with the water in layers of vertex animation (after Crysis, GPU Gems 3 ch. 16, and Abzu), each piece in its own rhythm by where it floats. A bag moves as thin film does (`bag.gdshader`): its middle nearly still and its edges free, it breathes in and out, a billow runs along it like a wave along a flag, its handles flutter and the whole bag rocks. The flat film (the snack wrapper, the torn bag, the six-pack rings: `film.gdshader`) lies on the water and drapes over a small swell; a billow runs along it like a wave along a flag, pulled back along the wave so that it bunches, its corners and torn edges flutter, and it turns slowly; it rises from the water and never sinks under it (the water does not move with it). The rigid pieces (the bottles and the cup on their side, the piece of crate and the cap flat: `floater.gdshader`) roll and pitch about their middle as the swell passes. To look at them all close up (a sheet of frames): `$GODOT --path . --windowed --display-driver x11 --script dev/pictures/litter_preview.gd -- litter.png`.

The nets move with the water (`net.gdshader`, by the position of each vertex alone): the set nets of the fishermen (`net.glb`, off the places in `Sea.NETS`) hang from their floats and flutter like flags, waves running along them, bellied out by the current; the ghost net (`ghost_net.glb`) is a heap that stirs a little.

The fish (`Models.FISH_FILES`: one mesh each, and five variants of each in `assets/models/fish/<kind>_02..06.glb`: slender, robust, pale, dark and young) are drawn many at once by `FishViews` (`scenes/sea/view/fish_views.gd`: a `MultiMesh` per model, every fish keeping one model for life, the variants sized by their kind's own model so that the young stay small) with `scenes/sea/view/fish.gdshader`, which bends the body in a wave toward the tail (up and down for the flatfish) and gives every fish its own shade, brightness and mottling, a darker back, a paler belly and a silver glint in the sun, so that no two fish of a shoal look alike. To look at every kind:

```
$GODOT --path . --resolution 1920x1080 --script dev/pictures/fish_preview.gd -- fish.png
```

With `variants` after the file name, each kind's model and its variants side by side. The blue sharks and the conger eels have five variants too (`assets/models/sharks/`, `assets/models/congers/`, `Models.VARIANTS`): a shark (or an eel that is not a character) gets one of them or the model, its parts renamed as the model's so that it swims alike.

## The caves and the arches

The sea caves are data: `data/regions/<region>/caves/<id>.tres` (`CaveData`: the mouth at sea and the way in, the experience level from which Mira may dive in, the passages as nodes and links in metres from the mouth, x to the right and y in, a node's radius making it a chamber, the mouths, the cracks of light in the roof, and what the cave holds: `conger`, `jegi`, `lobsters`, `lost`, `air` or `through`; `treasure` makes the lost thing a treasure of the region, which Mira takes in her beak there instead of finding it at sea). `Cave` (`scenes/rules/cave.gd`) lays the passages under the cliff as capsules melted together and is the region Mira swims in while inside (a `Region`, so that `Swimmer` slides along its walls as along a coast); `Caves` (`scenes/rules/caves.gd`, stepped by `World.step` before Mira swims) dives her in when she swims into a mouth with a stroke (never when she glides past it), clicks, keeps her breath and turns her back in time, and rewards the finds once. A mission sends Mira into a cave with a `CaveStep` (`cave`, `find`, and the `character` who is not at home outside meanwhile): the arrow points to the mouth, the bot swims in front of it and in with a stroke, and in the cave goes for that find first ("Jegi's cave"). The rock arches are `data/regions/<region>/arches.tres` (`ArchesData`); `RockArches` makes their legs land to Mira. `CaveView` draws the cave by sonar (`sonar.gdshader`: one pass at half the size of the screen, from the capsules of the rules; the 3D sea is not drawn meanwhile) and `RockArchViews` builds the arches from the rock of the coasts; below the water their stone is drawn a second time, over the water as the life of the sea bed is (`rock_under.gdshader`: greener and darker with depth, veiled by the sea), since under the half see-through surface alone it looked like a sheet of glass; the legs reach down into the sea bed (`RockArchViews.FOOT`) and fade out below 2 m. Where the water meets rock (`water.gdshader`), it thins out along the coast to the clear turquoise of the shallows, and foams in a broken ring round the legs of the arches (`Sea.ARCHES`); it does not read how deep it is from the depth of what was drawn before it (`hint_depth_texture`), which cost the UHD 630 5 ms, and would take Mira just under the surface for rock. The swell calms near the coast. The boats under way leave wakes (`Sea._draw_wakes`, `wake.gdshader`: the trail, the two arms at some 19 degrees and the bow wave), each on a quad of its own over the water, so that only the pixels of the wake pay for it (worked out by the water for every pixel, they cost 4 ms), faded out far off where their thin lines would only flicker. `dev/rules/test_caves.gd` checks that every cave lies under the land with its mouths clear at sea, that what it holds can be reached and swum back from on one breath, that an explorer finds it all and comes out, that a player steering anyhow never passes a wall, touches one less than a third of the time (the passages are wide for children) and comes out before the breath runs out, and that Mira swims through every arch and never through its legs. The test scenes `cave_test`, `cave_mouth_test` (diving in), `cave_through_test` and `arch_test` start there (`start_at`: `cave:<id>`, `mouth:<id>`, `arch:<n>`).

## The small life of the sea

`Drifters` (`scenes/rules/drifters.gd`) holds the rules of the small life: jellyfish in their blooms (they sting Mira when she swims into them, never while she leaps), seahorses and pen shells in the meadows, lobsters on the rocky floor (they face Mira and flee backward with a flip of the tail when she comes too fast), and the sea fans on the cliffs. Where they live is in the region's data (`blooms`, `seahorses`, `pen_shells`, `lobsters`, `gorgonians`: a place and how many). `SmallLife` (`scenes/sea/view/small_life.gd`) draws them, each kind as one `MultiMesh` with a shader of its own; they live under the water, so they are drawn over it, veiled toward the colour of the sea by hand.

* **The jellyfish** (`JellyRig`, `jellyfish.gdshader`) are rigged at their tentacles: the rig finds the eight long tentacles and the four oral arms of the model and cuts each into ten segments. For the nearest six jellies, the tentacles are chains of points in the water (Verlet, with drag toward the flow, keeping their length and bending only a little): the water flows down from the beating bell, rolls in a ring vortex below it, swirls in slow eddies, and is pushed aside by Mira's wake. The offsets go to the shader in a float texture; the other jellies wave procedurally. Tentacles thinner than a pixel and a half are drawn that wide, fainter in proportion, so that they stay unbroken lines instead of dots (the width of a pixel at each jelly is computed on the CPU).
* **The weevers** (riba pauk, `assets/models/weevers/`): lying in the sand of the shallows where the region puts them (`weevers`: a place and how many; `Drifters`, no deeper than 3 m), drawn bigger than in life so that they can be seen from the surface, lit and veiled as the crevices. Swimming over one (not leaping) gets its spines: all of Mira's health, so she faints and wakes at the veterinarian (`Care.WEEVER_HURTS`); she is warned when she comes near one, and the bot swims round them. `dev/rules/test_weever.gd` checks it; `scenes/tests/sea_test/weever_test.tscn` starts in front of one.
* **The lobsters** (`LobsterRig`, `lobster.gdshader`) are rigged at their ten legs: the rig splits the model into its pieces (the legs reach the floor, the feelers are in front, the tail behind) and the shader walks the legs in a wave from back to front, each pair half a step after the other side, folds the knees, sways the feelers and flips the tail.
* **The sea fans** (`gorgonian.gdshader`) are the one model, made different by the shader: every fan is cut to its own wavy outline around its foot, bowed and twisted, swaying, in one of four colours (red, purple, red with yellow tips, yellow); 3 to 5 fans grow from one foot into a colony.

To look at the jellyfish (still, or in Mira's wake) and at a lobster walking and fleeing:

```
$GODOT --path . --resolution 1920x1080 --script dev/pictures/jelly_preview.gd -- jelly.png [wake]
$GODOT --path . --resolution 1920x1080 --script dev/pictures/lobster_preview.gd -- lobster.png
```

To start the game right in front of one of them, open its test scene (see above).

* **The seagrass** (`Seagrass`, `seagrass.gdshader`): patches of Posidonia (`posidonia_patch.glb`) grow where the sea bed is painted as a meadow (the same noise and depths as `sea_bed.gdshader`), on a grid gathered around Mira as she swims. They sway the way grass does in games, in the vertex shader (GPU Gems, "Rendering Countless Blades of Waving Grass"; GPU Gems 3, ch. 16): every vertex goes with the flow by the square of how far along its leaf it is (the model's second UV), and as much lower, so the leaves hardly stretch. The flow is the to-and-fro of the waves travelling across the meadow, the current with its gusts (a moving noise), a flutter of each leaf, and Mira's wake. The near patches have half their leaves; the far ones only some (`Seagrass.leaves_of`, by a number of each leaf that `dev/rig/rig_posidonia.py` writes into the model's colours) and sway the cheap way, with the waves and the current alone. To look at a patch swaying, from the side, from above, and with Mira passing over it: `$GODOT --path . --windowed --script dev/pictures/seagrass_preview.gd -- seagrass.png`.
* **The life of the bed** (`SeabedLife`, `seabed.gdshader`; `assets/models/seabed/`): algae, sea stars, sea urchins and sea cucumbers, each where it lives (the urchins, the red stars and the brown and red algae on the rocks of the shallows; the pale stars, the sea cucumbers and the green algae on the sand; a few sea cucumbers in the meadows), on a grid round Mira as the seagrass, one `MultiMesh` a model, drawn bigger than in life. The algae sway as the seagrass does: both take the flow of the sea (waves, current and gusts, flutter, Mira's wake) from `sea_flow.gdshaderinc`, so that a meadow and the algae beside it move as one sea; each vertex goes with the flow by the square of its height up the plant.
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

## The systems that answer each other

The list in TODO.md brings the sea closer to GTA2's city: systems of the rules that react to Mira and to each other, each with a rule test run by the `systems` step of precommit.py.
Every system hears every event (`World.event` passes it to `notice`; an event raised while others are noticed is heard too, at most five deep) and is advanced by `World.step`, and its state is saved (WorldSave).

* `PodMood` (`scenes/rules/pod_mood.gd`): the island pod glad or glum (0 to 100, back to 50 by itself). Glad, its young escort Mira four reputation steps earlier and its dolphins leap beside her shows (`pod_leap`, more points in Harbour); glum, no escort, and Luna says how to cheer it up. A face by the portrait.
* `Rangers` (`scenes/rules/rangers.gd`): the marine park's patrol boat (a Creature with the id `rangers`, its route from the pod's home past the towns). Fond for litter, rescues and chased sharks; called by `boat_tearing`, they sail to that boat and slow it down; near the fishermen's boat the heat cools twice as fast; fond, a badge by their boat.
* `Townsfolk` (`scenes/rules/townsfolk.gd`): each town's opinion (Stranger, Known, Liked, Loved), by its taste (fishing, summer, old: `KNOWN_TASTES`, else by order); a deed counts within 700 m of the town. A town that likes her cheers from its waterfront.

* `Chains` (`scenes/rules/chains.gd`): one event setting off the next, each link an event the others hear. A fish caught brings gulls (temporary `gull` creatures circling the spot for two minutes), which bring the nearest free fishing boat within 500 m (not one a mission seeks, Boats.is_sought); it goes back to its route or home after. A boat faster than 4.5 m/s within 25 m of two dolphins of the pod scatters them (`boat_tearing`, `pod_scattered`), which the rangers and the pod's mood hear. A chased shark makes the nearest town cheer; the end of a bura leaves litter by three towns (`storm_litter`). It has luck of its own, so the world's luck runs as before.

* `Activities` (`scenes/rules/activities.gd`): the repeatable scored runs, from start rings laid from each region's data (races from a town to the next, their rings every 80 m along the way by water; herding out from a cove; frenzies by the fishing grounds), each start at least 50 m from every place of the region, so that no mission's spot holds one; a start begins after Mira stays in its ring for two seconds. Wave riding needs no ring: any bow ride of three seconds or more counts. `ActivityRings` (`scenes/sea/view/activity_rings.gd`) draws the rings; the HUD shows the clock, the countdown and the leaderboard.
* `Leaderboards` (`scenes/rules/leaderboards.gd`): the five best runs of each activity with the dolphin's name, in `user://records.json` for every session of the machine; without a session (the bot, the test scenes) only in memory, so the bot never fills the children's boards.

* `Secrets` (`scenes/rules/secrets.gd`): forty hidden things in every region, laid by the rules from the coasts (the luck seeded by the region's id: the same every time), two of three 7–22 m from the coast, the rest over 350 m out, 140 m apart, 40 m from every place, all reached by water from the pod's home; seen only within 60 m (`FindViews`, `scenes/sea/view/find_views.gd`); every tenth found a bonus; "Secrets n / 40" in the corner of the map.
* `Dives` (`scenes/rules/dives.gd`): the wrecks (`Dives.WRECKS`, one or two in every region; the view lays the models where `Dives.spots` puts them). Slowing over one for 1.5 s takes Mira down (4 m, for the view); below, a breath bar (40 s, longer with the step Breath), boats pass over her, and the wreck's finds (`Dives.FINDS`, in the wreck's own metres) can be picked up; she comes up when her breath runs low, when she swims 45 m away or leaps. More wreck models are asked for in the prompts (`SHIPWRECK_PROMPTS.md`).

* `Traffic` (`scenes/rules/traffic.gd`): people with routines by the clock (`Weather.clock`), laid from each region's data: bathers by three towns' shores, kayaks between two towns, a dive boat with divers at the first wreck, motor boats from town to town by day; lampare (fishing boats with lamps) between a harbour and a fishing ground and night divers after dark. Out of their hours they are not `present`. A shark sends the bathers and divers within 500 m out of the water for two minutes (`bathers_leave`). None is a character; their boats have ids for their models (`traffic_*` in `Models.FILES`).
* Groups that give work: `Mission.group` ("fishermen", "sailors", "rangers" or a town's place), `Mission.requires_liking` (`World.liking`: 0 to 3, from Harbour's fondness, the rangers' points or Townsfolk's step) and `Mission.rival` (taking one of two rivals closes the other for `MissionRunner.RIVAL_REST` seconds, and neither is offered while the other runs; the runner pairs them both ways). Work done for a group (the `group` of "mission_done") makes it like her more. The rangers are a character of Lošinj (`rangers` in its region data), so they give errands there; elsewhere `Rangers` makes a boat of its own. The job board (`Talk.open_offers`, under the map) lists every open offer, nearest first. The errands: `sardines_for_the_nets` against `sardines_for_the_reserve`, `a_show_for_mali_losinj` against `a_show_for_veli_losinj`, `the_rangers_litter_patrol`, `ride_with_the_sailors`.

`dev/rules/test_reactions.gd`, `test_chains.gd`, `test_activities.gd`, `test_finds.gd`, `test_traffic.gd` and `test_groups.gd` check them.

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
* The towns (`Towns`, `scenes/sea/view/towns.gd`) stand as `data/regions/<region>/towns.json` says (made from OpenStreetMap: see "The towns of a region"): the real landmarks and the houses of the kit, each house standing on the lowest ground under its corners and painted in its colour over the plaster of its atlas (`house.gdshader`, which also shades the too light atlases down). So that the houses sit in the ground rather than on it, the towns are baked into a map seen from above (`Towns.ground_map`: one atlas, a rectangle per town, red where a house stands and green as tall as it is; its mipmaps are the blur), which `land.gdshader` reads to tread the grass away between the houses and to darken and dirty the ground at their feet, and `house.gdshader` to shade the low walls in narrow lanes (both through `town_map.gdshaderinc`). The trees and the sights keep off them; a town without a landmark of its own gets a bell tower behind the middle of its harbour, one of four by its name (`Islands.BELL_TOWERS`). The older houses (`stone_house*`, `harbour_house_*`, `house_row`) are no longer placed.
* Land drawn thinner than a pixel of the land image (4 m: a spit, a breakwater, a sliver left where a strait was widened; a needle of the coast in the harbour of Veli Lošinj and a spike in the mouth of Volme, which then shut those harbours to the way by water, were cut away in `make_region.py` with `"open"`) would be no land to the rules, and Mira would swim through the coast the player sees. `Region._fill_thin_land` makes the pixel just inside such land land when the region loads. `dev/rules/test_coast_holes.gd` checks every region from the map alone, in under a minute: the rings never cross (but where `make_region.py` closes a coast cut by the box, at the edge of the world), across every stretch of coast the land image blocks the way (no land at all, or a long run of water inside the drawn land, is a hole), every place is at sea; it counts the water sealed off from the open sea. A long edge along the box (the cut of a coast by it) must lie on the box exactly: `make_region.py` puts it there (`onto_border`), since a 5 km cut 2.3 m askew (Dubrovnik's mainland) made Godot's Delaunay degenerate in the land's mesh and every Dubrovnik scene took over 15 minutes to build. `dev/rules/test_coast.gd` then swims at the coasts of every region, the piers and straight at the thinnest land, and fails when Mira is deeper in the drawn land than a pixel explains.
* Water a pixel wide that ends in the land (a crack of the coastline: a pixel of water with land on three sides) is land to the rules, from its tip out to where it widens (`Region._fill_dead_end_water`): Mira slid into such cracks along the coast and wedged at their ends (in the Kornati and in Vis, `dev/rules/test_coast.gd`). Water that goes through is never closed, so no sea is cut off.
* The piers of the harbours are laid by the rules (`Region.PIER_TOWNS`, `Region.pier_kinds`): square out from the coast near each town, where the water is open ahead and beside them, clear of the places and of each other. They are land to the swimmers (`Region.is_land`), who slide along them, but not to the distances and the way by water. The view draws each kind's model (`Islands.PIERS`) with its deck a metre above the water, a low one stretched down to the sea bed.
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

The game must keep 30 frames a second on a weak integrated card (an Intel UHD 630) at 4K. It is drawn at 1920 x 1080 and scaled up as a whole (`window/stretch/mode="viewport"`); the 3D is drawn into a view of its own (`Sea.view`) and put on the screen through FXAA (`fxaa.gdshader`), which smooths the jagged edges for under a millisecond (MSAA costs the weak card a quarter of a frame and more); when frames come too slowly, the 3D is drawn with fewer lines (`Sea._keep_frame_rate`). The sea covers the screen, so its shaders are cheap on purpose (unshaded, noise from a texture, no shadows), the haze hides everything past 800 m and nothing is drawn beyond it, the land is drawn in tiles, and the animals only within 320 m. The houses cast no shadows (1.6 ms), `house.gdshader` looks up each detail only where it is used and draws a house past 150 m with its colours alone, and the merged meshes of the towns and the boats get their levels of detail again (`Models.with_lods`); the houses are drawn in multimeshes of 100 m cells (`Towns.CELL`), since the renderer picks one level of detail for a whole multimesh (one to a town drew every house in full: 6 ms in the harbour, 2 ms now), and `Sea.view.mesh_lod_threshold` is 2 pixels. The textures are compressed in video memory (`compress/mode=2` in their `.import`; lossless they cost 1.7 ms), filtered 2x anisotropically (`anisotropic_filtering_level=1`), and the sun's shadows are filtered the cheapest way and reach 35 m. The rock (`rock.gdshader`) and the water look up their noise only where it shows. The depth prepass stays: without it the harbour took 3.5 ms longer. Trees are models within 55 m (`Trees.NEAR`), the seagrass grows within 24 m (`Seagrass.REACH`). On 2026-12-22, with B and C in and four to seventeen bots running at the same time (which slows the card down), the UHD 630 took 31.6–36 ms of GPU time at the least resolution in the harbours, at the arch and by the rocky shore, from 39–47 ms before; the water (7 ms, half of it the blending of a layer over the whole screen), the seagrass (5 ms), the sun's light and shadows (5 ms), the towns, the trees and the coast rocks (3 ms each) cost the most. Making the water opaque, with the sea bed worked out in its shader, would save the most of what is left. The night costs no more than the day (2026-12-23, the harbour: 30.0 ms by day, 30.3 at night: the sun's shadows are off at night and under the jugo, which pays for the lights), and the bura and the jugo cost about a millisecond at most in the open sea (17–19 ms calm, 19.5 bura, 17.4 jugo, within the noise). Measure before and after a change to the look, with the GPU time of the viewport (`RenderingServer.viewport_get_measured_render_time_gpu`); other programs using the graphics card make the numbers noisy.

## Playing every mission

`dev/missions/play_missions.gd` lets the bot play the whole of chapter 1 headless, much faster than real time, with the errands between the story missions, and prints how long each mission took and how many supermans it needed; it fails when a mission cannot be finished or takes far too long (DESIGN.md, section 16):

```
$GODOT --headless --path . --script dev/missions/play_missions.gd -- --pace=typical   # or few, many; --seed=N
```

The bot hunts when it gets hungry, for fish anywhere within 2.5 km; while a mission points somewhere, only within 300 m (`Bot.HUNT_ON_THE_WAY`), else the pod feeds Mira when she runs empty: a player leading a companion does not swim a kilometre back to the fish with the companion in tow.

`--choices=first|second|seeded` is how the bot answers the choices of the missions, and `--every` lets it play on after the story until every mission open on its path is done once (it goes first to whoever offers a mission it has not done, `Bot.prefers_new`); the continuous integration plays first and second, so that every mission lies on one of the two paths. A `ChoiceStep` asks Mira to choose between `ChoiceOption`s: each sets a flag (`Session.flags`), may give pod points, and splices its own steps into the mission; a mission opens or stays shut by the flags (`requires_flags`, `excludes_flags`), and `after` holds for story missions too. Besides, a mission may rescue (`RescueStep`), leap (`LeapStep`), ride a bow wave (`BowRideStep`), and count without taking (`CollectStep.take = false`). The missions are planned in `MISSIONS.md` (200 of them, over the regions to come); those of Lošinj that need no new region or model are authored in `data/missions/`. `dev/rules/test_choices.gd` and `dev/rules/test_steps.gd` test the choices and the new steps.

## Testing in tiers

A bot playthrough of chapter 1 takes 20 to 35 minutes of the computer's time, so it is not the check to run after every edit. Most of what goes wrong with a mission can be found without playing it, from the map. Check in tiers, by how long they take:

1. **Seconds, after every edit.** The script check (`precommit.py --select check_scripts`, or `$GODOT --headless --path . --check-only --script <file>` for the files changed), the one rule test of `dev/rules/` that covers the change, and, after a change to a mission or a region, **the static checker** of all the missions (`dev/missions/check_missions.gd`, below; part of `precommit.py --prototype`). Run the script check before anything long: a script that does not compile makes a test hang until it is killed, and the error shows only then.
2. **Minutes, at the risky spots.** **Directed fuzzing** (`dev/missions/fuzz_spots.gd`, below; `precommit.py --select mission_spots`): the bot plays only the part of a step that the checker flags as risky, a narrow passage or a cave's mouth, for a minute from a few starting points.
3. **Minutes, per mission.** The bot plays only the mission changed, from the world as it was just before it (`dev/missions/play_mission.gd`, below): a change to "The first shark" is a run of a few minutes, not of an hour and a half. Run **one** representative run per change (the typical pace, one seed), not the whole matrix.
4. **About 35 minutes, before a release or nightly (and in CI).** The full matrix of paces, seeds and answers (`precommit.py --select missions`, or `play_missions.gd` for each), in the background while the next task goes on: the safety net for what neither the checker nor the fuzzing sees.

### Each change to a mission: the workflow

Follow this for every change to a mission or to a region's map, without exceptions:

1. **Run the checker on the missions changed** (`check_missions.gd -- --mission=<id>,<id>`, seconds), as often as needed; fix every error, read their warnings. Once they are clean, **one full run** (`precommit.py --select mission_check`: in shards side by side, a few minutes), for what is of the whole catalog (the chain, the places) and for missions that share a changed place. Run the other independent checks side by side with it.
2. **Fuzz only the spots of the mission changed** (`fuzz_spots.gd -- --mission=<id>`, 1 to 2 minutes), after writing the spots with the checker's `--spots`.
3. **One bot run of that mission** (`play_mission.gd -- --mission=<id>`, one seed), only when its behaviour or its timing changed: new steps, other places, other speeds or counts. Not for a changed line of text.
4. **The full set of bot runs nightly or before a release** (`precommit.py --select missions`), not per change.

A bot run that fails is decided before it is rerun, without the bot:

* **"Not offered"** is the harness, not the mission. `play_mission.gd --built` answers the choices before the mission along a witness (`dev/missions/witness.gd`: the first combination of answers under which the mission and its `after` chain are allowed by their flags, as the checker's chain proof finds) and sets the standing of its pod (of every pod for `"all"`). `play_mission.gd -- --setup-only` builds the world of every mission and checks that it offers the mission at once, naming what is missing (a mission before, a flag, a standing, the region, the reputation): some ten seconds for all of them (`precommit.py --select mission_setups`, in `--prototype`).
* **"Not done"** is the map or the mission, which the checker names: a strait to widen, a pocket the bot's ways cannot leave, a place they do not reach, a tight leg, or a stretch where Mira runs empty (the hunger walk, below). Rerun the bot only for the missions whose legs it flags, after fixing them.
* **A result measured on another game is stale.** `play_mission.gd` prints the provenance of each result (a hash of each region's coast, of the scripts of the rules, of the mission's file: `dev/missions/provenance.gd`), and `--record-time=dev/missions/bot_times.json` writes the result with it. The checker counts the bot times measured on the game as it is, and names the stale ones with what changed.

### The static checker of the missions

`dev/missions/check_missions.gd` reads every mission, the regions and the ways by water, and checks in a few seconds, without playing:

1. **References:** the places, characters, caves and what they hold, fish, givers, pods, flags, `after` and `region` exist, and every place and somebody a step names is in the region where the step runs (as `Regions.of_step` decides it).
2. **Ways:** from where Mira is (by the giver, or where the step before left her) to each target there is a way by water, across the journeys between the regions too. A way only through water narrower than the bot's ways (`Region.NAV_CLEARANCE`) is a warning: there the bot's way falls back to a straight line and Mira slides along the coast. So is a way far round (more than 1.6 times the straight line) while water narrower than the bot's ways would be much shorter, "a strait to widen": the bot swims round, gets hungry and turns back (it found the north-west mouth of the Osor canal, which sent every way from Osor to the Srakane 6 km round by Ilovik). Such straits are widened in `dev/map/make_region.py` (`"open"`), though the real ones are narrower: the canal of Osor and the channel between Ilovik and Sveti Petar. Besides, for each region: every place is reached from its open sea by the bot's ways, and the pockets of water Mira can swim into but the bot's ways cannot leave are counted (the largest named): a bot in one finds no way out and circles.
3. **Widths:** the water along each way is wide enough for who swims it: the companions led or followed, the pod gathered, a herded shoal, somebody towed.
4. **Time:** an estimate of each mission from the lengths of its ways, the speeds (a guide's `speed`, the leader's cruise, the herded shoal's, the tow's), the seconds the data fix (tag, stay near, bow ride, between sharks) and costs per step and per thing (leaps, catches, sharks, lines, journeys), plus a share for the stops to hunt; a story mission outside 3 to 8 minutes is a warning, and any mission estimated past 900 s is an **error** (`TOO_LONG`: the bot gives up at 1200 s, and the six missions that never finished under it were estimated at 815 to 2285 s). A giver who sails a route counts from each place of the route in turn.
5. **Stuck spots:** what a step lays around a place (litter, somebody hidden, somebody in the water) can be reached by water; the small life to count (seahorses, pen shells) is near enough; the cave holds the find and opens at the level the story gives, and the points `Caves.approach` sends Mira to before its mouth (12, 25 and 40 m out along its line) are at sea and straight before it by water.
6. **Weather:** the seconds the bura's push adds to each leg, with the lee of the land (`Weather.push`).
7. **The chain:** the story missions in order, their `after`, and on every combination of the answers to the choices (all of them: a few dozen paths, a complete proof rather than a sample) the reputation each story mission needs, reached by the story before it and the errands then open (their step, region, `after`, flags; the missions of a pod by the standing and the order); every flag of a choice opens or closes some mission.

```
$GODOT --headless --path . --script dev/missions/check_missions.gd -- [--mission=<id>[,<id>]] [--legs] [--spots=.cache/missions/spots.json]
```

8. **The hunger walk** (`dev/missions/hunger_walk.gd`): the fish never roam (each stays within 2.5 radii of its fishing ground, and a caught one comes back there after its time: `Fish.Kind.back`), so the food of a region is known exactly: its grounds, each with a stock of `count` fish. The walk records what Mira does in the mission (each leg at its speed: alone at the speed the estimate fitted to the bot, or a companion's, a tow's, a herded shoal's; the seconds of the other features at an even pace, by their costs in `estimate.json`; a hunt step's catches) on every path of the choices, and plays it from each fullness she may be offered it at (fed at a shoal past 80 %, she stops hunting there, as the bot does, before the way back drains her below it again) (40 to 100 %: the bot hunts until 80 % while no mission points anywhere). A play drains her by the rule of the game (`Hunger.step`) and lets her eat as the bot does: below 40 % she hunts a ground whose whole shoal lies within `Bot.HUNT_ON_THE_WAY` (300 m) by water, swims there and back, and eats until 80 % or the shoal is out (the fish caught come back after their time). The hungriest start is not the worst: hungry, she eats at the first grounds; well fed, she passes them and may run empty where there are none. Where she runs empty, offered 60 % full or more, is an **error** (the pod feeds her, and her reputation sinks), with the metres without fish and the nearest ground: add a ground on the way, shorten the leg, or speed up the companion. Running empty only when offered hungrier (no fish near the giver) and being hungry (slower) more than 90 s of a mission are warnings. `--legs` prints the play of the worst start, entry by entry. Only the grounds count, not the shoals a mission herds: a mission that passes has food enough. The detours and the fish eaten go into the estimate. On bot runs it predicted the times the pod fed the bot in 7 of 10 missions; the misses were near misses either way (the bot down to 21 % in nonas_whistle and litter_after_the_bura, flagged; a start from another place in the_ghost_net, not flagged): it is a bound with a margin of a few hundred metres, not a replay.
9. **Each step can be done** (`dev/missions/step_checks.gd`), by inequalities on the data and the rules: a guide's companions swim, stop near enough Mira to be within the radius when she arrives (6 m behind, side by side), and make the turns of the water (a boat's turning circle against the narrowest of the leg); a follow's leader moves at all (a boat, eel, octopus or net without a route stays put) and waits within reach; Mira keeps up with whom she stays near, and `within` is larger than their body; a leap has room for a run-up; herd and find radii are not finer than the rules steer; a tag has rivals, a time and open water to flee in; a guard's sharks come from the open sea, circle the place in water, and a bite leaves a cove Mira can reach; a tow goes to a boat; a boat to bow-ride sails (its own route, or one an earlier stay-near step of the mission sent it on). A herd is played by its rules without the bot (`dev/missions/herd_walk.gd`): the shoal (`Shoal.step`) pushed by a Mira of a few lines who swims where the step sends her (`HerdStep.next_corner`, `HerdStep.behind_of`, shared with the step); a shoal that makes no headway for 60 s is an error (pushed straight at the place, over the island, the hunt at the Srakane stuck so), and where her place behind the shoal is ashore a warning.

Errors fail it; warnings print. `--legs` prints each leg (how long, what kind, its narrowest point), `--spots` writes the spots to fuzz. The estimate's costs are in `dev/missions/estimate.json`, fitted to bot runs by `--calibrate` (from `dev/missions/bot_times.json`: one bot run of each mission, the typical pace, from a built world). Calibrate again when the bot or the speeds change much; with fresh times, the estimate predicts well enough to flag a mission far too long or too short, not to the minute (the bot's luck alone varies by a factor of two).

The checker is tested itself, by mutation (`dev/missions/test_checker.gd`, seconds; `precommit.py --select checker_mutations`): the map is broken in memory the way it once was for real (the canal of Osor open to the bot on one side only, a harbour shut by a sliver of coast), and the checker must flag it, and must not flag the map as it is; likewise the herd at the Srakane pushed straight at the place.

What the checker cannot see is how the bot and the creatures behave: a stroke that leaps over a cave's mouth, companions that will not follow, a shoal that will not squeeze through. That is for the rule tests (the sharks and the tag at every place they are played: `dev/rules/test_guard_and_tag.gd`, a scripted Mira against the rule alone, in a minute or two; a child fallen off every sailing boat, at stops all along its route, rescued by the bot: `dev/rules/test_castaway.gd`, two minutes), the fuzzing and the bot runs.

`dev/rules/test_properties.gd` (under two minutes; `precommit.py --select properties`) tests what must hold whatever the player does. **Invariants** over random play (random strokes, banks and holds, half the time the bot playing so that missions are taken), checked after every step by the invariants of `dev/rules/invariants.gd` (below). A failing play is **shrunk** to the shortest that fails the same way (leaving out stretches, as delta debugging does) and printed with its step. **Metamorphic relations** of the swimmer: banking the other way gives the mirror of her way, and half the step of the game ends within a few metres and a hundredth of fullness of the whole step. (Mirroring the map itself does not apply: the map is the real coast.)

**Invariants at every step.** `dev/rules/invariants.gd` holds what must be true after every step of the world, whoever plays; every bot run (`play_mission.gd`, `play_missions.gd`, the rule tests that play with the bot) and every fuzz run (`fuzz_spots.gd`) checks it after each step, not only at the end, and stops at the first step that breaks one, with what it saw. Of one step: nothing not a number; Mira inside the region, never ashore outside a cave (unless leaping), her speed, boost and bank in their bounds; fullness between 0 and 1; reputation not below its floor, its step between floor and ceiling, never showing more than it has, its bar between 0 and 1; the level between 1 and 20, the experience of a level counted up into the next; no step out of its mission, no mission running twice nor done and running (unless it repeats), no offer waiting or heard of a mission done (unless it repeats), no errand run as the story nor the other way round; the arrow a number, and the missions' arrow whenever one points; no creature twice, nowhere, too fast, or a dolphin or shark deep in the land; one at most is it at tag; no shoal nor fish nowhere; no leak of creatures or shoals; the rest and the flight within their lengths; no counter below zero. Of two steps after each other: the world's time goes on by the step; Mira moves no farther than her top speed and the wind take her (unless put somewhere: a cave, the vet, the cove; a test's own warp says so with `placed`); hunger drains no faster than at her top speed; experience, the level, the reputation's floor, the times the pod fed her, the counters, the missions done and what was found never fall. Of the events: no reward of nothing, and no mission done without a reward. A journey gives another world, taken as it is. `dev/rules/test_invariants.gd` (about 3 minutes, no bot; `precommit.py --select invariants`) tests them: random play in every region breaks none, and each, broken on purpose between two steps, is flagged by name. A test that marks missions done after `World.begin()` must clear `world.talk.queue` and `world.conversation`: `begin()` offers the first story, and once taken it runs done (test_oki broke so, 15 s into its bot run). The lint step (`world_setups` in `precommit.py`) checks this from the scripts alone.

### Directed fuzzing

`dev/missions/fuzz_spots.gd` plays the bot through each spot the checker writes: every tight leg (with the companions, the gathered pod, the shoal or the one towed), every way through water narrower than the bot's ways, and every entry into a cave (from 120 m out, at several angles; a leap at the mouth is reported). The world is built in the step's region, with the mission taken and set at that step, so a spot takes seconds, not the minutes of the whole mission.

The harness never writes a step's state. The step is brought to the leg of the spot by its own rules: Mira starts where the step began (the checker writes it with the spot), and while the step sends her elsewhere (a group to call, a companion to fetch), she is moved there and the world steps on, until the step sends her along the leg. Only then are Mira and who swims with her set some 100 m before the spot. Where the step sends her (`World.target`; for a follow, where the leader goes; for a herd, the place) is checked before simulating: a setup the game would not make fails at once ("FAIL setup: the step sends Mira to X, not to Y"). `--setup-only` checks only that, for every spot, in seconds: run it first.

A start passes when all of them are past the spot (by the way by water to the end of the leg), or the step is done, in time. It stops early when the last of them comes no nearer the end for 20 s ("FAIL stuck") or the step sends Mira elsewhere for 8 s (a companion left behind), saying where it points; a gather that turns to another group not yet called (they are called nearest first, so the order may change) passes.

```
$GODOT --headless --path . --script dev/missions/fuzz_spots.gd -- [--mission=<id>[,<id>]] [--kind=cave] [--starts=3] [--seconds=90] [--setup-only] [--trace]
```

`precommit.py --select mission_spots` runs the checker, then the spots in shards side by side.

Give a long test a timeout well above what it takes (`test_steps` and `test_oki` take several minutes): a timeout too short kills a test that was fine.

### Measure before changing mission data

Before moving a mission, changing a count or a reward, **measure** with a small probe: a script of a few lines that prints the numbers the change depends on. What counts is the way by water, not the straight line: Čikat is 600 m from Veli Lošinj as the crow flies but 2.2 km round the island, so a mission moved there by its straight distance grew longer instead of shorter. `dev/missions/probe.gd` prints the ways by water from a place to every other (and the reputation the story missions give against what they need):

```
$GODOT --headless --path . --script dev/missions/probe.gd -- --from=veli_losinj
```

### One mission at a time

`dev/missions/play_mission.gd` plays one mission with the bot (a story mission or an errand), from a snapshot of the world just before it was offered:

```
$GODOT --headless --path . --script dev/missions/play_missions.gd -- --choices=first --snapshots   # once: writes .cache/missions/<pace>_<seed>_<choices>/<mission>.json
$GODOT --headless --path . --script dev/missions/play_mission.gd -- --mission=the_first_shark [--pace=typical] [--seed=1] [--runs=3]
```

Without a snapshot it builds the world instead: every story mission before done, the reputation it needs, the experience of the story missions before, and the homes they moved (who was led somewhere to stay lives there: `GuideStep.stay`; the checker starts its walks from the same homes, `dev/missions/earlier_homes.gd`). An errand is always built, in its region (`Mission.region`, even where the giver only visits) or its giver's, with every other mission done and Mira near the giver; it plays on across a journey when the errand leads to another region (Nona's old friend, Jadra's story). `probe.gd` measures in the region of its `--from` place. A snapshot holds the whole saved world (`WorldSave`); remake the snapshots when what comes before the mission changes. `--runs=N` plays it N times with other seeds, to see how much the bot's luck varies; every seed starts from the snapshot of the playthrough with seed 1 (`--snapshot-seed=N` for another). The built world of a later chapter counts every mission of the chapters before as done. `--trace` (or `--trace=N`, every N s) prints, every 20 s, where Mira is, where the bot is heading, how hungry she is and the objectives: where a mission gets stuck, the trace shows it, and `--watch=<id>` adds how that character moves (where to, how fast, waiting or not). `play_missions.gd --from=<story mission>` starts the chain at that story mission, with every one before it done (chapter 2: `--from=news_from_the_south`).

### Whether a change keeps the results

The bot's luck varies a lot ("Bura" took it from 261 to 747 s with the same setup), so one run says little. `dev/missions/compare_runs.py` plays missions from their snapshots with many seeds under two setups, in parallel, and prints the median, the 90th percentile, the longest run and the failures of each, side by side:

```
venv/bin/python dev/missions/compare_runs.py --missions bura the_first_shark --seeds 12 --b=--dt=0.1
```

### Where the time of a run goes

`dev/missions/profile_step.gd` times World.step by its parts (`World.profiling`, `Region.profiling` counts the costly questions) while the bot plays for some minutes of the game:

```
$GODOT --headless --path . --script dev/missions/profile_step.gd -- --mission=the_first_shark --seconds=300 [--dt=0.1]
```

On 2026-12-23 the creatures took two thirds of a frame: their steering asked `is_land` (21 µs, most of it the piers) and `clear_line` (170 µs for a far target) hundreds of times a frame, and `Crowd.separate` read every creature's position for every pair. Those are faster now and give the very same results (Mira ends a 300 s run at the same point to the millimetre): a bot run went from 4.7 to about 7.5 times the game's speed. A step of 0.1 s instead of 1/15 (`--dt=0.1`) is only 1.5 times faster (ten steps a second instead of fifteen), and it was **not adopted**: on 2026-12-23, 7 missions with 12 seeds each showed no bias one way (three slower, four faster), but medians apart by up to 35 % per mission, which 12 seeds cannot tell from the bot's luck. The bot runs keep the game's step, 1/15; speed comes from running one mission, from running seeds in parallel, and from making World.step faster with the same results.

`compare_runs.py` prints a rank test (Mann-Whitney) for each mission: p below 0.05 means the two setups differ beyond the bot's luck. A large p with few seeds does not prove them the same; for a change meant to keep the results exactly (a faster rule), compare one run to the millimetre instead (`profile_step.gd` prints where Mira ends).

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

The dolphins of the three pods (`Pods`, `scenes/rules/pods.gd`, and DESIGN.md, "The three pods") are thirty other models, rigged to the same bones from their sources in `dev/rig/source/dolphins/` (with `roster.csv`: pod, age, leader, length) by `dev/rig/pod_dolphins.py`, which also writes `assets/models/dolphins/roster.json`:

```
cd dev/rig && python3 pod_dolphins.py source/dolphins ../../assets/models/dolphins
```

`PodLooks` (`scenes/sea/view/pod_looks.gd`) gives each dolphin a body of its pod and age and a skin of its own (`pod_dolphin.gdshader`: lightness, tint, cape, mottling, rake marks, a pink belly), by its pod's leanings and a number of its own, so that about a hundred look different. To see a hundred of them side by side:

```
$GODOT --path . --windowed --script dev/pictures/pod_preview.gd -- pods.png [how many] [columns]
```

The missions of a pod (`data/missions/pod_*.tres`) carry `pod` and `standing` (the step of her standing they need); they are errands, but come in the order of their numbers, before the giver's other errands, and `after` names a mission to be done first. `dev/rules/test_pods.gd` checks the members, the order and the gates, the rewards, the peace and the save.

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

## The tests of the rules and the camera

Run the headless tests with `-- --no-camera`: once the C# part is built, the camera (the `Vision` autoload) starts even headless and keeps the process from quitting. Write their output to a file rather than through `grep`, which holds it back.

```
$GODOT --headless --path . --script dev/rules/test_journeys.gd -- --no-camera
```

## Checks

`dev/continuous_integration/precommit.py` runs every check; CI runs the same. The fast checks (formatting, lint, LFS, the assets, the build, the import, the script check) run first, one after the other, and stop at the first failure; every step after them runs side by side, its output printed in one piece when it is done, and all the failures are reported. At most `--jobs` programs run at once (all the cores by default), whichever steps and shards start them: the smoke scenes, the checker (`check_missions.gd --shard=i/n`, the whole-catalog checks in shard n) and the fuzzing share the cores with the steps.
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
