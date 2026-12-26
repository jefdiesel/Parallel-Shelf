import QtQuick 2.15
import QtTest 1.2
import QtCore
import "../../src/qml"
import "bytes.js" as Bytes

Item {
    id: bench
    width: 960
    height: 800

    readonly property string dir: "/tmp/parallel-shelf-tests"

    Component { id: networkMaker; FakeNetwork {} }
    Component { id: installMaker; Install {} }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }

    TestCase {
        id: check
        name: "ReaderNarrow"
        when: windowShown

        property var network: null
        property var memory: null

        function initTestCase() {
            Qt.application.organization = "parallel-shelf-tests"
            Qt.application.domain = "parallel-shelf.test"
            memory = memoryMaker.createObject(bench)
        }

        function forget() {
            memory.setValue("catalog", "")
            memory.setValue("shelf", "")
            memory.setValue("locals", "")
            memory.setValue("holds", "")
            memory.setValue("epoch", "")
            memory.setValue("downloaded", "")
            memory.setValue("textFontSize", 17)
            memory.setValue("readingPositions", "")
            memory.setValue("overrides", "")
            memory.setValue("withdrawn", "")
            memory.sync()
        }

        function init() {
            forget()
            network = createTemporaryObject(networkMaker, bench)
        }

        function cleanup() {
            compare(network.mistakes, [], "calls the real modules would refuse")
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

        function file(relPath, bytes) {
            var full = dir + "/" + relPath
            var written = false
            Bytes.writeFile(full, bytes, function () { written = true })
            tryVerify(function () { return written }, 5000)
            return full
        }

        function share(person, title, author, path) {
            var library = person.shelf.library
            var before = library.works.length
            var beforeCids = library.works.map(function (w) { return w.cid })
            library.share(title, author, path)
            tryVerify(function () {
                return !library.sharing && library.works.length === before + 1
            }, 20000, "share completed")
            // The shelf is rebuilt a moment after the works change (refresh is
            // debounced): wait for the card, as a person would see it.
            var fresh = library.works.filter(function (w) { return beforeCids.indexOf(w.cid) < 0 })[0]
            tryVerify(function () {
                return !!fresh && person.shelf.shown.some(function (w) { return w && w.cid === fresh.cid })
            }, 5000, "the shared book is on Your Shelf")
            tryVerify(function () { return !library.catalogBusy }, 5000, "catalog published")
        }

        function findNamed(node, name) {
            if (!node) return null
            if (node.objectName === name) return node
            var kids = node.children || []
            var i
            for (i = 0; i < kids.length; i++) {
                var hit = findNamed(kids[i], name)
                if (hit) return hit
            }
            return null
        }

        function box(panel, item) {
            var p = item.mapToItem(panel, 0, 0)
            return { x: p.x, y: p.y, w: item.width, h: item.height }
        }

        function insidePanel(panel, b, label) {
            verify(b.x >= 0, label + " x >= 0 (got " + b.x + ")")
            verify(b.x + b.w <= panel.width,
                   label + " right <= panel.width (" + (b.x + b.w) + " <= " + panel.width + ")")
        }

        function intersects(a, b) {
            return a.x < b.x + b.w && b.x < a.x + a.w
                && a.y < b.y + b.h && b.y < a.y + a.h
        }

        function centre(b) { return b.y + b.h / 2 }

        // From left to right on one line, and none over another.
        function inOneLine(panel, names, label) {
            var before = null
            names.forEach(function (name) {
                var item = findNamed(panel, name)
                verify(item !== null && item.visible, label + ": " + name + " visible")
                var b = box(panel, item)
                insidePanel(panel, b, label + " " + name)
                verify(b.y >= 0 && b.y + b.h <= panel.height, label + ": " + name + " inside, top to bottom")
                if (before) {
                    verify(Math.abs(centre(b) - centre(before)) <= 1, label + ": " + name + " on the same line")
                    verify(b.x >= before.x + before.w, label + ": " + name + " right of the one before it")
                }
                before = b
            })
        }

        // What can be done with the book along the top; the size, the page and full screen along the bottom.
        function checkWideGeometry(panel, label) {
            compare(panel.narrow, false, "wide panel is not narrow")
            compare(panel.framed, true, "the casing of the room's computers stands round it")
            inOneLine(panel, ["readerDownloadButton", "readerEditButton", "readerStopSharingButton", "closeButton"].slice(panel.width > 640 ? 0 : 3), label + " top")
            inOneLine(panel, ["zoomOutButton", "fitButton", "zoomInButton", "prevButton", "pageIndicator", "nextButton", "fullScreenButton"], label + " bottom")
            var p = box(panel, findNamed(panel, "prevButton")), n = box(panel, findNamed(panel, "nextButton"))
            if (panel.width > 640) verify(Math.abs((p.x + n.x + n.w) / 2 - panel.width / 2) <= 1, "the page is in the middle")
        }

        function test_book_view_fits_at_290() {
            var pdf = dir + "/farewell-to-westphalia-foss-edition.pdf"
            var epub = dir + "/pride-and-prejudice-pg1342-noimages.epub"
            var ana = install({ sandboxImagesEnabled: true })
            ana.width = 290
            ana.height = 800
            running(ana)

            share(ana, "Farewell to Westphalia", "Jarrad Hope and Peter Ludlow", pdf)
            var pdfWork = ana.shelf.shown[0]
            ana.shelf.open(pdfWork)

            var panel = ana.shelf.readerPanel
            tryVerify(function () {
                return panel.visible && panel.showingPdf && ana.shelf.readingPages.length > 0
            }, 20000, "PDF opened at 290")
            waitForRendering(panel)

            compare(panel.narrow, true)

            var titleItem = findNamed(panel, "readerTitle")
            verify(titleItem !== null && titleItem.visible, "readerTitle is visible")
            verify(titleItem.width > 100, "readerTitle width > 100 (got " + titleItem.width + ")")
            compare(titleItem.text, pdfWork.title)

            var pdfTools = [
                "zoomOutButton",
                "fitButton",
                "zoomInButton",
                "fullScreenButton",
                "closeButton"
            ]
            var i
            for (i = 0; i < pdfTools.length; i++) {
                var tb = findNamed(panel, pdfTools[i])
                verify(tb !== null && tb.visible, pdfTools[i] + " visible")
                insidePanel(panel, box(panel, tb), pdfTools[i])
            }

            var actions = ["readerDownloadButton", "readerEditButton", "readerStopSharingButton"]
            for (i = 0; i < actions.length; i++) {
                var ab = findNamed(panel, actions[i])
                if (ab && ab.visible)
                    insidePanel(panel, box(panel, ab), actions[i])
            }

            var bottomNames = ["prevButton", "nextButton", "pageIndicator", "zoomOutButton", "fitButton", "zoomInButton", "fullScreenButton"]
            var bottomBoxes = []
            for (i = 0; i < bottomNames.length; i++) {
                var bi = findNamed(panel, bottomNames[i])
                verify(bi !== null && bi.visible, bottomNames[i] + " visible")
                var bb = box(panel, bi)
                insidePanel(panel, bb, bottomNames[i])
                bottomBoxes.push(bb)
            }
            var j
            for (i = 0; i < bottomBoxes.length; i++) {
                for (j = i + 1; j < bottomBoxes.length; j++) {
                    verify(!intersects(bottomBoxes[i], bottomBoxes[j]),
                           bottomNames[i] + " and " + bottomNames[j] + " must not intersect")
                }
            }

            ana.shelf.closeReader()

            // Repeat with an EPUB.
            share(ana, "Pride and Prejudice", "Jane Austen", epub)
            var epubWork = null
            for (i = 0; i < ana.shelf.shown.length; i++) {
                if (ana.shelf.shown[i].title === "Pride and Prejudice") {
                    epubWork = ana.shelf.shown[i]
                    break
                }
            }
            verify(epubWork !== null)
            ana.shelf.open(epubWork)

            tryVerify(function () {
                return panel.visible
                    && panel.showingEpub
                    && panel.inTextReader
                    && panel.textChapters.length > 1
                    && panel.textReader.screenCount > 0
            }, 20000, "EPUB opened at 290")
            waitForRendering(panel)

            compare(panel.narrow, true)
            var epubTools = [
                "fontDecreaseButton",
                "fontIncreaseButton",
                "chaptersButton",
                "fullScreenButton",
                "closeButton"
            ]
            for (i = 0; i < epubTools.length; i++) {
                var eb = findNamed(panel, epubTools[i])
                verify(eb !== null && eb.visible, epubTools[i] + " visible")
                insidePanel(panel, box(panel, eb), epubTools[i])
            }
            var epubInd = findNamed(panel, "pageIndicator")
            verify(epubInd !== null && epubInd.visible)
            insidePanel(panel, box(panel, epubInd), "EPUB pageIndicator")
        }

        function test_book_view_wide() {
            var pdf = dir + "/farewell-to-westphalia-foss-edition.pdf"
            var ana = install({ sandboxImagesEnabled: true })
            running(ana)

            share(ana, "Farewell to Westphalia", "Jarrad Hope and Peter Ludlow", pdf)
            ana.shelf.open(ana.shelf.shown[0])

            var panel = ana.shelf.readerPanel
            tryVerify(function () {
                return panel.visible && panel.showingPdf && ana.shelf.readingPages.length > 0
            }, 20000, "PDF opened at 960x680")
            waitForRendering(panel)

            checkWideGeometry(panel, "960")

            // Also the narrowest window in which the bottom bar is still one line.
            ana.width = 680
            ana.height = 760
            waitForRendering(panel)
            checkWideGeometry(panel, "680")
        }

        function test_save_note_visible_at_290() {
            var pdf = dir + "/farewell-to-westphalia-foss-edition.pdf"
            var ana = install({ sandboxImagesEnabled: true })
            ana.width = 290
            ana.height = 800
            running(ana)

            share(ana, "Farewell to Westphalia", "Jarrad Hope and Peter Ludlow", pdf)
            ana.shelf.open(ana.shelf.shown[0])

            var panel = ana.shelf.readerPanel
            tryVerify(function () {
                return panel.visible && panel.showingPdf && ana.shelf.readingPages.length > 0
            }, 20000, "PDF opened at 290")

            panel.saveNote = "Saved to /tmp/x.pdf"
            waitForRendering(panel)

            var saveNote = findNamed(panel, "readerSaveNote")
            verify(saveNote !== null && saveNote.visible, "readerSaveNote is visible")
            verify(saveNote.width > 100, "readerSaveNote width > 100 (got " + saveNote.width + ")")
        }

        function test_the_page_and_its_field_fit_at_every_width() {
            var epub = dir + "/pride-and-prejudice-pg1342-noimages.epub"
            var ana = install({ sandboxImagesEnabled: true })
            ana.width = 700
            ana.height = 800
            running(ana)

            share(ana, "Pride and Prejudice", "Jane Austen", epub)
            ana.shelf.open(ana.shelf.shown[0])

            var panel = ana.shelf.readerPanel
            tryVerify(function () {
                return panel.visible
                    && panel.showingEpub
                    && panel.inTextReader
                    && panel.textChapters.length > 1
                    && panel.textReader.screenCount > 0
            }, 20000, "EPUB opened")
            tryVerify(function () { return panel.bookPageTotal > 0 }, 30000, "the book's pages are counted")
            var indicator = findNamed(panel, "pageIndicator"), jump = findNamed(panel, "pageJump"), slot = findNamed(panel, "pageAsk")

            ;[700, 362, 290, 700].forEach(function (width) {
                ana.width = width
                waitForRendering(panel)
                tryVerify(function () { return panel.bookPageTotal > 0 }, 30000)
                inOneLine(panel, ["prevButton", "pageIndicator", "nextButton"], "at " + width)
                inOneLine(panel, ["fontDecreaseButton", "fontIncreaseButton", "fullScreenButton"], "at " + width)

                // a click on the page's number asks for another, in the same place
                verify(!jump.visible)
                mouseClick(slot)
                verify(jump.visible && jump.editing && !indicator.visible)
                inOneLine(panel, ["prevButton", "pageJump", "goButton", "nextButton"], "asking at " + width)
                jump.escapePressed()
                verify(!jump.visible && indicator.visible, "Esc puts the number back")
                verify(panel.visible, "and the book stays open")
            })

            mouseClick(slot)
            jump.text = "2"
            var go = findNamed(panel, "goButton")
            mouseClick(go)
            tryCompare(panel.textReader, "screenIndex", 1)
            verify(!jump.visible && indicator.visible)
        }
    }
}
