import QtQuick 2.15

// Bagira's recorded Serbian lines are an extra. Offered when the app is put into Serbian and they are not on this computer.
Rectangle {
    id: panel
    objectName: "shelf.voice.dialog"

    property var pal

    signal downloadRequested()
    signal closeRequested()

    width: Math.min((parent ? parent.width : 492) - 32, 460)
    height: form.height + 44
    radius: pal && pal.square ? 0 : 10
    color: pal.white
    border.color: pal.line

    MouseArea {
        z: -1
        anchors.fill: parent
    }

    component Words: ShelfText {
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        color: panel.pal.ink
        font.pixelSize: 13
    }

    Column {
        id: form
        x: 22
        y: 22
        width: parent.width - 44
        spacing: 12

        Words {
            font.pixelSize: 20
            font.family: panel.pal && panel.pal.display ? panel.pal.display : "Georgia"
            text: Lang.t("Bagira speaks Serbian")
        }

        Words {
            objectName: "shelf.voice.text"
            text: Lang.t("Bagira is the cat in the room.") + " " + Lang.t("Her voice, about 34 MB") + ". " + Lang.t("Recorded lines, kept on this computer. Without them you read what she says.")
        }

        Item {
            width: parent.width
            height: 44

            ShelfButton {
                objectName: "shelf.voice.later"
                pal: panel.pal
                text: Lang.t("Not now")
                onClicked: panel.closeRequested()
            }

            ShelfButton {
                objectName: "shelf.voice.download"
                anchors.right: parent.right
                pal: panel.pal
                primary: true
                text: Lang.t("Download")
                onClicked: panel.downloadRequested()
            }
        }
    }
}
