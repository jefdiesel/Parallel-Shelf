import QtQuick
import "logic.mjs" as Logic

// The books in a still picture. The picture itself (`picture`) has bare bookcases, and beside it lies a second one of
// the same place with full ones (tex/<name>-books.jpg, only the part where books stand). Of that one just the places
// show that have a book: as many as stand there, a board filled from its left. (logic.mjs, bookPlaces)
Canvas {
    id: books
    property Image picture
    property string name: ""             // the picture's name, without .jpg; "" for one in which no book is seen
    property var counts: [0, 0, 0, 0]    // on the Parallel Shelf, on Your Shelf, on the Reading Shelf, and the books you like
    readonly property var view: Logic.STILLS[name] || null
    readonly property bool any: counts.some((n) => n > 0)
    property var drawn: null             // what is painted now: kept until the next picture is there, as the picture is
    readonly property url full: view && any ? Qt.resolvedUrl("tex/" + name + "-books.jpg") : ""
    property url held: ""                // the picture with the full cases, once it is in memory
    readonly property bool ready: !!picture && picture.status === Image.Ready && held === full
    function next() { if (ready) { drawn = view && any ? view : null; requestPaint() } }
    function load() {                    // one at a time; the canvas keeps what it drew last until the new one is there
        if (!available) return
        if (held != "" && held !== full) { unloadImage(held); held = "" }
        if (full == "") held = ""
        else if (isImageLoaded(full)) held = full
        else loadImage(full)
        next()
    }
    onAvailableChanged: load()
    onFullChanged: load()
    onImageLoaded: load()
    onReadyChanged: next()
    onNameChanged: next()
    onCountsChanged: next()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    visible: drawn !== null
    onPaint: {
        const c = getContext("2d")
        c.reset()
        if (!drawn || !ready || !(picture.implicitWidth > 0)) return
        // the picture fills the window, cut off at two of its sides
        const k = Math.max(width / picture.implicitWidth, height / picture.implicitHeight), w = picture.implicitWidth * k, h = picture.implicitHeight * k
        const x0 = (width - w) / 2, y0 = (height - h) / 2, at = drawn.part
        const place = (p) => { const q = Logic.inStill(drawn, p); return q ? [width / 2 + q[0] * h / 2, height / 2 - q[1] * h / 2] : null }
        const trace = (corners) => { const l = corners.map(place); if (l.every((q) => !!q)) { l.forEach((q, i) => i ? c.lineTo(q[0], q[1]) : c.moveTo(q[0], q[1])); c.closePath() } }
        const rows = Logic.bookPlaces(...counts)
        c.save()
        c.beginPath()
        for (const r of rows) trace(r.face)
        c.clip()
        c.drawImage(full, x0 + at[0] * w, y0 + at[1] * h, at[2] * w, at[3] * h)
        c.restore()
        if (!drawn.sides) return
        for (const r of rows) if (r.side) {          // the last book on a board, seen from beside it: its cover
            c.beginPath(); trace(r.side)
            const a = place(r.side[0]), b = place(r.side[1]), g = c.createLinearGradient(a[0], a[1], b[0], b[1])
            g.addColorStop(0, "#4a1f12"); g.addColorStop(1, "#170906")
            c.fillStyle = g; c.fill()
        }
    }
}
