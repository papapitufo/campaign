#!/bin/bash
# Double-click to play on a Mac. Looks for Godot in .tools/ first, then in Applications.
cd "$(dirname "$0")" || exit 1
for g in ./.tools/Godot.app /Applications/Godot.app "$HOME/Applications/Godot.app"; do
	G="$g/Contents/MacOS/Godot"
	[ -x "$G" ] || continue
	if [ ! -d .godot/imported ]; then echo "First time: preparing the files. This takes a few minutes."; "$G" --headless --path . --import; fi
	exec "$G" --path .
done
echo "Godot was not found. Download Godot 4.8 (the standard version) from https://godotengine.org/download and put it in Applications."
read -r -p "Press Return to close."
