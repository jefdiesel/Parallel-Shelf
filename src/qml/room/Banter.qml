import QtQuick
import "comebacks.mjs" as Comebacks

// What Bagira has to say about a game you play against her (comebacks.mjs): aloud, and written on the card of the game.
// A moment after the throw, one line at a time, and not after every turn.
QtObject {
    property var room: null
    property bool her: true                     // she plays
    property string words: ""
    property real wordsT: 0                     // how long they still stand there
    property var next: null                     // [what about, in how many seconds]
    property var told: ({})                     // the lines she has used
    property var once: ({})                     // what she says once in a game, and has said
    property var chance: Math.random
    function comeback(about, secs) {
        if (!about || !her || about[1] < 1 && (words !== "" || next || chance() >= about[1])) return
        if (Comebacks.ONCE.indexOf(about[0]) >= 0) { if (once[about[0]] || words !== "" || next) return; once[about[0]] = true }
        next = [about[0], secs]
    }
    function speaks(dt) {
        const busy = !!room && room.catLine >= 0          // (she is telling you something else)
        if (words !== "") { wordsT -= dt; if (wordsT <= 0 || busy) words = "" }
        if (!next) return
        next = [next[0], next[1] - dt]
        if (next[1] > 0) return
        const pick = busy ? "" : Comebacks.pick(next[0], told, Math.random, room ? room.hasHers : null), line = room ? room.her(pick) : pick
        next = null
        if (line === "") return
        words = line; wordsT = room ? room.lineSecs(line) + 0.8 : 4
        if (room && !room.quiet) room.catAloud(line)
    }
    function hush() { next = null; if (words === "") return; words = ""; if (room && room.catLine < 0) room.catAloud("") }
    function begin(about) { hush(); once = {}; comeback(about, 1.2) }
}
