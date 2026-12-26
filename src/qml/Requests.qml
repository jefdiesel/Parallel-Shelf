import QtQuick 2.15
import "requests.js" as Req

// The requests board: each line is a sticky note on the board by the desk of
// the room (requests.js says what a request is, SharedList.qml how it travels).
SharedList {
    id: ledger

    topic: Req.topicFor(store ? store.topicOverride : "")
    key: "requests"
    what: "book request"
    property double lastAskAt: 0
    readonly property int textMax: Req.TEXT_MAX

    function readStore(now) {
        var saved = Req.readSaved(store.requests, now)
        list = saved.list
        gone = saved.gone
    }
    function storeText() { return Req.saveText(list, gone) }
    function readBody(body) { return Req.read(body) }
    function withHeard(entries, ids, m, now) { return Req.withLine(entries, ids, { id: m.id, text: m.text, at: m.at }, now) }
    function without(entries, id) { return Req.withoutLine(entries, id) }
    function withGone(ids, id) { return Req.withGone(ids, id) }
    function freshList(now) { return Req.fresh(list, now) }
    function waits(e) { return e.mine && !e.sent }
    function documentOf(e) { return Req.askDocument(e.id, Qt.md5(e.secret), e.text, e.at) }
    function doneDocument(id, secret) { return Req.doneDocument(id, secret) }
    function withSent(id) { return Req.withSent(list, id) }

    // Puts a note up. Returns "" when it is on the board, or a sentence
    // saying why it is not.
    function ask(raw) {
        load()
        var text = Req.clean(raw)
        if (!text || !Req.keyOf(text)) return "Write a title or an author first."
        if (Req.hasText(list, text)) return "That is already on the board."
        if (Req.countMine(list) >= Req.MINE_MAX) return "You have " + Req.MINE_MAX + " notes on the board. Take one down first."
        var now = Date.now()
        if (now - lastAskAt < 5000) return "One note at a time: wait a few seconds."
        var secret = takeSecret()
        if (!secret) return "Parallel Shelf is still starting. Try again in a moment."
        var next = Req.withLine(list, gone, { id: idOf(secret, text), text: text, at: now, mine: true, sent: false, secret: secret }, now)
        if (!next) return "That note could not be put up."
        lastAskAt = now
        list = next
        save()
        sendWaiting()
        return ""
    }

    // Only the writer has the secret, so only the writer can cross a line out.
    function crossOut(id) {
        var e = find(id)
        if (e && e.mine) takeDown(id)
    }
}
