import QtQuick 2.15
import "likes.js" as Like

// Likes for the pictures readers share (likes.js says what one is,
// SharedList.qml how it travels). The picture with the most hangs by the door
// of the room.
SharedList {
    id: likes

    topic: Like.topicFor(store ? store.topicOverride : "")
    key: "likes"
    what: "like"
    says: "said"
    historyMax: 100
    readonly property var counts: Like.counts(list)
    // A like goes out a moment after it is given: one taken back at once was never sent.
    property Timer soon: Timer { interval: 3000; onTriggered: likes.sendWaiting() }

    function readStore(now) {
        var saved = Like.readSaved(store.likes, now)
        list = saved.list
        gone = saved.gone
    }
    function storeText() { return Like.saveText(list, gone) }
    function readBody(body) { return Like.read(body) }
    function withHeard(entries, ids, m, now) { return Like.withLike(entries, ids, m, now) }
    function without(entries, id) { return Like.withoutLike(entries, id) }
    function withGone(ids, id) { return Like.withGone(ids, id) }
    function freshList(now) { return Like.fresh(list, now) }
    function waits(e) {
        return e.mine && !soon.running && Date.now() - e.sentAt > Like.AGAIN_MS
               && (!library || !library.gallery || !!library.gallery.find(e.art))
    }
    function documentOf(e) { return Like.likeDocument(e, Qt.md5(e.secret)) }
    function doneDocument(id, secret) { return Like.doneDocument(id, secret) }
    function withSent(id) { return Like.withSent(list, id, Date.now()) }

    function best(pictures) { return Like.best(pictures, counts, Date.now()) }
    function given(art) { return list.find(function (e) { return e.mine && e.art === art }) || null }

    // Your like for another reader's picture, given or taken back. Returns ""
    // or why not.
    function toggle(picture) {
        load()
        if (!picture || picture.mine) return "Likes are for other readers' pictures."
        var had = given(picture.id)
        if (had) {
            takeDown(had.id)
            return ""
        }
        var secret = takeSecret()
        if (!secret) return "Parallel Shelf is still starting. Try again in a moment."
        var now = Date.now(), said = Like.said(picture.id)
        var next = Like.withLike(list, gone, { id: idOf(secret, said), art: picture.id, said: said, at: now, mine: true, secret: secret, sentAt: 0 }, now)
        if (!next) return "That like could not be kept."
        list = next
        save()
        soon.restart()
        return ""
    }
}
