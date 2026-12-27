import QtQuick
import ".."
import "logic.mjs" as Logic

// The still view: the room as a picture, seen from the doorway. It is there at once and needs no graphics
// program. What stands where is asked of the same table the full room aims with (Logic.TARGETS), with the eye at
// the door, so the places fit in a window of any shape. Nothing in it moves or counts: what can change is on the
// cards.
Item {
    id: still
    property var room                    // Room.qml
    property Image picture               // the room from the doorway; it lies under everything
    property Item words: null            // the doorway's text, which lies over the left of the picture
    property var more: []                // what else lies over it: Bagira's rows. A lamp under one of them is not shown (the menu's places lead to those things)
    property real moreAt: 0              // changes when one of those moves: whoever asks `covered` asks again
    property int glows: 0                // the place the menu's light is on (its number in the table)
    readonly property var eye: Object.assign({ y: 0 }, Logic.SPOTS.door)
    readonly property var names: ["shelves", "mine", "requests", "pc", "wiki", "node", "desk", "painting", "yours", "chair", "walkman", "artwork", "easel", "canvases", "darts"]
    readonly property var spots: names.slice(2).filter((n) => n !== "desk").map((n) => Logic.TARGETS.find((t) => t[0] === n))
    // pixels to one unit of the view's width at arm's length: the full room sees 68 degrees from top to bottom
    readonly property real unit: (picture.implicitHeight > 0 ? Math.max(height, width * picture.implicitHeight / picture.implicitWidth) : height) / 2 / 0.6745
    property string aim: ""

    function onScreen(b) {               // the middle of a box of the table
        const at = Logic.fromDoor(b, width, height, unit)
        return at ? Qt.point(at[0], at[1]) : Qt.point(-1, -1)
    }
    // (What no place of the menu leads to and the picture does not show, cut off by the window or behind you, has a
    // plain line under the doorway's list of places: Room.qml, door.unseen. It asks the same two questions.)
    function inView(p) { return Logic.inWindow([p.x, p.y], width, height) && !covered(p.x, p.y) }
    function covered(x, y) {             // under the words, or so near a row of them that a lamp there would touch it
        const moved = moreAt             // (read, so that a lamp's `visible` follows the rows as they move)
        for (const it of more) {
            if (!it || !it.visible) continue
            const q = still.mapToItem(it, x, y)
            if (q.x > -16 && q.x < it.width + 40 && q.y > -16 && q.y < it.height + 16) return true      // (the ball at a row's end rolls a little further)
        }
        if (!words || words.opacity < 0.5) return false
        const p = still.mapToItem(words, x, y)
        if (!(p.x < words.width && p.y > -8 && p.y < words.height + 8)) return false
        return p.x < 480 || [[0, 0], [0, -12], [0, 12], [-12, 0], [12, 0]].some((by) => !!words.childAt(p.x + by[0], p.y + by[1]))
    }
    function under(x, y) {
        if (covered(x, y)) return ""
        const hit = Logic.pick(eye, (x - width / 2) / unit, (height / 2 - y) / unit, 1, 1)
        return hit && names.indexOf(hit[0]) >= 0 ? hit[0] : ""
    }

    // An open card has its own part of the room behind it. One picture at a time, and none while no card is open.
    readonly property var views: ({ shelves: "shelves", mine: "shelves", desk: "desk", pc: "desk", wiki: "desk", node: "desk", requests: "desk", chair: "chair", yours: "chair", walkman: "chair",
                                    studio: "easel", collection: "easel", delivery: "hatch", darts: "darts" })      // (the contributors' board hangs by the door, behind you there: its card is over the room as it is)
    readonly property alias view: viewImage
    Image {
        id: viewImage
        objectName: "still.view"
        anchors.fill: parent
        source: still.views[still.room.panel] ? "tex/view-" + still.views[still.room.panel] + ".jpg" : ""
        fillMode: Image.PreserveAspectCrop; asynchronous: true; retainWhileLoading: true; cache: false
    }
    StillBooks {
        objectName: "still.view.books"
        anchors.fill: parent
        picture: viewImage; name: still.views[still.room.panel] ? "view-" + still.views[still.room.panel] : ""; counts: still.room.standing
    }
    MouseArea {
        id: hand
        anchors.fill: parent
        enabled: !still.room.panel
        hoverEnabled: true
        cursorShape: still.aim ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: (m) => still.aim = still.under(m.x, m.y)
        onExited: still.aim = ""
        onEnabledChanged: still.aim = ""
        onClicked: (m) => { still.room.forceActiveFocus(); const name = still.under(m.x, m.y); if (name) still.room.use(name) }
    }
    // a small lamp on everything you can open
    Repeater {
        model: still.spots
        Rectangle {
            required property var modelData
            readonly property point at: still.onScreen(modelData[2])
            readonly property bool lit: still.aim === modelData[0] || (still.glows > 0 && still.glows === modelData[1])
            objectName: "still." + modelData[0]
            x: at.x - width / 2; y: at.y - height / 2; width: 7; height: 7
            visible: !still.room.panel && still.inView(at)
            color: still.room.signal; opacity: lit ? 1 : 0.5
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Rectangle { anchors.centerIn: parent; width: parent.lit ? 21 : 13; height: width; color: "transparent"; border.color: still.room.signal; opacity: parent.lit ? 0.9 : 0.35 }
        }
    }
    Rectangle {
        objectName: "still.name"
        visible: still.aim !== ""
        x: Math.min(hand.mouseX + 18, still.width - width - 12); y: Math.min(hand.mouseY + 20, still.height - height - 12)
        width: name.implicitWidth + 24; height: 34
        color: still.room.ink; border.color: still.room.outline
        Text { id: name; anchors.centerIn: parent; textFormat: Text.PlainText; font.family: still.room.serif; font.pixelSize: 18; font.letterSpacing: -0.4; color: still.room.paper
               text: Lang.t(still.aim ? Logic.NAMES[still.aim] || "" : "") }
    }
}
