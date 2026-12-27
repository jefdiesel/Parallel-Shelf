import QtQuick

// The room in a window and a program of its own, which the app's core starts (core/src/room_window.h). It is told which
// books stand where, and a book taken there opens in this app's reader.
QtObject {
    id: outside
    property var lib: null
    property var yours: []              // Your Shelf, the Parallel Shelf, and the two boards of the small bookcase
    property var parallel: []
    property var reading: []
    property var liked: []
    property var names: []              // the contributors
    property var asked: []              // readers' requests, newest first
    property var node: null             // what this machine's node says of itself
    property var art: []                // strokes: what hangs in your frame, the most liked, the easel's sheet, the three newest
    property string plate: ""           // the words under the most liked
    property bool muted: false          // no sound at all, here or there
    property string privacy: ""         // on or off, as the room says it: it stands in a corner of that window
    property var says: []               // what Bagira says when she is asked
    property var best: ({})             // your fewest darts for 301 and 501, and how well Bagira throws, there and at the hoop
    property var leaders: []            // the leaderboard of 501
    property var painter: null          // paint(strokes, then): they come back as JPEGs (RoomPictures.qml)
    property bool on: false             // its window is there
    property bool starting: false
    signal taken(var work)
    signal menu(string what)            // a thing of the room was chosen there: its menu opens here
    readonly property var menus: ["shelves", "mine", "yours", "desk", "pc", "wiki", "node", "painting", "easel", "canvases", "walkman", "artwork", "liked", "requests", "delivery", "contributors", "privacy", "mixnet", "weblink"]
    signal mute(bool on)                // the sound was turned off or on there
    signal spoke(string line)           // she says this there: in the voice she has here ("": she stops)
    signal played(var best)             // a game of darts is over there: as `best` is now
    signal failed(string why)
    signal missing()                    // this install comes without the 3D view
    property bool waiting: false
    readonly property var list: rows(yours, "yours", 120).concat(rows(parallel, "parallel", 240), rows(reading, "reading", 28), rows(liked, "liked", 28))
    function rows(works, at, most) {                    // (the whole title: a book's look comes from it)
        return works.filter(function (w) { return w && w.cid && (w.short || w.title) }).slice(0, most).map(function (w) {
            return { cid: String(w.cid), title: String(w.short || w.title).replace(/\s+/g, " ").trim().slice(0, 300), author: String(w.author || "").slice(0, 60), at: at }
        })
    }
    // What hangs on the walls goes with the books, as the last of the list (the core takes a list, and 400,000 bytes at the
    // most): the fifteen newest requests, as on the board in this room, and as many of the pictures as there is room for.
    function walls() {
        return { lang: Lang.serbian ? "sr" : "", names: names.map(String), asked: asked.length, node: node ? { state: node.state, height: node.height, peers: node.peers, epoch: node.epoch } : {}, plate: plate, privacy: privacy, muted: muted, says: says, darts: { best: best, leaders: leaders.slice(0, 7).map(function (e) { return { n: e.n, name: String(e.name).slice(0, 8) } }) },
                 notes: asked.slice(0, 15).map(function (n) { return { id: String(n.id), text: String(n.text || "").slice(0, 300), mine: !!n.mine } }) }
    }
    function all(jpegs) { return packed(list, walls(), jpegs) }
    function packed(books, on, jpegs) {
        var room = 390000 - 3 * JSON.stringify([books, on]).length            // (a letter is three bytes at the most)
        if (jpegs) on.pictures = jpegs.map(function (p) { if (p === null) return p; room -= p.length + 3; return room > 0 ? p : "" })      // (null: as it was)
        return books.concat([{ walls: on }])
    }
    // While it is open it is told what has changed, and only that: a picture painted here hangs there a moment later. (A core
    // that does not know the order says so, and is not asked again until the window is opened anew.)
    property var told: ({})             // what it was told last: each thing as text, so that it can be compared
    property bool tells: true
    property bool painting: false
    function texts(of) { var t = {}; for (var k in of) t[k] = JSON.stringify(of[k]); return t }
    function state() { return Object.assign(texts(walls()), { books: JSON.stringify(list), art: art.map(String) }) }
    onArtChanged: soon.restart()
    onListChanged: soon.restart()
    onAskedChanged: soon.restart()
    onNodeChanged: soon.restart()
    onNamesChanged: soon.restart()
    onPlateChanged: soon.restart()
    onPrivacyChanged: soon.restart()
    onMutedChanged: soon.restart()
    property Timer soon: Timer { interval: 500; onTriggered: outside.tell() }
    property Connections language: Connections { target: Lang; function onSerbianChanged() { outside.soon.restart() } }
    function tell() {
        if (!on || !tells) return
        if (waiting || painting) { soon.restart(); return }
        var now = state(), of = walls(), fresh = { only: now.books === told.books }, some = !fresh.only
        for (var k in of) if (k !== "darts" && now[k] !== told[k]) { fresh[k] = of[k]; some = true }      // (the games' figures are the window's own while it is open)
        var had = told.art || [], anew = now.art.map(function (a, i) { return a !== had[i] })
        function go(jpegs) {
            painting = false
            if (on) order("tell", JSON.stringify(packed(fresh.only ? [] : list, fresh, jpegs)), now)
        }
        if (!painter || anew.indexOf(true) < 0) { if (some) go(null); return }
        painting = true
        painter.paint(now.art.map(function (a, i) { return anew[i] ? a : "" }), function (jpegs) { go(anew.map(function (is, i) { return is ? jpegs[i] || "" : null })) })
    }
    function open() {                                    // (open already: it comes to the front)
        if (on || !painter) { starting = !on; send([]); return }
        if (starting) return
        starting = true
        painter.paint(art, function (jpegs) { if (starting) send(jpegs) })
    }
    // (Privacy is told once more right after it opens: only then does the window know that it is told of changes. One that
    // is not takes the word away as soon as you leave it.)
    function send(jpegs) { if (!on) { told = state(); told.privacy = ""; tells = true; soon.restart() } order("open", JSON.stringify(all(jpegs))) }
    function close() { if (on || starting) order("close", ""); starting = false }
    function order(what, data, now) {
        if (!lib || waiting && what === "news") return
        waiting = true
        lib.callVia("parallel_shelf_core", "roomWindow", [what, data], function (raw) {
            waiting = false
            var r = raw
            try { for (var k = 0; k < 4 && (typeof r === "string" || r && r.success === undefined && r.value !== undefined); k++) r = typeof r === "string" ? JSON.parse(r) : r.value } catch (e) { r = null }
            if (what === "open") starting = false
            if (what === "tell" && r && !r.success) { tells = false; return }
            if (!r || !r.success) {
                on = false
                if (what === "open" && r && /not part of this install/.test(r.error)) missing()
                else if (what === "open") failed(r && r.error ? String(r.error) : "The 3D view did not answer.")
                return
            }
            on = !!r.value.running
            if (what === "tell") { if (r.value.told) told = now; else soon.restart() }      // (not told: it is still starting)
            var news = r.value.news || []
            for (var i = 0; i < news.length; i++) hear(news[i])
        }, 8000)
    }
    function hear(n) {
        if (n.did === "take") {
            var w = [yours, parallel, reading, liked].map(function (l) { return l.filter(function (b) { return b && b.cid === n.cid })[0] }).filter(Boolean)[0]
            if (w) { order("front", ""); taken(w) }
        } else if (n.did === "open") {
            if (menus.indexOf(n.what) >= 0) { order("front", ""); menu(n.what) }
        } else if (n.did === "speak") spoke(String(n.line || "").slice(0, 400))
        else if (n.did === "mute") mute(n.on === true)
        else if (n.did === "darts") played(better(n.best))
        else if (n.did === "pace") console.log("room window: " + n.fps + " pictures a second, longest " + n.worst + " ms")
    }
    // What is kept of the games played there: never more darts than you had, and nothing that is not a number.
    function better(b) {
        var out = Object.assign({}, best)
        if (!b || typeof b !== "object") return out
        for (var k of ["301", "501"]) { var n = Math.round(b[k]); if (n >= (k === "301" ? 6 : 9) && n < 10000 && !(out[k] <= n)) out[k] = n }
        for (k of ["hers", "hoop"]) if (b[k] > 0 && b[k] < 1) out[k] = b[k]
        return out
    }
    property Timer listens: Timer { interval: 200; repeat: true; running: outside.on; onTriggered: outside.order("news", "") }
}
