#!/usr/bin/env bash
# Usage: tools/screens.sh <out_dir> [tall] [name,name...]
# Saves a fixed set of screenshots of every screen; "tall" is a 20:9 phone with a cutout.
set -euo pipefail
out=$(realpath -m "$1"); shift
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
cp tools/screens.gd _screens$$.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_screens%s.gd" id="1"]\n\n[node name="Screens" type="Node"]\nscript = ExtResource("1")\n' "$$" > _screens$$.tscn
timeout 300 xvfb-run -a -s "-screen 0 1080x2400x24" "$GODOT" --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 1080x1920 res://_screens$$.tscn -- "$out" "$@" 2>&1 | grep -E "shot|ERROR|WARN|at:" | grep -v -E "V-Sync|audio drivers|status < 0" || true
rm -f _screens$$.*
