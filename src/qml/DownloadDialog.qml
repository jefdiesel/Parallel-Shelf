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
    property bool privacy: false         // the switch in the Dashboard: covers come through the mixnet
    property string mixnetOffText: ""    // why Private cannot work here, or ""

    signal normalRequested()
    signal privateRequested()
    signal stopRequested()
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

        FormHead {
            width: parent.width
            pal: panel.pal
            word: panel.status ? "On its way" : "Before it is downloaded"
            title: "Download “" + (panel.work ? panel.work.title || "" : "") + "”"
        }

        Words {
            objectName: "shelf.download.normal.text"
            visible: !panel.status
            textFormat: Text.StyledText
            text: Lang.t("<b>Normal</b>: the direct route, and the fastest. Computers that have this book send it straight to yours, so they can see that yours asked for it. Your computer then helps share it.")
        }

        Words {
            objectName: "shelf.download.private.text"
            visible: !panel.status
            textFormat: Text.StyledText
            text: Lang.t(panel.mixnetOffText ? "<b>Private</b>: not possible right now. " + panel.mixnetOffText
                : "<b>Private</b>: through the mixnet. Your request travels through several relays before it reaches the book, so it is hard to tell who asked, even for the computer that sends it. The long way round takes longer: "
                  + Catalog.privateWait(panel.work ? panel.work.size : 0)
                  + ". You can read other books meanwhile. Your computer does not share this one, since that would show you have it.")
        }

        Words {
            objectName: "shelf.download.note"
            visible: !panel.status && !panel.mixnetOffText
            color: panel.pal.mute
            font.pixelSize: 12
            text: Lang.t("Private covers only this download. " + (panel.privacy ? "Book lists" : "Covers and book lists")
                  + " still come the direct way, and everyone can see the books you share yourself.")
        }

        Words {
            objectName: "shelf.download.status"
            visible: !!panel.status
            text: Lang.t(panel.status + "\n\nYou can close this and keep using Parallel Shelf. The book is saved to Downloads/Parallel Shelf when it is through.")
        }

        Item {
            width: parent.width
            height: 44

            ShelfButton {
                objectName: "shelf.download.cancel"
                pal: panel.pal
                text: Lang.t(panel.status ? "Stop download" : "Cancel")
                onClicked: panel.status ? panel.stopRequested() : panel.closeRequested()
            }

            Row {
                anchors.right: parent.right
                spacing: 8

                ShelfButton {
                    objectName: "shelf.download.private"
                    pal: panel.pal
                    visible: !panel.status && !panel.mixnetOffText
                    text: Lang.t("Private")
                    onClicked: panel.privateRequested()
                }

                ShelfButton {
                    objectName: "shelf.download.normal"
                    pal: panel.pal
                    primary: true
                    text: Lang.t(panel.status ? "Close" : "Normal")
                    onClicked: panel.status ? panel.closeRequested() : panel.normalRequested()
                }
            }
        }
    }
}
