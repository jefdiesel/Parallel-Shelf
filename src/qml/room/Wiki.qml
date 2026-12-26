import QtQuick
import ".."
import "../catalog.js" as Catalog

// The desk's middle computer, up close: Parallel Wiki (parallelwiki.org), whole and live. It is laid out as the
// site is, its menu along the top and its page under it, and wears the room's own colours, type and buttons. The main page, the contents, the Atlas, what has changed, a search, and
// every page they lead to. While it is open it asks once a minute what was edited; the page before you is fetched again
// when it is among that.
//
// It stands by itself: `room` gives it the colours and the type, `lib` the pages (lib.wikiRead), and `closed` says it
// is to be put away.
Rectangle {
    id: wiki
    objectName: "wiki"
    property var room: null
    property var lib: null
    property bool shown: false
    signal closed()

    readonly property bool wide: parent && parent.width >= 936
    readonly property bool low: height < 560
// the room's colours, by what they do here
    readonly property color ground: room.ink
    readonly property color text: room.paper
    readonly property color soft: room.fog                       // running words of less weight
    readonly property color quiet: room.grey                     // data, and what stands beside a name
    readonly property color accent: room.signal                  // what you can act on, and where you are
    readonly property color rule: Qt.rgba(245 / 255, 245 / 255, 239 / 255, 0.14)
    readonly property color wash: Qt.rgba(245 / 255, 245 / 255, 239 / 255, 0.07)

    // --- what is on the screen
    property var page: null                 // { path, title, by, updated, minutes, article, blocks }
    property string at: ""                  // the path asked for last: page.path when it has come
    property var trail: []                  // the way here: [path, first line on the screen]
    property bool busy: false
    property string error: ""
    property string out: ""                 // an address that leads out of the wiki: shown, to be copied, never opened
    property int asked: 0
    readonly property var kept: new Map()   // pages read since the room opened: they are there at once, and then brought up to date
readonly property var tabs: [["/resources", "Contents", "contents"], ["/atlas?view=list&sort=country", "Atlas", "atlas"], ["/wiki/projects", "Projects", "projects"], ["/recent", "Changes", "clock"]]
    // The type is the Logos one, in the roles the site gives it: the title and the headings in the display face (Rhymes
    // Display where this machine has it, it is licensed and does not come with the app; else the Field Guide's fallback,
    // Times New Roman), running text and names in Public Sans, labels, heads of columns, code and buttons in Fira Code.
    readonly property string display: room.serif
    // the site's signs (Phosphor icons, MIT: Phosphor-MIT.txt), each in a square of 256; and its mark, the Logos lambda
    readonly property var signs: ({ contents: "M232,48H160a40,40,0,0,0-32,16A40,40,0,0,0,96,48H24a8,8,0,0,0-8,8V200a8,8,0,0,0,8,8H96a24,24,0,0,1,24,24,8,8,0,0,0,16,0,24,24,0,0,1,24-24h72a8,8,0,0,0,8-8V56A8,8,0,0,0,232,48ZM96,192H32V64H96a24,24,0,0,1,24,24V200A39.81,39.81,0,0,0,96,192Zm128,0H160a39.81,39.81,0,0,0-24,8V88a24,24,0,0,1,24-24h64ZM160,88h40a8,8,0,0,1,0,16H160a8,8,0,0,1,0-16Zm48,40a8,8,0,0,1-8,8H160a8,8,0,0,1,0-16h40A8,8,0,0,1,208,128Zm0,32a8,8,0,0,1-8,8H160a8,8,0,0,1,0-16h40A8,8,0,0,1,208,160Z",
                                    atlas: "M228.92,49.69a8,8,0,0,0-6.86-1.45L160.93,63.52,99.58,32.84a8,8,0,0,0-5.52-.6l-64,16A8,8,0,0,0,24,56V200a8,8,0,0,0,9.94,7.76l61.13-15.28,61.35,30.68A8.15,8.15,0,0,0,160,224a8,8,0,0,0,1.94-.24l64-16A8,8,0,0,0,232,200V56A8,8,0,0,0,228.92,49.69ZM104,52.94l48,24V203.06l-48-24ZM40,62.25l48-12v127.5l-48,12Zm176,131.5-48,12V78.25l48-12Z",
                                    projects: "M251.34,112,183.88,44.08a96.1,96.1,0,0,0-135.77,0l-.09.09L34.25,58.4A8,8,0,0,0,45.74,69.53L59.47,55.35a79.92,79.92,0,0,1,18.71-13.9L124.68,88l-96,96a16,16,0,0,0,0,22.63l20.69,20.69a16,16,0,0,0,22.63,0l96-96,14.34,14.34h0L200,163.3a16,16,0,0,0,22.63,0l28.69-28.69A16,16,0,0,0,251.34,112ZM60.68,216,40,195.31l68-68L128.68,148ZM162.34,114.32,140,136.67,119.31,116l22.35-22.35a8,8,0,0,0,0-11.32L94.32,35a80,80,0,0,1,78.23,20.41l44.22,44.51L188,128.66l-14.34-14.34A8,8,0,0,0,162.34,114.32Zm49,37.66-12-12L228,111.25l12,12Z",
                                    search: "M232.49,215.51,185,168a92.12,92.12,0,1,0-17,17l47.53,47.54a12,12,0,0,0,17-17ZM44,112a68,68,0,1,1,68,68A68.07,68.07,0,0,1,44,112Z",
                                    doc: "M213.66,82.34l-56-56A8,8,0,0,0,152,24H56A16,16,0,0,0,40,40V216a16,16,0,0,0,16,16H200a16,16,0,0,0,16-16V88A8,8,0,0,0,213.66,82.34ZM160,51.31,188.69,80H160ZM200,216H56V40h88V88a8,8,0,0,0,8,8h48V216Zm-32-80a8,8,0,0,1-8,8H96a8,8,0,0,1,0-16h64A8,8,0,0,1,168,136Zm0,32a8,8,0,0,1-8,8H96a8,8,0,0,1,0-16h64A8,8,0,0,1,168,168Z",
                                    clock: "M136,80v43.47l36.12,21.67a8,8,0,0,1-8.24,13.72l-40-24A8,8,0,0,1,120,128V80a8,8,0,0,1,16,0Zm-8-48A95.44,95.44,0,0,0,60.08,60.15C52.81,67.51,46.35,74.59,40,82V64a8,8,0,0,0-16,0v40a8,8,0,0,0,8,8H72a8,8,0,0,0,0-16H49c7.15-8.42,14.27-16.35,22.39-24.57a80,80,0,1,1,1.66,114.75,8,8,0,1,0-11,11.64A96,96,0,1,0,128,32Z" })
    readonly property string lambda: "M69.11,106.88c-2.98,0-5.54-.7-7.68-2.11-2.15-1.41-3.77-3.62-4.88-6.64-.69-2.04-1.18-4.53-1.45-7.49-.28-2.95-.45-6.05-.52-9.28-.07-3.3-.14-6.5-.21-9.6,0-.84-.21-1.27-.62-1.27-.34,0-.69.28-1.04.84-1.31,2.46-2.87,5.27-4.67,8.44-1.73,3.16-3.46,6.33-5.19,9.49-1.73,3.16-3.29,6.01-4.67,8.54-1.31,2.46-2.25,4.25-2.8,5.38-.69,1.55-1.8,2.53-3.32,2.95-1.45.49-3.29.6-5.5.31-2.22-.28-3.77-1.16-4.67-2.64-.97-1.55-.8-3.16.52-4.85.9-1.13,2.18-2.81,3.84-5.06,1.66-2.32,3.53-4.92,5.6-7.8,2.08-2.95,4.19-5.97,6.33-9.07,2.22-3.16,4.29-6.19,6.23-9.07,1.94-2.95,3.56-5.52,4.88-7.7,1.39-2.25,2.28-3.9,2.7-4.96.42-.98.86-2.07,1.35-3.27.48-1.19.73-2.42.73-3.69,0-4.64-.45-8.12-1.35-10.44-.83-2.39-1.97-3.97-3.43-4.75-1.39-.84-2.91-1.27-4.57-1.27-1.25,0-2.59.25-4.05.74-1.39.49-2.28.95-2.7,1.37-.76.77-1.49.91-2.18.42-.69-.49-.9-1.3-.62-2.42.76-2.6,2.15-4.92,4.15-6.96,2.02-2.11,4.82-3.16,8.42-3.16,3.81,0,6.82,1.09,9.03,3.27,2.22,2.18,3.81,5.66,4.78,10.44.97,4.78,1.45,11.11,1.45,18.98,0,9.28.14,16.7.42,22.25.28,5.55.73,9.74,1.35,12.55.62,2.74,1.49,4.57,2.59,5.49,1.18.91,2.63,1.37,4.36,1.37s3.22-.35,4.67-1.05c1.52-.7,2.84-1.62,3.95-2.74.48-.56,1.04-.77,1.66-.63.62.14,1.11.53,1.45,1.16.42.56.42,1.3,0,2.22-1.45,3.24-3.39,6.01-5.81,8.33-2.35,2.25-5.19,3.38-8.51,3.38h0Z"

    // --- live: what was edited
    property var changes: []                // the rows of "Recent changes", newest first
    property var news: []                   // and those that came while you were here
    property bool heard: false              // it has answered at least once
    property int misses: 0                  // how often it did not answer, one after another
    property bool older: false              // the last answer was the core's: it does not know how to read the wiki
    property string checked: ""             // when it last did
    property bool freshPage: false          // the page before you was edited just now, and is the new one
    readonly property int beat: 60000 * Math.min(10, Math.pow(2, misses))

    function go(path, back) {
        path = Catalog.wikiPath(path)
        if (!path) return
        if (!back && page && at !== path) trail = trail.concat([[at, Math.max(0, list.indexAt(4, list.contentY + 4))]]).slice(-60)
        at = path; out = ""; error = ""; freshPage = false
        const had = kept.get(path)
        if (had) show(had, back ? back[1] : 0)
        fetch(path, back ? back[1] : 0, false)
    }
    function back() { if (!trail.length) return; const t = trail[trail.length - 1]; trail = trail.slice(0, -1); go(t[0], t) }
    function search(words) { if (/\S/.test(words)) go(Catalog.wikiSearchPath(words)) }
    function show(p, line) {
        list.atTop = !(line > 0); if (list.atTop) settled.restart()
        page = p
        if (line > 0) Qt.callLater(function () { list.positionViewAtIndex(Math.min(line, list.count - 1), ListView.Beginning) }); else list.positionViewAtBeginning()
    }
    // (quiet: brought up to date where it stands, and nothing said if it cannot be)
    function fetch(path, line, quiet) {
        if (!lib || typeof lib.wikiRead !== "function") { if (!quiet) error = "The room is running on its own. Inside Parallel Shelf this opens Parallel Wiki."; return }
        const mine = ++asked
        if (!quiet) busy = true
        lib.wikiRead(path, function (res) {
            if (mine === wiki.asked) wiki.busy = false
            if (!res.ok) { if (mine === wiki.asked && !quiet) wiki.error = res.error; return }
            wiki.keep(path, res.page)
            if (path === "/recent") wiki.hear(res.page)
            if (path !== wiki.at) return
            const same = wiki.page && wiki.page.path === res.page.path && JSON.stringify(wiki.page) === JSON.stringify(res.page)
            if (same) return
            const stays = wiki.page && wiki.page.path === res.page.path
            wiki.show(res.page, stays ? Math.max(0, list.indexAt(4, list.contentY + 4)) : line)
            if (quiet && stays && res.page.article) wiki.freshPage = true
        })
    }
    function keep(path, p) { kept.delete(path); kept.set(path, p); if (kept.size > 40) kept.delete(kept.keys().next().value) }
    // the list of edits has come: what of it is new, and does it touch what you are looking at?
    function hear(p) {
        const rows = p.blocks.filter((b) => b.t === "row")
        const fresh = heard ? Catalog.wikiNews(changes, rows) : []
        changes = rows; heard = true; misses = 0; older = false; checked = Qt.formatTime(new Date(), "HH:mm")
        if (!fresh.length) return
        news = fresh.concat(news).slice(0, 60)
        for (const r of fresh) kept.delete(r.p)
        if (at !== "/recent" && page && (!page.article || fresh.some((r) => r.p === at))) fetch(at, 0, true)
    }
    function listen() {
        if (!lib || typeof lib.wikiRead !== "function") return
        lib.wikiRead("/recent", function (res) {
            if (!res.ok) { wiki.misses++; wiki.older = !!res.older; return }
            wiki.keep("/recent", res.page); wiki.hear(res.page)
            if (wiki.at === "/recent" && JSON.stringify(wiki.page) !== JSON.stringify(res.page)) wiki.show(res.page, Math.max(0, list.indexAt(4, list.contentY + 4)))
        })
    }
    Timer { objectName: "wiki.beat"; interval: wiki.beat; repeat: true; running: wiki.shown && wiki.room.inFront && Qt.application.state === Qt.ApplicationActive; onTriggered: wiki.listen() }
    onShownChanged: {
        if (!shown) return
        if (!page) go("/"); else fetch(at, 0, true)
        if (at !== "/recent") listen()
        Qt.callLater(function () { field.forceActiveFocus() })
    }
    function isNew(row) { for (const n of news) if (n.p === row.p && n.w === row.w && n.x === row.x) return true; return false }
    function plainly(s) { return String(s || "").replace(/&/g, "&amp;").replace(/</g, "&lt;") }        // words of a page, to stand among marks of our own
    // a link in the words: a page here is opened, any other address is only shown
    function follow(link) { if (link.charAt(0) === "/") go(link); else out = link }

    // --- the case: black, lit from above
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -6
    width: parent ? Math.min(wide ? 1100 : 760, parent.width - 36) : 760; height: parent ? Math.min(740, parent.height - 100) : 560
    radius: 26; border.color: room.moss
    gradient: Gradient { GradientStop { position: 0; color: Qt.tint(wiki.room.night, wiki.room.thin(wiki.room.fog, 0.30)) } GradientStop { position: 0.08; color: Qt.tint(wiki.room.night, wiki.room.thin(wiki.room.fog, 0.10)) } GradientStop { position: 1; color: wiki.room.night } }
    visible: shown || opacity > 0.01
    opacity: shown ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } }
    transform: Translate { y: wiki.shown ? 0 : 12; Behavior on y { NumberAnimation { duration: 380; easing.type: Easing.OutCubic } } }
    MouseArea { anchors.fill: parent; onWheel: (w) => { w.accepted = true } }
    Rectangle { x: 28; y: parent.height - 13; width: 46; height: 4; radius: 2; color: wiki.room.slate }
    Rectangle { x: parent.width - 44; y: parent.height - 14; width: 6; height: 6; radius: 3; color: wiki.misses ? wiki.room.grey : wiki.room.signal }      // its lamp: the wiki answers

    component Mono: Text { textFormat: Text.PlainText; font.family: wiki.room.mono; font.pixelSize: 11; font.weight: wiki.room.labelWeight; color: wiki.quiet }
    component Sans: Text { textFormat: Text.PlainText; font.family: wiki.room.sans; font.pixelSize: 14; color: wiki.text }
    component Sign: Canvas {                                      // one of the signs, or the mark
        id: sign
        property string of: ""
        property color tone: wiki.soft
        property bool mark: false
        width: 16; height: 16
        onToneChanged: requestPaint()
        onAvailableChanged: if (available) requestPaint()
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d"); ctx.reset()
            const k = mark ? height / 85 : width / 256
            ctx.scale(k, k); if (mark) ctx.translate(-21.3, -21.9)
            ctx.path = mark ? wiki.lambda : wiki.signs[of]; ctx.fillStyle = tone; ctx.fill()
        }
    }
    component Words: Text {                                       // running text of a page, with its links
        id: words
        textFormat: Text.StyledText; wrapMode: Text.Wrap; font.family: wiki.room.sans; font.pixelSize: 16; lineHeight: 1.5; lineHeightMode: Text.ProportionalHeight; color: wiki.text; linkColor: wiki.accent
        onLinkActivated: (link) => wiki.follow(link)
        HoverHandler { enabled: words.hoveredLink !== ""; cursorShape: Qt.PointingHandCursor }
    }

    Rectangle {
        id: glass
        anchors.fill: parent; anchors.margins: 16; anchors.bottomMargin: 22
        radius: 14; color: wiki.ground; border.color: wiki.room.slate
        readonly property real side: wiki.wide ? 34 : 20

        // --- the bar along the top: the live feed. The last edit, how many came while you were here, and when it was asked
        Rectangle {
            id: feed
            x: 1; y: 1; width: parent.width - 2; height: 32; radius: 13; color: wiki.room.night
            Rectangle { y: parent.height / 2; width: parent.width; height: parent.height / 2; color: wiki.room.night }
            Rectangle { id: pulse; x: glass.side; y: 13; width: 7; height: 7; radius: 4; color: wiki.misses || !wiki.heard ? wiki.room.grey : wiki.room.signal
                        SequentialAnimation on opacity { running: wiki.shown && wiki.room.inFront && wiki.heard && !wiki.misses; loops: Animation.Infinite; alwaysRunToEnd: true
                            NumberAnimation { to: 0.35; duration: 260 } NumberAnimation { to: 1; duration: 260 } PauseAnimation { duration: 5000 } } }
            Mono { id: liveWord; objectName: "wiki.live"; x: pulse.x + 15; anchors.verticalCenter: parent.verticalCenter; color: wiki.soft; text: Lang.t(wiki.misses ? (wiki.older ? "Needs a newer Parallel Shelf Core" : "Site not reached · trying again") : wiki.heard ? "Live · " + wiki.checked : "Connecting") }
            Item {
                id: latest
                objectName: "wiki.change.0"
                readonly property var it: wiki.changes.length ? wiki.changes[0] : null
                visible: !!it; anchors.horizontalCenter: parent.horizontalCenter; height: parent.height
                width: Math.min(latestWord.implicitWidth, parent.width - 2 * (liveWord.x + liveWord.width + 20))
                Sans { id: latestWord; objectName: "wiki.last"; anchors.verticalCenter: parent.verticalCenter; width: parent.width; elide: Text.ElideRight; font.pixelSize: 13; color: latestOver.hovered ? wiki.room.signal : wiki.text; textFormat: Text.StyledText
                       text: !latest.it ? "" : (wiki.isNew(latest.it) ? "<b>Edited just now:</b> " : "<b>Last edit:</b> ") + "<u>" + wiki.plainly(latest.it.s) + "</u> " + wiki.plainly(latest.it.sec) + ", " + wiki.plainly(latest.it.w) }
                HoverHandler { id: latestOver; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: wiki.go(latest.it.p) }
            }
        }

        // --- the site's header
        Item {
            id: header
            y: feed.height; x: glass.side; width: parent.width - 2 * x; height: wiki.low ? 48 : 58
            Item {
                id: backTo
                objectName: "wiki.back"
                readonly property bool usable: wiki.trail.length > 0
                x: -8; width: 26; height: parent.height; opacity: usable ? 1 : 0.3
                Sans { anchors.centerIn: parent; anchors.verticalCenterOffset: -1; font.pixelSize: 18; text: "←"; color: backOver.hovered && backTo.usable ? wiki.accent : wiki.soft }
                HoverHandler { id: backOver; cursorShape: backTo.usable ? Qt.PointingHandCursor : Qt.ArrowCursor }
                TapHandler { onTapped: wiki.back() }
            }
            Item {
                id: home
                objectName: "wiki.home"
                x: 26; width: homeWord.x + homeWord.width; height: parent.height
                Sign { mark: true; width: 14; height: 19; anchors.verticalCenter: parent.verticalCenter; tone: wiki.room.grey }
                Text { id: homeWord; textFormat: Text.PlainText; x: 19; anchors.verticalCenter: parent.verticalCenter; text: "Parallel Wiki"; font.family: wiki.display; font.pixelSize: 21; font.letterSpacing: -0.4; color: homeOver.hovered ? wiki.accent : wiki.text }
                HoverHandler { id: homeOver; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: wiki.go("/") }
            }
            Row {
                id: menu
                x: home.x + home.width + (wiki.wide ? 22 : 12); height: parent.height; spacing: wiki.wide ? 4 : 0
                Repeater {
                    model: wiki.tabs
                    Rectangle {
                        id: tab
                        required property var modelData
                        required property int index
                        readonly property bool on: wiki.at === modelData[0]
                        readonly property int fresh: modelData[0] === "/recent" ? wiki.news.length : 0
                        objectName: "wiki.tab." + index
                        anchors.verticalCenter: parent.verticalCenter
                        width: tabSign.x + 16 + (wiki.wide ? 6 + tabWord.implicitWidth : 0) + (tab.fresh ? tabN.width + 5 : 0) + 9; height: 32; color: on ? wiki.room.thin(wiki.accent, 0.10) : tabOver.hovered ? wiki.wash : "transparent"; border.color: on ? wiki.accent : "transparent"
                        Sign { id: tabSign; x: 9; anchors.verticalCenter: parent.verticalCenter; of: tab.modelData[2]; tone: tab.on ? wiki.accent : tabOver.hovered ? wiki.text : wiki.soft }
                        Sans { id: tabWord; visible: wiki.wide; x: tabSign.x + 22; anchors.verticalCenter: parent.verticalCenter; text: Lang.t(tab.modelData[1]); color: tab.on || tabOver.hovered ? wiki.text : wiki.soft }
                        Rectangle { id: tabN; visible: tab.fresh > 0; anchors.right: parent.right; anchors.rightMargin: 7; anchors.verticalCenter: parent.verticalCenter; width: tabNo.implicitWidth + 9; height: 16; radius: 8; color: wiki.room.signal; Mono { id: tabNo; anchors.centerIn: parent; font.pixelSize: 10; color: wiki.ground; text: String(tab.fresh) } }
                        HoverHandler { id: tabOver; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: wiki.go(tab.modelData[0]) }
                    }
                }
            }
            Rectangle {
                x: menu.x + menu.width + 14; anchors.verticalCenter: parent.verticalCenter; width: find.x - 8 - x; height: 34; color: "transparent"; border.color: field.activeFocus ? wiki.text : wiki.room.outline
                Sign { x: 11; anchors.verticalCenter: parent.verticalCenter; of: "search" }
                TextInput {
                    id: field
                    objectName: "wiki.field"
                    anchors.fill: parent; anchors.leftMargin: 35; anchors.rightMargin: 10; verticalAlignment: TextInput.AlignVCenter; clip: true; maximumLength: 80; selectByMouse: true
                    font.family: wiki.room.sans; font.pixelSize: 14; color: wiki.text; selectionColor: wiki.room.moss
                    onAccepted: wiki.search(text)
                    Keys.onEscapePressed: { focus = false; wiki.closed() }
                    Keys.onDownPressed: { list.atTop = false; list.flick(0, -900) }
                    Keys.onUpPressed: list.flick(0, 900)
                    Sans { anchors.verticalCenter: parent.verticalCenter; visible: !field.text; width: parent.width; elide: Text.ElideRight; text: Lang.t("Search the wiki"); color: wiki.quiet }
                }
            }
            Rectangle {
                id: find
                objectName: "wiki.search"
                anchors.right: shut.left; anchors.rightMargin: 8; anchors.verticalCenter: parent.verticalCenter; width: findWord.implicitWidth + 24; height: 34; radius: 12; color: findOver.hovered ? Qt.tint(wiki.accent, wiki.room.thin(wiki.room.paper, 0.42)) : wiki.accent
                Mono { id: findWord; anchors.centerIn: parent; font.pixelSize: 12; color: wiki.ground; text: Lang.t("SEARCH") }
                HoverHandler { id: findOver; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: wiki.search(field.text) }
            }
            Rectangle {
                id: shut
                objectName: "wiki.close"
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; width: shutWord.implicitWidth + 22; height: 34; color: "transparent"
                Mono { id: shutWord; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: shutOver.hovered ? wiki.accent : wiki.soft; text: Lang.t("CLOSE  ×") }
                HoverHandler { id: shutOver; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: wiki.closed() }
            }
        }
        Rectangle { id: headerLine; y: header.y + header.height; width: parent.width; height: 1; color: wiki.rule }

        // --- the page
        ListView {
            id: list
            objectName: "wiki.list"
            x: glass.side; y: headerLine.y + 1; width: parent.width - x - 6; height: foot.y - y
            clip: true; boundsBehavior: Flickable.StopAtBounds; cacheBuffer: 600; interactive: contentHeight > height
            property bool atTop: true                              // a page just opened stands at its very top, also when what is over its name comes a moment later
            onOriginYChanged: if (atTop) positionViewAtBeginning()
            onContentHeightChanged: if (atTop) positionViewAtBeginning()
            onMovementStarted: atTop = false
            onAtTopChanged: if (atTop) settled.restart()
            Timer { id: settled; interval: 300; onTriggered: list.atTop = false }
            opacity: wiki.busy && wiki.page && wiki.page.path !== wiki.at ? 0.45 : 1
            model: wiki.page ? wiki.page.blocks.length : 0
            readonly property real inner: glass.width - 2 * glass.side
            header: Column {
                width: list.inner
                Item { width: 1; height: wiki.low ? 16 : 30 }
                Row {                                              // the way to the page
                    visible: !!wiki.page && !!wiki.page.crumbs && wiki.page.crumbs.length > 0; spacing: 8; bottomPadding: 6
                    Repeater {
                        model: wiki.page && wiki.page.crumbs ? wiki.page.crumbs : []
                        Row {
                            id: crumb
                            required property var modelData
                            required property int index
                            spacing: 8
                            Sans { visible: crumb.index > 0; text: "›"; color: wiki.quiet }
                            Sans { text: crumb.modelData[0]; color: crumbOver.hovered ? wiki.text : wiki.quiet; font.underline: crumbOver.hovered
                                   HoverHandler { id: crumbOver; cursorShape: Qt.PointingHandCursor }
                                   TapHandler { onTapped: wiki.go(crumb.modelData[1]) } }
                        }
                    }
                }
                Text { textFormat: Text.PlainText; objectName: "wiki.title"; width: parent.width; wrapMode: Text.Wrap; font.family: wiki.display; color: wiki.text; lineHeight: 0.98
                       readonly property bool main: !!wiki.page && wiki.page.path === "/"
                       font.pixelSize: wiki.low ? (main ? 46 : 38) : main ? 72 : 54; font.letterSpacing: wiki.low ? -1.3 : -2; text: wiki.page ? wiki.page.title : "" }
                Row {                                              // when, by whom, how long
                    visible: !!wiki.page && wiki.page.article && (wiki.page.updated !== "" || wiki.freshPage); spacing: 10; topPadding: 14
                    Rectangle { visible: !!wiki.page && wiki.page.by !== ""; width: 24; height: 24; radius: 12; color: wiki.room.steel; anchors.verticalCenter: said.verticalCenter; Sans { anchors.centerIn: parent; font.pixelSize: 10; color: wiki.text; text: wiki.page && wiki.page.by ? wiki.page.by.charAt(0).toUpperCase() : "" } }
                    Sans { id: said; objectName: "wiki.say"; height: 24; verticalAlignment: Text.AlignVCenter; color: wiki.soft
                           text: !wiki.page ? "" : (wiki.freshPage ? "Edited just now: this is the new page" : "Updated " + wiki.page.updated) + (wiki.page.by ? " by " + wiki.page.by : "") + (wiki.page.minutes ? "   |   " + wiki.page.minutes + " min read" : "") }
                }
                Item { width: 1; height: wiki.low ? 12 : 20 }
            }
            delegate: Item {
                id: line
                required property int index
                readonly property var b: wiki.page && index < wiki.page.blocks.length ? wiki.page.blocks[index] : ({ t: "" })
                readonly property bool lead: b.t === "p" && index === 0 && !!wiki.page && !wiki.page.article           // (what stands under the name of a list)
                readonly property bool last: !wiki.page || index + 1 >= wiki.page.blocks.length || !wiki.page.blocks[index + 1].k
                readonly property alias item: made.item
                readonly property color ink: wiki.text
                readonly property real inset: b.k ? 24 : 0
                objectName: "wiki.line." + index
                width: list.inner; height: made.height + (b.k && last ? 40 : 0)
                // what stands aside on the main page: on a panel of its own
                Rectangle { visible: !!line.b.k; width: parent.width; height: parent.height - (line.last ? 22 : 0); color: wiki.wash; Rectangle { width: 2; height: parent.height; color: wiki.accent } }
                Loader { id: made; x: line.inset; width: parent.width - 2 * line.inset
                         readonly property var line: parent
                         sourceComponent: ({ h: asHead, p: asWords, li: asWords, code: asCode, cells: asCells, row: line.b.kind === "edit" ? asEdit : line.b.kind === "place" ? asPlace : asRow, topics: asTopics, facts: asFacts })[line.b.t] || null }
            }
            footer: Item { width: 1; height: 30 }
            Rectangle { parent: list; visible: list.interactive; x: list.width - 4; width: 4; radius: 2; color: wiki.room.grey; opacity: 0.7; y: list.height * list.visibleArea.yPosition; height: Math.max(24, list.height * list.visibleArea.heightRatio) }
        }
        Sans { objectName: "wiki.error"; visible: wiki.error !== ""; x: glass.side + 10; y: list.y + (wiki.page ? list.height / 2 : 30); width: list.inner - 20; wrapMode: Text.Wrap; font.pixelSize: 16; text: wiki.error
               Rectangle { z: -1; visible: !!wiki.page; anchors.fill: parent; anchors.margins: -14; color: wiki.ground; border.color: wiki.room.outline } }

        // --- whose words these are, and the address to copy: the page's own, or of a link that leads out of the wiki
        Item {
            id: foot
            x: glass.side; y: parent.height - height; width: parent.width - 2 * x; height: 30
            Rectangle { x: -glass.side; width: glass.width; height: 1; color: wiki.rule }
            TextInput { id: address; objectName: "wiki.address"; anchors.verticalCenter: parent.verticalCenter; width: Math.min(contentWidth + 2, parent.width - rights.implicitWidth - 20); readOnly: true; selectByMouse: true; clip: true; font.family: wiki.room.mono; font.pixelSize: 11; color: wiki.out ? wiki.accent : wiki.soft; selectionColor: wiki.room.moss
                        text: wiki.out || "https://parallelwiki.org" + (wiki.at === "/" ? "" : wiki.at); onTextChanged: cursorPosition = 0; onActiveFocusChanged: if (activeFocus) selectAll() }
            Mono { id: rights; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                   text: wiki.busy ? "Fetching…" : wiki.out ? "Leads out of the wiki: copy it to a browser" : foot.width >= 990 ? "Written and reviewed by its movement · text CC BY-SA 4.0 · the site sees your network address and what you ask it for"
                       : foot.width >= 700 ? "text CC BY-SA 4.0 · the site sees your network address and what you ask it for"
                       : "CC BY-SA 4.0 · the site sees your network address" }       // (the address beside it keeps its room: the note gives way first, and what the site sees is the last of it to go)
        }
    }

    // --- a line of the page, by its kind. `parent.line` is the line it is made for, `line.b` the block
    Component { id: asHead
        Item {
            readonly property var line: parent.line
            readonly property bool big: line.b.n < 3
            implicitHeight: headText.y + headText.height + (big ? 12 : 8)
            Rectangle { visible: parent.big && !line.b.k; y: 14; width: parent.width; height: 1; color: wiki.rule }
            Text { id: headText; textFormat: Text.StyledText; y: line.b.k ? 20 : parent.big ? 32 : 18; width: parent.width; wrapMode: Text.Wrap; font.family: parent.big ? wiki.display : wiki.room.sans; font.pixelSize: line.b.k ? 24 : parent.big ? (wiki.low ? 28 : 34) : line.b.n === 3 ? 21 : 17
                   font.letterSpacing: parent.big ? -1 : 0; font.weight: line.b.n > 3 ? Font.DemiBold : Font.Normal; color: line.ink; linkColor: line.ink; text: line.b.s; onLinkActivated: (link) => wiki.follow(link) }
        } }
    Component { id: asWords
        Item {
            readonly property var line: parent.line
            readonly property var b: line.b
            readonly property real inset: (b.q ? 18 : 0) + (b.t === "li" ? 22 * b.n : 0)
            readonly property real air: b.a ? 14 : 0                // (after a list of pages)
            implicitHeight: air + told.height + (b.t === "li" ? 6 : line.lead ? 22 : 14)
            Rectangle { visible: b.q; width: 2; height: parent.height; color: wiki.accent; opacity: 0.7 }
            Text { textFormat: Text.PlainText; visible: b.t === "li" && b.m !== ""; x: parent.inset - 19; font: told.font; lineHeight: told.lineHeight; color: wiki.accent; text: b.m === "·" ? "•" : b.m || "" }
            Words { id: told; y: parent.air; x: parent.inset; width: Math.min(parent.width - parent.inset, line.lead ? 700 : 5000); text: b.s; font.pixelSize: line.lead ? (wiki.low ? 16 : 18) : 16; lineHeight: line.lead ? 1.3 : 1.5; color: b.q || line.lead ? wiki.soft : line.ink; linkColor: wiki.accent }
        } }
    Component { id: asCode
        Item { readonly property var line: parent.line; implicitHeight: codeText.height + 44
               Rectangle { width: parent.width; height: codeText.height + 28; color: wiki.room.night; border.color: wiki.rule }
               Text { id: codeText; textFormat: Text.StyledText; x: 18; y: 14; width: parent.width - 36; wrapMode: Text.WrapAnywhere; font.family: wiki.room.mono; font.pixelSize: 13; lineHeight: 1.4; color: wiki.text; text: line.b.s.replace(/ {2}/g, "&nbsp; ").replace(/\n/g, "<br>") } } }
    Component { id: asCells                                         // a table's row: side by side while there is room, else each cell beside the name of its column
        Column { id: cells; readonly property var b: parent.line.b; readonly property bool grid: b.c.length <= (wiki.wide ? 5 : 3); readonly property real each: (width - 14 * (b.c.length - 1)) / b.c.length
            width: parent.width
            function plain(s) { return String(s || "").replace(/<[^>]*>/g, "").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&amp;/g, "&").toUpperCase() }
            Row { visible: cells.grid && !!cells.b.f && cells.b.h.length > 0; spacing: 14; bottomPadding: 8
                  Repeater { model: cells.b.h.length; Mono { required property int index; width: cells.each; elide: Text.ElideRight; color: wiki.soft; text: cells.plain(cells.b.h[index]) } } }
            Rectangle { visible: !!cells.b.f; width: parent.width; height: 1; color: wiki.text }
            Item { width: 1; height: 8 }
            Grid { columns: cells.grid ? cells.b.c.length : 1; columnSpacing: 14; rowSpacing: 4
                Repeater { model: cells.b.c.length
                    Item { id: cell; required property int index; visible: cells.grid || cells.b.c[index] !== ""; width: cells.grid ? cells.each : cells.width; height: cellText.height
                           Mono { visible: !cells.grid; y: 4; width: 140; elide: Text.ElideRight; color: wiki.soft; text: cells.plain(cells.b.h[cell.index]) }
                           Words { id: cellText; x: cells.grid || !cells.b.h.length ? 0 : 154; width: parent.width - x; font.pixelSize: 15; lineHeight: 1.35; text: cells.b.c[cell.index] } } } }
            Item { width: 1; height: 8 }
            Rectangle { width: parent.width; height: 1; color: wiki.rule }
        } }
    Component { id: asRow                                           // a page it leads to
        Item {
            id: row
            readonly property var line: parent.line
            readonly property var b: line.b
            readonly property bool plain: !b.d && !b.v && !b.n       // (a name and nothing more)
            implicitHeight: rowCol.height + 24
            Rectangle { x: -10; y: 1; width: parent.width + 20; height: parent.height - 1; color: wiki.wash; opacity: rowOver.hovered ? 1 : 0 }
            Rectangle { width: parent.width; height: 1; color: wiki.rule }
            Sign { id: rowSign; visible: !row.b.k && row.b.kind === "page" && !row.plain; y: 14; width: 17; height: 17; of: "doc"; tone: wiki.quiet }
            Column {
                id: rowCol
                x: rowSign.visible ? 31 : 0; y: 12; width: parent.width - x; spacing: 3
                Row { spacing: 9
                      Sans { width: Math.min(implicitWidth, rowCol.width - rowSide.implicitWidth - 30); elide: Text.ElideRight; font.pixelSize: 16; font.weight: Font.DemiBold; color: rowOver.hovered ? wiki.accent : wiki.text; text: row.b.s }
                      Sans { id: rowSide; anchors.baseline: parent.children[0].baseline; font.pixelSize: 13; color: wiki.quiet; text: row.b.v || row.b.n || row.b.sec || "" } }
                Sans { visible: !!row.b.d; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; lineHeight: 1.3; color: wiki.soft; text: row.b.d || "" }
                Flow { visible: !!row.b.l && row.b.l.length > 0; width: parent.width; spacing: 5; topPadding: 3
                       Repeater { model: row.b.l || []
                           Rectangle { id: pill; required property var modelData; width: pillWord.implicitWidth + 14; height: 19; color: wiki.rule; Sans { id: pillWord; anchors.centerIn: parent; font.pixelSize: 11; color: wiki.soft; text: pill.modelData } } } }
            }
            Sans { visible: !!row.b.k; anchors.right: parent.right; y: 12; font.pixelSize: 16; color: wiki.accent; text: "→" }
            HoverHandler { id: rowOver; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: wiki.go(row.b.p) }
        } }
    Component { id: asEdit                                          // one edit in the list of them
        Item {
            id: edit
            readonly property var b: parent.line.b
            implicitHeight: editCol.height + 22
            Rectangle { x: -10; y: 1; width: parent.width + 20; height: parent.height - 1; color: wiki.wash; opacity: editOver.hovered ? 1 : 0 }
            Rectangle { width: parent.width; height: 1; color: wiki.rule }
            Rectangle { visible: wiki.isNew(edit.b); x: -11; y: 18; width: 6; height: 6; radius: 3; color: wiki.accent }
            Column {
                id: editCol
                y: 11; width: parent.width; spacing: 4
                Flow { width: parent.width; spacing: 8
                    Mono { height: 18; verticalAlignment: Text.AlignVCenter; text: edit.b.w }
                    Sans { height: 18; verticalAlignment: Text.AlignVCenter; font.weight: Font.DemiBold; color: editOver.hovered ? wiki.accent : wiki.text; text: edit.b.s }
                    Sans { height: 18; verticalAlignment: Text.AlignVCenter; color: wiki.quiet; text: edit.b.sec || "" }
                    Rectangle { visible: !!edit.b.how; width: 20; height: 18; radius: 3; color: edit.b.how === "N" ? wiki.accent : wiki.rule; Sans { anchors.centerIn: parent; font.pixelSize: 12; color: edit.b.how === "N" ? wiki.ground : wiki.soft; text: edit.b.how || "" } }
                    Mono { height: 18; verticalAlignment: Text.AlignVCenter; color: /[-\u2212]/.test(edit.b.size || "") ? wiki.room.tan : wiki.soft; text: edit.b.size || "" }
                    Sans { height: 18; verticalAlignment: Text.AlignVCenter; text: edit.b.who ? "·  " + edit.b.who : "" }
                }
                Sans { visible: !!edit.b.d; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: wiki.soft; text: edit.b.d || "" }
            }
            HoverHandler { id: editOver; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: wiki.go(edit.b.p) }
        } }
    Component { id: asPlace                                         // one of the Atlas: its country, its name, what and where
        Item {
            id: place
            readonly property var b: parent.line.b
            implicitHeight: 40
            Rectangle { x: -10; y: 1; width: parent.width + 20; height: parent.height - 1; color: wiki.wash; opacity: placeOver.hovered ? 1 : 0 }
            Rectangle { width: parent.width; height: 1; color: wiki.rule }
            Mono { width: 140; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; text: place.b.g || "" }
            Rectangle { x: 152; anchors.verticalCenter: parent.verticalCenter; width: 9; height: 9; radius: 5; color: /^Parallel/.test(place.b.d) ? wiki.accent : /^All/.test(place.b.d) ? wiki.room.tan : wiki.room.steel }
            Sans { id: placeName; x: 174; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15; font.weight: Font.DemiBold; color: placeOver.hovered ? wiki.accent : wiki.text; text: place.b.s }
            Sans { x: placeName.x + placeName.width + 12; width: parent.width - x; elide: Text.ElideRight; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13; color: wiki.quiet; text: place.b.d }
            HoverHandler { id: placeOver; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: wiki.go(place.b.p) }
        } }
    Component { id: asTopics
        Item { id: topics; readonly property var b: parent.line.b; implicitHeight: topicFlow.height + 28
            Flow { id: topicFlow; y: 4; width: parent.width; spacing: 8
                Repeater { model: topics.b.l
                    Rectangle { id: topic; required property var modelData; readonly property bool on: wiki.at === modelData.p; width: topicRow.width + 24; height: 27; color: on ? wiki.room.thin(wiki.accent, 0.10) : topicOver.hovered ? wiki.wash : "transparent"; border.color: on ? wiki.accent : wiki.rule
                        Row { id: topicRow; anchors.centerIn: parent; spacing: 6
                              Sans { font.pixelSize: 13; color: topic.on ? wiki.accent : wiki.soft; text: topic.modelData.s } Sans { visible: text !== ""; font.pixelSize: 13; color: wiki.quiet; text: topic.modelData.n || "" } }
                        HoverHandler { id: topicOver; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: wiki.go(topic.modelData.p) } } } } } }
    Component { id: asFacts                                         // what is known of a Circle, a project: name and value
        Item { id: facts; readonly property var b: parent.line.b; implicitHeight: factGrid.height + 40 + 24
            Rectangle { width: parent.width; height: factGrid.height + 40; color: wiki.wash; border.color: wiki.rule }
            Grid { id: factGrid; x: 20; y: 18; columns: wiki.wide ? 3 : 2; columnSpacing: 20; rowSpacing: 13
                Repeater { model: facts.b.l
                    Column { id: fact; required property var modelData; width: (facts.width - 40 - 20 * (factGrid.columns - 1)) / factGrid.columns; spacing: 2
                             Mono { width: parent.width; elide: Text.ElideRight; color: wiki.quiet; text: fact.modelData[0].toUpperCase() }
                             Sans { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: 15; text: fact.modelData[1] } } } } } }
}
