import QtQuick 2.15

// The cream casing of the room's computers, round the dark screen of whatever is open in it (glass).
Rectangle {
    readonly property int rim: 16
    readonly property int foot: 22
    property alias glass: screen

    radius: 26
    gradient: Gradient { GradientStop { position: 0; color: "#F5F5EF" } GradientStop { position: 0.10; color: "#DBDDD7" } GradientStop { position: 1; color: Qt.tint("#DBDDD7", Qt.rgba(97 / 255, 110 / 255, 105 / 255, 0.55)) } }
    border.color: "#848E88"
    border.width: 1

    MouseArea { anchors.fill: parent; onClicked: {} }
    Rectangle { anchors.fill: parent; anchors.margins: 1; radius: 25; color: "transparent"; border.color: "#F5F5EF" }
    Rectangle { x: 28; y: parent.height - 13; width: 46; height: 4; radius: 2; color: "#848E88" }
    Rectangle { x: parent.width - 44; y: parent.height - 14; width: 6; height: 6; radius: 3; color: "#FFD328" }
    Rectangle {
        id: screen
        anchors.fill: parent; anchors.margins: parent.rim; anchors.bottomMargin: parent.foot
        radius: 14; color: "#152521"; border.color: "#475651"; clip: true
    }
}
