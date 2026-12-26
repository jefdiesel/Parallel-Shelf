import QtQuick 2.15
import "catalog.js" as Catalog

// Which books can be opened right now. Known without asking: the files on this computer, and the books of readers
// whose Shelf was heard in the last 40 minutes (an open Shelf sends its list every 15). For the rest Storage is asked
// for the book's description, a few at a time and only while the switch is on: whoever has that has the book. The
// books on screen come first, and one that nobody has answered for after a while is "maybe" until Storage is sure. The
// description is not offered to others from here. With the privacy switch on the question goes through the mixnet.
Item {
    id: reach

    property var shelf               // the Library
    property bool on: false
    property var books: []               // in the order they are looked for
    property var inView: null            // function: the cids on screen, which go first
    property int rev: 0                  // an answer changed
    property var counts: ({ here: 0, yes: 0, no: 0, maybe: 0, unknown: 0 })
    readonly property bool looking: on && Object.keys(asked).length > 0

    property int heardMs: 40 * 60000
    property int foundMs: 12 * 3600000   // an answer counts for this long
    property int againMs: 3600000        // not found: asked again after this
    property int waitMs: 180000          // Storage gives up after 35 to 150 s, through the mixnet after ten minutes
    property int earlyMs: 20000          // half of the books that can be reached have answered by then, all but a few in a minute
    property int atOnce: 6
    property int aside: 3                // of these for books that are not on screen, so that scrolling finds room
    property int stepMs: 5000
    property int answersMax: 5000

    property var answers: ({})           // cid: [when, found]
    property var asked: ({})             // cid: [since when its answer is waited for, until when]
    property var later: ({})             // cid: no clear answer, not asked again before this
    property var described: null         // cids whose description Storage has: asked again it would only find that
    property bool reading: false
    property double restUntil: 0
    property int took: 0                 // how long the last counting took, in ms

    signal learned()

    onOnChanged: {
        asked = {}
        described = null
        reading = false
        if (!on) return
        if (!Object.keys(answers).length) answers = shelf.savedReach()
        look()
    }
    onBooksChanged: if (on) soon.restart()

    Timer { id: soon; interval: 200; onTriggered: reach.look() }
    // Rests longer when the shelves are so full that the counting takes a while.
    Timer { interval: Math.max(reach.stepMs, reach.took * 100); repeat: true; running: reach.on; onTriggered: reach.look() }

    // "here", "yes", "no", "maybe" (not found yet), or "" when it is not known.
    function of(work) {
        var cid = Catalog.cleanText(work && work.cid, 200)
        if (!shelf || !cid) return ""
        if (shelf.isMine(work) || shelf.isKept(work) || (!shelf.isPrivate(cid) && shelf.isOpenReadyQuiet(work))) return "here"
        if (Catalog.isChainOnlyWork(work)) return "yes"
        var quiet = shelf.quietFor(cid)
        if (quiet >= 0 && quiet < heardMs) return "yes"
        var said = answers[cid]
        if (said && Date.now() - said[0] <= foundMs) return said[1] ? "yes" : "no"
        return asked[cid] && !shelf.privacy && Date.now() - asked[cid][0] >= earlyMs ? "maybe" : ""
    }

    function look() {
        if (!on || !shelf) return
        var t0 = Date.now(), n = { here: 0, yes: 0, no: 0, maybe: 0, unknown: 0 }, open = [], first = {}
        if (inView) inView().forEach(function (cid) { first[cid] = true })
        for (var i = 0; i < books.length; i++) {
            var s = of(books[i])
            n[s || "unknown"]++
            if (!s) open.push(books[i])
        }
        // What was not found is asked for again after all that was never asked for.
        for (i = 0; i < books.length && n.no; i++)
            if (of(books[i]) === "no") open.push(books[i])
        counts = n
        rev++
        took = Date.now() - t0
        ask(open.filter(function (w) { return first[w.cid] }), atOnce)
        ask(open.filter(function (w) { return !first[w.cid] }), aside)
    }

    function ask(open, most) {
        var now = Date.now(), waiting = {}, cid
        for (cid in asked) if (asked[cid][1] > now) waiting[cid] = asked[cid]; else later[cid] = now + againMs
        asked = waiting
        if (!open.length || now < restUntil || shelf.storageState !== "running" || shelf.deliveryState !== "running"
                || shelf.shareActive || shelf.job || shelf.openingWork || (shelf.privacy && shelf.mixnetOff)) return
        if (!described) {
            if (!reading) readDescribed()
            return
        }
        for (var i = 0; i < open.length && Object.keys(asked).length < most; i++) {
            cid = Catalog.cleanText(open[i].cid, 200)
            var said = answers[cid]
            if (asked[cid] || described[cid] || later[cid] > now || (said && now - said[0] < againMs)
                    || shelf.routes[cid] || shelf.retryWorks[cid] || shelf.privateFetches[cid]) continue
            askFor(cid)
        }
    }

    function readDescribed() {
        reading = true
        shelf.call("storage_module", "manifests", [], function (listed) {
            reading = false
            if (!listed || !listed.ok) { restUntil = Date.now() + 60000; return }
            var had = {}
            Catalog.listedCids(listed.value).forEach(function (m) { had[Catalog.cleanText(m.cid, 200)] = true })
            described = had
            look()
        }, 15000)
    }

    function askFor(cid) {
        var next = Object.assign({}, asked)
        next[cid] = [Date.now(), Date.now() + (shelf.privacy ? shelf.routeMs : waitMs)]
        asked = next
        shelf.call("storage_module", "downloadManifest", [cid, shelf.privacy, false], function (r) {
            if (r && r.ok) return
            asked = Catalog.without(asked, cid)
            restUntil = Date.now() + 60000          // Storage is busy: left alone for a minute
        }, 15000)
    }

    // True when this answer was asked for here, and only here.
    function answered(p) {
        var cid = Catalog.cleanText(p && p.cid, 200)
        if (!asked[cid]) return false
        asked = Catalog.without(asked, cid)
        // Not reaching the mixnet, or Storage, says nothing about the book.
        if (p.success !== true && /mix|prox|time|start|running|initial/i.test(String(p.error || ""))) later[cid] = Date.now() + 600000
        else note(cid, p.success === true)
        if (p.success === true && described) described[cid] = true
        if (on) soon.restart()
        return !shelf.routes[cid] && !shelf.retryWorks[cid]
    }

    function note(cid, found) {
        answers[cid] = [Date.now(), found]
        var all = Object.keys(answers)
        if (all.length > answersMax) {
            var kept = {}
            all.sort(function (a, b) { return answers[b][0] - answers[a][0] })
            all.slice(0, answersMax * 0.9).forEach(function (one) { kept[one] = answers[one] })
            answers = kept
        }
        learned()
    }
}
