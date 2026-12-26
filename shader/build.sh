#!/usr/bin/env bash
# Builds the room's two shaders into src/qml/room, where the app loads them compiled (.qsb).
# Needs qsb from Qt Shader Tools 6.9: on the PATH, or named in QSB.
set -euo pipefail
cd "$(dirname "$0")"
qsb="${QSB:-qsb}"; to="${1:-../src/qml/room}"; work="$(mktemp -d)"
cat qt-header.glsl room.body.glsl > "$work/room.frag"
cp glow.frag "$work/"
for name in room glow; do
  "$qsb" --glsl "300es,150,330" --hlsl 50 --msl 12 -o "$to/$name.frag.qsb" "$work/$name.frag"
done
