import QtQuick 2.15

// The List of Books: every book on the two shelves, what this computer does with it, its settings and the
// copyable log. It is drawn as the room's computers are: a dark screen, its buttons in a bar along the top,
// hairlines, a serif for names.
Item {
    id: panel
    objectName: "shelf.dashboard.panel"

    property var pal
    property var yours: []
    property var others: []
    property var drop: null             // DropFolder.qml
    property string logText: ""
    // Rows { id, text, details }; a row with details opens on click.
    property var logRows: []
    // Copy takes this (rows with their details) when set.
    property string logCopyText: ""
    property var openLogRows: ({})
    // Search: filters the book lists and the log rows as you type.
    property string query: ""
    readonly property var shownYours: panel.filterRows(panel.yours, panel.query)
    readonly property var shownOthers: panel.filterRows(panel.others, panel.query)

    function rowText(r) {
        if (!r) return ""
        var out = []
        for (var k in r) {
            var v = r[k]
            if (typeof v === "string" || typeof v === "number") out.push(String(v))
        }
        var w = r.work
        if (w && typeof w === "object")
            out.push(String(w.title || ""), String(w.author || ""), String(w.filename || ""))
        return out.join(" ").toLowerCase()
    }

    // Every word typed must appear somewhere in the row.
    function filterRows(list, q) {
        list = list || []
        var words = String(q || "").toLowerCase().split(/\s+/).filter(function (t) { return t.length > 0 })
        if (!words.length) return list
        return list.filter(function (r) {
            var t = panel.rowText(r)
            for (var i = 0; i < words.length; i++)
                if (t.indexOf(words[i]) < 0) return false
            return true
        })
    }
    property string tab: "dashboard"                   // dashboard (all books), yours, others, setup, logs
    readonly property var tabs: [["dashboard", "All books", (yours || []).length + (others || []).length], ["yours", "Your Shelf", (yours || []).length],
                                 ["others", "Parallel Shelf", (others || []).length], ["setup", "Settings", -1], ["logs", "Log", -1]]
    readonly property string uiFont: "Public Sans"
    property string titleFont: "Georgia"               // the room hands over its own serif and label type
    property string labelFont: "Fira Code"
    property int labelWeight: Font.DemiBold
    // the screen's own colours: the Logos ink, paper and signal, as on the node computer
    readonly property color paper: "#F5F5EF"
    readonly property color fog: "#DBDDD7"
    readonly property color grey: "#848E88"
    readonly property color signal: "#FFD328"
    readonly property color ok: "#F5F5EF"
    readonly property color dim: Qt.rgba(245 / 255, 245 / 255, 239 / 255, 0.14)
    readonly property var screen: ({ paper: "#152521", paperDeep: "#475651", ink: "#F5F5EF", mute: "#848E88", teal: "#FFD328",
                                     tealDeep: "#FFD328", line: "#616E69", white: "#152521",
                                     signal: "#FFD328", signalLit: Qt.tint("#FFD328", Qt.rgba(245 / 255, 245 / 255, 239 / 255, 0.42)), signalDown: Qt.tint("#FFD328", Qt.rgba(21 / 255, 37 / 255, 33 / 255, 0.16)),
                                     onSignal: "#152521", square: true, caps: true, labelFamily: panel.labelFont, display: panel.titleFont })

    signal closeRequested()
    signal openRequested(var work)
    signal downloadRequested(var work)
    signal stopRequested(var work)
    signal copyLogRequested()

    // Up/Down arrow keys scroll whichever tab is showing.
    function scrollByKey(dir) {
        var f = tab === "logs" ? syncLogList : listsFlick
        if (!f) return false
        var maxY = Math.max(0, f.contentHeight - f.height)
        if (maxY <= 0) return false
        var top = f.originY !== undefined ? f.originY : 0
        f.contentY = Math.max(top, Math.min(top + maxY, f.contentY + dir * 48))
        return true
    }

    // Select books of yours and stop them together.
    property var lib                    // Library.qml
    property bool selecting: false
    property bool asked: false          // Stop sharing was clicked once
    property var ticked: ({})           // cid -> true
    readonly property var tickedRows: selecting ? (yours || []).filter(function (r) { return r.canStop && ticked[r.cid] }) : []

    function tick(rows, value) {
        var next = Object.assign({}, ticked)
        rows.forEach(function (r) { if (r.canStop) next[r.cid] = value })
        ticked = next
        asked = false
    }

    readonly property var cloths: ["#6D3D30", "#536C71", "#8A7352", "#475651", "#48373F", "#616E69"]
    function clothOf(r) {
        var t = r ? String(r.title || r.cid || "") : "", n = 7
        for (var i = 0; i < t.length; i++) n = (n * 31 + t.charCodeAt(i)) >>> 0
        return cloths[n % cloths.length]
    }

    function endSelect() {
        selecting = false
        asked = false
        ticked = {}
    }

    function selectText() {
        var n = tickedRows.length
        if (!asked) return n === 1 ? "1 book selected" : n + " books selected"
        var names = tickedRows.slice(0, 3).map(function (r) { return "“" + r.title + "”" }).join(", ")
        return "Stop sharing " + names + (n > 3 ? " and " + (n - 3) + " more" : "") + "? "
            + (n === 1 ? "It leaves" : "They leave") + " your shelf and this machine stops offering "
            + (n === 1 ? "it" : "them") + ". People who already have a copy keep it."
    }

    onVisibleChanged: endSelect()

    function setTab(name) {
        if (name === panel.tab) return
        panel.tab = tabs.some(function (t) { return t[0] === name }) ? name : "dashboard"
        listsFlick.contentY = 0
    }

    // a label in capitals, as on the node's screen
    component Cap: Text {
        font.family: panel.labelFont; font.pixelSize: 10; font.weight: panel.labelWeight
        font.capitalization: Font.AllUppercase; color: panel.grey; textFormat: Text.PlainText
    }

    Item {
        id: chrome
        // One line while there is room for it: the name, the buttons, and the way out. Narrower, the buttons take a line of their own.
        readonly property bool oneLine: width >= tabRow.implicitWidth + listName.width + shut.width + 40
        x: 24; width: parent.width - 48; height: dashSearch.visible ? dashSearch.y + dashSearch.height : bar.height + 1
        Item {
            id: bar
            width: parent.width; height: chrome.oneLine ? 58 : 52 + tabFlow.height + 10
            Text {
                id: listName
                objectName: "shelf.dashboard.name"
                y: Math.round(((chrome.oneLine ? 58 : 52) - height) / 2)
                text: Lang.t("List of Books"); textFormat: Text.PlainText; color: panel.paper; font.pixelSize: 22; font.letterSpacing: -0.4; font.family: panel.titleFont
            }
            Row { id: tabRow; visible: false; spacing: 4; Repeater { model: panel.tabs; Item { required property var modelData; width: tabWidth.implicitWidth + 18; height: 1
                  Text { id: tabWidth; textFormat: Text.PlainText; font.family: panel.uiFont; font.pixelSize: 14; text: Lang.t(parent.modelData[1] + (parent.modelData[2] < 0 ? "" : "  " + parent.modelData[2])) } } } }
            Flow {
                id: tabFlow
                x: chrome.oneLine ? listName.width + 20 : -9; y: chrome.oneLine ? 13 : 48; width: chrome.oneLine ? tabRow.implicitWidth + 6 : parent.width + 9
                spacing: 4
                Repeater {
                    model: panel.tabs
                    Rectangle {
                        id: tabButton
                        signal clicked()
                        onClicked: panel.setTab(modelData[0])
                        required property var modelData
                        readonly property bool on: panel.tab === modelData[0]
                        objectName: "shelf.dashboard.tab." + modelData[0]
                        width: tabWord.implicitWidth + 18; height: 32
                        color: on ? Qt.rgba(1, 211 / 255, 40 / 255, 0.10) : tabArea.containsMouse ? Qt.rgba(245 / 255, 245 / 255, 239 / 255, 0.05) : "transparent"
                        border.color: on ? panel.signal : "transparent"
                        Text { id: tabWord; anchors.centerIn: parent; textFormat: Text.StyledText; font.family: panel.uiFont; font.pixelSize: 14; color: tabButton.on || tabArea.containsMouse ? panel.paper : panel.fog
                               text: Lang.t(tabButton.modelData[1] + (tabButton.modelData[2] < 0 ? "" : "&nbsp;&nbsp;<font color='" + (tabButton.on ? "#FFD328" : "#848E88") + "'>" + tabButton.modelData[2] + "</font>")) }
                        MouseArea { id: tabArea; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tabButton.clicked() }
                    }
                }
            }
            Cap {
                id: shut
                objectName: "shelf.dashboard.close"
                anchors.right: parent.right; anchors.rightMargin: 14; y: Math.round(((chrome.oneLine ? 58 : 52) - height) / 2)
                text: Lang.t("Close"); font.pixelSize: 11
                color: closeArea.containsMouse ? panel.signal : panel.fog
                Text { anchors.left: parent.right; anchors.leftMargin: 6; anchors.verticalCenter: parent.verticalCenter; text: "×"; color: parent.color; font: parent.font }
                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    anchors.margins: -8
                    anchors.rightMargin: -22
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.closeRequested()
                }
            }
        }
        Rectangle { x: -24; y: bar.height; width: panel.width; height: 1; color: panel.dim }
        ShelfField {
            id: dashSearch
            objectName: "shelf.dashboard.search"
            visible: panel.tab !== "setup"
            y: bar.height + 17; width: parent.width
            pal: panel.screen
            radius: 0
            family: panel.labelFont
            placeholder: Lang.t(panel.tab === "logs" ? "Search the log (books, calls, errors)"
                                              : "Search books (title, author, state)")
            onTextChanged: panel.query = text
        }
    }

    Item {
        id: dashboardPage
        objectName: "shelf.dashboard.page"
        visible: panel.tab !== "logs"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: chrome.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 16
        anchors.bottomMargin: 18

        Flickable {
            id: listsFlick
            anchors.fill: parent
            clip: true
            contentWidth: width
            contentHeight: lists.height
            boundsBehavior: Flickable.StopAtBounds
            flickableDirection: Flickable.VerticalFlick

            Column {
                id: lists
                width: parent.width
                spacing: 22

                Column {
                    visible: !!panel.lib && panel.tab === "setup"
                    width: parent.width
                    ShelfCheck {
                        objectName: "shelf.dashboard.serbian"
                        pal: panel.screen
                        text: "Srpski"
                        checked: !!panel.lib && !!panel.lib.serbian
                        onToggled: panel.lib.setSerbian(!checked)
                    }
                    ShelfCheck {
                        objectName: "shelf.dashboard.privacy"
                        pal: panel.screen
                        text: Lang.t("Privacy")
                        checked: !!panel.lib && panel.lib.privacy
                        onToggled: panel.lib.setPrivacy(!checked)
                    }
                    Text {
                        objectName: "shelf.dashboard.privacyText"
                        width: parent.width
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        color: panel.grey
                        font.family: panel.titleFont
                        font.pixelSize: 14
                        text: Lang.t((panel.lib && panel.lib.privacy && panel.lib.mixnetOff
                               ? panel.lib.mixnetOffText + " Covers would come through it, so you see title cards instead. Private download does not work either."
                               : panel.lib && panel.lib.privacy
                               ? "Covers come in packs through the mixnet, so it is hard to tell that you asked. That takes a while: until then you see a title card."
                               : "Covers are fetched directly. Whoever sends you one can see your network address.")
                            + (panel.lib && panel.lib.mixnetOff ? "" : " To fetch a book through the mixnet, choose Private download.")
                            + " Book lists always come over Logos Messaging, never through the mixnet: the node that passes them on can see your network address.")
                    }
                }

                DropFolderPanel {
                    objectName: "shelf.dashboard.drop"
                    // (books that wait for a yes are asked about where the books are, too)
                    visible: !!panel.drop && (panel.tab === "setup" || panel.tab !== "others" && !panel.query && listing)
                    width: parent.width
                    drop: panel.drop
                    pal: panel.screen
                }

                Column {
                    visible: panel.tab === "dashboard" || panel.tab === "yours"
                    width: parent.width
                    spacing: 0

                    Item {
                        width: parent.width
                        height: 40
                        Cap { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; color: panel.signal
                              text: Lang.t("Your Shelf  ·  " + (panel.shownYours ? panel.shownYours.length : 0)) }
                        ShelfButton {
                            objectName: "shelf.dashboard.select"
                            anchors.right: parent.right
                            visible: !panel.selecting && !!panel.lib && !panel.lib.stopTotal
                                     && (panel.yours || []).some(function (r) { return r.canStop })
                            pal: panel.screen
                            compact: true
                            text: Lang.t("Select")
                            onClicked: panel.selecting = true
                        }
                    }

                    Text {
                        objectName: "shelf.dashboard.selectText"
                        visible: text.length > 0
                        width: parent.width
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        color: panel.asked ? panel.paper : panel.grey
                        font.pixelSize: 13
                        font.family: panel.uiFont
                        text: Lang.t(panel.lib && panel.lib.stopTotal
                              ? "Stopping " + Math.min(panel.lib.stopped + 1, panel.lib.stopTotal) + " of " + panel.lib.stopTotal + "…"
                              : panel.selecting ? panel.selectText() : "")
                    }
                    Flow {
                        visible: panel.selecting
                        width: parent.width
                        spacing: 8
                        ShelfButton {
                            objectName: "shelf.dashboard.selectAll"
                            readonly property var rows: panel.shownYours.filter(function (r) { return r.canStop })
                            readonly property bool all: rows.length > 0 && rows.every(function (r) { return !!panel.ticked[r.cid] })
                            visible: !panel.asked
                            pal: panel.screen
                            compact: true
                            text: Lang.t(all ? "Select none" : panel.query ? "Select these " + rows.length : "Select all " + rows.length)
                            onClicked: panel.tick(rows, !all)
                        }
                        ShelfButton {
                            objectName: "shelf.dashboard.stopSelected"
                            enabled: panel.tickedRows.length > 0
                            pal: panel.screen
                            compact: true
                            primary: panel.asked
                            text: Lang.t(panel.asked ? "Yes, stop sharing " + panel.tickedRows.length : "Stop sharing")
                            onClicked: {
                                if (!panel.tickedRows.length) return
                                if (!panel.asked) { panel.asked = true; return }
                                var works = panel.tickedRows.map(function (r) { return r.work })
                                panel.endSelect()
                                panel.lib.stopMany(works)
                            }
                        }
                        ShelfButton {
                            objectName: "shelf.dashboard.selectCancel"
                            pal: panel.screen
                            compact: true
                            text: Lang.t("Cancel")
                            onClicked: panel.endSelect()
                        }
                    }
                    ShelfButton {
                        objectName: "shelf.dashboard.stopCancel"
                        visible: !!panel.lib && panel.lib.stopsLeft.length > 0
                        pal: panel.screen
                        compact: true
                        text: Lang.t("Keep the other " + (panel.lib ? panel.lib.stopsLeft.length : 0))
                        onClicked: panel.lib.cancelStops()
                    }

                    Rows { objectName: "shelf.dashboard.yours"; rows: panel.shownYours }

                    Text {
                        visible: !(panel.shownYours && panel.shownYours.length)
                        width: parent.width
                        topPadding: 8
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        color: panel.grey
                        font.pixelSize: 13
                        font.family: panel.uiFont
                        text: Lang.t(panel.query && (panel.yours || []).length ? "None of your books match that." : "Nothing of yours yet. Use Add a book to share one.")
                    }
                }

                Column {
                    visible: panel.tab === "dashboard" || panel.tab === "others"
                    width: parent.width
                    spacing: 0

                    Item {
                        width: parent.width; height: 40
                        Cap { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 11; color: panel.signal
                              text: Lang.t("Parallel Shelf  ·  " + (panel.shownOthers ? panel.shownOthers.length : 0)) }
                    }

                    Rows { objectName: "shelf.dashboard.others"; rows: panel.shownOthers }

                    Text {
                        visible: !(panel.shownOthers && panel.shownOthers.length)
                        width: parent.width
                        topPadding: 8
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        color: panel.grey
                        font.pixelSize: 13
                        font.family: panel.uiFont
                        text: Lang.t(panel.query && (panel.others || []).length ? "No other reader's book matches that." : "No books from others yet.")
                    }
                }
            }
        }
    }

    Item {
        id: logsPage
        objectName: "shelf.dashboard.logsPage"
        visible: panel.tab === "logs"
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: chrome.bottom
        anchors.bottom: parent.bottom
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.topMargin: 16
        anchors.bottomMargin: 18

        Cap { id: logHead; text: Lang.t("Log") }
        Cap { anchors.right: copySyncLogBtn.left; anchors.rightMargin: 18; font.capitalization: Font.MixedCase
              text: Lang.t(syncLogList.count + (syncLogList.count === 1 ? " line" : " lines") + "  ·  click one for its details") }
        Cap {
            id: copySyncLogBtn
            objectName: "shelf.copySyncLog"
            z: 2
            anchors.right: parent.right
            anchors.top: parent.top
            color: copyArea.containsMouse ? panel.paper : panel.signal
            text: Lang.t("Copy")
            MouseArea {
                id: copyArea
                anchors.fill: parent
                anchors.margins: -8
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    syncLogCopy.text = panel.logCopyText || panel.logText
                    syncLogCopy.selectAll()
                    syncLogCopy.copy()
                    syncLogCopy.deselect()
                    panel.copyLogRequested()
                }
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: logHead.bottom
            anchors.bottom: parent.bottom
            anchors.topMargin: 10
            clip: true

            Rectangle { width: parent.width; height: 1; color: panel.dim }

            // Plain text when no rows are known (older builds).
            TextEdit {
                id: syncLogCopy
                visible: false
                text: ""
            }

            ListView {
                id: syncLogList
                objectName: "shelf.syncLog"
                anchors.fill: parent
                anchors.topMargin: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 0
                model: panel.filterRows(panel.logRows && panel.logRows.length
                    ? panel.logRows
                    : String(panel.logText || "").split("\n").filter(function (t) { return t.length > 0 })
                        .map(function (t, i) { return { id: -1 - i, text: t, details: "" } }), panel.query)
                onCountChanged: positionViewAtEnd()
                Component.onCompleted: positionViewAtEnd()

                delegate: Column {
                    id: logRow
                    required property var modelData
                    readonly property bool hasDetails: !!(modelData && modelData.details)
                    readonly property bool isOpen: hasDetails && !!panel.openLogRows[modelData.id]
                    // a line begins with its time: set apart in grey, as on the node's screen
                    readonly property string stamp: { var t = String(modelData.text || ""), i = t.indexOf("  "); return i > 0 && i <= 20 ? t.slice(0, i) : "" }
                    width: syncLogList.width
                    topPadding: 5
                    bottomPadding: 5
                    spacing: 6

                    Item {
                        width: parent.width
                        height: logLine.contentHeight

                        Text {
                            text: logRow.stamp.slice(-8)
                            color: panel.grey
                            font.pixelSize: 11
                            font.family: panel.labelFont
                        }
                        TextEdit {
                            id: logLine
                            x: logRow.stamp ? 76 : 0
                            width: parent.width - x - 20
                            readOnly: true
                            selectByMouse: true
                            wrapMode: TextEdit.Wrap
                            color: panel.paper
                            selectionColor: panel.signal
                            selectedTextColor: "#0B1412"
                            font.pixelSize: 11
                            font.family: panel.labelFont
                            text: logRow.stamp ? String(logRow.modelData.text).slice(logRow.stamp.length + 2) : String(logRow.modelData.text || "")
                            MouseArea {
                                anchors.fill: parent
                                enabled: logRow.hasDetails
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.IBeamCursor
                                onClicked: {
                                    var id = logRow.modelData.id
                                    var next = {}
                                    for (var k in panel.openLogRows) next[k] = panel.openLogRows[k]
                                    next[id] = !next[id]
                                    panel.openLogRows = next
                                }
                            }
                        }
                        Text {
                            visible: logRow.hasDetails
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            text: logRow.isOpen ? "–" : "+"
                            color: panel.signal
                            font.pixelSize: 11
                            font.family: panel.labelFont
                        }
                    }

                    TextEdit {
                        id: detailText
                        visible: logRow.isOpen
                        x: logRow.stamp ? 76 : 0
                        width: parent.width - x - 20
                        height: visible ? contentHeight : 0
                        readOnly: true
                        selectByMouse: true
                        wrapMode: TextEdit.Wrap
                        color: panel.grey
                        selectionColor: panel.signal
                        selectedTextColor: "#0B1412"
                        font.pixelSize: 10
                        font.family: panel.labelFont
                        text: visible ? String(logRow.modelData.details || "") : ""
                    }
                }
            }
        }
    }

    // A long list, made forty rows at a time when the view comes near them.
    component Rows: Column {
        id: pages
        property var rows: []
        width: lists.width
        Repeater {
            model: Math.ceil((pages.rows ? pages.rows.length : 0) / 40)
            delegate: Item {
                id: page
                required property int index
                readonly property var part: pages.rows ? pages.rows.slice(index * 40, index * 40 + 40) : []
                // (Reckoned: its own place is not known yet when it is made. No row is lower than 50.)
                readonly property bool near: pages.parent.y + pages.y + index * 2000 < listsFlick.contentY + 2 * listsFlick.height
                property bool made: false
                onNearChanged: if (near) made = true
                Component.onCompleted: if (near) made = true
                width: pages.width
                height: made ? held.height : part.length * 60
                Column {
                    id: held
                    width: parent.width
                    Repeater { model: page.made ? page.part : []; delegate: dashRow }
                }
            }
        }
    }

    Component {
        id: dashRow
        Item {
            width: lists.width
            height: rowBody.height + 20

            required property var modelData
            required property int index
            readonly property bool canStop: !!(modelData && modelData.canStop)
            readonly property bool hasWork: !!(modelData && modelData.work && modelData.work.cid)
            // Narrow: title and author get the full width, the buttons go
            // on their own line under them instead of squeezing the title
            // down to "Farewell…".
            readonly property bool stacked: width < 560
            readonly property bool canTick: panel.selecting && canStop
            readonly property bool booked: width >= 400          // (narrower still, the title has the book's place)

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 1
                color: panel.dim
            }
            // the book, in a cloth of the shelves' own; dim when it cannot be opened from here
            Rectangle {
                visible: booked; y: 9; width: 28; height: 40; opacity: hasWork ? 1 : 0.4
                color: panel.clothOf(modelData)
                Rectangle { width: 4; height: parent.height; color: Qt.rgba(10 / 255, 18 / 255, 16 / 255, 0.35) }
                Rectangle { x: 8; y: 4; width: parent.width - 12; height: parent.height - 8; color: "transparent"; border.color: "#A18863"; opacity: 0.8 }
                Rectangle { x: 12; y: 11; width: 10; height: 2; color: panel.paper; opacity: 0.8 }
                Rectangle { x: 12; y: 16; width: 7; height: 2; color: panel.paper; opacity: 0.8 }
            }

            Item {
                id: rowBody
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: booked ? 44 : 0
                anchors.topMargin: 10
                height: panel.selecting ? Math.max(rowTexts.height, 38)
                      : stacked ? rowTexts.height + 8 + rowActions.height
                                : Math.max(rowTexts.height, rowActions.height, 38)

                ShelfCheck {
                    objectName: "shelf.dashboard.tick"
                    visible: canTick
                    y: rowTexts.y + (rowTexts.height - height) / 2
                    pal: panel.screen
                    checked: !!modelData && !!panel.ticked[modelData.cid]
                    onToggled: panel.tick([modelData], !checked)
                }

                Column {
                    id: rowTexts
                    objectName: "shelf.dashboard.rowTexts"
                    // Plain geometry, no anchors: anchors switched at runtime
                    // left stale positions when the window crossed 560 px
                    // (the same trap Main.qml notes for its bookcases).
                    x: canTick ? 32 : 0
                    width: (stacked ? parent.width : Math.max(0, parent.width - rowActions.width - 14)) - x
                    y: stacked ? 0 : (parent.height - height) / 2
                    spacing: 3

                    Item {
                        width: parent.width
                        height: Math.max(rowTitle.implicitHeight, keptMark.height)

                        Text {
                            id: rowTitle
                            anchors.left: parent.left
                            anchors.right: keptMark.visible ? keptMark.left : parent.right
                            anchors.rightMargin: keptMark.visible ? 8 : 0
                            anchors.verticalCenter: parent.verticalCenter
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            color: panel.paper
                            font.pixelSize: 17
                            font.family: panel.titleFont
                            text: modelData && modelData.title ? String(modelData.title) : ""
                        }

                        Rectangle {
                            id: keptMark
                            objectName: "shelf.dashboard.keptMark"
                            visible: !!(modelData && modelData.kept)
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            width: keptMarkText.implicitWidth + 10
                            height: keptMarkText.implicitHeight + 4
                            color: "transparent"
                            border.width: 1
                            border.color: panel.signal

                            Cap {
                                id: keptMarkText
                                objectName: "shelf.dashboard.keptMarkText"
                                anchors.centerIn: parent
                                text: Lang.t("kept")
                                color: panel.signal
                                font.pixelSize: 9
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        color: panel.fog
                        font.pixelSize: 11
                        font.family: panel.labelFont
                        text: Lang.t((() => {
                            var author = modelData && modelData.author ? String(modelData.author) : ""
                            var state = modelData && modelData.state ? String(modelData.state) : ""
                            if (author && state)
                                return author + "  ·  " + state
                            return author || state
                        })())
                    }
                }

                Row {
                    id: rowActions
                    visible: !panel.selecting && !(panel.lib && panel.lib.stopTotal)
                    x: stacked ? 0 : parent.width - width
                    y: stacked ? rowTexts.height + 8 : (parent.height - height) / 2
                    spacing: 8

                    ShelfButton {
                        objectName: "shelf.dashboard.open"
                        pal: panel.screen
                        compact: true
                        radius: 0
                        family: panel.labelFont
                        caps: true
                        visible: hasWork
                        text: Lang.t("Open")
                        onClicked: {
                            if (modelData && modelData.work)
                                panel.openRequested(modelData.work)
                        }
                    }

                    ShelfButton {
                        objectName: "shelf.dashboard.download"
                        pal: panel.screen
                        compact: true
                        radius: 0
                        family: panel.labelFont
                        caps: true
                        visible: hasWork
                        text: Lang.t("Download")
                        onClicked: {
                            if (modelData && modelData.work)
                                panel.downloadRequested(modelData.work)
                        }
                    }

                    ShelfButton {
                        objectName: "shelf.dashboard.stop"
                        pal: panel.screen
                        compact: true
                        radius: 0
                        family: panel.labelFont
                        caps: true
                        visible: canStop
                        text: Lang.t(modelData.state === "not shared" ? "Take off" : "Stop sharing")
                        onClicked: {
                            if (modelData && modelData.work)
                                panel.stopRequested(modelData.work)
                        }
                    }
                }
            }
        }
    }
}
