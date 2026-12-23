import QtQuick 2.15
import QtTest 1.2
import TestFileBytes 1.0
import "../../src/qml"
import "../ui"
import "../../src/qml/catalog.js" as Catalog
import "../ui/bytes.js" as Bytes

// Scale bench, not a pass/fail test: run with tests/run-bench.sh. Feeds N
// made-up books from M publishers through Library.applyCatalogList (the way
// catalog messages from other people arrive), two in three with a cover
// picture, then logs one BENCH line: catalog apply time, shelf refresh time,
// cover refresh requests ("CoverEmits") and the card handlers they ran
// ("CoverHandlerCalls"), built cards whose book object changed
// (cardDataChanges), open-ready re-evaluations, destById reassignments,
// live cards, memory; then the same M catalogs again (replayApplyMs), as
// Store history repeats them; then each publisher's announcement with one
// signed claim: signature checks, their time, and the longest stretch the
// screen thread could not run a 16 ms timer.
Item {
    id: bench
    width: 960
    height: 680

    Component { id: networkMaker; FakeNetwork {} }

    // Longest time the screen thread did not get to run a 16 ms timer.
    property double lastTick: 0
    property double maxGapMs: 0
    Timer {
        interval: 16
        repeat: true
        running: true
        onTriggered: {
            var now = Date.now()
            if (bench.lastTick > 0 && now - bench.lastTick > bench.maxGapMs)
                bench.maxGapMs = now - bench.lastTick
            bench.lastTick = now
        }
    }
    Component { id: installMaker; Install {} }

    TestCase {
        id: check
        name: "ScaleBench"
        when: windowShown

        property var network: null

        function initTestCase() {
            // Its own folders (still a test organization), so a bench can
            // run beside run-ui.sh without the two sharing saved state.
            Qt.application.organization = "parallel-shelf-tests-bench"
            Qt.application.domain = "parallel-shelf.test"
        }

        function init() {
            network = createTemporaryObject(networkMaker, bench)
        }

        function install(options) {
            var made = createTemporaryObject(installMaker, bench, { network: network })
            var name
            for (name in options || {}) made.basecamp[name] = options[name]
            return made
        }

        function running(person) {
            var library = person.shelf.library
            tryVerify(function () {
                return library.storageState === "running" && library.deliveryState === "running"
            }, 5000, "Storage and Delivery start")
        }

        // ---- A small solid-colour PNG per book (6×8, stored zlib) --------
        property var crcTable: null
        function crc32(s) {
            if (!crcTable) {
                var t = []
                for (var n = 0; n < 256; n++) {
                    var c = n
                    for (var k = 0; k < 8; k++) c = (c & 1) ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1)
                    t.push(c >>> 0)
                }
                crcTable = t
            }
            var crc = 0xFFFFFFFF
            for (var i = 0; i < s.length; i++)
                crc = crcTable[(crc ^ s.charCodeAt(i)) & 0xFF] ^ (crc >>> 8)
            return (crc ^ 0xFFFFFFFF) >>> 0
        }
        function be32(v) {
            return String.fromCharCode((v >>> 24) & 255, (v >>> 16) & 255, (v >>> 8) & 255, v & 255)
        }
        function chunk(type, data) {
            return be32(data.length) + type + data + be32(crc32(type + data))
        }
        function b64(s) {
            var abc = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
            var out = ""
            for (var i = 0; i < s.length; i += 3) {
                var a = s.charCodeAt(i), b = s.charCodeAt(i + 1), c = s.charCodeAt(i + 2)
                var bOk = i + 1 < s.length, cOk = i + 2 < s.length
                if (!bOk) b = 0
                if (!cOk) c = 0
                out += abc.charAt(a >> 2) + abc.charAt(((a & 3) << 4) | (b >> 4))
                     + (bOk ? abc.charAt(((b & 15) << 2) | (c >> 6)) : "=")
                     + (cOk ? abc.charAt(c & 63) : "=")
            }
            return out
        }
        function coverPng(i) {
            var w = 6, h = 8
            var r = (i * 37) & 255, g = (i * 91 + 60) & 255, bl = (i * 53 + 120) & 255
            var raw = ""
            for (var y = 0; y < h; y++) {
                raw += String.fromCharCode(0)
                for (var x = 0; x < w; x++) raw += String.fromCharCode(r, g, bl)
            }
            var s1 = 1, s2 = 0
            for (var j = 0; j < raw.length; j++) { s1 = (s1 + raw.charCodeAt(j)) % 65521; s2 = (s2 + s1) % 65521 }
            var len = raw.length
            var z = String.fromCharCode(0x78, 0x01, 0x01, len & 255, len >> 8, (~len) & 255, ((~len) >> 8) & 255)
                    + raw + be32(((s2 << 16) | s1) >>> 0)
            var png = String.fromCharCode(0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)
                    + chunk("IHDR", be32(w) + be32(h) + String.fromCharCode(8, 2, 0, 0, 0))
                    + chunk("IDAT", z) + chunk("IEND", "")
            return "data:image/png;base64," + b64(png)
        }

        // Waits until no shelf refresh has run for quietMs.
        function settle(app, quietMs, maxMs) {
            var start = Date.now()
            var seen = app.benchStats.refreshes
            var since = Date.now()
            while (Date.now() - start < maxMs) {
                wait(100)
                if (app.benchStats.refreshes !== seen) {
                    seen = app.benchStats.refreshes
                    since = Date.now()
                } else if (Date.now() - since >= quietMs) {
                    return
                }
            }
        }

        function mb(bytes) { return bytes > 0 ? Math.round(bytes / 104857.6) / 10 : -1 }

        function runBench(N, M) {
            var ana = install({ sandboxImagesEnabled: true })
            running(ana)
            var app = ana.shelf
            var lib = app.library
            settle(app, 500, 10000)
            gc()
            wait(200)
            var rssStart = TestFileBytes.processRssBytes()

            var stats = app.benchStats
            var refreshes0 = stats.refreshes
            var emits0 = stats.coverEmits
            var calls0 = stats.coverHandlerCalls
            var data0 = stats.cardDataChanges
            var ready0 = stats.openReadyEvals
            var dest0 = stats.destSets
            stats.maxRefreshMs = 0
            var per = Math.ceil(N / M)
            var applyMs = 0
            var maxApplyMs = 0
            for (var m = 0; m < M; m++) {
                var list = []
                for (var i = m * per; i < Math.min(N, (m + 1) * per); i++) {
                    list.push({
                        id: "bench-book-" + i,
                        cid: "zBench" + String(1000000 + i),
                        title: "Bench book " + (i + 1),
                        author: "Bench author " + (i % 97),
                        filename: "bench-" + i + ".pdf",
                        size: 100000 + i,
                        addedAt: 1790000000000 + i,
                        publisher: "bench-publisher-" + m,
                        coverPng: (i % 3 !== 2) ? coverPng(i) : ""
                    })
                }
                var t = Date.now()
                lib.applyCatalogList(list, "zBenchCatalog" + String(1000 + m), 1790000000000 + m)
                var dt = Date.now() - t
                applyMs += dt
                if (dt > maxApplyMs) maxApplyMs = dt
                wait(0)              // let timers and the throttled refresh run, as between messages
            }
            settle(app, 1500, 120000)
            wait(2000)               // covers arriving
            settle(app, 1000, 60000)
            var feedRefreshes = stats.refreshes - refreshes0
            var feedEmits = stats.coverEmits - emits0
            var feedCalls = stats.coverHandlerCalls - calls0
            var feedData = stats.cardDataChanges - data0
            var feedReady = stats.openReadyEvals - ready0
            var feedDest = stats.destSets - dest0
            var feedMaxRefresh = stats.maxRefreshMs

            // Store history repeats catalogs: apply the same M again.
            var replayMs = 0
            var replayRefreshes0 = stats.refreshes
            for (m = 0; m < M; m++) {
                var again = []
                for (i = m * per; i < Math.min(N, (m + 1) * per); i++) {
                    again.push({
                        id: "bench-book-" + i,
                        cid: "zBench" + String(1000000 + i),
                        title: "Bench book " + (i + 1),
                        author: "Bench author " + (i % 97),
                        filename: "bench-" + i + ".pdf",
                        size: 100000 + i,
                        addedAt: 1790000000000 + i,
                        publisher: "bench-publisher-" + m,
                        coverPng: (i % 3 !== 2) ? coverPng(i) : ""
                    })
                }
                var tr = Date.now()
                lib.applyCatalogList(again, "zBenchCatalog" + String(1000 + m), 1790000000000 + m)
                replayMs += Date.now() - tr
            }
            settle(app, 1000, 60000)
            var replayRefreshes = stats.refreshes - replayRefreshes0

            // The same books announced on Delivery by their M publishers,
            // each announcement with one signed "I published this" claim.
            var bodies = []
            var signT0 = Date.now()
            for (m = 0; m < M; m++) {
                var seed = b64("bench-publisher-seed-" + String(10000000000 + m))   // 32 bytes
                var ident = Catalog.identityFromSeed(seed)
                var mine = []
                for (i = m * per; i < Math.min(N, (m + 1) * per) && mine.length < 20; i++)
                    mine.push(lib.works.filter(function (x) { return x.cid === "zBench" + String(1000000 + i) })[0])
                mine = mine.filter(function (x) { return !!x })
                if (!ident || !mine.length) continue
                var claim = Catalog.authoredEntry(ident, mine[0])
                bodies.push(JSON.stringify({ kind: "shelf", cid: "zBenchSigned" + String(1000 + m),
                                             works: mine, pub: ident.pub, authored: claim ? [claim] : [] }))
            }
            var signMs = Date.now() - signT0
            var counters = lib.benchCounters
            var verifies0 = counters.verifies
            var verifyMs0 = counters.verifyMs
            counters.maxVerifyMs = 0
            bench.maxGapMs = 0
            bench.lastTick = 0
            var annT0 = Date.now()
            for (m = 0; m < bodies.length; m++) {
                lib.applyDeliveryBody(bodies[m], Date.now(), "live")
                wait(0)
            }
            // Until no signature check has run for 2 s (at most 3 min).
            var seenVerifies = counters.verifies
            var quietSince = Date.now()
            while (Date.now() - annT0 < 180000) {
                wait(100)
                if (counters.verifies !== seenVerifies) {
                    seenVerifies = counters.verifies
                    quietSince = Date.now()
                } else if (Date.now() - quietSince >= 2000) {
                    break
                }
            }
            var annMs = Math.max(0, quietSince - annT0)
            var annVerifies = counters.verifies - verifies0
            var annVerifyMs = counters.verifyMs - verifyMs0
            var annMaxVerify = counters.maxVerifyMs
            var annMaxGap = bench.maxGapMs

            // One more refresh with nothing changed: its cost on its own.
            var e1 = stats.coverEmits
            var c1 = stats.coverHandlerCalls
            var r0 = Date.now()
            app.refreshNow()
            var oneRefreshMs = Date.now() - r0
            var oneEmits = stats.coverEmits - e1
            var oneCalls = stats.coverHandlerCalls - c1

            // The last Parallel Shelf: building the saved list (screen
            // thread), its size, and reading it back as a restart does.
            var s0 = Date.now()
            lib.saveLastParallelShelf()
            var lastSaveMs = Date.now() - s0
            var others = lib.works.filter(function (w) { return w && !w.mine })
            var lastDoc = Catalog.catalogDocument(others)
            var p0 = Date.now()
            var lastBack = Catalog.readCatalog(lastDoc)
            var lastParseMs = Date.now() - p0

            gc()
            wait(300)
            var rss = TestFileBytes.processRssBytes()
            var line = "BENCH N=" + N + " M=" + M
                + " works=" + lib.works.length
                + " shownOthers=" + app.shownOthers.length
                + " applyMs=" + applyMs + " maxApplyMs=" + maxApplyMs
                + " feedRefreshes=" + feedRefreshes + " feedMaxRefreshMs=" + feedMaxRefresh
                + " feedCoverEmits=" + feedEmits + " feedCoverHandlerCalls=" + feedCalls
                + " handlerCallsPerFeedRefresh=" + (feedRefreshes ? Math.round(feedCalls / feedRefreshes) : 0)
                + " cardDataChanges=" + feedData + " openReadyEvals=" + feedReady + " destByIdSets=" + feedDest
                + " replayApplyMs=" + replayMs + " replayRefreshes=" + replayRefreshes
                + " signedAnnouncements=" + bodies.length + " (signing " + signMs + " ms, not counted)"
                + " annVerifies=" + annVerifies + " annVerifyMs=" + annVerifyMs
                + " annMaxVerifyMs=" + annMaxVerify + " annBusyMs=" + annMs + " annMaxScreenGapMs=" + annMaxGap
                + " lastShelfSaveMs=" + lastSaveMs + " lastShelfKB=" + Math.round(lastDoc.length / 1024)
                + " lastShelfBooks=" + (lastBack ? lastBack.length : 0) + " lastShelfReadMs=" + lastParseMs
                + " idleRefreshMs=" + oneRefreshMs
                + " idleRefreshCoverEmits=" + oneEmits + " idleRefreshHandlerCalls=" + oneCalls
                + " liveCards=" + stats.liveCards
                + " rssStartMB=" + mb(rssStart) + " rssMB=" + mb(rss)
                + " rssGrowthMB=" + (rss > 0 && rssStart > 0 ? mb(rss - rssStart) : -1)
            console.log(line)
            console.warn(line)
            verify(lib.works.length > 0)
        }

        // Covers drawn from book files: K real PDFs (the Farewell proof
        // book with different trailing bytes, so each has its own CID) are
        // shared, then each card's cover is asked for the way a card does
        // (Main.requestShelfCover). Logs time, data URL bytes handed to the
        // screen, core write calls for the saved cover, and the saved file.
        function runCoverBench(K) {
            var src = "/tmp/parallel-shelf-bench/farewell.pdf"
            var base = null
            base = Bytes.readFile(src)
            verify(base && base.length > 1000000, "Farewell proof PDF is in the bench folder")
            var ana = install({ sandboxImagesEnabled: true })
            running(ana)
            var app = ana.shelf
            var lib = app.library
            var works = []
            for (var k = 0; k < K; k++) {
                var path = "/tmp/parallel-shelf-bench/cover-" + k + ".pdf"
                var written = false
                Bytes.writeFile(path, base + "\n% bench copy " + k + "\n", function () { written = true })
                tryVerify(function () { return written }, 10000)
                var before = lib.works.length
                lib.share("Cover bench " + k, "Bench", path)
                tryVerify(function () { return !lib.sharing && lib.works.length === before + 1 }, 60000, "shared " + k)
                works.push(lib.works.filter(function (w) { return w.title === "Cover bench " + k })[0])
            }
            settle(app, 1000, 30000)
            wait(3000)                     // covers the cards asked for on their own
            // Forget what is drawn and cached, so every cover is drawn again.
            for (k = 0; k < K; k++) {
                if (typeof lib.forgetDrawnCover === "function") lib.forgetDrawnCover(works[k].cid)
            }
            app.sandboxImageRegistry = null
            app.benchStats.coverDataUrlBytes = 0
            var writes0 = 0
            var c
            var calls = ana.basecamp.calls
            for (c = 0; c < calls.length; c++)
                if (calls[c].method === "writeBase64Piece" || calls[c].method === "writePiece") writes0++
            var done = 0
            var t0 = Date.now()
            for (k = 0; k < K; k++)
                app.requestShelfCover(works[k], "pdf", function (res) { done++ })
            tryVerify(function () { return done === K }, 180000, "every cover drawn")
            var coverMs = Date.now() - t0
            settle(app, 1000, 30000)
            wait(1500)                     // the saved cover is written after it shows
            calls = ana.basecamp.calls
            var writes = 0
            for (c = 0; c < calls.length; c++)
                if (calls[c].method === "writeBase64Piece" || calls[c].method === "writePiece") writes++
            var savedBytes = 0
            var savedWidth = 0
            for (k = 0; k < K; k++) {
                var dp = lib.drawnCoverPath(works[k].cid)
                var sz = TestFileBytes.fileSize(dp)
                if (sz > 0) savedBytes += sz
                var head = sz > 0 ? TestFileBytes.readPiece(dp, 16, 4) : ""
                if (head && head.length === 4 && !savedWidth)
                    savedWidth = ((head.charCodeAt(0) << 24) >>> 0) + (head.charCodeAt(1) << 16)
                                 + (head.charCodeAt(2) << 8) + head.charCodeAt(3)
            }
            var line = "BENCH covers K=" + K + " coverMs=" + coverMs
                + " dataUrlBytesToScreen=" + app.benchStats.coverDataUrlBytes
                + " jsWriteCalls=" + (writes - writes0)
                + " savedCovers=" + savedBytes + " bytes"
                + " savedCoverWidthPx=" + savedWidth
            console.log(line)
            console.warn(line)
        }

        function test_bench_covers() { runCoverBench(8) }

        // Render time limits: 100 reader-page requests (FileBytes
        // renderPageDataUrl) for books that are not here. Counts the Timer
        // objects made for their time limits and the time the requests took.
        function test_bench_render_timers() {
            var ana = install({ sandboxImagesEnabled: true })
            running(ana)
            var files = ana.shelf.library.files
            // Renders waiting with a Timer object of their own (entry.watch).
            function timers() {
                var n = 0
                var map = files.renderInFlight || {}
                for (var k in map)
                    if (map[k] && map[k].watch) n++
                return n
            }
            var before = timers()
            var answered = 0
            var peak = 0
            var t0 = Date.now()
            for (var i = 0; i < 100; i++) {
                files.renderPageDataUrl("zDvTimerBench" + (1000 + i), 0, 640, function () { answered++ })
                peak = Math.max(peak, timers() - before)
            }
            var askMs = Date.now() - t0
            tryVerify(function () { return answered === 100 }, 60000, "every request answered")
            var line = "BENCH renderTimers requests=100 askMs=" + askMs
                + " timerObjectsAtPeak=" + peak + " timerObjectsLeft=" + (timers() - before)
            console.log(line)
            console.warn(line)
        }
        function test_bench_2000() { runBench(2000, 100) }
        function test_bench_10000() { runBench(10000, 100) }
    }
}
