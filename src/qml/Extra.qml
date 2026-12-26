import QtQuick

// Something the app comes without and the reader may add (core/src/extras.h): the 3D view, or Bagira's Serbian voice.
// The core downloads it beside everything else; this starts and stops that, and says how far it is.
QtObject {
    id: extra
    required property var library
    required property string what       // "room" or "voice"
    required property string asks       // the core's method that says how far it is
    property bool busy: false
    property real got: 0                // of 1
    property bool unpacking: false      // all of it is here, and is being checked and unpacked
    property var ticket
    readonly property int percent: Math.floor(got * 100)
    signal ended(string why)            // "": it is here

    function start() {
        if (busy) return
        busy = true; got = 0; unpacking = false
        const mine = {}
        going = mine
        ticket = library.call("parallel_shelf_core", "fetchExtra", [what], function (r) {
            if (going !== mine) return
            busy = false
            ended(r && r.ok ? "" : library.lacksCall(r && r.error) ? "This version of Parallel Shelf Core cannot download it." : String(r && r.error || "The core did not answer."))
        }, 3600000)
    }
    property var going: null
    function stop() {
        if (!busy) return
        going = null; busy = false
        library.dropWeb(ticket)
    }
    property Timer looks: Timer {
        interval: 700; repeat: true; running: extra.busy
        onTriggered: extra.library.call("parallel_shelf_core", extra.asks, extra.what === "room" ? ["here", ""] : ["here"], function (r) {
            const v = r && r.ok ? r.value : null
            if (!extra.busy || !v || !(v.size > 0)) return
            extra.got = Math.max(extra.got, Math.min(1, v.got / v.size))
            extra.unpacking = v.got >= v.size
        }, 3000)
    }
}
