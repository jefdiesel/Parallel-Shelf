import QtQuick
import "room/paint.mjs" as Paint

// Pictures for the room's own window. They are strokes, which only this app can draw: each is painted here once, out of
// sight, and handed on as a small JPEG. The sheet is there only while it is needed.
Loader {
    id: easel
    property var todo: []               // the strokes, in the order they are asked for; "" where there is no picture
    property var done: []
    property var then: null
    property int large: 3               // the first so many are looked at from close by: twice as fine as the rest
    x: -2000; active: false
    function paint(arts, cb) {
        done = []; todo = arts.map(String); then = cb
        skip()
        if (then) { active = true; late.restart() }
    }
    function skip() {                   // (nothing to paint)
        var d = done.slice()
        while (d.length < todo.length && !Paint.valid(todo[d.length])) d.push("")
        done = d
        if (d.length === todo.length) finish()
    }
    function finish() {
        var cb = then, d = done
        then = null; late.stop()
        Qt.callLater(away)
        if (cb) cb(d)
    }
    function away() { if (!then) active = false }
    Timer { id: late; interval: 1500; onTriggered: easel.finish() }        // (the window opens all the same, with what is painted by then)
    sourceComponent: Canvas {
        id: sheet
        readonly property int at: easel.done.length
        property int drew: -1
        width: at < easel.large ? 742 : 371; height: at < easel.large ? 500 : 250
        onAtChanged: requestPaint()
        onAvailableChanged: requestPaint()
        onCanvasSizeChanged: requestPaint()
        onPaint: if (easel.then && at < easel.todo.length) { Paint.draw(getContext("2d"), width, height, easel.todo[at]); drew = at }
        onPainted: Qt.callLater(sheet.take)     // (not from inside its own signal: Qt would free what it painted with twice)
        function take() {
            if (!easel.then || drew !== at) return
            drew = -1
            easel.done = easel.done.concat([String(toDataURL("image/jpeg")).split(",")[1] || ""])
            easel.skip()
        }
    }
}
