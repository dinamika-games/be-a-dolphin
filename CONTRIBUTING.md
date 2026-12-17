# Contributing

Thank you for helping with Be a Dolphin!
The game is designed in [DESIGN.md](DESIGN.md); a first prototype of the first three levels is built (DESIGN.md, section 17).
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
$GODOT --path .                          # with the camera
$GODOT --path . -- --no-camera           # with the keyboard only
$GODOT --path . -- --level=3             # start at the third level
$GODOT --path . -- --autopilot           # the level plays itself
```

The keyboard always works: Space (or Up) is a superman, held down it holds the superman up; Left and Right bank; Esc quits.
The options of the vision (`--players=`, `--log-pose`, `--record=<file>`, `--frames`) are those of `scenes/vision/vision.gd`.

The levels are JSON in `data/levels/` (DESIGN.md, sections 4 and 17): the stretches of the stream (length, curve, swell, the strength of the stream, the depth and the ground) and the things on the way, each at a distance in metres.

To look at the game without a window popping up, `dev/pictures/screenshot.gd` takes screenshots on a virtual display (see the comment at its top).

## The dolphin models

The dolphins are two models of one rig: `scenes/level/dolphin/dolphin.glb` (detailed, for Mira and anyone near) and `dolphin_far.glb` (light, for the distance).
Their unrigged sources are in `dev/rig/source/`; `dev/rig/rig_dolphin.py` adds the bones and the skin weights:

```
python3 dev/rig/rig_dolphin.py dev/rig/source/dolphin.glb scenes/level/dolphin/dolphin.glb
python3 dev/rig/rig_dolphin.py dev/rig/source/dolphin_far.glb scenes/level/dolphin/dolphin_far.glb
```

The gait (`scenes/level/dolphin/dolphin_body.gd`) follows the studies of swimming dolphins cited at its top.
To look at the dolphin close up, from the angle of the game and from the side, over one bout of strokes:

```
$GODOT --path . --resolution 1920x1080 --script dev/pictures/dolphin_preview.gd -- preview.png [far] [turn]
```

## Checks

`dev/continuous_integration/precommit.py` runs every check; CI runs the same.
While we prototype, run only the formatting, lint and typing:

```
venv/bin/python dev/continuous_integration/precommit.py --prototype              # check
venv/bin/python dev/continuous_integration/precommit.py --prototype --overwrite  # fix the formatting first
venv/bin/python dev/continuous_integration/precommit.py                          # also LFS, the import and every level on the autopilot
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
