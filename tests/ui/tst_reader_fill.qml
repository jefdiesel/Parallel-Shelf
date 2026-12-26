import QtQuick 2.15
import QtTest 1.2
import "../../src/qml"

// TextReader page fill: a paragraph that does not fit the room left on a page is
// split to fill it and carries on over the page; a heading never sits alone.
// Run with tests/run-ui.sh.
Item {
    id: bench
    width: 800
    height: 600

    Component { id: readerMaker; TextReader { width: 720; height: 420 } }
    Component { id: panelMaker; ReaderPanel { pal: bench.dark; pages: ["one", "two", "three", "four"] } }
    Component { id: headMaker; FormHead { width: 400; word: "Your Shelf"; title: "Add to the shelf" } }
    Component { id: buttonMaker; ShelfButton { text: "Save"; primary: true } }
    readonly property var light: ({ white: "#F5F5EF", paper: "#E9EAE4", paperDeep: "#DBDDD7", ink: "#152521", mute: "#475651", teal: "#152521", tealDeep: "#152521", line: "#848E88", signal: "#FFD328", square: true })
    readonly property var dark: ({ white: "#152521", paper: "#1E302B", paperDeep: "#475651", ink: "#F5F5EF", mute: "#A5ADA8", teal: "#FFD328", tealDeep: "#FFD328", line: "#616E69", signal: "#FFD328", signalLit: "#FFD328", signalDown: "#FFD328", onSignal: "#152521", square: true, sheet: light })

    TestCase {
        name: "ReaderFill"
        when: windowShown

        function words(n) {
            var out = []
            for (var i = 0; i < n; i++) out.push(["the", "bull", "came", "out", "into", "the", "ring", "slowly"][i % 8])
            return out.join(" ") + "."
        }

        // A paragraph taller than `room` but no taller than a page.
        function paraTallerThan(r, room) {
            var st = r.styleFor("p")
            var n = 10
            while (n < 4000) {
                var t = words(n)
                var h = r.measureTextHeight(t, st)
                if (h > room && h <= r.pageHeight) return t
                n += 4
            }
            fail("could not size a paragraph")
            return ""
        }

        function kinds(screen) {
            var out = []
            for (var i = 0; i < screen.items.length; i++) out.push(screen.items[i].kind)
            return out.join(",")
        }

        // A dark frame, the book on a light sheet in it, and the line over the page is as long as you are far into the book.
        function test_the_frame_is_dark_the_page_light_and_the_line_tells_how_far() {
            var p = createTemporaryObject(panelMaker, bench, { work: { cid: "a", title: "A book", author: "Someone" } })
            tryVerify(function () { return p.hasActiveContent }, 3000)
            verify(Qt.colorEqual(p.color, "#152521"))
            verify(Qt.colorEqual(p.textReader.pal.white, "#F5F5EF") && Qt.colorEqual(p.textReader.pal.ink, "#152521"), "dark letters on a light page")
            var line = findChild(p, "readerProgress")
            compare(p.readSoFar, 0.25)
            fuzzyCompare(line.width, line.parent.width / 4, 1)
            p.page = 3
            compare(p.readSoFar, 1)
            compare(line.width, line.parent.width)
            p.pages = []
            compare(p.readSoFar, 0)
            compare(line.visible, false, "nothing to read, no line")
        }

        // A word or a question about the book lies over the page: a shorter page would be counted again.
        function test_a_note_leaves_the_page_as_it_is() {
            var p = createTemporaryObject(panelMaker, bench, { work: { cid: "a", title: "A book", author: "Someone" }, isKept: true })
            var scroll = findChild(p, "textScroll"), note = findChild(p, "readerSaveNote"), was = scroll.height
            p.saveNote = "Saved to Downloads"
            verify(note.visible); compare(scroll.height, was)
            p.noteRead = true
            verify(!note.visible)
            p.confirmingRemoveKept = true
            verify(findChild(p, "readerRemoveConfirmBox").visible); compare(scroll.height, was)
        }

        // A title that is too long says so.
        function test_a_long_title_ends_in_dots() {
            var name = "The Remarkably Long and Winding Account of a Voyage Round the World in the Years of the Great Comet, with Notes"
            var p = createTemporaryObject(panelMaker, bench, { work: { cid: "a", title: name, author: "Someone" } }), title = findChild(p, "readerTitle")
            verify(title.truncated); compare(title.font.pixelSize, 15)
            p.work = { cid: "b", title: "Walden", author: "Someone" }
            verify(!title.truncated); compare(title.font.pixelSize, 21)
        }

        // Night is for books whose letters the app sets itself; a PDF is a picture of its page.
        function test_a_pdf_has_no_night() {
            var pal = Object.assign({}, bench.dark, { night: bench.dark })
            var p = createTemporaryObject(panelMaker, bench, { pal: pal, nightPage: true }), b = findChild(p, "nightButton")
            verify(b.visible && Qt.colorEqual(p.sheetPal.white, "#152521"))
            p.pdfBytes = "%PDF-1.4"
            verify(p.showingPdf && !b.visible && Qt.colorEqual(p.sheetPal.white, "#F5F5EF"))
        }

        // The heading of a form: a question card's in the room, plain on the bookcases.
        function test_a_form_has_the_heading_of_the_place_it_is_opened_from() {
            var h = createTemporaryObject(headMaker, bench, { pal: bench.dark }), title = findChild(h, "formTitle")
            compare(title.font.pixelSize, 26)
            verify(h.children[0].visible, "the word over it")
            h.pal = { ink: "#1c2321" }
            compare(title.font.pixelSize, 20)
            verify(!h.children[0].visible)
        }

        function test_what_is_written_on_yellow_is_dark() {
            var b = createTemporaryObject(buttonMaker, bench, { pal: bench.dark }), i, label = null
            for (i = 0; i < b.children[0].children.length; i++) if (b.children[0].children[i].text !== undefined) label = b.children[0].children[i]
            verify(Qt.colorEqual(label.color, "#152521"))
            b.primary = false
            verify(Qt.colorEqual(label.color, "#F5F5EF"))
        }

        function test_heading_is_not_alone_on_its_page() {
            var r = createTemporaryObject(readerMaker, bench)
            var hst = r.styleFor("h2")
            var headSpace = r.measureTextHeight("chapter 16", hst) + hst.bottomMargin
            var text = paraTallerThan(r, r.pageHeight - headSpace)
            r.setBlocks([{ kind: "h2", text: "chapter 16" }, { kind: "p", text: text }], 0)
            tryVerify(function () { return r.screenCount > 0 }, 3000)
            compare(r.screenCount, 2)
            compare(kinds(r.screens[0]), "h2,p", "the paragraph starts under its heading")
            compare(r.screens[1].items[0].isContinuation, true, "and carries on over the page")
        }

        function test_paragraph_fills_the_rest_of_the_page() {
            var r = createTemporaryObject(readerMaker, bench)
            var st = r.styleFor("p")
            var first = words(40)
            var used = r.measureTextHeight(first, st) + st.bottomMargin
            var second = paraTallerThan(r, r.pageHeight - used)
            r.setBlocks([{ kind: "p", text: first }, { kind: "p", text: second }], 0)
            tryVerify(function () { return r.screenCount > 0 }, 3000)
            compare(kinds(r.screens[0]), "p,p", "the second paragraph starts on the first page")
            compare(r.screens[1].items[0].blockIndex, 1)
            compare(r.screens[1].items[0].isContinuation, true)
        }

        function test_heading_never_ends_a_page() {
            var r = createTemporaryObject(readerMaker, bench)
            var st = r.styleFor("p")
            var hst = r.styleFor("h2")
            var headNeed = hst.topMargin + r.measureTextHeight("chapter 17", hst) + hst.bottomMargin
            var line = words(2)
            var lineH = r.measureTextHeight(line, st) + st.bottomMargin
            // One-line paragraphs until the room left fits the heading but not two lines after it.
            var blocks = []
            var room = r.pageHeight
            while (room - lineH >= headNeed) {
                blocks.push({ kind: "p", text: line })
                room -= lineH
            }
            verify(room >= headNeed && room < headNeed + Math.ceil(st.pixelSize * st.lineHeight * 2), "set-up leaves room for the heading only")
            blocks.push({ kind: "h2", text: "chapter 17" })
            blocks.push({ kind: "p", text: words(60) })
            r.setBlocks(blocks, 0)
            tryVerify(function () { return r.screenCount > 0 }, 3000)
            var s0 = r.screens[0].items
            verify(s0[s0.length - 1].kind !== "h2", "the heading is not the last thing on a page")
            compare(r.screens[1].items[0].kind, "h2", "it starts the next page")
        }

        function test_rule_never_gets_its_own_page() {
            var r = createTemporaryObject(readerMaker, bench)
            var st = r.styleFor("p")
            var line = words(2)
            var lineH = r.measureTextHeight(line, st) + st.bottomMargin
            var hst = r.styleFor("hr")
            // A page that holds exactly ten one-line paragraphs, with less room left than a rule needs.
            r.height = r.verticalPad * 2 + lineH * 10 + 4
            verify(r.pageHeight - lineH * 10 < hst.topMargin + 12, "set-up leaves no room for the rule")
            var blocks = []
            for (var i = 0; i < 10; i++) blocks.push({ kind: "p", text: line })
            blocks.push({ kind: "hr", text: "" })
            r.setBlocks(blocks, 0)
            tryVerify(function () { return r.screenCount > 0 }, 3000)
            compare(r.screens[0].items.length, 10, "the ten paragraphs share one page")
            compare(r.screenCount, 1, "no page holding only a rule")
        }
    }
}
