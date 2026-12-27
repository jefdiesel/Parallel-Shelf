#!/usr/bin/env bash
# Packs the 3D view into the one file the app downloads (core/src/extras.h).
#   pack-room-window.sh <Godot.app> <folder with the recorded room and the sounds> <folder for the result>
# The same files always give the same archive: no owner, no dates, one order.
set -euo pipefail
[ $# = 3 ] || { sed -n 2,4p "$0"; exit 2; }
repo="$(cd "$(dirname "$0")/.." && pwd)"
godot="$1"; baked="$2"; out="$3"; name=room-window-macos-arm64-2.tar.xz
work="$(mktemp -d)"
mkdir -p "$work/room/fonts" "$out"
export COPYFILE_DISABLE=1

cp -R "$godot" "$work/Godot.app"
codesign --verify --deep --strict "$work/Godot.app"
cp "$repo/room-window/GODOT-LICENSES.txt" "$work/"
cp "$repo"/room-window/*.gd "$repo"/room-window/*.gdshader "$repo"/room-window/*.json \
   "$repo/room-window/main.tscn" "$repo/room-window/project.godot" "$work/room/"
cp -R "$repo/room-window/pics" "$work/room/pics"
cp "$repo"/src/qml/fonts/{FiraCode,PublicSans-Bold,PublicSans-Medium,PublicSans-Regular}.ttf \
   "$repo"/src/qml/fonts/{FiraCode,PublicSans}-OFL.txt "$work/room/fonts/"
cp "$baked"/{baked.mesh,cat.jpg,light.png,walls.png,spines.jpg} "$baked"/sheet-*.res "$work/room/"
cp -R "$baked/sound" "$work/room/sound"
node --input-type=module - "$repo" "$work/room" <<'JS'
import { writeFileSync } from "node:fs"
const [repo, room] = process.argv.slice(2)
const { TEXTS } = await import(repo + "/src/qml/serbian.mjs"), { LINES } = await import(repo + "/src/qml/room/serbian-lines.mjs")
writeFileSync(room + "/serbian.json", JSON.stringify(TEXTS))
writeFileSync(room + "/her_serbian.json", JSON.stringify(Object.fromEntries(LINES.map((l) => [l[2], [l[3], l[1]]]))))
JS

xattr -cr "$work"
find "$work" -exec touch -h -t 202601010000 {} +
(cd "$work" && find . -type f -o -type l | LC_ALL=C sort > "$out/files.txt")
tar -cf - --no-xattrs --no-mac-metadata --uid 0 --gid 0 --uname "" --gname "" -C "$work" -T "$out/files.txt" | xz -9e -T1 > "$out/$name"
echo "unpacked: $(find "$work" -type f -exec stat -f %z {} + | awk '{s += $1} END {printf "%.0f MB", s / 1e6}')"
echo "size: $(stat -f %z "$out/$name")"
echo "sha256: $(shasum -a 256 "$out/$name" | cut -d' ' -f1)"
