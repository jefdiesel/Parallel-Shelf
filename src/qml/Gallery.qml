import QtQuick 2.15
import "art.js" as Art

// The pictures of the room's wall frame (art.js says what a picture is,
// SharedList.qml how one travels). Painting and keeping one touches nothing
// but this machine. Sharing is a separate step the painter takes: only then
// does the picture go out to other readers.
SharedList {
    id: gallery

    topic: Art.topicFor(store ? store.topicOverride : "")
    key: "art"
    what: "picture"
    says: "art"
    historyMax: 20
    property string hung: ""        // the picture in the frame on the wall
    property double lastShareAt: 0
    readonly property int mineMax: Art.MINE_MAX

    function readStore(now) {
        var saved = Art.readSaved(store.art, now)
        list = saved.list
        gone = saved.gone
        hung = saved.hung
    }
    function storeText() { return Art.saveText(list, gone, hung) }
    function readBody(body) { return Art.read(body) }
    function withHeard(entries, ids, m, now) { return Art.withPicture(entries, ids, { id: m.id, art: m.art, at: m.at }, now) }
    function without(entries, id) { return Art.withoutPicture(entries, id) }
    function withGone(ids, id) { return Art.withGone(ids, id) }
    function freshList(now) { return Art.fresh(list, now) }
    function waits(e) { return e.mine && e.shared && !e.sent }
    function documentOf(e) { return Art.artDocument(e.id, Qt.md5(e.secret), e.art, e.at) }
    function doneDocument(id, secret) { return Art.doneDocument(id, secret) }
    function withSent(id) { return Art.withMark(list, id, true, true) }
    function dropped(e) { if (hung === e.art) hung = "" }

    // Keeps a picture you painted, on this machine only. Returns "" when it
    // is kept, or a sentence saying why it is not.
    function keep(raw) {
        load()
        var art = Art.clean(raw)
        if (!art) return "Paint something first."
        if (Art.indexOfArt(list, art) >= 0) return "That picture is already kept."
        if (Art.countMine(list) >= Art.MINE_MAX) return "You have " + Art.MINE_MAX + " pictures. Delete one first."
        var secret = takeSecret()
        if (!secret) return "Parallel Shelf is still starting. Try again in a moment."
        var now = Date.now()
        var next = Art.withPicture(list, gone, { id: idOf(secret, art), art: art, at: now, mine: true, shared: false, sent: false, secret: secret }, now)
        if (!next) return "That picture could not be kept."
        list = next
        save()
        return ""
    }

    function hang(raw) {
        load()
        var art = Art.clean(raw)
        if (art === hung) return
        hung = art
        save()
    }

    // Sends one of your pictures to the other readers. Returns "" or why not.
    function share(id) {
        load()
        var e = find(id)
        if (!e || !e.mine) return "That picture is not yours to share."
        if (e.shared) return ""
        var now = Date.now()
        if (now - lastShareAt < 20000) return "One picture at a time: wait up to 20 seconds."
        lastShareAt = now
        list = Art.withMark(list, id, true, false)
        save()
        sendWaiting()
        return ""
    }

    // Your own picture: deleted here, and taken down everywhere if it was
    // shared. Another reader's: hidden here.
    function remove(id) {
        load()
        var e = find(id)
        if (!e) return
        dropped(e)
        takeDown(id)
    }
}
