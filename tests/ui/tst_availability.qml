import QtQuick 2.15
import QtTest 1.2
import QtCore
import "../../src/qml"

// The switch "Available": which books can be opened right now.
Item {
    id: bench
    width: 1280
    height: 760

    Component { id: networkMaker; FakeNetwork {} }
    Component { id: installMaker; Install { width: 1280; height: 760 } }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }

    TestCase {
        name: "Availability"
        when: windowShown

        property var network: null
        property var memory: null

        function initTestCase() {
            Qt.application.organization = "parallel-shelf-tests"
            Qt.application.domain = "parallel-shelf.test"
            memory = memoryMaker.createObject(bench)
        }
        function init() {
            ["catalog", "shelf", "locals", "holds", "epoch", "downloaded", "overrides", "withdrawn", "kept", "privates", "dests",
             "reach", "shelfView"].forEach(function (k) { memory.setValue(k, "") })
            memory.setValue("showReach", false)
            memory.setValue("serbian", false)
            memory.sync()
            network = createTemporaryObject(networkMaker, bench)
        }
        function cleanup() { compare(network.mistakes, [], "calls the real modules would refuse") }

        readonly property string there: "A".repeat(43) + "="
        readonly property string silent: "B".repeat(43) + "="

        function book(cid, title) {
            return { id: "id-" + cid, cid: cid, title: title, author: "Ann Reader", filename: cid + ".epub", size: 5, kind: "book", addedAt: Date.now() - 86400000 }
        }
        // As the Store tells it: times in nanoseconds.
        function hear(lib, pub, own, minutesAgo) {
            lib.applyDeliveryBody(JSON.stringify({ kind: "shelf", cid: "", works: own, pub: pub, sig: "x",
                authored: own.map(function (w) { return { cid: w.cid, seq: 1, sig: "c2ln" + w.cid, id: w.id, addedAt: w.addedAt } }) }),
                (Date.now() - minutesAgo * 60000) * 1e6, "history")
        }
        function asks(one) {
            return one.basecamp.calls.filter(function (c) { return c.method === "downloadManifest" })
        }
        function open(privacy) {
            var one = createTemporaryObject(installMaker, bench, { network: network, privacy: privacy })
            var lib = one.shelf.library
            tryVerify(function () { return lib.storageState === "running" && lib.deliveryState === "running" }, 5000)
            hear(lib, there, [book("zDvLive", "Live Book")], 5)
            hear(lib, silent, [book("zDvFound", "Found Book"), book("zDvGone", "Gone Book"), book("zDvKnown", "Described Book")], 600)
            // The pretend Storage counts all it can reach as stored here: this one's description is here from the
            // start, and the other book turns up once that has been read.
            network.files["zDvKnown"] = "a book"
            lib.reach.describedChanged.connect(function () { if (lib.reach.described) network.files["zDvFound"] = "a book" })
            tryVerify(function () { return one.shelf.shownOthers.length === 4 }, 5000,
                "books: " + one.shelf.shownOthers.map(function (w) { return w.cid }) + " of " + lib.works.map(function (w) { return w.cid }))
            return one
        }
        function of(one, cid) { return one.shelf.library.reach.of(one.shelf.shownOthers.filter(function (w) { return w.cid === cid })[0]) }

        function test_nothing_is_asked_until_the_switch_is_on() {
            var one = open(false)
            var button = one.shelf.findNamed(one.shelf, "shelf.view.available")
            verify(button.visible)
            wait(400)
            compare(asks(one).length, 0)
            compare(one.shelf.reachLine(), "")
            mouseClick(button)
            verify(one.shelf.library.showReach)
            tryVerify(function () { return of(one, "zDvFound") === "yes" && of(one, "zDvGone") === "no" }, 5000)
            compare(of(one, "zDvLive"), "yes")
            asks(one).forEach(function (c) {
                verify(c.args[0] !== "zDvLive", "its reader was heard just now: not asked for")
                compare(c.args[2], false, "what comes for the question is not offered to others")
            })
            mouseClick(button)
            var n = asks(one).length
            one.shelf.library.reach.answers = {}
            wait(400)
            compare(asks(one).length, n, "off again: nothing more is asked")
        }

        function test_the_cards_and_the_line_say_it() {
            var one = open(false), lib = one.shelf.library
            lib.showReach = true
            tryVerify(function () { return lib.reach.counts.no >= 1 && !lib.reach.looking }, 5000)
            verify(one.shelf.reachLine().indexOf(" not available") > 0, one.shelf.reachLine())
            var said = {}
            function walk(item) {
                if (item.objectName === "cardReachText" && item.parent.parent.visible) said[item.text] = (said[item.text] || 0) + 1
                for (var i = 0; i < item.children.length; i++) walk(item.children[i])
            }
            tryVerify(function () { said = {}; walk(one.shelf); return said["not available"] >= 1 && said["available"] >= 2 }, 5000, "marks: " + JSON.stringify(said))
            lib.showReach = false
            said = {}; walk(one.shelf)
            compare(Object.keys(said).length, 0)
        }

        // Asked again, Storage would find the description it already has, not a reader who has the book.
        function test_a_description_that_is_here_already_proves_nothing() {
            var one = open(false), lib = one.shelf.library
            lib.showReach = true
            tryVerify(function () { return of(one, "zDvGone") === "no" && of(one, "zDvFound") === "yes" }, 5000)
            compare(of(one, "zDvKnown"), "")
            verify(!asks(one).some(function (c) { return c.args[0] === "zDvKnown" }), "not asked for")
            tryVerify(function () { return one.shelf.reachLine().indexOf("1 not known") > 0 }, 5000, one.shelf.reachLine())
        }

        function test_no_clear_answer_is_not_a_no() {
            var one = open(false), lib = one.shelf.library
            one.basecamp.hangDownloadManifest = true
            lib.showReach = true
            tryVerify(function () { return Object.keys(lib.reach.asked).length === 2 }, 5000)
            verify(lib.reach.answered({ cid: "zDvGone", success: false, error: "All Mix lookup proxies failed" }))
            compare(of(one, "zDvGone"), "")
            verify(!lib.reach.answered({ cid: "zDvOther", success: false }), "somebody else's question")
        }

        function test_a_few_at_a_time_and_never_beside_an_opening_book() {
            var one = open(false), lib = one.shelf.library, more = []
            for (var i = 0; i < 9; i++) more.push(book("zDvMore" + i, "More Book " + i))
            hear(lib, silent, more, 500)
            tryVerify(function () { return one.shelf.shownOthers.length === 13 }, 5000)
            one.basecamp.hangDownloadManifest = true
            lib.openingWork = more[0]
            lib.showReach = true
            wait(400)
            compare(asks(one).length, 0, "a book is being opened: that comes first")
            lib.openingWork = null
            lib.reach.look()
            // Two on screen are not known; the rest of the shelf only ever fills up to three.
            tryVerify(function () { return asks(one).length === 3 }, 5000, "asked " + asks(one).length)
            lib.reach.look()
            wait(300)
            compare(asks(one).length, 3)
        }

        function test_the_books_on_screen_come_first() {
            var one = open(false), lib = one.shelf.library, more = [], shown = {}
            for (var i = 0; i < 40; i++) more.push(book("zDvMany" + i, "Many Book " + i))
            hear(lib, silent, more, 500)
            tryVerify(function () { return one.shelf.shownOthers.length === 44 }, 5000)
            var right = one.shelf.findNamed(one.shelf, "rightCase")
            tryVerify(function () { return right.grid.count === 44 }, 8000, "cards " + right.grid.count)
            verify(right.grid.contentHeight > right.grid.height * 2)
            right.grid.contentY = right.grid.contentHeight - right.grid.height
            wait(100)
            right.cidsInView().forEach(function (cid) { shown[cid] = true })
            var n = Object.keys(shown).length
            verify(n >= 4 && n <= 12, "on screen: " + n)
            one.basecamp.hangDownloadManifest = true
            lib.showReach = true
            tryVerify(function () { return asks(one).length === Math.max(3, Math.min(6, n)) }, 5000, "asked " + asks(one).length + ", on screen " + n)
            var early = asks(one).filter(function (c) { return shown[c.args[0]] }).length
            compare(early, Math.min(6, n), "all of these are on screen")
            one.shelf.setShelfView("spines")
            tryVerify(function () { return right.cidsInView().length > 10 }, 5000, "spines on screen " + right.cidsInView().length)
        }

        function test_a_book_nobody_has_answered_for_is_not_found_yet() {
            var one = open(false), lib = one.shelf.library
            one.basecamp.hangDownloadManifest = true
            lib.reach.earlyMs = 300
            lib.showReach = true
            tryVerify(function () { return of(one, "zDvGone") === "maybe" }, 5000)
            compare(of(one, "zDvKnown"), "", "never asked for: nothing is said")
            lib.reach.look()
            compare(lib.reach.counts.maybe, 2)
            verify(one.shelf.reachLine().indexOf("2 not found yet") > 0, one.shelf.reachLine())
            lib.reach.answered({ cid: "zDvGone", success: true })
            compare(of(one, "zDvGone"), "yes", "somebody had it after all")
        }

        function test_with_privacy_on_it_goes_through_the_mixnet() {
            var one = open(true), lib = one.shelf.library
            lib.showReach = true
            tryVerify(function () { return asks(one).length > 0 }, 5000)
            asks(one).forEach(function (c) { compare(c.args[1], true, c.args[0]); compare(c.args[2], false) })
        }

        function test_answers_are_kept_and_run_out() {
            var one = open(false), lib = one.shelf.library
            var hour = 3600000
            lib.reach.answers = { "zDvFound": [Date.now() - hour, true], "zDvGone": [Date.now() - 13 * hour, false] }
            compare(of(one, "zDvFound"), "yes")
            compare(of(one, "zDvGone"), "", "too long ago")
            lib.reach.answersMax = 10
            for (var i = 0; i < 12; i++) lib.reach.note("zDvMany" + i, true)
            verify(Object.keys(lib.reach.answers).length <= 10, "and they do not pile up")
            verify(!lib.reach.answers["zDvGone"], "the oldest goes first")
            verify(lib.reach.answers["zDvMany11"])
        }
    }
}
