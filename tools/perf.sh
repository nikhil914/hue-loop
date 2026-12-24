#!/usr/bin/env bash
# Usage: tools/perf.sh  (prints draw calls and primitives for three play states on each Graphics level, OpenGL 3 under xvfb)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
cp tools/perf.gd _perf.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_perf.gd" id="1"]\n\n[node name="Perf" type="Node"]\nscript = ExtResource("1")\n' > _perf.tscn
timeout 300 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 540x960 res://_perf.tscn 2>&1 | grep -E "^state|, [0-9]+, [0-9]+|ERROR" | grep -v "status < 0" || true
rm -f _perf.*
