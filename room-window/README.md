# The 3D view

The room in a window of its own, drawn by [Godot 4.8](https://godotengine.org). It is an optional download for Macs with
Apple Silicon. Parallel Shelf Core starts it (`core/src/room_window.h`), tells it which books there are over the
machine's own loopback, and hears from it which one was taken. When Basecamp closes, it closes.

| Files | What they are |
|---|---|
| `*.gd`, `*.gdshader`, `main.tscn` | The window's own source |
| `logic.gd`, `mouse.gd`, `hoop_rules.gd` | Translated by `js2gd.mjs` from `logic.mjs`, `mouse.mjs` and `hoop.mjs` in `src/qml/room` |
| `comebacks.json`, `own_serbian.json` | What Bagira says at the games, and this window's own Serbian texts |
| `GODOT-LICENSES.txt` | The licences of Godot and of everything in it |

Not in Git, because of its size (about 100 MB): the room's shape and light, recorded beforehand from the room in the
app (`baked.mesh`, `sheet-*.res`, `spines.jpg`, `walls.png`, `light.png`, `cat.jpg`), and the sounds. They come with the download.

`scripts/pack-room-window.sh` puts all of it into the one file the app downloads and prints the size and the fingerprint
that belong in `core/src/extras.h`.
