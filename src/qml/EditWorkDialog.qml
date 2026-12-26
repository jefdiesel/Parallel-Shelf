import QtQuick 2.15
import "catalog.js" as Catalog

// Local-only title & author editor. Never changes catalogs or announces anything.
Rectangle {
    id: panel
    objectName: "shelf.edit.dialog"

    property var pal
    property var work: null
    property string note: ""

    property alias titleInput: titleField
    property alias authorInput: authorField
    property alias saveButton: saveBtn
    property alias cancelButton: cancelBtn
    property alias originalButton: originalBtn

    signal saveRequested(string cid, string title, string author)
    signal useOriginalRequested(string cid)
    signal cancelRequested()

    function openFor(w) {
        panel.work = w || null
        panel.note = ""
        titleField.text = w ? String(w.title || "") : ""
        authorField.text = w ? String(w.author || "") : ""
    }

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
        spacing: 10

        Text {
            text: Lang.t("Edit title and author")
            color: panel.pal.ink
            font.pixelSize: 20
            font.family: panel.pal && panel.pal.display ? panel.pal.display : "Georgia"
        }

        ShelfText {
            objectName: "shelf.edit.explain"
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: panel.pal.mute
            font.pixelSize: 12
            text: Lang.t("Changes show only on this machine. Other readers still see the title it was shared with.")
        }

        ShelfField {
            id: titleField
            objectName: "shelf.edit.title"
            width: parent.width
            pal: panel.pal
            placeholder: Lang.t("Title")
            maximumLength: Catalog.TITLE_MAX
            onTextChanged: if (panel.note) panel.note = ""
        }

        ShelfField {
            id: authorField
            objectName: "shelf.edit.author"
            width: parent.width
            pal: panel.pal
            placeholder: Lang.t("Author")
            maximumLength: Catalog.AUTHOR_MAX
        }

        ShelfText {
            objectName: "shelf.edit.note"
            width: parent.width
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: panel.pal.tealDeep
            font.pixelSize: 12
            visible: panel.note.length > 0
            text: Lang.t(panel.note)
        }

        Item {
            width: parent.width
            height: 36

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                ShelfButton {
                    id: cancelBtn
                    objectName: "shelf.edit.cancel"
                    pal: panel.pal
                    text: Lang.t("Cancel")
                    onClicked: panel.cancelRequested()
                }

                ShelfButton {
                    id: originalBtn
                    objectName: "shelf.edit.original"
                    pal: panel.pal
                    text: Lang.t("Use original")
                    enabled: !!(panel.work && panel.work.cid)
                    onClicked: {
                        if (panel.work && panel.work.cid)
                            panel.useOriginalRequested(panel.work.cid)
                    }
                }
            }

            ShelfButton {
                id: saveBtn
                objectName: "shelf.edit.save"
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                pal: panel.pal
                primary: true
                text: Lang.t("Save")
                onClicked: {
                    var clean = Catalog.cleanText(titleField.text, Catalog.TITLE_MAX)
                    if (!clean) {
                        panel.note = "Give it a title."
                        return
                    }
                    if (panel.work && panel.work.cid)
                        panel.saveRequested(panel.work.cid, clean, authorField.text)
                }
            }
        }
    }
}
