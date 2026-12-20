"""
Make the icons of the game from a picture rendered with its own models: Mira
leaping from the sea of Lošinj (dev/icon/render_icon.gd).

Writes, at the root of the project:

* icon.png (1024 x 1024: the window, the Linux launcher and the favicon of the
  web export),
* icon.ico (the Windows executable),
* icon.icns (the macOS app),

and dev/packaging/web/favicon.ico (16 to 48 pixels, for a web page).

Run:

    venv/bin/python -I dev/icon/make_icon.py
"""

import argparse
import os
import pathlib
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[2]
SIZE = 1024
# The corner radius of the rounded square, as on the app icons.
CORNER = 200
# Draw the mask larger, then shrink it, for smooth corners.
SUPERSAMPLE = 4


def _render(godot: str, path: pathlib.Path) -> None:
    subprocess.run(
        [
            godot,
            "--path",
            str(ROOT),
            "--windowed",
            "--resolution",
            f"{SIZE}x{SIZE}",
            "--script",
            "dev/icon/render_icon.gd",
            "--",
            str(path),
        ],
        check=True,
    )


def _rounded(picture: Image.Image) -> Image.Image:
    """Cut the picture to a rounded square, with a thin dark rim."""
    big = SIZE * SUPERSAMPLE
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, big - 1, big - 1), radius=CORNER * SUPERSAMPLE, fill=255
    )
    mask = mask.resize((SIZE, SIZE), Image.LANCZOS)
    icon = picture.convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    # A soft shade along the rim, so the icon stands out on a light desktop.
    rim = Image.new("L", (SIZE, SIZE), 0)
    ImageDraw.Draw(rim).rounded_rectangle(
        (6, 6, SIZE - 7, SIZE - 7), radius=CORNER - 6, outline=255, width=14
    )
    rim = rim.filter(ImageFilter.GaussianBlur(10))
    shade = Image.new("RGBA", (SIZE, SIZE), (4, 30, 56, 255))
    icon = Image.composite(shade, icon, rim.point(lambda value: value * 30 // 100))
    icon.putalpha(mask)
    return icon


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    parser.add_argument(
        "--godot",
        default=os.environ.get("GODOT", "godot"),
        help="The Godot executable (default: $GODOT)",
    )
    parser.add_argument("--picture", help="Use this rendered picture instead of rendering it again")
    args = parser.parse_args()

    with tempfile.TemporaryDirectory() as directory:
        picture_path = pathlib.Path(args.picture or pathlib.Path(directory) / "render.png")
        if args.picture is None:
            _render(args.godot, picture_path)
        icon = _rounded(Image.open(picture_path))

    icon.save(ROOT / "icon.png")
    icon.save(
        ROOT / "icon.ico",
        sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)],
    )
    icon.save(ROOT / "icon.icns")
    web = ROOT / "dev" / "packaging" / "web"
    web.mkdir(parents=True, exist_ok=True)
    icon.save(web / "favicon.ico", sizes=[(16, 16), (32, 32), (48, 48)])
    for path in ["icon.png", "icon.ico", "icon.icns", "dev/packaging/web/favicon.ico"]:
        print(f"Wrote {path}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
