#!/usr/bin/env python3
"""Sum up the vision log of a game: was the player seen, and what was too slow?

The game writes one for each run (scenes/vision/core/VisionLog.cs) into the
folder vision/ of its user data. Without a path, the newest is read:

    python3 dev/vision/read_vision_log.py [<vision_....csv>]
"""

import csv
import pathlib
import statistics
import sys

USER_DATA = pathlib.Path.home() / ".local/share/godot/app_userdata/Be a Dolphin/vision"


def spread(values):
    """The median, the 95th percentile and the largest of the values."""
    if not values:
        return "none"
    ordered = sorted(values)
    high = ordered[int(0.95 * (len(ordered) - 1))]
    return f"median {statistics.median(ordered):.2f}, 95 % {high:.2f}, most {ordered[-1]:.2f}"


def main() -> int:
    """Print the summary of a log."""
    if len(sys.argv) > 1:
        path = pathlib.Path(sys.argv[1])
    else:
        logs = sorted(USER_DATA.glob("vision_*.csv"))
        if not logs:
            print(f"No vision log in {USER_DATA}")
            return 1
        path = logs[-1]
    with path.open(encoding="utf-8") as file:
        every = [row for row in csv.DictReader(file) if row.get("bank") is not None]
    print(path)
    for player in sorted({row["player"] for row in every}):
        rows = [row for row in every if row["player"] == player]

        def column(name, among=rows):
            return [float(row[name]) for row in among if row[name]]

        times = column("t")
        gaps = [b - a for a, b in zip(times, times[1:])]
        seconds = times[-1] - times[0] if len(times) > 1 else 0.0
        print(f"player {player}: {len(rows)} detections in {seconds:.0f} s")
        print("  seconds between two detections:", spread(gaps))
        print("  gaps of over 0.3 s:", sum(gap > 0.3 for gap in gaps))
        print("  a detection takes (ms):", spread(column("inference_ms")))
        print("  age of the picture when used (ms):", spread(column("age_ms")))
        print("  copying a picture on the main thread (ms):", spread(column("copy_ms")))
        print("  camera pictures for each detection:", spread(column("camera_frames")))
        print("  frames a second of the game:", spread(column("game_fps")))

        def share(test, among=rows):
            return f"{100.0 * sum(map(test, among)) / max(1, len(among)):.0f} %"

        print("  head seen:", share(lambda row: row["heads"] != "0"))
        print("  left hand seen:", share(lambda row: row["left_seen"] == "1"))
        print("  right hand seen:", share(lambda row: row["right_seen"] == "1"))
        best = [max(map(float, row["hand_scores"].split())) for row in rows if row["hand_scores"]]
        print("  best score of a hand:", spread(best))
        print("  height of the head (0 top, 1 bottom):", spread(column("head_y")))
        print("  head height in pixels:", spread(column("unit")))
        print("  head speed (heads a second):", spread(column("head_speed")))
        print("  left hand below the head (heads):", spread(column("left_drop")))
        print("  right hand below the head (heads):", spread(column("right_drop")))
        print("  steering:", share(lambda row: row["bank"] not in ("", "0")))
        print("  strokes:", rows[-1]["strokes"], " jumps:", rows[-1]["jumps"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
