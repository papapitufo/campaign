#!/bin/bash
# Makes the trailer from nothing: films every scene in the game, draws the titles, cuts it together.
#   tools/film/make.sh [out.mp4] [height]     height 1440 (default), 1080 or 720
# Needs ffmpeg and Python 3 with Pillow. At 1440 it wants several GB of free disk for the raw film.
# GODOT=/path/to/godot and PYTHON=/path/to/python3 if they are not found by themselves.
set -e
OUT="$(cd "$(dirname "${1:-trailer.mp4}")" && pwd)/$(basename "${1:-trailer.mp4}")"; H=${2:-1440}; W=$((H * 16 / 9))
cd "$(dirname "$0")/../.."
GODOT=${GODOT:-.tools/Godot.app/Contents/MacOS/Godot}; [ -x "$GODOT" ] || GODOT=$(command -v godot)
PYTHON=${PYTHON:-python3}
"$PYTHON" -c 'import PIL' || { echo "Pillow is missing: pip install pillow"; exit 1; }
[ -e override.cfg ] && { echo "override.cfg exists already; move it away first"; exit 1; }
RAW=$(mktemp -d); trap 'rm -rf "$RAW" override.cfg' EXIT
printf '[display]\nwindow/size/viewport_width=%s\nwindow/size/viewport_height=%s\n[editor]\nmovie_writer/mjpeg_quality=0.96\n' $W $H > override.cfg
for t in close jump park grove street fight rockets scope hero; do
	echo "Filming $t"
	"$GODOT" --path . --write-movie "$RAW/$t.avi" --fixed-fps 60 --resolution 1280x720 res://tests/film.tscn -- take=$t > "$RAW/$t.log" 2>&1
	grep -q '^CUT' "$RAW/$t.log" || { tail -20 "$RAW/$t.log"; exit 1; }
done
"$PYTHON" tools/film/titles.py "$RAW" $W $H
"$PYTHON" tools/film/edit.py "$RAW" "$OUT"
echo "Done: $OUT"
