#!/bin/sh
# Install an exported Linux build of Be a Dolphin for the current user: copy the
# build to ~/.local/share/be-a-dolphin, put the icon into the icon theme and
# the launcher into the applications menu (see CONTRIBUTING.md, "Exports").
#
#   dev/packaging/linux/install.sh [<folder of the export>]     # default: build/linux
#   dev/packaging/linux/install.sh --uninstall

set -eu

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
data="${XDG_DATA_HOME:-$HOME/.local/share}"
target="$data/be-a-dolphin"
applications="$data/applications"
icons="$data/icons/hicolor"

refresh() {
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database -q "$applications" || true
    fi
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
        gtk-update-icon-cache -q -t "$icons" || true
    fi
}

if [ "${1:-}" = "--uninstall" ]; then
    rm -rf "$target"
    rm -f "$applications/be-a-dolphin.desktop"
    rm -f "$icons"/*/apps/be-a-dolphin.png
    refresh
    echo "Uninstalled Be a Dolphin."
    exit 0
fi

build="${1:-$root/build/linux}"
if [ ! -x "$build/BeADolphin.x86_64" ]; then
    echo "There is no export in $build: export it first (CONTRIBUTING.md, \"Exports\")." >&2
    exit 1
fi

rm -rf "$target"
mkdir -p "$target"
cp -R "$build"/. "$target"/

for size in 32 48 64 128 256 512; do
    mkdir -p "$icons/${size}x${size}/apps"
    if command -v convert >/dev/null 2>&1; then
        convert "$root/icon.png" -resize "${size}x${size}" "$icons/${size}x${size}/apps/be-a-dolphin.png"
    elif [ "$size" = 512 ]; then
        # Without ImageMagick, the full icon is scaled by the desktop.
        cp "$root/icon.png" "$icons/${size}x${size}/apps/be-a-dolphin.png"
    fi
done

mkdir -p "$applications"
# The paths go into double quotes in Exec (the specification of desktop
# entries); a path with a double quote, a backslash, a backtick or a dollar
# sign is refused rather than escaped.
case "$target" in
    *'"'* | *'\'* | *'`'* | *'$'*)
        echo "Can not install into $target: its path has a quote, a backslash or a dollar sign." >&2
        exit 1
        ;;
esac
sed -e "s|@EXEC@|\"$target/BeADolphin.x86_64\"|" -e "s|@PATH@|$target|" \
    "$here/be-a-dolphin.desktop" >"$applications/be-a-dolphin.desktop"
chmod +x "$applications/be-a-dolphin.desktop"
refresh
echo "Installed Be a Dolphin into $target; it is in the applications menu."
