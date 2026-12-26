import QtQuick 2.15

// A tick box, with a label if it has text.
Item {
    id: box

    property bool checked: false
    property string text: ""
    property var pal
    readonly property color on_: pal && pal.signal ? pal.signal : "#ed7b58"       // the yellow of the Field Guide, where the palette carries it

    signal toggled()

    implicitWidth: label.text ? label.x + label.implicitWidth : 32
    implicitHeight: 38
    width: implicitWidth
    height: implicitHeight
    opacity: enabled ? 1 : 0.45
    activeFocusOnTab: true
    Keys.onSpacePressed: box.toggled()

    Rectangle {
        id: mark
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        radius: box.pal && box.pal.square ? 0 : 5
        color: box.checked ? box.on_ : box.pal.white
        border.width: box.activeFocus ? 2 : 1
        border.color: box.activeFocus ? box.pal.ink : box.checked ? (box.pal.signal ? box.pal.ink : box.on_) : box.pal.mute
        Text {
            anchors.centerIn: parent
            visible: box.checked
            text: "✓"
            color: box.pal && box.pal.signal ? "#152521" : "#ffffff"
            font.pixelSize: 14
            font.bold: true
        }
    }
    ShelfText {
        id: label
        x: 30
        width: Math.max(0, box.width - x)
        anchors.verticalCenter: parent.verticalCenter
        elide: Text.ElideRight
        text: Lang.t(box.text)
        textFormat: Text.PlainText
        color: box.pal.ink
        font.pixelSize: 13
    }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: box.toggled()
    }
}
