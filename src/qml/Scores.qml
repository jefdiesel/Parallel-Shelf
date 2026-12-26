import QtQuick 2.15
import "scores.js" as Score

// The leaderboard beside the room's dartboard (scores.js says what a line of
// it is, SharedList.qml how one travels). Playing touches nothing but this
// machine: a game goes out only when the player puts it up under a name.
SharedList {
    id: scores

    topic: Score.topicFor(store ? store.topicOverride : "")
    key: "scores"
    what: "darts score"
    says: "said"
    property string name: ""            // the one used last
    readonly property var mine: Score.mine(list)

    function readStore(now) {
        var saved = Score.readSaved(store.scores, now)
        list = saved.list
        gone = saved.gone
        name = saved.name
    }
    function storeText() { return Score.saveText(list, gone, name) }
    function readBody(body) { return Score.read(body) }
    function withHeard(entries, ids, m, now) { return Score.withLine(entries, ids, m, now) }
    function without(entries, id) { return Score.withoutLine(entries, id) }
    function withGone(ids, id) { return Score.withGone(ids, id) }
    function waits(e) { return e.mine && Date.now() - e.sentAt > Score.AGAIN_MS }
    function documentOf(e) { return Score.scoreDocument(e, Qt.md5(e.secret)) }
    function doneDocument(id, secret) { return Score.doneDocument(id, secret) }
    function withSent(id) { return Score.withSent(list, id, Date.now()) }

    // Whether a game would be your line: the first, or better than the one you have.
    function better(darts) {
        var n = Score.count(darts)
        return n > 0 && (!mine || n < mine.n)
    }

    // Puts a game up. Returns "" when it is on the board, or a sentence
    // saying why it is not.
    function put(raw, darts) {
        load()
        var as = Score.cleanName(raw)
        if (!as) return "Write a name first."
        if (!better(darts)) return mine ? "Your line stays: " + mine.n + " darts." : "Only a finished game of 501 goes on the leaderboard."
        var n = Score.count(darts), other = Score.named(list, as)
        if (other && !other.mine && other.n <= n) return other.name + " is on the leaderboard already, with " + other.n + " darts. Take another name."
        var secret = takeSecret()
        if (!secret) return "Parallel Shelf is still starting. Try again in a moment."
        var now = Date.now(), said = Score.said(as, darts), old = mine
        if (old) takeDown(old.id)
        var next = Score.withLine(list, gone, { id: idOf(secret, said), name: as, darts: darts, n: n, said: said, at: now, mine: true, secret: secret, sentAt: 0 }, now)
        if (!next) return "That game is on the leaderboard already."
        list = next
        name = as
        save()
        sendWaiting()
        return ""
    }
}
