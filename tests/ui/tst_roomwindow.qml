import QtQuick
import QtTest
import "../../src/qml"

// The room in a window of its own: what the app tells the core, and what it does with the core's news.
Item {
    id: bench
    property alias fakeLib: lib
    width: 400; height: 200
    QtObject {
        id: lib
        property var calls: []
        property var answer: ({ running: true, news: [] })
        property string error: ""
        property bool onlyTell: false
        function callVia(module, method, args, cb) {
            calls.push([module, method, args])
            var now = JSON.stringify(error && (!onlyTell || args[0] === "tell") ? { success: false, value: null, error: error } : { success: true, value: answer, error: "" })
            answer = { running: answer.running, news: [], told: answer.told }          // (the core tells each thing once)
            cb(now)
        }
    }
    RoomPictures { id: pictures }
    property var opened: null
    property string why: ""
    property int lacks: 0
    property string said: "-"
    property string menu: ""
    property var best: null
    RoomWindow { id: outside; lib: bench.fakeLib; yours: [{ cid: "abc", title: "Meditations", author: "Marcus Aurelius" }, { cid: "", title: "No file" }]; parallel: [{ cid: "def", title: "The  Prince ", author: "Machiavelli" }]; onMenu: function (what) { bench.menu = what }; onTaken: function (work) { opened = work } onFailed: function (w) { why = w } onSpoke: function (l) { said = l } onPlayed: function (b) { bench.best = b }
                 onMissing: bench.lacks++ }
    TestCase {
        name: "RoomWindow"
        function init() { lib.calls = []; lib.error = ""; lib.answer = { running: true, news: [] }; opened = null; why = ""; lacks = 0; outside.on = false }
        function test_it_sends_the_books_with_a_file() {
            outside.open()
            compare(lib.calls[0].slice(0, 2), ["parallel_shelf_core", "roomWindow"])
            compare(lib.calls[0][2][0], "open")
            compare(JSON.parse(lib.calls[0][2][1]).slice(0, -1), [{ cid: "abc", title: "Meditations", author: "Marcus Aurelius", at: "yours" }, { cid: "def", title: "The Prince", author: "Machiavelli", at: "parallel" }])
            verify(outside.on && !outside.starting)
        }
        function test_what_hangs_on_the_walls_is_the_last_of_the_list() {      // (the core takes nothing but a list)
            outside.names = ["one", "two"]; outside.node = { state: "Online", height: 7, peers: 2, epoch: 1, wallet: "x" }
            outside.asked = Array(20).fill(0).map(function (n, i) { return { id: i, text: "book " + i, mine: i === 1 } })
            outside.open()
            var sent = JSON.parse(lib.calls[0][2][1])
            verify(Array.isArray(sent))
            compare(sent.length, 3)
            var walls = sent[2].walls
            compare(walls.names, ["one", "two"])
            compare(walls.node, { state: "Online", height: 7, peers: 2, epoch: 1 })
            compare(walls.asked, 20)
            compare(walls.notes.length, 15)
            compare(walls.notes[1], { id: "1", text: "book 1", mine: true })
            outside.node = null
            compare(outside.all()[2].walls.node, {})
        }
        function test_it_never_sends_more_than_the_core_takes() {
            var big = "x".repeat(150000), sent = outside.all([big, big, big, "small"])
            compare(sent[2].walls.pictures.map(function (p) { return p.length }), [150000, 150000, 0, 0])
            verify(JSON.stringify(sent).length < 400000)
        }
        function test_pictures_are_painted_first() {
            outside.painter = pictures; outside.art = ["4.3a00zz", "", "4"]
            outside.open()
            verify(outside.starting)
            tryVerify(function () { return lib.calls.length > 0 }, 4000)
            var p = JSON.parse(lib.calls[0][2][1])[2].walls.pictures
            compare(p.length, 3)
            compare(p[1], "")
            compare(p[2].slice(0, 4), "/9j/")                                   // (a JPEG)
            tryCompare(pictures, "active", false)
            verify(!outside.starting)
            outside.painter = null
        }
        function test_closed_while_it_paints_it_stays_closed() {
            outside.painter = pictures; outside.art = ["4", "4"]
            outside.open()
            outside.close()
            tryVerify(function () { return !pictures.active }, 4000)
            compare(pictures.done.length, 2)
            verify(!lib.calls.some(function (c) { return c[2][0] === "open" }))
            outside.painter = null
        }
        function test_a_book_taken_there_opens_here() {
            outside.open()
            lib.answer = { running: true, news: [{ did: "take", cid: "abc" }] }
            tryVerify(function () { return opened !== null && opened.title === "Meditations" })
            verify(lib.calls.some(function (c) { return c[2][0] === "front" }))
        }
        function test_a_book_of_the_parallel_shelf_opens_too() {
            outside.hear({ did: "take", cid: "def" })
            compare(opened.author, "Machiavelli")
        }
        function test_a_menu_chosen_there_opens_here() {
            outside.hear({ did: "open", what: "wiki" })
            compare(menu, "wiki")
            verify(lib.calls.some(function (c) { return c[2][0] === "front" }))
            menu = ""; lib.calls = []
            for (var bad of ["party", "", undefined, "constructor", ["pc"]]) outside.hear({ did: "open", what: bad })
            compare(menu, "")
            compare(lib.calls.length, 0)
        }
        function tellings() { return lib.calls.filter(function (c) { return c[2][0] === "tell" }).map(function (c) { return JSON.parse(c[2][1]) }) }
        function test_a_picture_painted_here_hangs_there() {
            outside.painter = pictures; outside.art = ["4.3a00zz", "", "4"]
            outside.open()
            tryVerify(function () { return outside.on }, 4000)
            lib.answer = { running: true, news: [], told: true }
            outside.art = ["4.3a00zz", "", "4.3a00zz"]
            tryVerify(function () { return tellings().length === 1 }, 4000)
            var sent = tellings()[0]
            compare(sent.length, 1, "the books are not sent again")
            compare(Object.keys(sent[0].walls).sort(), ["only", "pictures", "privacy"])
            compare(sent[0].walls.only, true)
            compare(sent[0].walls.pictures.slice(0, 2), [null, null])
            compare(sent[0].walls.pictures[2].slice(0, 4), "/9j/")
            // the same again: nothing is said
            outside.art = ["4.3a00zz", "", "4.3a00zz"]; wait(800)
            compare(tellings().length, 1)
            outside.painter = null; outside.art = []
        }
        function test_only_what_has_changed_is_told() {
            outside.asked = []; outside.open(); verify(outside.on); wait(700)
            lib.calls = []; lib.answer = { running: true, news: [], told: false }         // (it is still starting)
            outside.asked = [{ id: 1, text: "Emma" }]
            tryVerify(function () { return tellings().length === 1 })
            lib.answer = { running: true, news: [], told: true }
            tryVerify(function () { return tellings().length === 2 }, 2000, "said once more")
            compare(Object.keys(tellings()[1][0].walls).sort(), ["asked", "notes", "only", "privacy"])
            var had = outside.yours
            outside.yours = had.concat([{ cid: "new", title: "Walden" }])
            lib.answer = { running: true, news: [], told: true }
            tryVerify(function () { return tellings().length === 3 })
            var last = tellings()[2]
            compare(last.slice(-1)[0].walls.only, false); verify(last.some(function (b) { return b.cid === "new" }))
            outside.yours = had; outside.asked = []; wait(700)
        }
        // Told once more right after it opens, so that the window knows it hears of changes; then only when it changes.
        function test_the_window_is_told_whether_privacy_is_on() {
            outside.privacy = "on"; outside.open()
            lib.answer = { running: true, news: [], told: true }
            compare(outside.all()[2].walls.privacy, "on")
            tryVerify(function () { return tellings().length === 1 }, 2000)
            compare(tellings()[0], [{ walls: { only: true, privacy: "on" } }])
            wait(700); compare(tellings().length, 1)
            outside.privacy = "off"
            tryVerify(function () { return tellings().length === 2 }, 2000)
            compare(tellings()[1], [{ walls: { only: true, privacy: "off" } }])
            outside.privacy = ""
        }
        function test_the_sound_is_turned_off_in_both() {
            outside.privacy = "on"; outside.open(); lib.answer = { running: true, news: [], told: true }
            compare(outside.all()[2].walls.muted, false)
            tryVerify(function () { return tellings().length === 1 }, 2000); wait(700)
            outside.muted = true
            tryVerify(function () { return tellings().length === 2 }, 2000)
            compare(tellings()[1], [{ walls: { only: true, muted: true } }])
            outside.muted = false; outside.privacy = ""
        }
        function test_a_core_without_that_order_is_asked_once() {
            outside.open(); wait(700); lib.calls = []
            lib.error = "There is no such order."; lib.onlyTell = true
            outside.asked = [{ id: 1, text: "Emma" }]
            tryVerify(function () { return tellings().length === 1 })
            verify(outside.on, "the window is still open"); compare(why, "")
            lib.error = ""; lib.onlyTell = false
            outside.asked = [{ id: 2, text: "Dracula" }]; wait(800)
            compare(tellings().length, 1)
            outside.asked = []
        }
        function test_the_window_is_told_the_language() {
            compare(outside.all()[2].walls.lang, "")
            Lang.serbian = true
            compare(outside.all()[2].walls.lang, "sr")
            Lang.serbian = false
        }
        function test_what_she_says_there_is_heard_here() {
            outside.says = ["“{book}”? Mrr."]
            compare(outside.all()[2].walls.says, ["“{book}”? Mrr."])
            outside.hear({ did: "speak", line: "Mrr. A treat." })
            compare(said, "Mrr. A treat.")
            outside.hear({ did: "speak" })
            compare(said, "")
        }
        function test_your_best_at_the_dartboard_is_the_same_here_and_there() {
            outside.best = { "301": 20 }; outside.leaders = [{ n: 30, name: "A long name", games: 4 }]
            compare(outside.all()[2].walls.darts, { best: { "301": 20 }, leaders: [{ n: 30, name: "A long n" }] })
            lib.answer = { running: true, news: [{ did: "darts", best: { "301": 24, "501": 33, hers: 0.015, hoop: 0.06, extra: "x" } }] }
            outside.order("news", "")
            compare(bench.best, { "301": 20, "501": 33, hers: 0.015, hoop: 0.06 })
            for (var bad of [null, "x", { "301": 2, "501": "many", hers: -1 }]) compare(outside.better(bad), { "301": 20 })
            outside.best = {}; outside.leaders = []
        }
        function test_a_book_it_does_not_know_opens_nothing() {
            outside.hear({ did: "take", cid: "other" })
            compare(opened, null)
        }
        function test_it_stops_asking_once_the_window_is_gone() {
            outside.open()
            lib.answer = { running: false, news: [] }
            tryCompare(outside, "on", false)
            var n = lib.calls.length
            wait(500)
            compare(lib.calls.length, n)
        }
        function test_it_says_why_it_did_not_open() {
            lib.error = "The room's window is not part of this install."
            outside.open()
            compare([why, lacks], ["", 1])
            verify(!outside.on && !outside.starting)
            lib.error = "The room's window did not start."
            outside.open()
            compare([why, lacks], [lib.error, 1])
        }
        function test_closing_asks_only_for_a_window_that_is_there() {
            outside.close()
            compare(lib.calls.length, 0)
        }
    }
}
