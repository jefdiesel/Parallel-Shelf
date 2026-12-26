import QtQuick

// macOS translates the room's shader the first time this computer draws it. That takes ten seconds and more, and
// whoever draws waits for it: in the Shelf's own view that is Basecamp's main thread, and everything would stand
// still. A window of its own is drawn by a thread of its own, and what macOS has translated for one part of the
// app is there for all of it. So the room is drawn once in a tiny, clear window, and nobody waits:
// - It is photographed, not shown. Shown, Qt asks for a second picture at once, and the main thread waits for
//   that. The photograph has the format of the room's own layer, or macOS would begin again for the room.
// - The window has come to rest first: macOS has it drawn again as it comes up, and the main thread waits for that too.
// - There are two windows, and an animation that never ends: with one window Qt draws it at every step of any
//   animation, and when the first animation of the app begins it draws every window.
Item {
    id: warmer
    property url shader
    property var done: null
    property var windows: []
    property real beat: 0

    function make(url, then) {               // then("alive") once a window of its own is drawn, then("working") if it takes a while, and then("ready")
        shader = url; done = then
        windows = [photograph.createObject(null), pane.createObject(null)]
    }
    function over() {
        const then = done, old = windows
        done = null; windows = []
        for (const w of old) w.destroy()
        if (then) then("ready")
    }
    NumberAnimation on beat { running: warmer.windows.length > 0; from: 0; to: 1; duration: 60000; loops: Animation.Infinite }

    component Pane: Window {
        width: 2; height: 2; x: 0; y: 0; visible: true; color: "transparent"; opacity: 0.01
        flags: Qt.ToolTip | Qt.FramelessWindowHint | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus | Qt.WindowStaysOnTopHint
    }
    Component { id: pane; Pane { x: 4 } }
    Component {
        id: photograph
        Pane {
            property bool asked: false
            onFrameSwapped: if (!asked) { if (warmer.done) warmer.done("alive"); rest.restart() }
            Timer { id: rest; interval: 500; onTriggered: { asked = true; slow.start(); if (!room.grabToImage(warmer.over, Qt.size(2, 2))) warmer.over() } }
            Timer { id: slow; interval: 1200; onTriggered: if (warmer.done) warmer.done("working") }
            Item {
                opacity: 0
                ShaderEffect {               // (the names are the shader's, empty here: a missing one is a line in the log)
                    id: room
                    width: 2; height: 2
                    property var cam; property var yaw; property var bodyYaw; property var sitLow; property var pitch; property var aspect; property var tanFov; property var time
                    property var shadows; property var fade; property var aimId; property var capture; property var lit; property var stride; property var striding; property var hands
                    property var parcels; property var privacy; property var flip; property var party; property var partyOn; property var spin; property var leap; property var dizzy
                    property var sips; property var glass; property var chairOut; property var hatchPing; property var booksTall; property var sip; property var bowl; property var wool
                    property var toss; property var touch; property var treat; property var woolTurn; property var hoopBall; property var hoopTurn; property var thr0; property var thr1; property var cat
                    property var dart0; property var dart1; property var dart2; property var mus; property var musDo
                    property var cb0; property var cb1; property var cb2; property var cb3; property var cb4; property var cb5; property var cb6; property var cb7; property var cb8
                    property var cb9; property var cb10; property var cb11
                    property var floorTex; property var noiseTex; property var leatherTex; property var paintingTex; property var screensTex; property var woodTex; property var spinesTex
                    property var armsTex; property var catTex; property var lightTex; property var labelTex; property var boardTex; property var notesTex; property var artTex
                    property var stationTex; property var readingTex
                    fragmentShader: warmer.shader
                }
            }
        }
    }
}
