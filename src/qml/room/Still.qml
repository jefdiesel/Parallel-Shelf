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
    property real clearFrom: width       // the choice of views stands at the right from here on,
    property real clearTo: 0             // and down to here: a line to something under it turns below it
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
    // A thin gold line from what stands in the picture up to the number that takes you there. At rest the lines are faint;
    // the one of the place you point at, in the picture, along the top or in the menu, lights up. What the picture does
    // not show (the shelves are at your left hand) has a short line with an arrow.
    // from: a point of the room; side: which way it is; lane: how far under the numbers the line turns.
    readonly property var guides: [
        { key: "shelves",    side: -1, lane: 14, of: ["shelves", "mine"] },
        { key: "desk",       from: [0.14, 1.22, -2.00], lane: 26, of: ["pc", "wiki", "node", "requests", "desk"] },
        { key: "chair",      from: [1.62, 1.08, -1.45], lane: 26, of: ["chair", "yours", "walkman"] },
        { key: "easel",      from: [2.24, 2.36, -1.00], lane: 38, of: ["artwork", "easel", "canvases"] }
    ]
    readonly property string guided: { const g = aim ? guides.find((g) => g.of.indexOf(aim) >= 0) : null; return g ? g.key : "" }
    Repeater {
        model: still.guides
        Item {
            id: guide
            required property var modelData
            required property int index
            readonly property Item number: still.numbers && still.numbers.count > index + 1 ? still.numbers.itemAt(index + 1) : null       // (the first is the doorway, where you are)
            readonly property point head: { const moved = still.numbersAt + (number ? number.x : 0); return number ? number.mapToItem(still, number.numberAt, 34) : Qt.point(-1, -1) }
            readonly property point to: modelData.from ? straight(still.onScreen(modelData.from.concat(modelData.from))) : Qt.point(head.x + modelData.side * 30, head.y + modelData.lane)
            function straight(p) { return Math.abs(p.x - head.x) < 12 ? Qt.point(head.x, p.y) : p }        // (nearly under its number: no step to the side)
            readonly property real turn: modelData.from && Math.max(to.x, head.x) > still.clearFrom ? Math.max(still.clearTo, head.y + modelData.lane) : head.y + modelData.lane
            readonly property bool lit: !!number && number.pointed || still.guided === modelData.key
            readonly property color gold: still.room.signal
            objectName: "still.guide." + modelData.key
            visible: !!number && !still.room.panel && head.x > 0 && (!modelData.from || still.inView(to) && to.y > turn + 20)
            opacity: lit ? 1 : 0.26
            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
            component Stroke: Rectangle {                         // the line, and while it is lit a little light on both sides of it
                color: guide.gold
                Rectangle { anchors.centerIn: parent; width: parent.width + 4; height: parent.height + 4; radius: 2; color: guide.gold; opacity: guide.lit ? 0.22 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
            }
            Stroke { x: Math.round(guide.head.x); y: Math.round(guide.head.y); width: 1; height: Math.max(1, Math.round(guide.turn - guide.head.y) + 1) }
            Stroke { x: Math.round(Math.min(guide.head.x, guide.to.x)); y: Math.round(guide.turn); width: Math.max(1, Math.round(Math.abs(guide.to.x - guide.head.x))); height: 1 }
            Stroke { visible: !!guide.modelData.from; x: Math.round(guide.to.x); y: Math.round(guide.turn); width: 1; height: Math.max(1, Math.round(guide.to.y - guide.turn)) }
            Rectangle { visible: !!guide.modelData.from; x: Math.round(guide.to.x) - 2; y: Math.round(guide.to.y) - 2; width: 5; height: 5; color: guide.gold }
            Item {                                               // or the arrow
                visible: !guide.modelData.from
                x: Math.round(guide.to.x); y: Math.round(guide.turn)
                Rectangle { width: 7; height: 1; color: guide.gold; antialiasing: true; transformOrigin: Item.Left; rotation: guide.modelData.side < 0 ? 40 : 140 }
                Rectangle { width: 7; height: 1; color: guide.gold; antialiasing: true; transformOrigin: Item.Left; rotation: guide.modelData.side < 0 ? -40 : -140 }
            }
        }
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
