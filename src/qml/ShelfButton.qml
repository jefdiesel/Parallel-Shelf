import QtQuick 2.15

// Shape, label and orange follow the button in the Logos design system.
Item {
    id: box

    property string text: ""
    property bool primary: false
    property bool active: false
    property bool compact: false
    property var pal
    property alias color: face.color
    property alias radius: face.radius

    signal clicked()

    implicitWidth: Math.max(44, Math.ceil(label.implicitWidth) + (compact ? 18 : 28))
    implicitHeight: 44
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
        height: box.compact ? 28 : 36
        radius: Math.min(16, height / 2)
        color: box.primary ? (area.pressed ? "#8f3c03" : area.containsMouse ? "#f55702" : "#ed7b58")
                           : ((box.active || area.containsMouse) ? box.pal.paperDeep : "transparent")
        border.width: box.activeFocus ? 2 : 1
        border.color: box.activeFocus ? box.pal.ink : (box.primary ? face.color : (box.active ? box.pal.teal : box.pal.line))

        ShelfText {
            id: label
            anchors.centerIn: parent
            text: box.text
            textFormat: Text.PlainText
            color: box.primary ? "#ffffff" : box.pal.ink
            font.pixelSize: box.compact ? 12 : 13
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: box.clicked()
    }
}
