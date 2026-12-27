import QtQuick

// The numbers along the top belong to the view you chose: gold lines join them to its button in the choice of views. A bar
// under each number, a drop from it to one rail, and the rail runs into the button: from the left where there is room beside
// it, else from above. The way of the number you point at, there, in the menu or by its things in the still picture, glows.
Item {
    id: rail
    property color gold
    property var numbers: null           // the places along the top of the window, each with its number (a Repeater), and
    property real numbersAt: 0           // what changes when they move
    property point button: Qt.point(width, 0)      // the button of the chosen view: the middle of its left side,
    property real buttonTop: 0                     // and how high the frame it stands in begins
    property string aim: ""              // what is pointed at in the still picture
    readonly property var guides: [
        { key: "door",    of: [] },
        { key: "shelves", of: ["shelves", "mine"] },
        { key: "desk",    of: ["pc", "wiki", "node", "requests", "desk"] },
        { key: "chair",   of: ["chair", "yours", "walkman"] },
        { key: "easel",   of: ["artwork", "easel", "canvases"] }
    ]
    readonly property string guided: { const g = aim ? guides.find((g) => g.of.indexOf(aim) >= 0) : null; return g ? g.key : "" }
    // (the room is made beside the window: a number can come later than the count of them, so `made` is asked too)
    readonly property var heads: { const moved = numbersAt, made = numbers ? numbers.made : 0, l = []; for (let i = 0; numbers && i < numbers.count; i++) { const n = numbers.itemAt(i); if (n) l.push(n.mapToItem(rail, n.numberAt + 0 * n.x, 28)) } return l }
    readonly property point last: heads.length ? heads[heads.length - 1] : Qt.point(0, 0)
    readonly property real y0: Math.round(last.y) + 13                                   // how high the rail lies
    readonly property bool beside: button.x - 14 > last.x                                // it comes in from the left
    readonly property real turn: Math.round(beside ? button.x - 14 : Math.max(last.x, button.x + 14))
    readonly property real into: Math.round(beside ? button.y : buttonTop)               // and where it goes in
    readonly property bool lit: { for (let i = 0; ways.made && i < ways.count; i++) { const w = ways.itemAt(i); if (w && w.lit) return true } return false }

    component Stroke: Rectangle {                             // two points of gold, on a dark edge for the light parts of the room
        property bool lit: false
        color: rail.gold
        Rectangle { z: -1; anchors.centerIn: parent; width: parent.width + 2; height: parent.height + 2; color: "#000000"; opacity: 0.4 }
        Rectangle { anchors.centerIn: parent; width: parent.width + 6; height: parent.height + 6; radius: 3; color: rail.gold; opacity: parent.lit ? 0.35 : 0; Behavior on opacity { NumberAnimation { duration: 180 } } }
    }
    Repeater {
        id: ways
        property int made: 0; onItemAdded: made++
        model: rail.guides
        Item {
            id: way
            required property var modelData
            required property int index
            readonly property Item number: rail.numbers && rail.numbers.made && rail.numbers.count > index ? rail.numbers.itemAt(index) : null
            readonly property point head: rail.heads[index] || Qt.point(0, 0)
            readonly property bool lit: !!number && number.pointed || rail.guided === modelData.key
            readonly property real half: number ? number.numberAt : 0
            objectName: "door.guide." + modelData.key
            Stroke { lit: way.lit; x: Math.round(way.head.x - way.half); y: Math.round(way.head.y); width: Math.round(2 * way.half); height: 2 }
            Stroke { lit: way.lit; x: Math.round(way.head.x) - 1; y: Math.round(way.head.y) + 2; width: 2; height: rail.y0 - y }
            Stroke { lit: way.lit; x: Math.round(way.head.x) - 1; y: rail.y0; width: (way.index + 1 < rail.heads.length ? rail.heads[way.index + 1].x : rail.turn) - way.head.x + 2; height: 2 }
        }
    }
    Stroke { lit: rail.lit; x: rail.turn - 1; y: rail.y0 + 2; width: 2; height: Math.max(0, rail.into - rail.y0 - (rail.beside ? 0 : 2)) }
    Stroke { visible: rail.beside; lit: rail.lit; x: rail.turn - 1; y: rail.into; width: rail.button.x - x; height: 2 }
    Rectangle { objectName: "door.rail.end"; x: (rail.beside ? rail.button.x : rail.turn) - 4; y: rail.into - 3; width: 8; height: 8; color: rail.gold }
}
