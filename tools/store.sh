#!/usr/bin/env bash
# Usage: tools/store.sh <out_dir>
# Saves the 1080x1920 store screenshots. Overwrites the local save with sample progress.
set -euo pipefail
out=$(realpath -m "$1")
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
cp tools/store.gd _store.gd
printf '[gd_scene format=3]\n\n[ext_resource type="Script" path="res://_store.gd" id="1"]\n\n[node name="Store" type="Node"]\nscript = ExtResource("1")\n' > _store.tscn
timeout 300 xvfb-run -a -s "-screen 0 1080x1920x24" "$GODOT" --path . --rendering-driver opengl3 --resolution 1080x1920 res://_store.tscn -- "$out" 2>&1 | grep -E "shot|ERROR|WARN" | grep -v -E "V-Sync|audio drivers|status < 0" || true
rm -f _store.*
