#!/bin/sh
G="${GODOT:-Godot_v4.8-stable_win64_console.exe}"  # set GODOT if it is not on PATH
cd "$(dirname "$0")/.." && exec "$G" "$@"
