import QtQuick 2.15

// Shows a book one screen of text at a time.
Rectangle {
    id: panel

    property var pal
    // The book's own page: light in the dark frame, or dark too, at night. (A PDF is a picture of its page and stays as it is.)
    readonly property var sheetPal: pal && nightPage && sizesText && pal.night ? pal.night : (pal && pal.sheet) || pal
    property bool nightPage: false
    signal nightPageRequested(bool on)
    property var work: null
    property var pages: []
    property int page: 0
    property string note: ""
    property string pdfBytes: ""
    property string pdfUrl: ""
    property real progress: 0
    property bool showingEpub: false
    property bool textMode: false
    property var textChapters: []
    property int textChapter: 0
    // The next chapter is still loading: ignore Next/Previous at the chapter
    // edge and do not save a position (the old chapter is still showing).
    property bool chapterLoading: false

    // EPUB page numbers across the whole book: screens per chapter at the
    // current layout, counted in the background (Main). -1 = not counted yet.
    property var chapterPageCounts: []
    // Counting could not finish (an older core): number pages per chapter.
    property bool pageCountFailed: false
    readonly property bool countingBookPages: panel.showingEpub && panel.textChapters.length > 1
                                              && panel.bookPageTotal === 0 && !panel.pageCountFailed
    // Changes whenever pages would split differently; Main counts again.
    readonly property string textLayoutKey: textReader.layoutWidth + "x" + textReader.pageHeight
                                            + "@" + panel.textFontSize
    readonly property int bookPageTotal: {
        var c = panel.chapterPageCounts || []
        if (!panel.showingEpub || c.length !== panel.textChapters.length || !c.length) return 0
        var sum = 0
        for (var i = 0; i < c.length; i++) {
            if (!(c[i] >= 0)) return 0
            sum += (i === panel.textChapter && textReader.screenCount > 0) ? textReader.screenCount : c[i]
        }
        return sum
    }
    function pagesBeforeChapter(ch) {
        var c = panel.chapterPageCounts || []
        var sum = 0
        for (var i = 0; i < ch && i < c.length; i++) sum += Math.max(0, c[i])
        return sum
    }
    // The number Go to and the page label show for the screen in view.
    function textPageNumber() {
        if (!textReader.screenCount) return 0
        if (panel.bookPageTotal > 0)
            return panel.pagesBeforeChapter(panel.textChapter) + textReader.screenIndex + 1
        return textReader.screenIndex + 1
    }
    // How much of the book lies behind you with the page in view; 0 while that is not known.
    readonly property real readSoFar: {
        if (!panel.hasActiveContent) return 0
        var total = panel.inTextReader ? (panel.showingEpub && panel.textChapters.length > 1 ? panel.bookPageTotal : textReader.screenCount) : panel.pages.length
        return total > 0 ? Math.max(0, Math.min(1, (panel.inTextReader ? panel.textPageNumber() : panel.page + 1) / total)) : 0
    }
    // The line shows the last that was known while the pages are counted again.
    property real shownSoFar: 0
    onReadSoFarChanged: if (readSoFar > 0) shownSoFar = readSoFar
    onHasActiveContentChanged: if (!hasActiveContent) shownSoFar = 0
    function textJumpText() {
        if (panel.countingBookPages) return ""
        var n = panel.textPageNumber()
        return n > 0 ? String(n) : ""
    }
    function countTextScreens(blocks) {
        return textReader.countScreens(blocks)
    }

    onBookPageTotalChanged: {
        if (panel.inTextReader && !jump.editing)
            jump.text = panel.textJumpText()
    }
    onCountingBookPagesChanged: {
        if (panel.inTextReader && !jump.editing)
            jump.text = panel.textJumpText()
    }
    property int textFontSize: 17
    property bool chaptersOpen: false
    readonly property bool showingPdf: String(pdfBytes).indexOf("%PDF-") === 0
    readonly property bool inTextReader: panel.showingEpub || (panel.showingPdf && panel.textMode)
    // TXT and MD books.
    readonly property bool plainText: panel.pages.length > 0 && !panel.showingPdf && !panel.showingEpub
    readonly property bool sizesText: panel.inTextReader || panel.plainText
    readonly property bool hasActiveContent: panel.inTextReader
            ? textReader.screenCount > 0
            : panel.pages.length > 0
    readonly property bool fetching: !panel.hasActiveContent
            && (panel.note.indexOf("Opening") === 0 || panel.note.indexOf("Fetching") === 0
                || panel.note.indexOf("Loading") === 0)
    property var files: null
    property alias fetchBar: fetchTrack
    property alias pdfEngine: pdfEngine
    property alias textReader: textReader
    property alias textModeButton: textModeBtn
    property alias fontDecreaseButton: fontDecBtn
    property alias fontIncreaseButton: fontIncBtn
    property alias chaptersButton: chaptersBtn
    property alias editButton: readerEditBtn
    property alias stopSharingButton: readerStopBtn
    property alias removeFromShelfButton: readerRemoveKeptBtn
    property alias confirmRemoveKeptButton: confirmRemoveKeptBtn
    property alias cancelRemoveKeptButton: cancelRemoveKeptBtn
    property bool isKept: false
    property bool canEdit: true
    property bool canStopSharing: false
    property bool confirmingRemoveKept: false
    // Download from inside the book: same save as the shelf's Download.
    property bool saving: false
    property bool saveBusy: false
    property string saveNote: ""
    property alias downloadButton: readerDownloadBtn
    property alias retryButton: retryBtn
    property alias otherCopyButton: otherBtn
    property bool canRetry: false
    property var otherCopy: null           // { work, here }: offered next to Retry
    property bool stoppingShare: false
    // Basecamp with SandboxImages (0.4.1+): a PDF scrolls like a document,
    // every page one under the other (PdfScroll.qml). Main.qml is the host
    // that has core draw each page. Older hosts keep one page at a time.
    property var pageHost: null
    property bool pageSourceReady: true
    readonly property bool scrollPdf: panel.showingPdf && !panel.textMode
            && panel.pageHost !== null && !!panel.pageHost.sandboxImagesActive
    property alias pdfScroll: pdfScrollLoader
    property bool _pageFromScroll: false
    onScrollPdfChanged: panel.syncScrollView()
    function syncScrollView() {
        if (!panel.scrollPdf && pdfScrollLoader.item) {
            try { pdfScrollLoader.item.shutDown() } catch (e) {}
        }
        pdfScrollLoader.active = panel.scrollPdf
    }
    readonly property bool pdfReady: panel.scrollPdf ? panel.pages.length > 0 : pdfEngine.status === Loader.Ready
            && pdfEngine.item
            && (pdfEngine.item.documentStatus === 1
                || pdfEngine.item.documentStatus === 2
                || pdfEngine.item.status === Image.Ready)
            && (!pdfEngine.item.pageCount || pdfEngine.item.pageCount > 0)

    signal closed()
    signal pdfPageReady()
    signal textModeToggled(bool enabled)
    signal fontSizeChangeRequested(int newSize)
    signal chapterRequested(int chapterIndex, bool goToEnd)
    signal chapterScreenRequested(int chapterIndex, int screenIndex, int layoutWidth)
    signal textPositionChanged(int chapterIndex, int blockIndex, int blockPart, int screenIndex, int layoutWidth)
    signal editRequested(var work)
    signal downloadRequested(var work)
    signal stopSharingRequested(var work)
    signal removeFromShelfRequested(var work)
    signal retryRequested(var work)
    property bool fullScreen: false
    readonly property bool narrow: panel.width < 480
    property real zoom: 1
    property bool zoomFit: true

    readonly property real zoomMin: 0.4
    readonly property real zoomMax: 4

    function setZoom(v) {
        var z = Math.max(panel.zoomMin, Math.min(panel.zoomMax, Number(v)))
        if (isNaN(z))
            z = 1
        panel.zoomFit = Math.abs(z - 1) < 0.03
        panel.zoom = panel.zoomFit ? 1 : z
        console.log("parallel-shelf: zoom " + panel.zoom)
    }
    function zoomIn() {
        panel.setZoom(Number(panel.zoom || 1) * 1.35)
    }
    function zoomOut() {
        panel.setZoom(Number(panel.zoom || 1) / 1.35)
    }
    function fitPage() {
        panel.setZoom(1)
        console.log("parallel-shelf: zoom fit")
    }
    property alias pdfPan: paperPan
    property alias textScroll: scroll
    property alias prevButton: prevBtn
    property alias nextButton: nextBtn
    property real wheelThreshold: 120
    property int wheelCooldownMs: 250
    property real wheelAccum: 0
    property bool wheelLocked: false
    property string _pendingScrollEdge: ""

    Timer {
        id: wheelIdleTimer
        interval: panel.wheelCooldownMs
        repeat: false
        onTriggered: {
            panel.wheelAccum = 0
            panel.wheelLocked = false
        }
    }

    function resetWheelState() {
        wheelIdleTimer.stop()
        panel.wheelAccum = 0
        panel.wheelLocked = false
    }

    function focusReader() {
        if (panel.visible)
            panel.forceActiveFocus()
    }

    function setTextBlocks(blocks, targetBlock, goToEnd, targetPart, targetScreen, targetWidth) {
        panel.resetWheelState()
        textReader.setBlocks(blocks || [], targetBlock || 0, !!goToEnd, targetPart || 0, targetScreen, targetWidth)
        if (panel.inTextReader)
            jump.text = panel.textJumpText()
    }

    function currentTextBlock() {
        return textReader.currentBlockIndex
    }

    function currentTextPart() {
        return textReader.currentBlockPart
    }

    function currentTextScreen() {
        return textReader.screenIndex
    }

    function currentLayoutWidth() {
        return Math.round(panel.width)
    }

    function decreaseFontSize() {
        var next = Math.max(12, Math.min(28, Number(panel.textFontSize || 17) - 2))
        if (next === panel.textFontSize)
            return
        panel.fontSizeChangeRequested(next)
    }

    function increaseFontSize() {
        var next = Math.max(12, Math.min(28, Number(panel.textFontSize || 17) + 2))
        if (next === panel.textFontSize)
            return
        panel.fontSizeChangeRequested(next)
    }

    function canPrev() {
        if (panel.inTextReader)
            return textReader.canPrev()
        return panel.pages.length > 0 && panel.page > 0
    }

    function canNext() {
        if (panel.inTextReader)
            return textReader.canNext()
        return panel.pages.length > 0 && panel.page < panel.pages.length - 1
    }

    function goToPage(index, edge) {
        if (panel.inTextReader)
            return textReader.goToScreen(index)
        var last = panel.pages.length - 1
        if (last < 0)
            return false
        var target = Math.max(0, Math.min(last, Number(index)))
        if (isNaN(target) || target === panel.page)
            return false
        panel._pendingScrollEdge = edge || ""
        panel.page = target
        return true
    }

    function nextPage(edge) {
        if (panel.inTextReader)
            return textReader.nextScreen()
        return panel.goToPage(panel.page + 1, edge)
    }

    function prevPage(edge) {
        if (panel.inTextReader)
            return textReader.prevScreen()
        return panel.goToPage(panel.page - 1, edge)
    }

    function firstPage() {
        if (panel.inTextReader)
            return textReader.firstScreen()
        return panel.goToPage(0, "")
    }

    function lastPage() {
        if (panel.inTextReader)
            return textReader.lastScreen()
        return panel.goToPage(panel.pages.length - 1, "")
    }

    function pageFitsInView(flick) {
        if (!flick || flick.width <= 0 || flick.height <= 0)
            return true
        var extraY = flick.contentHeight - flick.height
        var extraX = flick.contentWidth - flick.width
        return extraY <= 1 && extraX <= 1
    }

    function positionPan(edge) {
        paperPan.cancelFlick()
        scroll.cancelFlick()
        if (paperPan.width > 0) {
            paperPan.contentX = Math.max(0, (paperPan.contentWidth - paperPan.width) / 2)
            var maxPaperY = Math.max(0, paperPan.contentHeight - paperPan.height)
            if (edge === "top")
                paperPan.contentY = 0
            else if (edge === "bottom")
                paperPan.contentY = maxPaperY
            else
                paperPan.contentY = maxPaperY / 2
        }
        var maxScrollY = Math.max(0, scroll.contentHeight - scroll.height)
        if (edge === "bottom")
            scroll.contentY = maxScrollY
        else
            scroll.contentY = 0
    }

    // Up/Down arrow keys: scroll the page; at its top or bottom edge (or when
    // the whole page fits) turn the page, as the mouse wheel does. The one
    // place the reader's Up/Down go: the scrolling PDF view, the text column,
    // or the one-page view.
    readonly property int arrowStep: 60
    function arrowScroll(dir) {
        if (!panel.visible || !panel.hasActiveContent)
            return
        // A scrolling PDF is one long page: the arrows only scroll it.
        var ps = panel.scrollPdf ? pdfScrollLoader.item : null
        if (ps) {
            ps.scrollBy(dir * panel.arrowStep)
            return
        }
        // Text (EPUBs, PDF Text mode) scrolls as one column: two lines a
        // press. At the top or end of the chapter the page turns, as above.
        if (panel.inTextReader) {
            var lines = Math.round(textReader.wheelStep * 2 / 3)
            if (!textReader.scrollBy(dir * lines)) {
                if (dir > 0) panel.nextPage("")
                else panel.prevPage("")
            }
            return
        }
        var f = null
        if (!panel.inTextReader) {
            if (paperPan.visible && paperPan.contentHeight > paperPan.height + 1)
                f = paperPan
            else if (scroll.visible)
                f = scroll
        }
        if (!f || panel.pageFitsInView(f)) {
            if (dir > 0) panel.nextPage("")
            else panel.prevPage("")
            return
        }
        var maxY = Math.max(0, f.contentHeight - f.height)
        if (dir > 0 && f.contentY >= maxY - 1) {
            panel.nextPage("top")
            return
        }
        if (dir < 0 && f.contentY <= 1) {
            panel.prevPage("bottom")
            return
        }
        f.contentY = Math.max(0, Math.min(maxY, f.contentY + dir * panel.arrowStep))
    }

    function handlePageWheel(wheel, flick) {
        if (!panel.visible || !panel.hasActiveContent) {
            wheel.accepted = true
            return
        }
        var ax = wheel.angleDelta ? wheel.angleDelta.x : 0
        var ay = wheel.angleDelta ? wheel.angleDelta.y : 0
        var px = wheel.pixelDelta ? wheel.pixelDelta.x : 0
        var py = wheel.pixelDelta ? wheel.pixelDelta.y : 0
        var dx = ax !== 0 ? ax : px
        var dy = ay !== 0 ? ay : py
        if (dx === 0 && dy === 0) {
            wheel.accepted = true
            return
        }
        if (panel.wheelLocked) {
            wheelIdleTimer.restart()
            wheel.accepted = true
            return
        }
        if (panel.pageFitsInView(flick)) {
            var delta = Math.abs(dy) >= Math.abs(dx) ? dy : dx
            if ((delta < 0 && panel.wheelAccum > 0) || (delta > 0 && panel.wheelAccum < 0))
                panel.wheelAccum = 0
            panel.wheelAccum += delta
            wheelIdleTimer.restart()
            if (panel.wheelAccum <= -panel.wheelThreshold) {
                panel.wheelAccum = 0
                if (panel.nextPage("")) {
                    panel.wheelLocked = true
                    wheelIdleTimer.restart()
                }
            } else if (panel.wheelAccum >= panel.wheelThreshold) {
                panel.wheelAccum = 0
                if (panel.prevPage("")) {
                    panel.wheelLocked = true
                    wheelIdleTimer.restart()
                }
            }
            wheel.accepted = true
            return
        }

        // Zoomed in / page larger than view: pan normally; turn only when
        // already at the bottom edge (scroll down) or top edge (scroll up).
        if (Math.abs(dy) < Math.abs(dx) || dy === 0) {
            panel.wheelAccum = 0
            wheel.accepted = false
            return
        }
        var maxY = Math.max(0, flick.contentHeight - flick.height)
        var atTop = flick.contentY <= 1
        var atBottom = flick.contentY >= maxY - 1
        if (dy < 0 && atBottom) {
            if (!panel.canNext()) {
                panel.wheelAccum = 0
                wheel.accepted = true
                return
            }
            if (panel.wheelAccum > 0)
                panel.wheelAccum = 0
            panel.wheelAccum += dy
            wheelIdleTimer.restart()
            if (panel.wheelAccum <= -panel.wheelThreshold) {
                panel.wheelAccum = 0
                if (panel.nextPage("top")) {
                    panel.wheelLocked = true
                    wheelIdleTimer.restart()
                }
            }
            wheel.accepted = true
            return
        }
        if (dy > 0 && atTop) {
            if (!panel.canPrev()) {
                panel.wheelAccum = 0
                wheel.accepted = true
                return
            }
            if (panel.wheelAccum < 0)
                panel.wheelAccum = 0
            panel.wheelAccum += dy
            wheelIdleTimer.restart()
            if (panel.wheelAccum >= panel.wheelThreshold) {
                panel.wheelAccum = 0
                if (panel.prevPage("bottom")) {
                    panel.wheelLocked = true
                    wheelIdleTimer.restart()
                }
            }
            wheel.accepted = true
            return
        }
        panel.wheelAccum = 0
        wheel.accepted = false
    }

    function centerPan() {
        if (!paperPan.width)
            return
        paperPan.contentX = Math.max(0, (paperPan.contentWidth - paperPan.width) / 2)
        paperPan.contentY = Math.max(0, (paperPan.contentHeight - paperPan.height) / 2)
    }

    onZoomChanged: {
        panel.wheelAccum = 0
        Qt.callLater(panel.centerPan)
    }

    Component.onCompleted: {
        panel.syncScrollView()
        if (panel.visible)
            panel.focusReader()
    }

    onWorkChanged: {
        panel.confirmingRemoveKept = false
    }

    onIsKeptChanged: {
        if (!panel.isKept)
            panel.confirmingRemoveKept = false
    }

    onVisibleChanged: {
        if (visible) {
            panel.focusReader()
            Qt.callLater(function () {
                if (panel.visible && !jump.editing)
                    panel.focusReader()
            })
        } else {
            panel.resetWheelState()
            panel._pendingScrollEdge = ""
            panel.chaptersOpen = false
            panel.confirmingRemoveKept = false
        }
    }

    Keys.onPressed: function (event) {
        if (!panel.visible)
            return
        if (event.key === Qt.Key_Escape) {
            if (panel.confirmingRemoveKept) {
                panel.confirmingRemoveKept = false
                panel.focusReader()
            } else if (panel.chaptersOpen) {
                panel.chaptersOpen = false
                panel.focusReader()
            } else if (panel.fullScreen) {
                panel.fullScreen = false
                console.log("parallel-shelf: fullscreen " + panel.fullScreen)
                panel.focusReader()
            } else {
                panel.closed()
            }
            event.accepted = true
            return
        }
        if (jump.editing)
            return
        var mods = event.modifiers
        if (panel.sizesText && (mods & (Qt.ControlModifier | Qt.MetaModifier))) {
            if (event.key === Qt.Key_Minus || event.key === Qt.Key_Underscore) {
                panel.decreaseFontSize()
                event.accepted = true
                return
            }
            if (event.key === Qt.Key_Equal || event.key === Qt.Key_Plus) {
                panel.increaseFontSize()
                event.accepted = true
                return
            }
        }
        if (mods & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
            return
        // Scrolling PDF: Page Up/Down and Space move down the page; Left and
        // Right still go a whole page. Up/Down go through arrowScroll.
        var ps = panel.scrollPdf ? pdfScrollLoader.item : null
        if (ps) {
            var stepY = 0
            if (event.key === Qt.Key_PageDown) stepY = ps.height * 0.9
            else if (event.key === Qt.Key_PageUp) stepY = -ps.height * 0.9
            else if (event.key === Qt.Key_Space) stepY = (mods & Qt.ShiftModifier) ? -ps.height * 0.9 : ps.height * 0.9
            if (stepY !== 0) {
                ps.scrollBy(stepY)
                event.accepted = true
                return
            }
        }
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            panel.arrowScroll(event.key === Qt.Key_Down ? 1 : -1)
            event.accepted = true
        } else if (event.key === Qt.Key_Right || event.key === Qt.Key_PageDown) {
            panel.nextPage("")
            event.accepted = true
        } else if (event.key === Qt.Key_Left || event.key === Qt.Key_PageUp) {
            panel.prevPage("")
            event.accepted = true
        } else if (event.key === Qt.Key_Space) {
            if (mods & Qt.ShiftModifier)
                panel.prevPage("")
            else
                panel.nextPage("")
            event.accepted = true
        } else if (event.key === Qt.Key_Home) {
            panel.firstPage()
            event.accepted = true
        } else if (event.key === Qt.Key_End) {
            panel.lastPage()
            event.accepted = true
        }
    }

    function skipToPage(raw) {
        var n = parseInt(String(raw !== undefined ? raw : jump.text), 10)
        if (isNaN(n))
            return
        if (panel.inTextReader && panel.bookPageTotal > 0 && !panel.chapterLoading) {
            var total = panel.bookPageTotal
            if (n < 1) n = 1
            if (n > total) n = total
            jump.text = String(n)
            var c = panel.chapterPageCounts
            var before = 0
            for (var ch = 0; ch < c.length; ch++) {
                var count = (ch === panel.textChapter && textReader.screenCount > 0) ? textReader.screenCount : c[ch]
                if (n <= before + count) {
                    if (ch === panel.textChapter)
                        textReader.goToScreen(n - before - 1)
                    else
                        panel.chapterScreenRequested(ch, n - before - 1, textReader.layoutWidth)
                    return
                }
                before += count
            }
            return
        }
        if (panel.inTextReader && panel.countingBookPages) {
            jump.text = ""
            return
        }
        if (panel.inTextReader) {
            var lastScreen = textReader.screenCount
            if (lastScreen < 1)
                return
            if (n < 1) n = 1
            if (n > lastScreen) n = lastScreen
            jump.text = String(n)
            textReader.goToScreen(n - 1)
            return
        }
        var last = panel.pages.length
        if (last < 1)
            return
        if (n < 1)
            n = 1
        if (n > last)
            n = last
        jump.text = String(n)
        panel._pendingScrollEdge = ""
        panel.page = n - 1
        console.log("parallel-shelf: skip to " + n + " of " + last)
    }

    onInTextReaderChanged: {
        panel.resetWheelState()
        if (panel.inTextReader)
            jump.text = panel.textJumpText()
        else
            jump.text = panel.pages.length ? String(panel.page + 1) : ""
    }

    onPagesChanged: {
        panel.resetWheelState()
        panel._pendingScrollEdge = ""
        page = 0
        jump.text = panel.pages.length ? "1" : ""
        if (pdfEngine.item)
            pdfEngine.sizeItem()
    }
    onPageChanged: {
        var edge = panel._pendingScrollEdge
        var targetPage = panel.page
        panel._pendingScrollEdge = ""
        jump.text = panel.pages.length ? String(panel.page + 1) : ""
        panel.positionPan(edge)
        Qt.callLater(function () {
            if (panel.page === targetPage)
                panel.positionPan(edge)
        })
    }

    function rowNaturalWidth(container, spacing) {
        if (!container)
            return 0
        var kids = container.children
        var total = 0
        var count = 0
        var i
        for (i = 0; i < kids.length; i++) {
            var c = kids[i]
            if (!c || !c.visible)
                continue
            total += c.implicitWidth
            count++
        }
        if (count > 1)
            total += spacing * (count - 1)
        return count > 0 ? total + 0.25 : 0
    }

    // In the room's computer: the panel is the dark screen, and the casing stands round it. A small window has no room for a casing.
    readonly property bool framed: !panel.fullScreen && !!parent && parent.width >= 560
    readonly property int side: panel.narrow ? 12 : 24
    width: !parent ? 720 : panel.fullScreen ? parent.width : panel.framed ? Math.min(parent.width - 20, 1000) - 32 : parent.width - 16
    height: !parent ? 620 : panel.fullScreen ? parent.height : panel.framed ? Math.min(parent.height - 20, 900) - 38 : parent.height - 16
    radius: panel.framed ? 14 : 0
    color: pal.white
    border.color: panel.fullScreen ? "transparent" : pal.paperDeep

    Casing {
        objectName: "readerCasing"
        z: -1
        visible: panel.framed
        anchors.fill: parent
        anchors.margins: -rim
        anchors.bottomMargin: -foot
    }

    MouseArea {
        anchors.fill: parent
        onPressed: function (mouse) { panel.focusReader() }
        onWheel: function (wheel) { wheel.accepted = true }
    }

    // The bar along the top, as on the List of Books: the name, what can be done with the book, and the way out.
    // One line while there is room for it; narrower, the actions take a line of their own.
    Item {
        id: bar
        readonly property bool oneLine: width >= 240 + panel.rowNaturalWidth(actionsRow, 2) + close.width
        x: panel.side
        width: panel.width - panel.side * 2
        height: oneLine ? 62 : 52 + actionsRow.height

        Text {
            objectName: "readerTitle"
            id: titleText
            y: 10
            width: (bar.oneLine ? actionsRow.x : close.x) - 16
            // One line: a long title shrinks (down to 15 px) instead of wrapping a lone word
            // onto a second line; past that it ends in "…". (Text's own fit to the width leaves the "…" out.)
            wrapMode: Text.NoWrap
            height: 26
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: panel.pal.ink
            font.pixelSize: Math.max(15, Math.min(21, Math.floor(21 * width / Math.max(1, titleFull.advanceWidth))))
            font.letterSpacing: -0.3
            font.family: panel.pal.display || "Georgia"
            text: panel.work ? panel.work.title : ""
        }

        TextMetrics { id: titleFull; text: titleText.text; font.family: titleText.font.family; font.pixelSize: 21; font.letterSpacing: -0.3 }

        Text {
            objectName: "readerAuthor"
            y: 37
            width: titleText.width
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: panel.pal.mute
            font.pixelSize: 11
            font.family: panel.pal.labelFamily || "Public Sans"
            text: (panel.work && panel.work.author) || ""
        }

        Flow {
            id: actionsRow
            spacing: 2
            visible: panel.work !== null
            x: bar.oneLine ? close.x - width - 2 : -8
            y: bar.oneLine ? 9 : 52
            width: bar.oneLine ? panel.rowNaturalWidth(actionsRow, 2) : bar.width + 16

            Item {
                id: readerLezMark
                objectName: "readerLezMark"
                visible: !!(panel.work && panel.work.chain)
                implicitWidth: readerLezText.implicitWidth + 12
                width: implicitWidth
                height: 44

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 22
                    radius: panel.pal.square ? 0 : 4
                    color: panel.pal.paperDeep
                    border.width: 1
                    border.color: panel.pal.teal

                    Text {
                        id: readerLezText
                        objectName: "readerLezMarkText"
                        anchors.centerIn: parent
                        text: Lang.t("on LEZ")
                        textFormat: Text.PlainText
                        color: panel.pal.tealDeep
                        font.pixelSize: 11
                        font.family: panel.pal.labelFamily || "Public Sans"; font.capitalization: panel.pal.caps ? Font.AllUppercase : Font.MixedCase; font.letterSpacing: panel.pal.caps ? 0.8 : 0
                        font.bold: true
                    }
                }
            }

            ShelfButton {
                id: chaptersBtn
                objectName: "chaptersButton"
                pal: panel.pal
                quiet: true
                visible: panel.showingEpub && panel.textChapters.length > 1
                active: panel.chaptersOpen
                text: Lang.t("Chapters")
                onClicked: {
                    panel.chaptersOpen = !panel.chaptersOpen
                    panel.focusReader()
                }
            }

            ShelfButton {
                id: textModeBtn
                objectName: "textModeButton"
                pal: panel.pal
                // PDF Text dump (TXT/MD extract) is off. EPUB Chapters stay.
                visible: false
                enabled: false
                active: false
                text: Lang.t("Text")
                onClicked: { }
            }

            ShelfButton {
                id: readerDownloadBtn
                objectName: "readerDownloadButton"
                pal: panel.pal
                quiet: true
                enabled: !panel.saveBusy
                text: Lang.t(panel.saving ? "Downloading…" : "Download")
                onClicked: {
                    if (panel.work)
                        panel.downloadRequested(panel.work)
                }
            }

            ShelfButton {
                id: readerEditBtn
                objectName: "readerEditButton"
                pal: panel.pal
                quiet: true
                visible: panel.canEdit
                text: Lang.t("Edit")
                onClicked: {
                    if (panel.work)
                        panel.editRequested(panel.work)
                }
            }

            ShelfButton {
                id: readerStopBtn
                objectName: "readerStopSharingButton"
                pal: panel.pal
                quiet: true
                visible: panel.canStopSharing
                enabled: !panel.stoppingShare
                text: Lang.t("Stop sharing")
                onClicked: {
                    if (panel.work)
                        panel.stopSharingRequested(panel.work)
                }
            }

            ShelfButton {
                id: readerRemoveKeptBtn
                objectName: "readerRemoveFromShelfButton"
                pal: panel.pal
                quiet: true
                visible: panel.isKept
                enabled: !panel.confirmingRemoveKept
                active: panel.confirmingRemoveKept
                text: Lang.t("Remove from my shelf")
                onClicked: {
                    panel.confirmingRemoveKept = true
                }
            }
        }

        ShelfButton {
            id: close
            objectName: "closeButton"
            anchors.right: parent.right
            anchors.rightMargin: -8
            y: 9
            pal: panel.pal
            quiet: true
            text: Lang.t("Close") + " ×"
            onClicked: panel.closed()
        }
    }

    // The line under the bar. Its yellow part is how far into the book you are, or how much of it has arrived.
    Rectangle {
        id: rule
        z: 4                                // (the page slides under it)
        y: bar.height
        width: panel.width
        height: 1
        color: panel.pal.paperDeep
        Rectangle { objectName: "readerProgress"; visible: !!panel.pal.signal && width > 0; y: -1; width: Math.round(parent.width * panel.shownSoFar); height: 3; color: panel.pal.signal || "transparent" }
    }

    Rectangle {
        id: fetchTrack
        objectName: "fetchBar"
        z: 4
        anchors.top: rule.top
        width: panel.width
        height: 6
        color: panel.pal.paperDeep
        visible: panel.fetching

        Rectangle {
            id: fetchFill
            objectName: "fetchFill"
            width: parent.width * Math.max(0.03, Math.min(1, panel.progress))
            height: parent.height
            color: panel.pal.signal || panel.pal.teal
            Behavior on width {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
        }
    }

    Text {
        objectName: "fetchPct"
        anchors.right: parent.right
        anchors.rightMargin: panel.side
        anchors.top: rule.bottom
        anchors.topMargin: 10
        visible: fetchTrack.visible && panel.progress > 0
        text: Math.round(Math.max(0, Math.min(1, panel.progress)) * 100) + "%"
        textFormat: Text.PlainText
        color: panel.pal.signal || panel.pal.ink
        font.pixelSize: 11
        font.family: panel.pal.labelFamily || "Public Sans"
    }

    // A question or a word about the book. It lies over the top of the page, which stays as it is: a page that became
    // shorter would have the whole book counted again. A word goes by itself after a while, a question stays.
    Rectangle { visible: notes.height > 0; z: 5; anchors.top: rule.bottom; width: panel.width; height: notes.height; color: panel.pal.paper
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: panel.pal.paperDeep }
        MouseArea { anchors.fill: parent; onWheel: function (wheel) { wheel.accepted = true } }
    }
    property bool noteRead: false
    onSaveNoteChanged: { noteRead = false; if (saveNote && !saving) noteTime.restart() }
    onSavingChanged: { noteRead = false; if (saveNote && !saving) noteTime.restart(); else noteTime.stop() }
    Timer { id: noteTime; interval: 12000; onTriggered: panel.noteRead = true }
    Column {
        id: notes
        z: 6
        anchors.top: rule.bottom
        x: panel.side
        width: panel.width - panel.side * 2
        spacing: 8
        topPadding: removeKeptConfirmBox.visible || saveNoteText.visible ? 10 : 0
        bottomPadding: topPadding

        Rectangle {
            id: removeKeptConfirmBox
            objectName: "readerRemoveConfirmBox"
            visible: panel.isKept && panel.confirmingRemoveKept
            width: parent.width
            height: removeKeptConfirmCol.implicitHeight + 16
            radius: panel.pal.square ? 0 : 6
            color: panel.pal.paper
            border.width: 1
            border.color: panel.pal.line

            Column {
                id: removeKeptConfirmCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.margins: 10
                spacing: 6

                ShelfText {
                    objectName: "readerRemoveConfirmText"
                    width: parent.width
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    color: panel.pal.ink
                    font.pixelSize: 12
                    text: Lang.t("Remove this book from Your Shelf? It goes back to Parallel Shelf. This machine stops offering it to others. The copy you downloaded stays here, so it still opens offline.")
                }

                Flow {
                    id: removeKeptConfirmActions
                    width: parent.width
                    spacing: 8

                    ShelfButton {
                        id: confirmRemoveKeptBtn
                        objectName: "readerRemoveConfirmButton"
                        pal: panel.pal
                        compact: true
                        primary: true
                        text: Lang.t("Remove")
                        onClicked: {
                            panel.confirmingRemoveKept = false
                            if (panel.work)
                                panel.removeFromShelfRequested(panel.work)
                        }
                    }

                    ShelfButton {
                        id: cancelRemoveKeptBtn
                        objectName: "readerRemoveCancelButton"
                        pal: panel.pal
                        compact: true
                        text: Lang.t("Cancel")
                        onClicked: {
                            panel.confirmingRemoveKept = false
                            panel.focusReader()
                        }
                    }
                }
            }
        }

        Text {
            id: saveNoteText
            objectName: "readerSaveNote"
            visible: panel.saveNote.length > 0 && !panel.noteRead
            width: parent.width
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 2
            elide: Text.ElideRight
            textFormat: Text.PlainText
            color: panel.pal.ink
            font.pixelSize: 12
            font.family: panel.pal.labelFamily || "Public Sans"
            text: Lang.t(panel.saveNote)
        }
    }

    Item {
        id: readerLoad
        objectName: "readerLoadCircle"
        z: 4
        anchors.top: rule.bottom
        anchors.bottom: turner.top
        anchors.left: rule.left
        anchors.right: rule.right
        visible: panel.fetching
                 || (panel.showingPdf && !panel.textMode && !panel.pdfReady
                     && String(panel.note).indexOf("Could not draw") !== 0)

        Spinner {
            anchors.centerIn: parent
            ink: panel.pal.ink
        }
    }

    // The book lies on the dark screen as a light sheet, from the bar at the top to the one at the bottom.
    readonly property int sheetWidth: Math.min(panel.width - (panel.narrow ? 0 : 48), Math.round(panel.textFontSize * 34) + 120)
    Rectangle { visible: scroll.visible; anchors.top: rule.bottom; anchors.bottom: turner.top; anchors.horizontalCenter: parent.horizontalCenter; width: panel.sheetWidth; color: panel.sheetPal ? panel.sheetPal.white : "transparent" }

    Flickable {
        id: scroll
        objectName: "textScroll"
        anchors.top: rule.bottom
        anchors.bottom: turner.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: panel.sheetWidth - (panel.narrow ? 40 : 112)
        topMargin: 18
        bottomMargin: 18
        contentHeight: body.height
        clip: true
        visible: panel.plainText

        // Plain text on purpose. The book comes from a stranger, so it is
        // never treated as markup.
        Text {
            id: body
            width: scroll.width
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            color: panel.sheetPal.ink
            font.pixelSize: panel.textFontSize
            font.family: "Georgia"
            lineHeight: 1.35
            text: panel.pages[panel.page] || ""         // (for a frame the page number can point past a list of pages that has just become shorter)
        }
    }

    MouseArea {
        id: textWheelArea
        objectName: "textWheelArea"
        anchors.fill: scroll
        z: 1
        visible: scroll.visible
        onPressed: function (mouse) {
            panel.focusReader()
            mouse.accepted = false
        }
        onWheel: function (wheel) {
            panel.handlePageWheel(wheel, scroll)
        }
    }

    Item {
        id: pdfPane
        objectName: "pdfPane"
        z: 2
        anchors.top: rule.bottom
        anchors.bottom: turner.top
        anchors.left: rule.left
        anchors.right: rule.right
        clip: true
        visible: panel.showingPdf && !panel.textMode

        Flickable {
            id: paperPan
            objectName: "pdfPan"
            anchors.fill: parent
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            visible: !panel.scrollPdf
            interactive: panel.showingPdf && !panel.scrollPdf && panel.zoom > 1.02
            contentWidth: width * Math.max(1, panel.zoom)
            contentHeight: height * Math.max(1, panel.zoom)

            Loader {
                id: pdfEngine
                objectName: "pdfEngine"
                width: paperPan.contentWidth
                height: paperPan.contentHeight
                active: panel.showingPdf && !panel.scrollPdf
                source: Qt.resolvedUrl("PdfPages.qml")
                visible: status === Loader.Ready
                onLoaded: sizeItem()
                onWidthChanged: sizeItem()
                onHeightChanged: sizeItem()
                onStatusChanged: {
                    if (status === Loader.Error)
                        console.log("parallel-shelf: PdfPages failed to load")
                }

                function sizeItem() {
                    if (!item) return
                    item.anchors.fill = pdfEngine
                    if (pdfEngine.width > 0) item.width = pdfEngine.width
                    if (pdfEngine.height > 0) item.height = pdfEngine.height
                    item.pageCount = panel.pages.length
                    item.page = panel.page
                    item.failText = panel.note
                    if (String(item.source) !== String(panel.pdfUrl))
                        item.source = panel.pdfUrl
                }
            }
        }

        Loader {
            id: pdfScrollLoader
            objectName: "pdfScrollLoader"
            anchors.fill: parent
            // Switched in onScrollPdfChanged, so the pages are let go before
            // the view is unloaded.
            active: false
            visible: active
            source: Qt.resolvedUrl("PdfScroll.qml")
            onLoaded: {
                item.host = Qt.binding(function () { return panel.pageHost })
                item.pageCount = Qt.binding(function () { return panel.pages.length })
                item.zoom = Qt.binding(function () { return panel.zoom })
                item.sourceReady = Qt.binding(function () { return panel.pageSourceReady })
                Qt.callLater(function () {
                    if (pdfScrollLoader.item) pdfScrollLoader.item.showPage(panel.page)
                })
            }
            onStatusChanged: {
                if (status === Loader.Error)
                    console.log("parallel-shelf: PdfScroll failed to load")
            }
        }

        Connections {
            target: pdfScrollLoader.item
            ignoreUnknownSignals: true
            function onPageShown(index) {
                panel._pageFromScroll = true
                panel.page = index
                panel._pageFromScroll = false
            }
            function onFirstPageDrawn() {
                panel.pdfPageReady()
            }
        }

        MouseArea {
            id: pdfWheelArea
            objectName: "pdfWheelArea"
            anchors.fill: parent
            z: 10
            visible: panel.showingPdf && !panel.scrollPdf && panel.pages.length > 0
            onPressed: function (mouse) {
                panel.focusReader()
                mouse.accepted = false
            }
            onWheel: function (wheel) {
                panel.handlePageWheel(wheel, paperPan)
            }
        }
    }

    Connections {
        target: panel
        function onPageChanged() {
            if (pdfEngine.item)
                pdfEngine.item.page = panel.page
            if (!panel._pageFromScroll && pdfScrollLoader.item)
                pdfScrollLoader.item.showPage(panel.page)
        }
        function onPdfUrlChanged() {
            if (pdfEngine.item && String(pdfEngine.item.source) !== String(panel.pdfUrl))
                pdfEngine.item.source = panel.pdfUrl
            }
        function onPagesChanged() {
            if (pdfEngine.item)
                pdfEngine.item.pageCount = panel.pages.length
        }
        function onNoteChanged() {
            if (pdfEngine.item)
                pdfEngine.item.failText = panel.note
        }
    }

    Connections {
        target: pdfEngine.item
        ignoreUnknownSignals: true
        function onPageReady() {
            panel.pdfPageReady()
        }
    }

    // Never the "PDF" / title card. Mac 0.36.0 showed that cover when
    // the page Image was not Ready even though pageCount was 381.
    Rectangle {
        id: paper
        objectName: "pdfCover"
        z: 1
        anchors.top: rule.bottom
        anchors.bottom: turner.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: panel.sheetWidth
        color: panel.pal.square ? panel.sheetPal.paper : "#f4f1ea"
        border.color: panel.pal.line
        visible: panel.showingPdf && !panel.textMode && panel.pages.length === 0
                && pdfEngine.status !== Loader.Ready
    }

    Item {
        id: textReaderPane
        objectName: "textReaderPane"
        z: 3
        anchors.top: rule.bottom
        anchors.bottom: turner.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: panel.sheetWidth
        visible: panel.inTextReader && textReader.screenCount > 0

        TextReader {
            id: textReader
            anchors.fill: parent
            pal: panel.sheetPal
            fontSize: panel.textFontSize
            layoutWidth: Math.round(panel.width)
            hasPrevChapter: panel.showingEpub && panel.textChapter > 0
            hasNextChapter: panel.showingEpub && panel.textChapter + 1 < panel.textChapters.length
            onScreenIndexChanged: {
                if (panel.inTextReader)
                    jump.text = panel.textJumpText()
            }
            onScreenCountChanged: {
                if (panel.inTextReader)
                    jump.text = panel.textJumpText()
            }
            onPositionChanged: function (blockIndex, screenIndex, screenCount, blockPart) {
                if (panel.inTextReader) {
                    jump.text = panel.textJumpText()
                    if (panel.visible && textReader.layoutReady && !panel.chapterLoading)
                        panel.textPositionChanged(
                            panel.showingEpub ? panel.textChapter : 0,
                            blockIndex,
                            blockPart || 0,
                            screenIndex,
                            Math.round(panel.width)
                        )
                }
            }
            onRequestNextChapter: {
                if (panel.chapterLoading)
                    return
                if (panel.showingEpub && panel.textChapter + 1 < panel.textChapters.length)
                    panel.chapterRequested(panel.textChapter + 1, false)
            }
            onRequestPrevChapter: {
                if (panel.chapterLoading)
                    return
                if (panel.showingEpub && panel.textChapter > 0)
                    panel.chapterRequested(panel.textChapter - 1, true)
            }
        }

        MouseArea {
            id: textReaderWheelArea
            objectName: "textReaderWheelArea"
            anchors.fill: parent
            z: 10
            visible: textReaderPane.visible && !panel.chaptersOpen
            onPressed: function (mouse) {
                panel.focusReader()
                mouse.accepted = false
            }
            // The text scrolls with the trackpad or wheel, line by line.
            onWheel: function (wheel) {
                if (panel.visible && panel.inTextReader)
                    textReader.wheelScroll(wheel)
                wheel.accepted = true
            }
        }
    }

    // Chapter list drawer for multi-chapter EPUBs
    Rectangle {
        id: chapterDrawer
        objectName: "chapterDrawer"
        z: 20
        visible: panel.chaptersOpen && panel.showingEpub && panel.textChapters.length > 0
        anchors.top: rule.bottom
        anchors.bottom: turner.top
        anchors.right: rule.right
        width: Math.min(320, Math.max(220, panel.width * 0.42))
        radius: panel.pal.square ? 0 : 8
        color: panel.pal.white
        clip: true

        Rectangle { width: 1; height: parent.height; z: 1; color: panel.pal.paperDeep }

        MouseArea {
            anchors.fill: parent
        }

        Column {
            anchors.fill: parent
            anchors.margins: 14
            anchors.rightMargin: panel.side     // (its Close stands under the reader's)
            spacing: 8

            Item {
                width: parent.width
                height: 28

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    textFormat: Text.PlainText
                    color: panel.pal.ink
                    font.family: panel.pal.display || "Georgia"
                    font.pixelSize: 17
                    text: Lang.t("Chapters (" + panel.textChapters.length + ")")
                }

                ShelfButton {
                    objectName: "chaptersCloseButton"
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: -8
                    pal: panel.pal
                    quiet: true
                    text: Lang.t("Close") + " ×"
                    onClicked: {
                        panel.chaptersOpen = false
                        panel.focusReader()
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 1
                color: panel.pal.paperDeep
            }

            ListView {
                id: chapterList
                objectName: "chapterListView"
                width: parent.width
                height: Math.max(40, parent.height - 45)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: panel.textChapters
                spacing: 2

                delegate: Rectangle {
                    id: chRow
                    required property var modelData
                    required property int index
                    width: chapterList.width
                    height: 34
                    radius: panel.pal.square ? 0 : 5
                    color: index === panel.textChapter
                           ? Qt.rgba(1, 211 / 255, 40 / 255, 0.10)
                           : (chTap.containsMouse ? panel.pal.paper : "transparent")
                    border.width: index === panel.textChapter ? 1 : 0
                    border.color: panel.pal.teal

                    ShelfText {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        color: panel.pal.ink
                        font.pixelSize: 13
                        text: Lang.t((chRow.modelData && chRow.modelData.title)
                              ? String(chRow.modelData.title)
                              : ("Chapter " + (chRow.index + 1)))
                    }

                    MouseArea {
                        id: chTap
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            panel.chaptersOpen = false
                            panel.chapterRequested(chRow.index, false)
                            panel.focusReader()
                        }
                    }
                }
            }
        }
    }

    Column {
        anchors.centerIn: parent
        width: Math.max(40, Math.min(620, parent.width - 80))
        spacing: 14
        visible: !panel.hasActiveContent

        ShelfText {
            objectName: "readerNoteText"
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            textFormat: Text.PlainText
            color: panel.pal.mute
            font.pixelSize: 18
            text: panel.note
        }

        ShelfText {
            objectName: "readerOtherCopyText"
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            color: panel.pal.mute
            font.pixelSize: 18
            visible: otherBtn.visible
            text: !panel.otherCopy ? ""
                : panel.otherCopy.here ? Lang.t("A copy with the same title and size is already on this computer.")
                                       : Lang.t("Someone else shares a copy with the same title and size.")
        }

        ShelfButton {
            id: otherBtn
            objectName: "readerOtherCopyButton"
            anchors.horizontalCenter: parent.horizontalCenter
            pal: panel.pal
            large: true
            primary: true
            visible: retryBtn.visible && panel.otherCopy !== null
            text: panel.otherCopy && panel.otherCopy.here ? Lang.t("Open that copy") : Lang.t("Try that copy")
            onClicked: panel.retryRequested(panel.otherCopy.work)
        }

        ShelfButton {
            id: retryBtn
            objectName: "readerRetryButton"
            anchors.horizontalCenter: parent.horizontalCenter
            pal: panel.pal
            large: true
            primary: !otherBtn.visible
            visible: panel.canRetry && !panel.fetching && panel.note.length > 0
            text: Lang.t("Retry")
            onClicked: {
                if (panel.work)
                    panel.retryRequested(panel.work)
            }
        }
    }

    // The bar along the bottom: the size on the left, the page in the middle, full screen on the right.
    // Too narrow for that, the page has the first line and the other two the second.
    Item {
        id: turner
        anchors.bottom: parent.bottom
        x: panel.side
        width: panel.width - panel.side * 2
        visible: panel.hasActiveContent
        readonly property bool oneLine: width >= sizes.width + pager.width + fullBtn.width + 40
        readonly property bool twoLines: oneLine || width >= sizes.width + fullBtn.width
        height: oneLine ? 54 : twoLines ? 100 : 144

        Rectangle { visible: turner.visible; x: -panel.side; width: panel.width; height: 1; color: panel.pal.paperDeep }

        Row {
            id: sizes
            objectName: "zoomBar"
            x: turner.twoLines ? (panel.narrow ? -8 : -14) : Math.round((turner.width - width) / 2)
            y: turner.oneLine ? 5 : 50

            ShelfButton {
                objectName: "zoomOutButton"
                pal: panel.pal
                quiet: true
                visible: !panel.sizesText
                enabled: panel.zoom > panel.zoomMin
                text: "−"
                onClicked: {
                    panel.zoomOut()
                    panel.focusReader()
                }
            }
            ShelfButton {
                // the size, and a click on it brings the page back to the width of the screen
                objectName: "fitButton"
                pal: panel.pal
                quiet: true
                width: 56
                visible: !panel.sizesText
                text: Math.round(panel.zoom * 100) + "%"
                onClicked: {
                    panel.fitPage()
                    panel.focusReader()
                }
            }
            ShelfButton {
                objectName: "zoomInButton"
                pal: panel.pal
                quiet: true
                visible: !panel.sizesText
                enabled: panel.zoom < panel.zoomMax
                text: "+"
                onClicked: {
                    panel.zoomIn()
                    panel.focusReader()
                }
            }
            ShelfButton {
                id: fontDecBtn
                objectName: "fontDecreaseButton"
                pal: panel.pal
                quiet: true
                visible: panel.sizesText
                enabled: panel.textFontSize > 12
                text: "A−"
                onClicked: {
                    panel.decreaseFontSize()
                    panel.focusReader()
                }
            }
            ShelfButton {
                id: fontIncBtn
                objectName: "fontIncreaseButton"
                pal: panel.pal
                quiet: true
                visible: panel.sizesText
                enabled: panel.textFontSize < 28
                text: "A+"
                onClicked: {
                    panel.increaseFontSize()
                    panel.focusReader()
                }
            }
            ShelfButton {
                objectName: "nightButton"
                pal: panel.pal
                quiet: true
                visible: panel.sizesText && !!panel.pal && !!panel.pal.night
                active: panel.nightPage
                text: Lang.t("Night")
                onClicked: {
                    panel.nightPageRequested(!panel.nightPage)
                    panel.focusReader()
                }
            }
        }

        Row {
            id: pager
            // in the middle, or as near to it as the two beside it leave
            readonly property real middle: Math.round((turner.width - width) / 2)
            x: turner.oneLine ? Math.max(sizes.x + sizes.width + 20, Math.min(fullBtn.x - width - 6, middle)) : middle
            y: 5
            spacing: 6

            ShelfButton {
                id: prevBtn
                objectName: "prevButton"
                width: 44
                pal: panel.pal
                text: "←"
                enabled: panel.canPrev()
                onClicked: {
                    panel.prevPage("")
                    panel.focusReader()
                }
            }

            // The page you are on. A click on it asks for another.
            Item {
                id: pageSlot
                property bool asking: false
                width: Math.max(150, Math.ceil(pageIndicator.implicitWidth) + 24)
                height: 44

                function ask() {
                    asking = true
                    jump.focusInput()
                    jump.input.selectAll()
                }

                Text {
                    id: pageIndicator
                    objectName: "pageIndicator"
                    anchors.centerIn: parent
                    visible: !pageSlot.asking
                    textFormat: Text.PlainText
                    color: pageArea.containsMouse ? panel.pal.teal : panel.pal.mute
                    font.pixelSize: 12
                    font.family: panel.pal.labelFamily || "Public Sans"
                    text: Lang.t((() => {
                        if (panel.inTextReader) {
                            if (panel.showingEpub && panel.bookPageTotal > 0)
                                return "Page " + panel.textPageNumber() + " of " + panel.bookPageTotal
                            if (panel.countingBookPages)
                                return "Counting pages…"
                            return "Page " + (textReader.screenIndex + 1) + " of " + textReader.screenCount
                        }
                        return "Page " + (panel.page + 1) + " of " + panel.pages.length
                    })())
                    Rectangle { visible: pageArea.enabled; y: parent.height + 2; width: parent.width; height: 1; color: pageArea.containsMouse ? panel.pal.teal : panel.pal.paperDeep }
                }

                MouseArea {
                    id: pageArea
                    objectName: "pageAsk"
                    anchors.fill: parent
                    visible: !pageSlot.asking
                    enabled: !panel.countingBookPages
                    hoverEnabled: true
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: pageSlot.ask()
                }

                ShelfField {
                    id: jump
                    objectName: "pageJump"
                    visible: pageSlot.asking
                    anchors.verticalCenter: parent.verticalCenter
                    x: Math.round((parent.width - width - goBtn.width - 4) / 2)
                    width: 70
                    height: 36
                    family: panel.pal && panel.pal.labelFamily ? panel.pal.labelFamily : "Public Sans"
                    pal: panel.pal
                    placeholder: Lang.t("Page")
                    maximumLength: 5
                    captureNavKeys: true
                    onEscapePressed: panel.focusReader()
                    onEditingChanged: if (!editing) pageSlot.asking = false
                    Component.onCompleted: {
                        if (panel.inTextReader)
                            text = textReader.screenCount ? String(textReader.screenIndex + 1) : ""
                        else
                            text = panel.pages.length ? String(panel.page + 1) : ""
                    }
                    onAccepted: {
                        panel.skipToPage()
                        panel.focusReader()
                    }
                }

                ShelfButton {
                    id: goBtn
                    objectName: "goButton"
                    visible: pageSlot.asking
                    x: jump.x + jump.width + 4
                    pal: panel.pal
                    primary: true
                    text: Lang.t("Go")
                    onClicked: {
                        panel.skipToPage()
                        panel.focusReader()
                    }
                }
            }

            ShelfButton {
                id: nextBtn
                objectName: "nextButton"
                width: 44
                pal: panel.pal
                text: "→"
                enabled: panel.canNext()
                onClicked: {
                    panel.nextPage("")
                    panel.focusReader()
                }
            }
        }

        ShelfButton {
            id: fullBtn
            objectName: "fullScreenButton"
            x: turner.twoLines ? turner.width - width + 8 : Math.round((turner.width - width) / 2)
            y: turner.oneLine ? 5 : turner.twoLines ? 50 : 95
            pal: panel.pal
            quiet: true
            text: Lang.t(panel.fullScreen ? "Exit full screen" : "Full screen")
            onClicked: {
                panel.fullScreen = !panel.fullScreen
                console.log("parallel-shelf: fullscreen " + panel.fullScreen)
                panel.focusReader()
            }
        }
    }
}
