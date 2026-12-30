#!/bin/bash
# Double-click to play on a Mac. Looks for Godot in .tools/ first, then in Applications.
cd "$(dirname "$0")" || exit 1
for g in ./.tools/Godot.app /Applications/Godot.app "$HOME/Applications/Godot.app"; do
	G="$g/Contents/MacOS/Godot"
	[ -x "$G" ] || continue
	case "$("$G" --version 2>/dev/null)" in 4.8*) ;; *) OLD="$g"; continue;; esac # older ones cannot run it
	if [ ! -d .godot/imported ]; then echo "First time: preparing the files. This takes a few minutes."; "$G" --headless --path . --import; fi
	exec "$G" --path .
done
[ -n "$OLD" ] && echo "The Godot in $OLD is not version 4.8."
echo "Godot 4.8 was not found. Download Godot 4.8 (the standard version) from https://godotengine.org/download and put it in Applications, or in a folder called .tools here."
read -r -p "Press Return to close."
