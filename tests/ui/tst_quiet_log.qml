import QtQuick 2.15
import QtTest 1.2
import QtCore
import "../../src/qml/catalog.js" as Catalog

// The room's sounds as the core is asked for them, and what must not fill Basecamp's log: questions to a module that is
// not running, sounds left out, and whole pictures.
Item {
    id: bench
    width: 960
    height: 680

    Component { id: networkMaker; FakeNetwork {} }
    Component { id: installMaker; Install {} }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }
    Canvas {
        id: whitePaper
        width: 96; height: 144; renderTarget: Canvas.Image; renderStrategy: Canvas.Immediate
        property bool done: false
        onPaint: { var c = getContext("2d"); c.fillStyle = "#ffffff"; c.fillRect(0, 0, width, height) }
        onPainted: done = true
    }

    TestCase {
        id: check
        name: "QuietLog"
        when: windowShown
        property var network: null

        function initTestCase() {
            Qt.application.organization = "parallel-shelf-tests"
            Qt.application.domain = "parallel-shelf.test"
        }
        function init() {
            var memory = memoryMaker.createObject(bench)
            ;["catalog", "shelf", "locals", "holds", "epoch"].forEach(function (k) { memory.setValue(k, "") })
            memory.sync(); memory.destroy()
            network = createTemporaryObject(networkMaker, bench)
        }
        function install(options) {
            var ana = createTemporaryObject(installMaker, bench, { network: network })
            Object.assign(ana.basecamp, options || {})
            var lib = ana.shelf.library
            tryVerify(function () { return lib.storageState === "running" && lib.deliveryState === "running" }, 5000)
            return ana
        }
        function asked(ana, method) {
            return ana.basecamp.calls.filter(function (c) { return c.method === method }).map(function (c) { return String(c.args[0]) }).join()
        }

        function test_the_hatch_is_heard_whatever_else_sounds() {
            var ana = install(), lib = ana.shelf.library
            lib.playSound("purr"); lib.playSound("hatch"); lib.playSound("meow")
            tryVerify(function () { return asked(ana, "playSound") === "purr,hatch" }, 3000, "nothing takes its place: " + asked(ana, "playSound"))
            tryVerify(function () { return !lib.soundAsked }, 3000)
            ana.basecamp.calls = []; ana.basecamp.soundsPlayed = []; ana.basecamp.soundsTooSoon = 1
            lib.lastCallError = ""
            lib.playSound("hatch")
            tryVerify(function () { return ana.basecamp.soundsPlayed.join() === "hatch" }, 3000, "refused as too soon, it is asked for again")
            compare(asked(ana, "playSound"), "hatch,hatch"); compare(lib.lastCallError, "", "a sound left out is no error")
            ana.basecamp.soundsPlayed = []; ana.basecamp.soundsTooSoon = 1
            lib.playSound("purr"); wait(500)
            compare(ana.basecamp.soundsPlayed.join(), "", "of the cat's one more or less does not matter")
        }
        function test_an_older_core_rings_the_chime() {
            var ana = install({ noHatch: true }), lib = ana.shelf.library
            lib.playSound("hatch")
            tryVerify(function () { return ana.basecamp.soundsPlayed.join() === "chime" }, 3000)
            verify(lib.soundWorks)
        }
        // The LNS Browser's core is asked for books sent to the Shelf. Not running, it lets every question time out.
        function test_a_module_that_is_not_running_is_left_in_peace() {
            var ana = install({ lnsBrowserCoreInstalled: false }), lib = ana.shelf.library
            function count() { return ana.basecamp.calls.filter(function (c) { return c.method === "shelf_inbox_take" }).length }
            function due() { lib._inboxQuietUntil = 1; var n = count(); lib.pollIncoming(); tryVerify(function () { return count() === n + 1 && lib._inboxQuietUntil > 1 }, 3000) }
            var waits = []
            for (var i = 0; i < 10; i++) { due(); waits.push(lib._inboxBackoffMs / 1000) }
            compare(waits.join(), "15,30,60,120,240,480,960,1800,1800,1800")
            var n = count()
            lib.pollIncoming(); wait(50); compare(count(), n, "and not in between")
            lib.viewVisible = false; lib.viewVisible = true; wait(50)
            compare(count(), n, "coming back within a minute asks nothing")
            verify(lib._inboxQuietUntil <= lib._inboxAskedAt + 60000)
            lib._inboxAskedAt -= 61000; lib._inboxQuietUntil = Date.now() + 1000000
            lib.viewVisible = false; lib.viewVisible = true
            tryVerify(function () { return count() === n + 1 }, 3000, "later it asks at once")
            tryVerify(function () { return lib._inboxQuietUntil > Date.now() + 1500000 }, 3000)
            ana.basecamp.lnsBrowserCoreInstalled = true
            lib._inboxQuietUntil = 1; lib.pollIncoming()
            tryCompare(lib, "_inboxBackoffMs", 0, 3000, "it answers: asked as often as before")
        }
        // The look at a small cover's pixels goes through the pictures Basecamp lets a view show, and gives them back.
        function test_a_small_cover_is_looked_at_the_allowed_way() {
            whitePaper.done = false; whitePaper.requestPaint()
            tryVerify(function () { return whitePaper.done }, 5000)
            var b64 = Catalog.cleanInlineCover(String(whitePaper.toDataURL("image/jpeg")))
            verify(b64)
            var ana = install({ sandboxImagesEnabled: true }), lib = ana.shelf.library, said = ""
            var api = ana.basecamp.sandboxImages, before = api.sourceForCount, freed = api.releaseCount
            lib.lookAtSmallCover(b64, function (v) { said = v })
            tryVerify(function () { return said !== "" }, 6000)
            compare(said, "blank"); compare(api.sourceForCount, before + 1); compare(api.releaseCount, freed + 1)
        }
    }
}
