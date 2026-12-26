import QtQuick 2.15

// The heading of a form. Opened from the room it is a question card of the room's: a word in the signal yellow, and the
// title large in the serif.
Column {
    id: head

    property var pal
    property string word: ""
    property string title: ""
    readonly property bool guide: !!(pal && pal.square)

    spacing: 6
    bottomPadding: guide ? 2 : 0

    Row {
        visible: head.guide && head.word !== ""
        spacing: 8
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 7; height: 7; color: head.guide ? head.pal.signal : "transparent" }
        Text {
            text: Lang.t(head.word)
            textFormat: Text.PlainText
            color: head.guide ? head.pal.signal : "transparent"
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.capitalization: Font.AllUppercase
            font.family: head.pal && head.pal.labelFamily ? head.pal.labelFamily : "Public Sans"
        }
    }

    Text {
        objectName: "formTitle"
        width: parent.width
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: Lang.t(head.title)
        color: head.pal ? head.pal.ink : "#1c2321"
        font.pixelSize: head.guide ? 26 : 20
        font.letterSpacing: head.guide ? -0.4 : 0
        font.family: head.pal && head.pal.display ? head.pal.display : "Georgia"
    }
}
