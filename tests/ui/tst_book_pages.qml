import QtQuick
import QtTest
import "../../src/qml"
import "../../src/qml/palette.js" as Palette

// EPUB page numbers across the whole book rest on TextReader.countScreens:
// it must count exactly the screens the reader shows for the same blocks.
Item {
    id: root
    width: 520
    height: 640

    TextReader {
        id: reader
        anchors.fill: parent
        fontSize: 17
    }

    Component {
        id: panelMaker
        ReaderPanel {
            width: 700
            height: 600
            pal: Palette.tokens()
            onFontSizeChangeRequested: function (size) { textFontSize = size }
        }
    }

    TestCase {
        name: "BookPages"
        when: windowShown

        function chapter(paragraphs, words) {
            var out = [{ kind: "h1", text: "Chapter" }]
            for (var i = 0; i < paragraphs; i++) {
                var t = []
                for (var w = 0; w < words; w++) t.push("word" + ((i * 7 + w) % 13))
                out.push({ kind: "p", text: t.join(" ") })
            }
            return out
        }

        function test_count_matches_the_screens_shown() {
            var sizes = [[1, 5], [12, 40], [60, 90], [3, 900]]
            for (var k = 0; k < sizes.length; k++) {
                var blocks = chapter(sizes[k][0], sizes[k][1])
                var counted = reader.countScreens(blocks)
                reader.setBlocks(blocks, 0, false, 0)
                tryVerify(function () { return reader.screens.length > 0 }, 2000)
                compare(counted, reader.screens.length, "chapter " + k + " counted like it is shown")
            }
            verify(reader.countScreens(chapter(60, 90)) > 1, "a long chapter has several pages")
            compare(reader.countScreens([]), 0)
        }

        function plain(items) {
            return items.map(function (it) { return String(it.text) }).join(" ")
                        .replace(/<[^>]*>/g, "").replace(/\s+/g, " ").trim()
        }

        function used(screen) {
            return screen.items.reduce(function (h, it, k) {
                var last = k === screen.items.length - 1
                return h + it.topMargin + it.height + (last ? 0 : it.bottomMargin)
            }, 0)
        }

        // A long paragraph used to move to the next page as a whole and leave
        // the chapter title alone on an empty one.
        function test_a_paragraph_starts_under_its_heading() {
            var pages = reader.buildScreens(chapter(1, 260))
            compare(pages[0].items.length, 2, "the title and the start of the text")
            compare(pages[0].items[1].part, 0)
            verify(pages[0].items[1].height > reader.pageHeight / 2, "the text fills the page")
            compare(pages[1].items[0].isContinuation, true, "and goes on on the next page")
        }

        function test_pages_are_filled_and_nothing_is_lost() {
            var blocks = []
            for (var c = 0; c < 6; c++) {
                blocks = blocks.concat(chapter(5, 20 + c * 37))
                blocks.push({ kind: "h2", text: "Part " + c }, { kind: "h3", text: "Section " + c },
                            { kind: "p", text: "Some <b>bold and <i>slanted words that go on for quite a while in one</i> long run</b> of text. ".repeat(3 + c * 4).trim() },
                            { kind: "quote", text: "A quote of a few words. ".repeat(12).trim() },
                            { kind: "hr" }, { kind: "li", text: "One item in a list" },
                            { kind: "h3", text: "Rule " + c }, { kind: "hr" })
            }
            var all = plain(blocks.map(function (b) { return { text: b.text || "" } }))
            var checked = 0
            for (var h = 300; h <= 900; h += 150) {
                for (var fs = 13; fs <= 28; fs += 5) {
                    root.height = h
                    reader.fontSize = fs
                    var pages = reader.buildScreens(blocks)
                    var at = " (height " + h + ", text " + fs + ")"
                    compare(plain([].concat.apply([], pages.map(function (p) { return p.items }))), all, "all text, once, in order" + at)
                    for (var i = 0; i < pages.length; i++) {
                        verify(used(pages[i]) <= reader.pageHeight, "page " + i + " fits" + at)
                        if (i === pages.length - 1) continue
                        var items = pages[i].items
                        verify(!items[items.length - 1].bold, "page " + i + " does not end in a heading" + at)
                        // What is left never holds four more lines, unless the
                        // headings there moved on with their text.
                        verify(pages[i + 1].items[0].bold || reader.pageHeight - used(pages[i]) < 4 * 2 * fs, "page " + i + " is filled" + at
                               + ": " + Math.round(used(pages[i])) + " of " + reader.pageHeight)
                        checked++
                    }
                }
            }
            root.height = 640
            reader.fontSize = 17
            verify(checked > 200, "pages checked: " + checked)
        }

        // The zoom buttons did nothing for a TXT or MD book.
        function test_text_size_buttons_work_in_a_plain_text_book() {
            var panel = createTemporaryObject(panelMaker, root, { work: { title: "Plain", author: "A", filename: "a.txt", cid: "zDvPlain" }, pages: ["One line of text"] })
            var before = panel.textFontSize
            var body = panel.textScroll.contentItem.children[0]
            compare(body.font.pixelSize, before)
            verify(panel.fontIncreaseButton.visible && panel.fontDecreaseButton.visible, "A- and A+ show")
            panel.fontIncreaseButton.clicked()
            verify(body.font.pixelSize > before, "the text is bigger")
            panel.pages = []
            panel.pdfBytes = "%PDF-"
            verify(!panel.fontIncreaseButton.visible, "a PDF has zoom buttons instead")
        }

        function test_count_follows_font_size() {
            var blocks = chapter(40, 80)
            var small = reader.countScreens(blocks)
            reader.fontSize = 26
            var big = reader.countScreens(blocks)
            reader.fontSize = 17
            verify(big > small, "bigger text, more pages (" + small + " → " + big + ")")
        }
    }
}
