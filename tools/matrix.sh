#!/usr/bin/env bash
# Usage: tools/matrix.sh <out_dir> [case,case...]
# Saves the visual check set: looks, quality levels, symbols, wipe, tray, win and both phone shapes.
set -euo pipefail
out=$(realpath -m "$1"); shift
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
cp tools/matrix.gd _matrix$$.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_matrix%s.gd" id="1"]\n\n[node name="Matrix" type="Node"]\nscript = ExtResource("1")\n' "$$" > _matrix$$.tscn
timeout 600 xvfb-run -a -s "-screen 0 1080x2400x24" "$GODOT" --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 1080x1920 res://_matrix$$.tscn -- "$out" "$@" 2>&1 | grep -E "shot|ERROR|WARN" | grep -v -E "V-Sync|audio drivers|status < 0" || true
rm -f _matrix$$.*
