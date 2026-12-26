import QtQuick
import ".."
import "darts.mjs" as Game
import "comebacks.mjs" as Comebacks
import "logic.mjs" as Logic

// The dartboard, played from the line in the floor. The rules are in darts.mjs; here are the hand (a sight that
// shakes and steadies), the darts on their way and in the board, whose turn it is, and what is chalked up. The board
// and the darts themselves are drawn by the room (room.body.glsl takes dart0..2); in the still view, whose picture of
// the board is taken from the same spot, the darts and the chalk are laid over it here. What is written under the
// board, and the buttons, are in Room.qml (dartsCard).
Item {
    id: darts
    objectName: "darts"
    property var room: null
    property var lib: null
    property bool shown: false                  // you stand at the line
    property bool ready: true                   // ... and the view has come to rest
    property bool still: false
    property Image picture                      // the still view's picture of the board
    property bool herReady: true                // Bagira is where she throws from: at your feet
    property real foot: 0                       // how much of the window's foot the card under the board takes
    readonly property bool awake: shown && ready

    // --- the view: from Logic.SPOTS.darts, so near that the cabinet with its open doors fills the window
    readonly property real fov: Math.max(0.235, 0.262 * height / Math.max(1, width), Math.min(0.34, 0.035 / Math.max(0.08, 0.5 - (foot + 6) / Math.max(1, height))))      // (in a low window from further off, so that the card does not lie over the board)
    readonly property real stillFov: 0.235      // (as the picture was taken)
    readonly property real unit: still && picture && picture.implicitHeight > 0 ? Math.max(height, width * picture.implicitHeight / picture.implicitWidth) / 2 / stillFov : height / 2 / fov
    readonly property var eye: ({ far: Logic.SPOTS.darts.x - Game.BOARD.x, up: Game.BOARD.y - Logic.EYE, c: Math.cos(Logic.SPOTS.darts.pitch), s: Math.sin(Logic.SPOTS.darts.pitch) })
    function onScreen(u, v) {                   // a place on the board, in the window
        const e = eye, up = e.up + v, deep = e.far * e.c + up * e.s
        return Qt.point(width / 2 + unit * u / deep, height / 2 - unit * (up * e.c - e.far * e.s) / deep)
    }
    function onBoard(x, y) {                    // and back
        const e = eye, ax = (x - width / 2) / unit, ay = (height / 2 - y) / unit, t = e.far / (e.c - ay * e.s)
        return [ax * t, t * (e.s + ay * e.c) - e.up]
    }
    readonly property real metre: unit / (eye.far * eye.c + eye.up * eye.s)      // how long one is there

    // --- the game
    property var game: Game.newGame(301, false)
    readonly property bool yours: game.who === 0 && game.winner < 0
    property string said: ""                    // what there is to say about the last dart or turn
    property var best: read()                   // your fewest darts for each game: { "301": 21 }
    property bool record: false                 // this one was it
    property var leaders: []                    // the leaderboard, the fewest darts first (Room.qml has it from the Shelf)
    property bool boardOpen: false              // it is before you
    function read() { try { const b = JSON.parse(lib && lib.dartsBest || "{}"); return b && typeof b === "object" ? b : {} } catch (e) { return {} } }
    onLibChanged: best = read()
    function fresh(from, withHer) {
        game = Game.newGame(from, withHer); said = ""; record = false; boardOpen = false; wait = 0; held = -1; flying = null
        clear(); offer(); idle = 0; talk.begin(["start", 1])
    }
    // --- what Bagira has to say about it
    Banter { id: talk; room: darts.room; her: darts.game.her }
    property alias words: talk.words
    property alias next: talk.next
    property alias chance: talk.chance
    property real idle: 0                       // for how long your dart has been waiting
    function comeback(about, secs) { talk.comeback(about, secs) }
    function hush() { idle = 0; talk.hush() }
    readonly property var way: yours && !game.over ? Game.finish(game.left[0], 3 - game.turn.length, game.double) : null

    // --- the darts. Each: the place of its point, and in w how its tail stands (and 10 more if it is Bagira's); y 0: not there.
    readonly property vector4d nowhere: Qt.vector4d(0, 0, 0, 0)
    property vector4d dart0: nowhere
    property vector4d dart1: nowhere
    property vector4d dart2: nowhere
    property var stuck: []                      // where they are in the board: [u, v, w], for the still view
    function put(i, d) { if (i === 0) dart0 = d; else if (i === 1) dart1 = d; else if (i === 2) dart2 = d }
    function clear() { put(0, nowhere); put(1, nowhere); put(2, nowhere); stuck = [] }
    readonly property var hand: [-1.08, 1.472, 1.583 - 0.465 * Math.min(0.34, 0.86 * fov * width / Math.max(1, height))]       // the point of the dart in your hand: low on the right of the view
    function offer() {                          // the next one is in your hand
        if (yours && !game.over && !flying) put(game.turn.length, shown ? Qt.vector4d(hand[0] + 0.05 * draw, hand[1] - 0.004 * draw, hand[2], 0) : nowhere)
    }
    onShownChanged: { held = -1; draw = 0; if (!shown && flying) land(); offer(); if (!shown) { keyed = false; boardOpen = false; hush() } }      // (one on its way when you leave: it gets there)

    // --- the hand
    property real clock: 0
    property real held: -1                      // for how long it has been drawn back; -1: not
    property real draw: 0                       // 0 .. 1: how far back it is
    property point aim: Qt.point(0, 0)          // where you point, on the board
    property bool pointed: false                // you have pointed somewhere
    property bool keyed: false                  // with the keys
    readonly property bool canThrow: awake && !boardOpen && yours && !game.over && !flying
    readonly property real tipsy: room ? 1 + 1.5 * Math.min(1, room.dizzy || 0) : 1          // (rakija does not help)
    readonly property var off: Game.sway(clock, held)
    readonly property point at: Qt.point(aim.x + off[0] * tipsy, aim.y + off[1] * tipsy)
    function press() { if (canThrow && held < 0) held = 0 }
    function release() {
        if (held < 0) return
        held = -1
        if (!canThrow) return
        const s = Game.scatter(0.0025)
        fly(at.x + s[0], at.y + s[1], hand, 0.30)
    }
    function letGo() { held = -1 }              // (nothing thrown)
    property var flying: null                   // { i, from, to, u, v, w, k, secs, rise }
    function fly(u, v, from, secs) {
        const w = Math.sin(game.count[0] * 12.9898 + game.count[1] * 78.233 + u * 900) * 0.8
        flying = { i: game.turn.length, from: from, to: Game.inBoard(u, v), u: u, v: v, w: w + (game.who ? 10 : 0), k: 0, secs: secs, rise: game.who ? 0.80 : 0.30 }
    }
    function land() {
        const f = flying, h = Game.hit(f.u, f.v), who = game.who
        flying = null
        put(f.i, Qt.vector4d(f.to[0], f.to[1], f.to[2], f.w)); stuck = stuck.concat([[f.u, f.v, f.w]])
        if (room) room.sound("dart")
        if (who === 0 && h.value > 0) { worth.text = h.name; worth.at = onScreen(f.u, f.v); worthShow.restart() }
        game = Game.threw(game, h)
        if (game.winner >= 0) won()
        else if (game.over) { said = summed(who); wait = who === 0 ? 1.5 : 2.0 }
        else { said = h.value ? "" : who === 0 ? "Off the board: that one counts for nothing." : "Bagira studies the wall, as if somebody had moved the board."; wait = who === 1 ? 0.8 : 0; draw = 0; offer() }
        idle = 0; comeback(Comebacks.onDart(game), 0.45)
    }
    function summed(who) {
        const t = Game.total(game), you = who === 0
        if (game.bust) return you ? "Bust. Back to " + game.left[0] + "." : "Bagira goes bust, and washes a paw."
        if (you) return t === 180 ? "One hundred and eighty!" : t >= 100 ? t + ". A fine turn." : t === 0 ? "Nothing. It happens to everybody once." : t + " scored."
        return t >= 100 ? "Bagira: " + t + ". She does not look at you." : t < 20 ? "Bagira: " + t + ". She blames the light." : "Bagira: " + t + "."
    }
    // How close her darts fall to what she aims at (darts.mjs): kept with your best games, so she is the same cat tomorrow.
    readonly property real herAim: best.hers > 0 ? Math.max(Game.HERS_BEST, Math.min(Game.HERS_LOOSE, best.hers)) : Game.HERS_FIRST
    function keep(b) { best = b; if (lib && lib.dartsBest !== undefined) lib.dartsBest = JSON.stringify(b) }
    function won() {
        if (game.her) keep(Object.assign({}, best, { hers: Game.herNext(herAim, game.winner === 0) }))
        if (game.winner === 1) { said = "Bagira wins, in " + game.count[1] + " darts. She expected no less."; return }
        const n = game.count[0], k = String(game.from), had = best[k]
        record = !(had > 0) || n < had
        if (record) { const b = Object.assign({}, best); b[k] = n; keep(b) }
        said = "Finished in " + n + " darts." + (record && had > 0 ? " Your best so far." : !record ? " Your best is " + had + "." : "")
    }
    property real wait: 0                       // before the darts are pulled out, or before her next one
    function step(dt) {
        if (!shown) return
        dt = Math.min(dt, 0.1)
        if (awake) talk.speaks(dt)
        if (canThrow && held < 0 && Game.begun(game)) { idle += dt; if (idle > 14) comeback(["slow", 1], 0) }
        if (awake && yours) clock += dt
        if (held >= 0) held += dt
        const to = held >= 0 ? 1 : 0
        if (draw !== to && !flying) { draw = to > draw ? Math.min(1, draw + dt * 7) : Math.max(0, draw - dt * 9); if (canThrow) offer() }
        if (flying) {
            const f = flying
            f.k += dt / f.secs
            if (f.k >= 1) land()
            else { const p = Game.flight(f.from, f.to, f.k, f.rise); put(f.i, Qt.vector4d(p[0], p[1], p[2], f.w * Math.min(1, f.k * 1.4))); if (still) fleeting = f.k }
            return
        }
        if (!awake || game.winner >= 0) return
        if (wait > 0) { wait -= dt; if (wait > 0) return }
        if (game.over) { clear(); game = Game.nextTurn(game); if (yours) { said = ""; offer(); comeback(Comebacks.onTurn(game), 0.3) } else { said = "Bagira's turn."; wait = 0.9 } }
        else if (game.who === 1 && !herReady) said = "Bagira is on her way."
        else if (game.who === 1) { const d = Game.herDart(game, Math.random, herAim); said = ""; fly(d[0], d[1], hers(), 0.66) }
    }
    property real fleeting: 0
    // She throws from the floor at your feet, where you cannot look while you stand at the line: all you see is a dart
    // that comes up from under your view.
    function hers() { return [Logic.SPOTS.darts.x - 0.50, 0.30, Logic.SPOTS.darts.z + 0.10 * (Math.random() - 0.5)] }
    FrameAnimation { running: darts.shown && darts.still && darts.room.inFront; onTriggered: darts.step(frameTime) }      // (in the full room it goes with the room's own beat)
    function key(e) {                           // the arrows aim, the space bar is the hand
        const by = e.modifiers & Qt.ShiftModifier ? 0.002 : 0.006
        const d = e.key === Qt.Key_Left ? [-by, 0] : e.key === Qt.Key_Right ? [by, 0] : e.key === Qt.Key_Up ? [0, by] : e.key === Qt.Key_Down ? [0, -by] : null
        if (d) { keyed = pointed = true; aim = Qt.point(Math.max(-0.3, Math.min(0.3, aim.x + d[0])), Math.max(-0.3, Math.min(0.3, aim.y + d[1]))); return true }
        if (e.key === Qt.Key_Space || e.text === " ") { if (!e.isAutoRepeat) { pointed = true; press() } return true }
        return false
    }
    function keyUp(e) { if (e.key !== Qt.Key_Space && e.text !== " ") return false; if (!e.isAutoRepeat) release(); return true }

    // --- the still view: chalk and darts over the picture
    component Chalk: Text { textFormat: Text.PlainText; font.weight: Font.Medium; anchors.horizontalCenter: parent ? parent.horizontalCenter : undefined }
    component Slate: Item {                     // one of the two slates: 160 by 400, or as large as it is made
        id: slate
        property string name: ""
        property var lines: []                  // what was left after each turn
        property string now: ""                 // what is left
        property string under: ""               // a word below it
        property color chalk: "#0000ff"         // (blue: how the room's shader knows it from the contributors' board's red and green)
        property string face: "monospace"
        property bool struck: true              // each line crossed out, as what is left is when it is less again
        property bool turn: false               // a mark beside the name of whose turn it is
        readonly property real k: width / 160
        readonly property var shown: struck ? lines.slice(-6) : lines.slice(0, 7)
        width: 160; height: 400
        Chalk { font.family: slate.face; color: slate.chalk; y: 16 * slate.k; text: Lang.t(slate.name); font.pixelSize: Math.max(1, 21 * slate.k); font.letterSpacing: 2 * slate.k }
        Rectangle { visible: slate.name !== ""; x: 18 * slate.k; y: 48 * slate.k; width: 124 * slate.k; height: (slate.turn ? 4 : 1.6) * slate.k; color: slate.chalk }
        Repeater {
            model: slate.shown
            Chalk {
                font.family: slate.face; color: slate.chalk
                required property var modelData
                required property int index
                y: (64 + index * 34) * slate.k; text: modelData; font.pixelSize: Math.max(1, (slate.struck ? 25 : 19) * slate.k)
                anchors.horizontalCenterOffset: slate.struck ? 0 : width / 2 - 66 * slate.k
                Rectangle { visible: slate.struck; anchors.verticalCenter: parent.verticalCenter; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width + 12 * slate.k; height: 2.4 * slate.k; rotation: -6; color: slate.chalk }
            }
        }
        Chalk { font.family: slate.face; color: slate.chalk; y: 278 * slate.k; text: slate.now; font.pixelSize: Math.max(1, (slate.now.length > 3 ? 40 : 58) * slate.k) }
        Chalk { font.family: slate.face; color: slate.chalk; y: 354 * slate.k; text: Lang.t(slate.under); font.pixelSize: Math.max(1, 15 * slate.k) }
    }
    // what stands on them: yours on the left; on the right Bagira's, or while you play alone the leaders of 501, or your best
    readonly property var chalked: [
        { name: "YOU", lines: past(0), now: String(game.left[0]), under: game.winner === 0 ? "FINISHED" : game.from + (game.double ? " DOUBLE OUT" : ""), turn: game.her && game.who === 0 },
        game.her ? { name: "BAGIRA", lines: past(1), now: String(game.left[1]), under: game.winner === 1 ? "FINISHED" : "", turn: game.who === 1 }
                 : game.from === 501 && leaders.length ? { name: "LEADERS", lines: leaders.slice(0, 7).map((e) => String(e.n).padStart(3) + " " + e.name.slice(0, 8)), now: "", under: "501", turn: false, struck: false }
                 : { name: "BEST", lines: [], now: best[String(game.from)] > 0 ? String(best[String(game.from)]) : "—", under: best[String(game.from)] > 0 ? "DARTS FOR " + game.from : "NONE YET", turn: false }]
    function past(w) {                          // (what is left stands large at the foot: it is not in the list too)
        const l = [game.from].concat(game.lines[w])
        return game.over && game.who === w || l[l.length - 1] === game.left[w] ? l.slice(0, -1) : l
    }
    Item {
        anchors.fill: parent
        visible: darts.still
        Repeater {
            model: darts.still ? darts.chalked : []
            Slate {
                required property var modelData
                required property int index
                readonly property point mid: darts.onScreen(index ? Game.SLATE.u : -Game.SLATE.u, 0)
                width: Game.SLATE.w * darts.metre; height: Game.SLATE.h * darts.metre; x: mid.x - width / 2; y: mid.y - height / 2
                objectName: "darts.slate." + index
                name: modelData.name; lines: modelData.lines; now: modelData.now; under: modelData.under; turn: modelData.turn; struck: modelData.struck !== false
                chalk: Qt.rgba(0.86, 0.80, 0.68, 0.85); face: darts.room ? darts.room.mono : "monospace"
            }
        }
        component Flights: Item {               // a dart as you see it from behind: its flights, crossed, and the barrel below them
            property bool hersToo: false
            property real size: 38
            width: size; height: size
            Rectangle { x: parent.width / 2 - width / 2; y: parent.height * 0.5; width: Math.max(2, parent.size * 0.10); height: parent.size * 0.62; radius: width / 2; color: "#7a5a26" }
            Repeater { model: 2; Rectangle { required property int index; anchors.centerIn: parent; width: parent.size; height: Math.max(2, parent.size * 0.11); rotation: index ? 45 : -45; color: parent.hersToo ? "#8c3a68" : "#d9ab1e"; border.color: Qt.rgba(0, 0, 0, 0.35) } }
            Rectangle { anchors.centerIn: parent; width: Math.max(2, parent.size * 0.14); height: width; radius: width / 2; color: "#15120f" }
        }
        Repeater {
            model: darts.still ? darts.stuck : []
            Flights {
                required property var modelData
                readonly property point p: darts.onScreen(modelData[0], modelData[1] + 0.022)
                size: 0.040 * darts.metre; hersToo: modelData[2] > 5
                x: p.x - width / 2; y: p.y - height / 2; rotation: modelData[2] * 57 % 45
            }
        }
        Flights {                               // the one on its way
            readonly property var f: darts.still ? darts.flying : null
            readonly property real k: darts.fleeting
            readonly property point to: f ? darts.onScreen(f.u, f.v + 0.022) : Qt.point(0, 0)
            visible: !!f
            size: 0.040 * darts.metre * (1 + 3 * (1 - k) * (1 - k)); hersToo: !!f && f.w > 5
            x: darts.width * 0.62 * (1 - k) + to.x * k - width / 2; y: (darts.height + size) * (1 - k) + to.y * k - height / 2
        }
    }

    // What your dart was worth, said where it landed: your eyes are on the board then, not on the card below it.
    Text {
        id: worth
        objectName: "darts.worth"; textFormat: Text.PlainText
        property point at: Qt.point(0, 0)
        property real rise: 0
        x: Math.round(at.x - width / 2); y: Math.round(at.y - 30 - rise)
        font.family: darts.room ? darts.room.mono : "monospace"; font.pixelSize: 15; font.weight: Font.DemiBold
        color: darts.room ? darts.room.signal : "#FFD328"; style: Text.Outline; styleColor: darts.room ? darts.room.night : "#0A1210"
        opacity: 0; visible: opacity > 0 && darts.shown
        ParallelAnimation {
            id: worthShow
            NumberAnimation { target: worth; property: "rise"; from: 0; to: 12; duration: 700; easing.type: Easing.OutCubic }
            SequentialAnimation {
                NumberAnimation { target: worth; property: "opacity"; from: 0; to: 1; duration: 70 }
                PauseAnimation { duration: 330 }
                NumberAnimation { target: worth; property: "opacity"; to: 0; duration: 300 } }
        }
    }
    // --- the sight, and the pointer that moves it
    Item {
        id: sight
        objectName: "darts.sight"
        readonly property point p: darts.onScreen(darts.at.x, darts.at.y)
        readonly property real r: Math.max(5, (0.004 + Game.shake(darts.held) * 0.55 * darts.tipsy) * darts.metre)
        visible: darts.canThrow && darts.pointed
        x: p.x; y: p.y
        Rectangle { anchors.centerIn: parent; width: 2 * sight.r + 4; height: width; radius: width / 2; color: "transparent"; border.color: Qt.rgba(0, 0, 0, 0.45); border.width: 4 }
        Rectangle { anchors.centerIn: parent; width: 2 * sight.r + 2; height: width; radius: width / 2; color: "transparent"; border.color: darts.room ? darts.room.signal : "yellow"; border.width: 2; opacity: darts.held >= 0 ? 1 : 0.8 }
        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Qt.rgba(0, 0, 0, 0.5) }
        Rectangle { anchors.centerIn: parent; width: 4; height: 4; radius: 2; color: darts.room ? darts.room.signal : "yellow" }
    }
    MouseArea {
        objectName: "darts.hand"
        x: 0; y: 48; width: parent.width; height: Math.max(0, parent.height - 48 - darts.foot)      // (the top line and the card below keep their own)
        enabled: darts.shown
        hoverEnabled: true
        cursorShape: darts.canThrow ? Qt.BlankCursor : Qt.ArrowCursor
        function point(m) { darts.keyed = false; darts.pointed = true; const b = darts.onBoard(m.x + x, m.y + y); darts.aim = Qt.point(b[0], b[1]) }
        onPositionChanged: (m) => point(m)
        onPressed: (m) => { if (darts.room) darts.room.forceActiveFocus(); point(m); darts.press() }
        onReleased: (m) => { point(m); darts.release() }
        onCanceled: darts.letGo()
        onExited: if (!darts.keyed && !pressed) darts.pointed = false
    }
}
