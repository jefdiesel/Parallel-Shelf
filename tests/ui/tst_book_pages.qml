import QtQuick
import QtTest
import "../../src/qml"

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
