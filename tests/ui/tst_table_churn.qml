import QtQuick
import QtTest
import "../../src/qml"

// Qt 6.8 and 6.9 (Basecamp ships 6.9.2) crash in QV4::Object::insertMember when
// a table that is kept keeps losing keys with `delete` and gets them back. The
// view tracked covers and pages being drawn that way. On those
// Qts this file took the whole test run down with it; on 6.12 it always passes.
Item {
    id: root

    Component { id: filesMaker; FileBytes {} }

    TestCase {
        name: "TableChurn"

        // Calls start(n, done) for 12 things over and over, nine at a time
        // (fewer never crashed), and answers them in a mixed order.
        function churn(files, start, answer) {
            var waiting = []
            var seed = 15838
            var asked = 0
            var answered = 0
            files.caller = function (module, method, args, cb) { waiting.push(cb) }
            function settle() {
                seed = (seed * 48271) % 2147483647
                waiting.splice(seed % waiting.length, 1)[0](answer)
            }
            for (var i = 0; i < 6000; i++) {
                start(i % 12, function () { answered++ })
                asked++
                if (waiting.length >= 9) settle()
            }
            while (waiting.length) settle()
            compare(answered, asked, "every caller got its answer")
        }

        function test_covers_drawn_over_and_over() {
            var files = createTemporaryObject(filesMaker, root)
            churn(files, function (n, done) { files.drawCover("zDvCover" + n, 276, "", done) },
                  { ok: true, value: { dataUrl: "data:image/png;base64,AA==" } })
            compare(Object.keys(files.coverInFlight).length, 0, "nothing is left behind")
        }

        function test_pages_drawn_over_and_over() {
            var files = createTemporaryObject(filesMaker, root)
            churn(files, function (n, done) { files.renderPageDataUrl("zDvBook", n, 640, done) },
                  { ok: true, value: "data:image/png;base64,AA==" })
            compare(Object.keys(files.renderInFlight).length, 0, "nothing is left behind")
        }
    }
}
