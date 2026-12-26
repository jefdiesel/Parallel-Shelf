import QtQuick 2.15

// Confirm dialog for stopping a user's own shared work.
Rectangle {
    id: panel
    objectName: "shelf.stop.dialog"

    property var pal
    property var work: null
    readonly property bool kept: !!(work && work.kept)     // someone else's book
    readonly property bool chain: !!(work && work.chain)
    property bool busy: false
    property bool finished: false
    property string resultText: ""
    property bool resultOk: true

    property alias confirmButton: confirmBtn
    property alias cancelButton: cancelBtn
    property alias closeButton: closeBtn

    signal confirmRequested(var work)
    signal cancelRequested()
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

    Column {
        id: form
        x: 22
        y: 22
        width: parent.width - 44
        spacing: 12

        Text {
            text: Lang.t(panel.kept ? "Take off your shelf" : "Stop sharing")
            color: panel.pal.ink
            font.pixelSize: 20
            font.family: panel.pal && panel.pal.display ? panel.pal.display : "Georgia"
        }

        ShelfText {
            objectName: "shelf.stop.body"
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: panel.pal.ink
            font.pixelSize: 13
            text: Lang.t((panel.kept ? "Take “" : "Stop sharing “") + (panel.work ? (panel.work.title || "") : "")
                  + (panel.kept ? "” off your shelf? It is then hidden on this machine. "
                                : "”? It leaves your shelf, and a signed message takes it off Parallel Shelf for others. ")
                  + (panel.chain
                     ? "The file itself stays on the LEZ testnet (Logos Execution Zone) for as long as that testnet lasts: nobody can delete it there. "
                     : "This machine stops offering it and deletes its copy from Logos Storage. ")
                  + (panel.kept ? "Others can still get it from people who share it."
                                : (panel.chain ? "" : "The file you chose stays where it is. ") + "People who already have a copy keep it. Very old versions of the app may still show it."))
        }

        ShelfText {
            id: resultMsg
            objectName: "shelf.stop.result"
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: panel.resultOk ? panel.pal.tealDeep : panel.pal.ink
            font.pixelSize: 12
            visible: panel.resultText.length > 0
            text: Lang.t(panel.resultText)
        }

        Item {
            width: parent.width
            height: 36

            ShelfButton {
                id: cancelBtn
                objectName: "shelf.stop.cancel"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                pal: panel.pal
                visible: !panel.finished
                enabled: !panel.busy
                text: Lang.t("Cancel")
                onClicked: panel.cancelRequested()
            }

            ShelfButton {
                id: confirmBtn
                objectName: "shelf.stop.confirm"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                pal: panel.pal
                primary: true
                visible: !panel.finished
                enabled: !panel.busy
                text: Lang.t(panel.busy ? "Stopping…" : panel.kept ? "Take off" : "Stop sharing")
                onClicked: {
                    if (panel.work)
                        panel.confirmRequested(panel.work)
                }
            }

            ShelfButton {
                id: closeBtn
                objectName: "shelf.stop.close"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                pal: panel.pal
                primary: true
                visible: panel.finished
                text: Lang.t("Close")
                onClicked: panel.closeRequested()
            }
        }
    }
}
