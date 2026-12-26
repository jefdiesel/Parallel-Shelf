import QtQuick 2.15

// Shape, label and orange follow the button in the Logos design system.
Item {
    id: box

    property string text: ""
    property bool primary: false
    property bool active: false
    property bool compact: false
    property bool large: false
    property bool quiet: false         // no box round it: a word in a bar, as Close is on the room's screens
    property var pal
    property string family: ""         // another type for the label, and
    property bool caps: false          // capitals: the look of the room's screens
    // A palette may carry the Field Guide's look for every button drawn with it: square (square corners),
    // caps and labelFamily (labels in capitals in the data face), signal (the yellow of a main action),
    // onSignal (what is written on that yellow, where the palette's ink is light).
    readonly property bool guideCaps: caps || !!(pal && pal.caps)
    readonly property bool guideSignal: !!(pal && pal.signal)
    property alias color: face.color
    property alias radius: face.radius

    signal clicked()

    implicitWidth: Math.max(44, Math.ceil(label.implicitWidth) + (quiet ? 16 : compact ? 18 : large ? 44 : 28))
    implicitHeight: large ? 52 : 44
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true

    Keys.onReturnPressed: box.clicked()
    Keys.onSpacePressed: box.clicked()

    Rectangle {
        id: face
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: box.compact ? 28 : box.large ? 46 : 36
        radius: box.pal && box.pal.square ? 0 : Math.min(16, height / 2)
        color: box.primary ? (box.guideSignal ? (area.pressed ? box.pal.signalDown : area.containsMouse ? box.pal.signalLit : box.pal.signal)
                                              : (area.pressed ? "#8f3c03" : area.containsMouse ? "#f55702" : "#ed7b58"))
                           : box.quiet ? "transparent" : ((box.active || area.containsMouse) ? box.pal.paperDeep : "transparent")
        border.width: box.activeFocus ? 2 : 1
        border.color: box.activeFocus ? box.pal.ink : (box.primary ? (box.guideSignal ? box.pal.ink : face.color) : box.quiet ? "transparent" : (box.active ? box.pal.teal : box.pal.line))

        ShelfText {
            id: label
            anchors.centerIn: parent
            text: Lang.t(box.text)
            textFormat: Text.PlainText
            color: !box.primary ? (box.quiet && (box.active || area.containsMouse) ? box.pal.teal : box.pal.ink) : box.guideSignal ? (box.pal.onSignal || box.pal.ink) : "#ffffff"
            font.pixelSize: (box.guideCaps ? (box.caps ? 10 : 11) : (box.compact ? 12 : 13)) + (box.large ? 3 : 0)
            font.weight: box.guideCaps ? Font.DemiBold : Font.Medium
            font.letterSpacing: box.guideCaps && !box.caps ? 0.8 : 0
            font.family: box.family !== "" ? box.family : (box.pal && box.pal.labelFamily ? box.pal.labelFamily : "Public Sans")
            font.capitalization: box.guideCaps ? Font.AllUppercase : Font.MixedCase
        }
        // a word that is switched on has a line under it: the pointer alone makes it yellow too
        Rectangle { visible: box.quiet && box.active; anchors.top: label.bottom; anchors.topMargin: 3; x: label.x; width: label.width; height: 2; color: box.pal.teal }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: box.clicked()
    }
}
