#!/usr/bin/env bash
# Usage: tools/screens.sh <out_dir>
# Saves a fixed set of screenshots (first run, play, busiest board, results, home and sheets).
set -euo pipefail
out=$(realpath -m "$1")
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
cp tools/screens.gd _screens.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_screens.gd" id="1"]\n\n[node name="Screens" type="Node"]\nscript = ExtResource("1")\n' > _screens.tscn
timeout 300 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 540x960 res://_screens.tscn -- "$out" 2>&1 | grep -E "shot|ERROR|WARN" | grep -v -E "V-Sync|audio drivers|status < 0" || true
rm -f _screens.*
