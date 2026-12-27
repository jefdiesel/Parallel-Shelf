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
    property var numbers: null           // the places along the top of the window, each with its number (a Repeater), and
    property real numbersAt: 0           // what changes when they move
    property point button: Qt.point(width, 0)      // the button of this view in the choice of views: the middle of its left side,
    property real buttonTop: 0                     // and how high the frame it stands in begins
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
    // The numbers along the top belong to this view: gold lines join them to its button in the choice of views. A bar under
    // each number, a drop from it to one rail, and the rail runs into the button: from the left where there is room beside
    // it, else from above. The way of the number you point at, there, in the menu or by its things in the picture, glows.
    readonly property var guides: [
        { key: "shelves", of: ["shelves", "mine"] },
        { key: "desk",    of: ["pc", "wiki", "node", "requests", "desk"] },
        { key: "chair",   of: ["chair", "yours", "walkman"] },
        { key: "easel",   of: ["artwork", "easel", "canvases"] }
    ]
    readonly property string guided: { const g = aim ? guides.find((g) => g.of.indexOf(aim) >= 0) : null; return g ? g.key : "" }
    component Stroke: Rectangle {                             // two points of gold, on a dark edge for the light parts of the picture
        property bool lit: false
        color: still.room.signal
        Rectangle { z: -1; anchors.centerIn: parent; width: parent.width + 2; height: parent.height + 2; color: "#000000"; opacity: 0.4 }
        Rectangle { anchors.centerIn: parent; width: parent.width + 6; height: parent.height + 6; radius: 3; color: still.room.signal; opacity: parent.lit ? 0.35 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
    }
    Item {
        id: rail
        objectName: "still.rail"
        parent: still.room; z: 1; anchors.fill: parent                                       // (over the shade that lies on the picture, as the numbers are)
        readonly property var heads: { const moved = still.numbersAt, made = still.numbers ? still.numbers.made : 0, l = []; for (let i = 1; still.numbers && i < still.numbers.count; i++) { const n = still.numbers.itemAt(i); if (n) l.push(n.mapToItem(still, n.numberAt + 0 * n.x, 28)) } return l }
        readonly property point last: heads.length ? heads[heads.length - 1] : Qt.point(0, 0)
        readonly property real y0: Math.round(last.y) + 13                                   // how high the rail lies
        readonly property bool beside: still.button.x - 14 > last.x                          // it comes in from the left
        readonly property real turn: Math.round(beside ? still.button.x - 14 : Math.max(last.x, still.button.x + 14))
        readonly property real into: Math.round(beside ? still.button.y : still.buttonTop)   // and where it goes in
        readonly property bool lit: { for (let i = 0; ways.made && i < ways.count; i++) { const w = ways.itemAt(i); if (w && w.lit) return true } return false }
        visible: heads.length > 0 && opacity > 0.01 && !still.room.panel && still.room.roomKind === "still"
        opacity: still.words ? still.words.opacity : 1
        Repeater {
            id: ways
            property int made: 0; onItemAdded: made++
            model: still.guides
            Item {
                id: way
                required property var modelData
                required property int index
                readonly property Item number: still.numbers && still.numbers.made && still.numbers.count > index + 1 ? still.numbers.itemAt(index + 1) : null       // (the first is the doorway, where you are)
                readonly property point head: rail.heads[index] || Qt.point(0, 0)
                readonly property bool lit: !!number && number.pointed || still.guided === modelData.key
                readonly property real half: number ? number.numberAt : 0
                objectName: "still.guide." + modelData.key
                Stroke { lit: way.lit; x: Math.round(way.head.x - way.half); y: Math.round(way.head.y); width: Math.round(2 * way.half); height: 2 }
                Stroke { lit: way.lit; x: Math.round(way.head.x) - 1; y: Math.round(way.head.y) + 2; width: 2; height: rail.y0 - y }
                Stroke { lit: way.lit; x: Math.round(way.head.x) - 1; y: rail.y0; width: (way.index + 1 < rail.heads.length ? rail.heads[way.index + 1].x : rail.turn) - way.head.x + 2; height: 2 }
            }
        }
        Stroke { lit: rail.lit; x: rail.turn - 1; y: rail.y0 + 2; width: 2; height: Math.max(0, rail.into - rail.y0 - (rail.beside ? 0 : 2)) }
        Stroke { visible: rail.beside; lit: rail.lit; x: rail.turn - 1; y: rail.into; width: still.button.x - x; height: 2 }
        Rectangle { objectName: "still.rail.end"; x: (rail.beside ? still.button.x : rail.turn) - 4; y: rail.into - 3; width: 8; height: 8; color: still.room.signal }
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
