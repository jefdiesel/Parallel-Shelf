import QtQuick 2.15
import "catalog.js" as Catalog

// Asks how to download someone else's book: the normal way or privately.
// While a private download runs it shows how far it is.
Rectangle {
    id: panel
    objectName: "shelf.download.dialog"

    property var pal
    property var work: null
    // What a running private download says, or "".
    property string status: ""

    signal normalRequested()
    signal privateRequested()
    signal stopRequested()
    signal closeRequested()

    width: Math.min((parent ? parent.width : 492) - 32, 460)
    height: form.height + 44
    radius: 10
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
            font.family: "Georgia"
            text: "Download “" + (panel.work ? panel.work.title || "" : "") + "”"
        }

        Words {
            objectName: "shelf.download.normal.text"
            visible: !panel.status
            text: "Normal: fast, usually seconds. The people sharing this book can see that your computer asked for it, and your computer then helps share it."
        }

        Words {
            objectName: "shelf.download.private.text"
            visible: !panel.status
            text: "Private: the request goes through the Logos mixnet, a chain of other computers, so nobody can easily tell that you asked for this book. "
                  + Catalog.privateWait(panel.work ? panel.work.size : 0)
                  + " You can keep using Parallel Shelf meanwhile. Your computer does not share the book on."
        }

        Words {
            objectName: "shelf.download.note"
            visible: !panel.status
            color: panel.pal.mute
            font.pixelSize: 12
            text: "Only the download is hidden. Books you share yourself stay visible to everyone."
        }

        Words {
            objectName: "shelf.download.status"
            visible: !!panel.status
            text: panel.status + "\n\nThis goes through a chain of other computers, so it takes longer than a normal download. You can close this and keep using Parallel Shelf."
        }

        Item {
            width: parent.width
            height: 44

            ShelfButton {
                objectName: "shelf.download.cancel"
                pal: panel.pal
                text: panel.status ? "Stop download" : "Cancel"
                onClicked: panel.status ? panel.stopRequested() : panel.closeRequested()
            }

            Row {
                anchors.right: parent.right
                spacing: 8

                ShelfButton {
                    objectName: "shelf.download.private"
                    pal: panel.pal
                    visible: !panel.status
                    text: "Private"
                    onClicked: panel.privateRequested()
                }

                ShelfButton {
                    objectName: "shelf.download.normal"
                    pal: panel.pal
                    primary: true
                    text: panel.status ? "Close" : "Normal"
                    onClicked: panel.status ? panel.closeRequested() : panel.normalRequested()
                }
            }
        }
    }
}
