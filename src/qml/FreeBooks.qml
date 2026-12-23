import QtQuick 2.15
import "catalog.js" as Catalog

// Search Project Gutenberg public-domain books, public-domain scans on the Internet
// Archive, or look up legal open-access papers by DOI through OpenAlex. All network
// calls run inside parallel_shelf_core.
Item {
    id: box

    property var pal: ({ paper: "#f3eee4", white: "#fffcf7", line: "#d5cec0", ink: "#1c2321",
                         mute: "#5c675f", teal: "#6a838b", tealDeep: "#4f686f", paperDeep: "#e7dfd0" })
    property var library: null
    property bool picking: false
    property string tab: "books" // "books", "ia" or "doi"

    property bool updatingCatalog: false
    property bool searchingBooks: false
    property bool findingDoi: false
    property bool downloading: false
    property string downloadingId: ""
    property bool downloadingDoi: false
    property bool batchGetting: false
    property string batchKind: "" // "gutenberg", "archive" or "doi"
    property var batchState: null
    property int opGen: 0

    property var bookRows: []
    property var selectedBooks: []
    property var rowErrors: ({})
    property string bookStatus: ""
    property bool bookSearched: false

    property var doiPaper: null
    property var doiBatchErrors: []
    property string doiStatus: ""
    property string failedLandingUrl: ""

    // Internet Archive tab
    property bool searchingIa: false
    property var iaRows: []
    property var iaSelected: []
    property var iaRowErrors: ({})
    property string iaStatus: ""
    property string iaFormat: "epub" // "epub" or "pdf", for every picked book
    readonly property int iaCutoff: Catalog.iaCutoffYear()
    // Covers shown in the rows: identifier -> image source ("" = asked, none yet).
    property var iaCoverSrc: ({})
    property var iaCoverMapped: []
    property int iaCoverGen: 0

    signal batchReady(var items, int failedCount)

    readonly property bool busy: updatingCatalog || searchingBooks || findingDoi || searchingIa
                                 || downloading || batchGetting || !!(library && library.fetchingChain)
    readonly property int doiLineCount: Catalog.parseDoiLines(doiField.text, Catalog.FREE_BATCH_MAX + 1).entries.length

    property alias doiTabButton: doiTabBtn
    property alias bookSearchInput: bookSearchField
    property alias bookSearchButton: bookSearchBtn
    property alias bookStatusLabel: bookStatusText
    property alias selectedCountLabel: selectedCountText
    property alias getSelectedButton: getSelectedBtn
    property alias clearSelectedButton: clearSelectedBtn
    property alias doiInput: doiField
    property alias doiFindButton: doiFindBtn
    property alias doiStatusLabel: doiStatusText
    property alias getPdfButton: getPdfBtn
    property alias landingUrlInput: landingUrlEdit
    property alias closeButton: closeBtn
    property alias iaTabButton: iaTabBtn
    property alias iaSearchInput: iaSearchField
    property alias iaSearchButton: iaSearchBtn
    property alias iaStatusLabel: iaStatusText
    property alias iaListView: iaList
    property alias iaSelectedCountLabel: iaSelectedCountText
    property alias iaGetSelectedButton: iaGetSelectedBtn
    property alias iaClearSelectedButton: iaClearSelectedBtn
    property alias iaEpubButton: iaEpubBtn
    property alias iaPdfButton: iaPdfBtn
    property alias iaFormatNoteLabel: iaFormatNoteText
    property alias iaCreditLabel: iaCreditText

    function open() {
        picking = true
        failedLandingUrl = ""
        focusTab()
    }

    function focusTab() {
        if (tab === "books")
            focusBookSearch()
        else if (tab === "ia")
            focusIaSearch()
        else
            focusDoiField()
    }

    function close() {
        var wasBatch = box.batchGetting
        var partialPaths = (wasBatch && box.batchState && box.batchState.fetched)
            ? Catalog.unsharedStagedPaths(box.batchState.fetched) : []
        opGen++
        if (library && library.fetchingChain
                && typeof library.cancelChainFetch === "function") {
            library.cancelChainFetch()
        }
        if (library && library.batchFreeBookGetting !== undefined)
            library.batchFreeBookGetting = false
        if (partialPaths.length && library && typeof library.discardStagedPaths === "function")
            library.discardStagedPaths(partialPaths)
        updatingCatalog = false
        searchingBooks = false
        searchingIa = false
        findingDoi = false
        downloading = false
        downloadingId = ""
        downloadingDoi = false
        batchGetting = false
        batchKind = ""
        batchState = null
        picking = false
        bookSearchField.focus = false
        iaSearchField.focus = false
        doiField.focus = false
    }

    function focusBookSearch() {
        bookSearchField.focusInput()
        Qt.callLater(function () {
            if (box.picking && box.tab === "books")
                bookSearchField.focusInput()
        })
    }

    function focusIaSearch() {
        iaSearchField.focusInput()
        Qt.callLater(function () {
            if (box.picking && box.tab === "ia")
                iaSearchField.focusInput()
        })
    }

    function focusDoiField() {
        doiField.focusInput()
        Qt.callLater(function () {
            if (box.picking && box.tab === "doi")
                doiField.focusInput()
        })
    }

    function switchTab(nextTab) {
        if (box.busy) return
        tab = nextTab
        focusTab()
    }

    function runBookSearch(gen, query) {
        if (gen !== box.opGen || !box.picking) return
        box.updatingCatalog = false
        box.searchingBooks = true
        box.bookStatus = "Searching…"
        box.library.freeCatalogSearch(query, 30, function (res) {
            if (gen !== box.opGen || !box.picking) return
            box.searchingBooks = false
            box.bookSearched = true
            if (!res.ok) {
                box.bookRows = []
                box.bookStatus = res.error || "Could not search the free book list."
                return
            }
            box.bookRows = res.rows || []
            if (box.bookRows.length === 0) {
                box.bookStatus = Catalog.FREE_BOOKS_EMPTY
            } else {
                box.bookStatus = box.bookRows.length === 1
                    ? "1 book found."
                    : (box.bookRows.length + " books found.")
            }
        })
    }

    function startBookSearch() {
        if (box.busy) return
        var query = String(bookSearchField.text || "").replace(/^\s+|\s+$/g, "")
        if (!query) {
            box.bookStatus = "Type a title or author to search."
            return
        }
        if (!box.library || typeof box.library.freeCatalogSearch !== "function") {
            box.bookStatus = "Free book search is not available right now."
            return
        }
        var gen = ++box.opGen
        if (!box.library.freeCatalogChecked && typeof box.library.freeCatalogUpdate === "function") {
            box.updatingCatalog = true
            box.searchingBooks = true
            box.bookStatus = Catalog.FREE_CATALOG_UPDATING
            box.library.freeCatalogUpdate(false, function (upd) {
                if (gen !== box.opGen || !box.picking) return
                box.updatingCatalog = false
                if (!upd.ok) {
                    box.searchingBooks = false
                    box.bookStatus = upd.error || "Could not get the free book list from Project Gutenberg."
                    return
                }
                box.library.freeCatalogChecked = true
                box.runBookSearch(gen, query)
            })
            return
        }
        box.runBookSearch(gen, query)
    }

    function toggleBookSelection(row) {
        if (box.busy || !row || !row.id) return
        var res = Catalog.toggleBatchSelection(box.selectedBooks, row, Catalog.FREE_BATCH_MAX)
        box.selectedBooks = res.selected
        if (res.capped && res.message) {
            box.bookStatus = res.message
        } else if (box.bookStatus === Catalog.FREE_BATCH_CAP_MSG) {
            box.bookStatus = ""
        }
    }

    function clearSelection() {
        if (box.busy) return
        box.selectedBooks = []
        box.rowErrors = ({})
        if (box.bookStatus === Catalog.FREE_BATCH_CAP_MSG)
            box.bookStatus = ""
    }

    function getGutenbergBook(row) {
        if (box.busy || !row || !row.id) return
        if (!box.library || typeof box.library.startFreeBookFetch !== "function") {
            box.bookStatus = "Download is not available right now."
            return
        }
        box.downloading = true
        box.downloadingId = String(row.id)
        box.downloadingDoi = false
        box.bookStatus = "Downloading “" + row.title + "”…"
        box.library.startFreeBookFetch("gutenberg", String(row.id), row.title || "", row.authors || "", "", false)
    }

    function finishBatchGet() {
        var st = box.batchState
        var kind = box.batchKind
        box.batchGetting = false
        box.batchKind = ""
        box.batchState = null
        box.downloading = false
        box.downloadingId = ""
        box.downloadingDoi = false
        box.findingDoi = false
        if (box.library && box.library.batchFreeBookGetting !== undefined)
            box.library.batchFreeBookGetting = false
        var fetched = (st && st.fetched) ? st.fetched.slice() : []
        var errs = (st && st.errors) ? st.errors : ({})
        var failCount = Object.keys(errs).length
        if (kind === "gutenberg")
            box.rowErrors = errs
        else if (kind === "archive")
            box.iaRowErrors = errs
        if (!fetched.length) {
            if (kind === "doi") {
                box.doiStatus = "None of those DOIs had a free PDF that could be downloaded."
            } else if (kind === "archive") {
                var errKeys = Object.keys(errs)
                box.iaStatus = errKeys.length === 1
                    ? String(errs[errKeys[0]])
                    : "None of the selected books could be downloaded."
            } else {
                box.bookStatus = "None of the selected books could be downloaded."
            }
            return
        }
        if (kind === "gutenberg")
            box.selectedBooks = []
        else if (kind === "archive")
            box.iaSelected = []
        // Fill the review list before the search closes, so whoever watches picking (Main, after
        // Gutenberg Shelf) already sees the batch and keeps the Add form open.
        box.batchReady(fetched, failCount)
        box.picking = false
    }

    function stepBatchGutenberg(gen) {
        if (gen !== box.opGen || !box.picking || !box.batchGetting || box.batchKind !== "gutenberg")
            return
        var st = box.batchState
        if (!st || st.index >= st.queue.length) {
            box.finishBatchGet()
            return
        }
        var cur = st.queue[st.index]
        box.downloading = true
        box.downloadingId = String(cur.id)
        box.downloadingDoi = false
        box.bookStatus = Catalog.batchProgressText("Getting", st.index + 1, st.queue.length, cur.title || ("Book #" + cur.id))
        box.library.startFreeBookFetch("gutenberg", String(cur.id), cur.title || "", cur.authors || "", "", true)
    }

    function startBatchGutenbergGet() {
        if (box.busy || !box.selectedBooks.length) return
        if (!box.library || typeof box.library.startFreeBookFetch !== "function") {
            box.bookStatus = "Download is not available right now."
            return
        }
        var plan = Catalog.createBatchGetPlan(box.selectedBooks, Catalog.FREE_BATCH_MAX)
        if (!plan.items.length) return
        var gen = ++box.opGen
        box.rowErrors = ({})
        box.batchKind = "gutenberg"
        box.batchState = Catalog.createBatchGetState(plan.items)
        box.batchGetting = true
        box.downloading = true
        box.downloadingDoi = false
        if (box.library.batchFreeBookGetting !== undefined)
            box.library.batchFreeBookGetting = true
        box.stepBatchGutenberg(gen)
    }

    // ---- Internet Archive --------------------------------------------------

    function setIaCover(key, url) {
        var next = {}
        var k
        for (k in box.iaCoverSrc) next[k] = box.iaCoverSrc[k]
        next[key] = url
        box.iaCoverSrc = next
    }

    // Covers load one row at a time as rows are drawn (never for rows off screen), through
    // the core; SandboxImages urls are let go when the rows change.
    function requestIaCover(id) {
        var key = String(id || "")
        if (!key || !box.library || typeof box.library.iaCover !== "function") return
        if (Object.prototype.hasOwnProperty.call(box.iaCoverSrc, key)) return
        var gen = box.iaCoverGen
        box.setIaCover(key, "")
        box.library.iaCover(key, function (dataUrl) {
            if (gen !== box.iaCoverGen || !dataUrl) return
            var shown = dataUrl
            if (typeof box.library.sandboxSourceFor === "function") {
                try { shown = String(box.library.sandboxSourceFor(dataUrl) || dataUrl) } catch (e) { shown = dataUrl }
            }
            if (shown !== dataUrl)
                box.iaCoverMapped = box.iaCoverMapped.concat([shown])
            box.setIaCover(key, shown)
        })
    }

    function releaseIaCovers() {
        var mapped = box.iaCoverMapped || []
        box.iaCoverGen++
        box.iaCoverMapped = []
        box.iaCoverSrc = ({})
        if (!mapped.length || !box.library || typeof box.library.sandboxRelease !== "function") return
        var i
        for (i = 0; i < mapped.length; i++) {
            try { box.library.sandboxRelease(mapped[i]) } catch (e) {}
        }
    }

    function startIaSearch() {
        if (box.busy) return
        var query = String(iaSearchField.text || "").replace(/^\s+|\s+$/g, "")
        if (!query) {
            box.iaStatus = "Type a title or author to search."
            return
        }
        if (!box.library || typeof box.library.iaSearch !== "function") {
            box.iaStatus = "Internet Archive search is not available right now."
            return
        }
        var gen = ++box.opGen
        box.searchingIa = true
        box.iaStatus = "Searching…"
        box.library.iaSearch(query, Catalog.FREE_IA_ROWS, function (res) {
            if (gen !== box.opGen || !box.picking) return
            box.searchingIa = false
            box.releaseIaCovers()
            box.iaRowErrors = ({})
            if (!res.ok) {
                box.iaRows = []
                box.iaStatus = res.error || "Could not search the Internet Archive."
                return
            }
            box.iaRows = res.rows || []
            if (box.iaRows.length === 0)
                box.iaStatus = Catalog.FREE_IA_EMPTY
            else
                box.iaStatus = box.iaRows.length === 1 ? "1 book found." : (box.iaRows.length + " books found.")
        })
    }

    function toggleIaSelection(row) {
        if (box.busy || !row || !row.id) return
        var res = Catalog.toggleBatchSelection(box.iaSelected, row, Catalog.FREE_BATCH_MAX)
        box.iaSelected = res.selected
        if (res.capped && res.message) {
            box.iaStatus = res.message
        } else if (box.iaStatus === Catalog.FREE_BATCH_CAP_MSG) {
            box.iaStatus = ""
        }
    }

    function clearIaSelection() {
        if (box.busy) return
        box.iaSelected = []
        box.iaRowErrors = ({})
        if (box.iaStatus === Catalog.FREE_BATCH_CAP_MSG)
            box.iaStatus = ""
    }

    function setIaFormat(format) {
        if (box.busy) return
        box.iaFormat = format === "pdf" ? "pdf" : "epub"
    }

    function stepBatchArchive(gen) {
        if (gen !== box.opGen || !box.picking || !box.batchGetting || box.batchKind !== "archive")
            return
        var st = box.batchState
        if (!st || st.index >= st.queue.length) {
            box.finishBatchGet()
            return
        }
        var cur = st.queue[st.index]
        box.downloading = true
        box.downloadingId = String(cur.id)
        box.downloadingDoi = false
        box.iaStatus = Catalog.batchProgressText("Getting", st.index + 1, st.queue.length, cur.title || String(cur.id))
        box.library.startFreeBookFetch("archive", String(cur.id), cur.title || "", cur.authors || "", "", true, box.iaFormat)
    }

    function startBatchArchiveGet() {
        if (box.busy || !box.iaSelected.length) return
        if (!box.library || typeof box.library.startFreeBookFetch !== "function") {
            box.iaStatus = "Download is not available right now."
            return
        }
        var plan = Catalog.createBatchGetPlan(box.iaSelected, Catalog.FREE_BATCH_MAX)
        if (!plan.items.length) return
        var gen = ++box.opGen
        box.iaRowErrors = ({})
        box.batchKind = "archive"
        box.batchState = Catalog.createBatchGetState(plan.items)
        box.batchGetting = true
        box.downloading = true
        box.downloadingDoi = false
        if (box.library.batchFreeBookGetting !== undefined)
            box.library.batchFreeBookGetting = true
        box.stepBatchArchive(gen)
    }

    Component.onDestruction: releaseIaCovers()

    function stepBatchDoi(gen) {
        if (gen !== box.opGen || !box.picking || !box.batchGetting || box.batchKind !== "doi")
            return
        var st = box.batchState
        if (!st || st.index >= st.queue.length) {
            box.finishBatchGet()
            return
        }
        var cur = st.queue[st.index]
        var label = cur.doi || cur.raw
        if (!cur.valid) {
            var badMsg = "Not a valid DOI."
            box.batchState = Catalog.recordBatchGetResult(st, false, { error: badMsg })
            box.doiBatchErrors = box.doiBatchErrors.concat([{ doi: label, error: badMsg }])
            Qt.callLater(function () { box.stepBatchDoi(gen) })
            return
        }
        box.findingDoi = true
        box.downloading = false
        box.downloadingDoi = true
        box.doiStatus = Catalog.batchProgressText("Getting", st.index + 1, st.queue.length, label)
        box.library.openAccessByDoi(cur.raw, function (res) {
            if (gen !== box.opGen || !box.picking || !box.batchGetting || box.batchKind !== "doi")
                return
            box.findingDoi = false
            if (!res.ok || !res.paper) {
                var err = res.error || "No paper with this DOI was found."
                box.batchState = Catalog.recordBatchGetResult(box.batchState, false, { error: err })
                box.doiBatchErrors = box.doiBatchErrors.concat([{ doi: label, error: err }])
                box.stepBatchDoi(gen)
                return
            }
            var paper = res.paper
            if (!paper.pdfUrls || !paper.pdfUrls.length) {
                box.batchState = Catalog.recordBatchGetResult(box.batchState, false, { error: Catalog.FREE_DOI_NO_COPY })
                box.doiBatchErrors = box.doiBatchErrors.concat([{ doi: paper.title || label, error: Catalog.FREE_DOI_NO_COPY }])
                box.stepBatchDoi(gen)
                return
            }
            box.downloading = true
            box.doiStatus = Catalog.batchProgressText("Getting", box.batchState.index + 1, box.batchState.queue.length, paper.title || label)
            box.library.startFreeBookFetch(
                "doi",
                paper.pdfUrls,
                paper.title || "",
                paper.authors || "",
                paper.landingUrl || "",
                true
            )
        })
    }

    function startBatchDoiGet(parsed) {
        if (box.busy || !parsed || !parsed.entries || !parsed.entries.length) return
        if (!box.library || typeof box.library.openAccessByDoi !== "function"
                || typeof box.library.startFreeBookFetch !== "function") {
            box.doiStatus = "DOI lookup is not available right now."
            return
        }
        var planItems = []
        var i
        for (i = 0; i < parsed.entries.length; i++) {
            var e = parsed.entries[i]
            planItems.push({
                id: e.doi || ("doi-" + i),
                raw: e.raw,
                doi: e.doi,
                valid: e.valid,
                title: e.doi || e.raw,
                authors: ""
            })
        }
        var gen = ++box.opGen
        box.doiPaper = null
        box.failedLandingUrl = ""
        box.doiBatchErrors = []
        box.batchKind = "doi"
        box.batchState = Catalog.createBatchGetState(planItems)
        box.batchGetting = true
        box.downloadingDoi = true
        if (box.library.batchFreeBookGetting !== undefined)
            box.library.batchFreeBookGetting = true
        box.stepBatchDoi(gen)
    }

    function startDoiFind() {
        if (box.busy) return
        var parsed = Catalog.parseDoiLines(doiField.text, Catalog.FREE_BATCH_MAX)
        if (!parsed.entries.length) {
            box.doiStatus = "Enter a DOI to look up a paper."
            return
        }
        if (parsed.entries.length > 1) {
            if (parsed.capped && parsed.message)
                box.doiStatus = parsed.message
            box.startBatchDoiGet(parsed)
            return
        }
        var raw = parsed.entries[0].raw
        if (!box.library || typeof box.library.openAccessByDoi !== "function") {
            box.doiStatus = "DOI lookup is not available right now."
            return
        }
        var gen = ++box.opGen
        box.findingDoi = true
        box.doiPaper = null
        box.doiBatchErrors = []
        box.failedLandingUrl = ""
        box.doiStatus = "Looking up paper…"
        box.library.openAccessByDoi(raw, function (res) {
            if (gen !== box.opGen || !box.picking) return
            box.findingDoi = false
            if (!res.ok || !res.paper) {
                box.doiPaper = null
                box.doiStatus = res.error || "No paper with this DOI was found."
                return
            }
            box.doiPaper = res.paper
            if (!res.paper.pdfUrls || res.paper.pdfUrls.length === 0) {
                box.doiStatus = Catalog.FREE_DOI_NO_COPY
            } else {
                box.doiStatus = "Free copy found."
            }
        })
    }

    function getDoiPdf() {
        if (box.busy || !box.doiPaper) return
        var urls = box.doiPaper.pdfUrls || []
        if (!urls.length) {
            box.doiStatus = Catalog.FREE_DOI_NO_COPY
            return
        }
        if (!box.library || typeof box.library.startFreeBookFetch !== "function") {
            box.doiStatus = "Download is not available right now."
            return
        }
        box.downloading = true
        box.downloadingId = ""
        box.downloadingDoi = true
        box.failedLandingUrl = ""
        box.doiStatus = "Downloading PDF…"
        box.library.startFreeBookFetch(
            "doi",
            urls,
            box.doiPaper.title || "",
            box.doiPaper.authors || "",
            box.doiPaper.landingUrl || "",
            false
        )
    }

    Connections {
        target: box.library
        ignoreUnknownSignals: true
        function onFreeBookReady(stagedPath, size, title, author, sourceLabel) {
            if (box.batchGetting && box.batchState) {
                var gen = box.opGen
                box.downloading = false
                box.downloadingId = ""
                box.batchState = Catalog.recordBatchGetResult(box.batchState, true, {
                    path: stagedPath,
                    size: size,
                    title: title,
                    author: author,
                    sourceLabel: sourceLabel
                })
                if (box.batchKind === "gutenberg")
                    Qt.callLater(function () { box.stepBatchGutenberg(gen) })
                else if (box.batchKind === "archive")
                    Qt.callLater(function () { box.stepBatchArchive(gen) })
                else
                    Qt.callLater(function () { box.stepBatchDoi(gen) })
                return
            }
            box.downloading = false
            box.downloadingId = ""
            box.downloadingDoi = false
            box.picking = false
        }
        function onFreeBookFailed(why, landingUrl) {
            if (box.batchGetting && box.batchState) {
                var gen = box.opGen
                var cur = box.batchState.queue[box.batchState.index]
                var msg = why || (box.batchKind === "doi" ? "Could not download a PDF for this paper." : "Could not download this book.")
                box.downloading = false
                box.downloadingId = ""
                box.batchState = Catalog.recordBatchGetResult(box.batchState, false, { error: msg })
                if (box.batchKind === "gutenberg") {
                    box.rowErrors = box.batchState.errors
                    Qt.callLater(function () { box.stepBatchGutenberg(gen) })
                } else if (box.batchKind === "archive") {
                    box.iaRowErrors = box.batchState.errors
                    Qt.callLater(function () { box.stepBatchArchive(gen) })
                } else {
                    box.doiBatchErrors = box.doiBatchErrors.concat([{
                        doi: cur ? (cur.doi || cur.raw) : "Paper",
                        error: msg
                    }])
                    Qt.callLater(function () { box.stepBatchDoi(gen) })
                }
                return
            }
            var wasDoi = box.downloadingDoi || box.tab === "doi"
            box.downloading = false
            box.downloadingId = ""
            box.downloadingDoi = false
            if (wasDoi) {
                box.doiStatus = why || "Could not download a PDF for this paper."
                box.failedLandingUrl = landingUrl || (box.doiPaper ? (box.doiPaper.landingUrl || "") : "")
            } else if (box.tab === "ia") {
                box.iaStatus = why || "Could not download this book."
            } else {
                box.bookStatus = why || "Could not download this book."
            }
        }
    }

    visible: picking
    focus: picking

    Keys.onEscapePressed: function (event) {
        box.close()
        event.accepted = true
    }

    Rectangle {
        anchors.fill: parent
        color: box.pal ? box.pal.white : "#fffcf7"
        radius: 10
        border.color: box.pal ? box.pal.line : "#d5cec0"

        MouseArea {
            anchors.fill: parent
        }
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16

        Column {
            id: topArea
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: 8

            Text {
                width: parent.width
                textFormat: Text.PlainText
                color: box.pal ? box.pal.ink : "#1c2321"
                font.pixelSize: 18
                font.family: "Georgia"
                text: "Find a free book"
            }

            Flow {
                width: parent.width
                spacing: 8

                ShelfButton {
                    id: booksTabBtn
                    objectName: "shelf.free.tabBooks"
                    pal: box.pal
                    compact: true
                    active: box.tab === "books"
                    enabled: !box.busy
                    text: "Books (Project Gutenberg)"
                    onClicked: box.switchTab("books")
                }

                ShelfButton {
                    id: iaTabBtn
                    objectName: "shelf.free.tabIa"
                    pal: box.pal
                    compact: true
                    active: box.tab === "ia"
                    enabled: !box.busy
                    text: "Internet Archive"
                    onClicked: box.switchTab("ia")
                }

                ShelfButton {
                    id: doiTabBtn
                    objectName: "shelf.free.tabDoi"
                    pal: box.pal
                    compact: true
                    active: box.tab === "doi"
                    enabled: !box.busy
                    text: "Paper by DOI"
                    onClicked: box.switchTab("doi")
                }
            }
        }

        Rectangle {
            id: topRule
            anchors.top: topArea.bottom
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: box.pal ? box.pal.line : "#d5cec0"
        }

        // ---- Part 1: Books (Project Gutenberg) ----------------------------
        Item {
            id: booksPane
            visible: box.tab === "books"
            anchors.top: topRule.bottom
            anchors.topMargin: 10
            anchors.bottom: bottomRule.top
            anchors.bottomMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right

            Row {
                id: bookSearchRow
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 8

                ShelfField {
                    id: bookSearchField
                    objectName: "shelf.free.search"
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(80, parent.width - bookSearchBtn.width - 8)
                    pal: box.pal
                    enabled: !box.busy
                    placeholder: "Title or author"
                    onAccepted: box.startBookSearch()
                }

                ShelfButton {
                    id: bookSearchBtn
                    objectName: "shelf.free.searchBtn"
                    anchors.verticalCenter: parent.verticalCenter
                    pal: box.pal
                    primary: true
                    enabled: !box.busy
                    text: (box.updatingCatalog || box.searchingBooks) ? "Searching…" : "Search"
                    onClicked: box.startBookSearch()
                }
            }

            Item {
                id: bookStatusBox
                anchors.top: bookSearchRow.bottom
                anchors.topMargin: box.bookStatus.length > 0 ? 6 : 0
                anchors.left: parent.left
                anchors.right: parent.right
                height: box.bookStatus.length > 0 ? bookStatusText.implicitHeight : 0

                ShelfText {
                    id: bookStatusText
                    objectName: "shelf.free.bookStatus"
                    anchors.left: parent.left
                    anchors.right: parent.right
                    visible: text.length > 0
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    color: box.pal ? box.pal.tealDeep : "#4f686f"
                    font.pixelSize: 12
                    text: box.bookStatus
                }
            }

            ListView {
                id: bookList
                objectName: "shelf.free.bookList"
                anchors.top: bookStatusBox.bottom
                anchors.topMargin: 6
                anchors.bottom: selectionBar.visible ? selectionBar.top : bookCreditText.top
                anchors.bottomMargin: 8
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 4
                model: box.bookRows

                delegate: Rectangle {
                    id: bookRowItem
                    required property var modelData
                    required property int index

                    readonly property string rowIdStr: modelData ? String(modelData.id) : ""
                    readonly property string langTag: Catalog.showLanguageTag(modelData ? modelData.language : "")
                    readonly property bool thisDownloading: box.downloading && box.downloadingId === rowIdStr
                    readonly property bool isChecked: Catalog.isBatchSelected(box.selectedBooks, rowIdStr)
                    readonly property string rowError: (box.rowErrors && rowIdStr && box.rowErrors[rowIdStr]) ? String(box.rowErrors[rowIdStr]) : ""

                    width: bookList.width
                    height: Math.max(54, rowInfoCol.implicitHeight + 14)
                    radius: 6
                    color: (index % 2 === 0)
                        ? (box.pal ? box.pal.paper : "#f3eee4")
                        : "transparent"

                    Item {
                        id: rowCheck
                        objectName: "shelf.free.check." + (bookRowItem.modelData ? bookRowItem.modelData.id : bookRowItem.index)
                        anchors.left: parent.left
                        anchors.leftMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: parent.height
                        opacity: box.busy ? 0.45 : 1

                        Rectangle {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            radius: 4
                            color: bookRowItem.isChecked
                                ? (box.pal ? box.pal.teal : "#6a838b")
                                : (box.pal ? box.pal.white : "#fffcf7")
                            border.width: 1
                            border.color: bookRowItem.isChecked
                                ? (box.pal ? box.pal.teal : "#6a838b")
                                : (box.pal ? box.pal.line : "#d5cec0")

                            Text {
                                anchors.centerIn: parent
                                visible: bookRowItem.isChecked
                                textFormat: Text.PlainText
                                text: "✓"
                                color: box.pal ? box.pal.white : "#fffcf7"
                                font.pixelSize: 13
                                font.bold: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            enabled: !box.busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: box.toggleBookSelection(bookRowItem.modelData)
                        }
                    }

                    Column {
                        id: rowInfoCol
                        anchors.left: rowCheck.right
                        anchors.leftMargin: 4
                        anchors.right: rowGetBtn.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        ShelfText {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            color: box.pal ? box.pal.ink : "#1c2321"
                            font.pixelSize: 13
                            text: bookRowItem.modelData ? (bookRowItem.modelData.title || "") : ""
                        }

                        Row {
                            width: parent.width
                            spacing: 6
                            clip: true

                            Rectangle {
                                visible: bookRowItem.langTag.length > 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: langBadgeText.implicitWidth + 8
                                height: 16
                                radius: 3
                                color: box.pal ? box.pal.white : "#fffcf7"
                                border.width: 1
                                border.color: box.pal ? box.pal.line : "#d5cec0"

                                ShelfText {
                                    id: langBadgeText
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    color: box.pal ? box.pal.tealDeep : "#4f686f"
                                    font.pixelSize: 10
                                    text: bookRowItem.langTag
                                }
                            }

                            ShelfText {
                                width: Math.max(0, parent.width - (bookRowItem.langTag.length > 0 ? (langBadgeText.implicitWidth + 14) : 0))
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                color: box.pal ? box.pal.mute : "#5c675f"
                                font.pixelSize: 11
                                text: bookRowItem.modelData ? (bookRowItem.modelData.authors || "") : ""
                            }
                        }

                        Text {
                            objectName: "shelf.free.rowError." + (bookRowItem.modelData ? bookRowItem.modelData.id : bookRowItem.index)
                            visible: bookRowItem.rowError.length > 0
                            width: parent.width
                            wrapMode: Text.WordWrap
                            textFormat: Text.PlainText
                            color: "#8f3224"
                            font.pixelSize: 11
                            text: bookRowItem.rowError
                        }
                    }

                    ShelfButton {
                        id: rowGetBtn
                        objectName: "shelf.free.get." + (bookRowItem.modelData ? bookRowItem.modelData.id : bookRowItem.index)
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        pal: box.pal
                        compact: true
                        enabled: !box.busy
                        text: bookRowItem.thisDownloading ? "Downloading…" : "Get"
                        onClicked: box.getGutenbergBook(bookRowItem.modelData)
                    }
                }
            }

            Rectangle {
                id: selectionBar
                objectName: "shelf.free.selectionBar"
                visible: box.selectedBooks.length > 0 || (box.batchGetting && box.batchKind === "gutenberg")
                anchors.bottom: bookCreditText.top
                anchors.bottomMargin: 6
                anchors.left: parent.left
                anchors.right: parent.right
                height: visible ? (selectionFlow.implicitHeight + 10) : 0
                radius: 6
                color: box.pal ? box.pal.paper : "#f3eee4"
                border.width: 1
                border.color: box.pal ? box.pal.line : "#d5cec0"

                Flow {
                    id: selectionFlow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 8
                    spacing: 8

                    Text {
                        id: selectedCountText
                        objectName: "shelf.free.selectedCount"
                        height: 44
                        verticalAlignment: Text.AlignVCenter
                        textFormat: Text.PlainText
                        color: box.pal ? box.pal.ink : "#1c2321"
                        font.pixelSize: 13
                        text: box.selectedBooks.length + " selected"
                    }

                    ShelfButton {
                        id: getSelectedBtn
                        objectName: "shelf.free.getSelected"
                        pal: box.pal
                        primary: true
                        compact: true
                        enabled: !box.busy && box.selectedBooks.length > 0
                        text: (box.batchGetting && box.batchKind === "gutenberg")
                            ? "Getting…"
                            : Catalog.batchGetButtonLabel(box.selectedBooks.length)
                        onClicked: box.startBatchGutenbergGet()
                    }

                    ShelfButton {
                        id: clearSelectedBtn
                        objectName: "shelf.free.clearSelected"
                        pal: box.pal
                        compact: true
                        enabled: !box.busy && box.selectedBooks.length > 0
                        text: "Clear"
                        onClicked: box.clearSelection()
                    }
                }
            }

            ShelfText {
                id: bookCreditText
                objectName: "shelf.free.bookCredit"
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                color: box.pal ? box.pal.mute : "#5c675f"
                font.pixelSize: 11
                text: Catalog.FREE_BOOKS_CREDIT
            }
        }

        // ---- Part 2: Books (Internet Archive) -----------------------------
        Item {
            id: iaPane
            visible: box.tab === "ia"
            anchors.top: topRule.bottom
            anchors.topMargin: 10
            anchors.bottom: bottomRule.top
            anchors.bottomMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right

            Row {
                id: iaSearchRow
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 8

                ShelfField {
                    id: iaSearchField
                    objectName: "shelf.free.ia.search"
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(80, parent.width - iaSearchBtn.width - 8)
                    pal: box.pal
                    enabled: !box.busy
                    placeholder: "Title or author"
                    onAccepted: box.startIaSearch()
                }

                ShelfButton {
                    id: iaSearchBtn
                    objectName: "shelf.free.ia.searchBtn"
                    anchors.verticalCenter: parent.verticalCenter
                    pal: box.pal
                    primary: true
                    enabled: !box.busy
                    text: box.searchingIa ? "Searching…" : "Search"
                    onClicked: box.startIaSearch()
                }
            }

            Item {
                id: iaStatusBox
                anchors.top: iaSearchRow.bottom
                anchors.topMargin: box.iaStatus.length > 0 ? 6 : 0
                anchors.left: parent.left
                anchors.right: parent.right
                height: box.iaStatus.length > 0 ? iaStatusText.implicitHeight : 0

                Text {
                    id: iaStatusText
                    objectName: "shelf.free.ia.status"
                    anchors.left: parent.left
                    anchors.right: parent.right
                    visible: text.length > 0
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    color: box.pal ? box.pal.tealDeep : "#4f686f"
                    font.pixelSize: 12
                    text: box.iaStatus
                }
            }

            ListView {
                id: iaList
                objectName: "shelf.free.ia.list"
                anchors.top: iaStatusBox.bottom
                anchors.topMargin: 6
                anchors.bottom: iaSelectionBar.visible ? iaSelectionBar.top : iaCreditText.top
                anchors.bottomMargin: 8
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: 4
                model: box.iaRows

                delegate: Rectangle {
                    id: iaRowItem
                    required property var modelData
                    required property int index

                    readonly property string rowIdStr: modelData ? String(modelData.id) : ""
                    readonly property string langTag: Catalog.iaLanguageTag(modelData ? modelData.language : "")
                    readonly property bool isChecked: Catalog.isBatchSelected(box.iaSelected, rowIdStr)
                    readonly property bool thisDownloading: box.downloading && box.batchKind === "archive"
                                                            && box.downloadingId === rowIdStr
                    readonly property string rowError: (box.iaRowErrors && rowIdStr && box.iaRowErrors[rowIdStr]) ? String(box.iaRowErrors[rowIdStr]) : ""
                    readonly property string coverSource: (box.iaCoverSrc && rowIdStr && box.iaCoverSrc[rowIdStr]) ? String(box.iaCoverSrc[rowIdStr]) : ""

                    width: iaList.width
                    height: Math.max(64, iaInfoCol.implicitHeight + 14)
                    radius: 6
                    color: (index % 2 === 0)
                        ? (box.pal ? box.pal.paper : "#f3eee4")
                        : "transparent"

                    Component.onCompleted: box.requestIaCover(rowIdStr)

                    MouseArea {
                        objectName: "shelf.free.ia.row." + iaRowItem.rowIdStr
                        anchors.fill: parent
                        enabled: !box.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: box.toggleIaSelection(iaRowItem.modelData)
                    }

                    Item {
                        id: iaRowCheck
                        objectName: "shelf.free.ia.check." + iaRowItem.rowIdStr
                        anchors.left: parent.left
                        anchors.leftMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: 34
                        height: parent.height
                        opacity: box.busy ? 0.45 : 1

                        Rectangle {
                            anchors.centerIn: parent
                            width: 20
                            height: 20
                            radius: 4
                            color: iaRowItem.isChecked
                                ? (box.pal ? box.pal.teal : "#6a838b")
                                : (box.pal ? box.pal.white : "#fffcf7")
                            border.width: 1
                            border.color: iaRowItem.isChecked
                                ? (box.pal ? box.pal.teal : "#6a838b")
                                : (box.pal ? box.pal.line : "#d5cec0")

                            Text {
                                anchors.centerIn: parent
                                visible: iaRowItem.isChecked
                                textFormat: Text.PlainText
                                text: "✓"
                                color: box.pal ? box.pal.white : "#fffcf7"
                                font.pixelSize: 13
                                font.bold: true
                            }
                        }
                    }

                    Rectangle {
                        id: iaCoverFrame
                        anchors.left: iaRowCheck.right
                        anchors.leftMargin: 2
                        anchors.verticalCenter: parent.verticalCenter
                        width: 36
                        height: 52
                        radius: 3
                        color: box.pal ? box.pal.paperDeep : "#e7dfd0"
                        border.width: 1
                        border.color: box.pal ? box.pal.line : "#d5cec0"
                        clip: true

                        Image {
                            objectName: "shelf.free.ia.cover." + iaRowItem.rowIdStr
                            anchors.fill: parent
                            anchors.margins: 1
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            sourceSize.height: 104
                            visible: status === Image.Ready
                            source: iaRowItem.coverSource
                        }
                    }

                    Column {
                        id: iaInfoCol
                        anchors.left: iaCoverFrame.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            textFormat: Text.PlainText
                            color: box.pal ? box.pal.ink : "#1c2321"
                            font.pixelSize: 13
                            text: iaRowItem.modelData ? (iaRowItem.modelData.title || "") : ""
                        }

                        Row {
                            width: parent.width
                            spacing: 6
                            clip: true

                            Rectangle {
                                visible: iaRowItem.langTag.length > 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: iaLangText.implicitWidth + 8
                                height: 16
                                radius: 3
                                color: box.pal ? box.pal.white : "#fffcf7"
                                border.width: 1
                                border.color: box.pal ? box.pal.line : "#d5cec0"

                                Text {
                                    id: iaLangText
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    color: box.pal ? box.pal.tealDeep : "#4f686f"
                                    font.pixelSize: 10
                                    text: iaRowItem.langTag
                                }
                            }

                            Text {
                                objectName: "shelf.free.ia.meta." + iaRowItem.rowIdStr
                                width: Math.max(0, parent.width - (iaRowItem.langTag.length > 0 ? (iaLangText.implicitWidth + 14) : 0))
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideRight
                                textFormat: Text.PlainText
                                color: box.pal ? box.pal.mute : "#5c675f"
                                font.pixelSize: 11
                                text: Catalog.iaRowMeta(iaRowItem.modelData)
                            }
                        }

                        Text {
                            visible: iaRowItem.thisDownloading
                            width: parent.width
                            textFormat: Text.PlainText
                            color: box.pal ? box.pal.tealDeep : "#4f686f"
                            font.pixelSize: 11
                            text: "Getting…"
                        }

                        Text {
                            objectName: "shelf.free.ia.rowError." + iaRowItem.rowIdStr
                            visible: iaRowItem.rowError.length > 0
                            width: parent.width
                            wrapMode: Text.WordWrap
                            textFormat: Text.PlainText
                            color: "#8f3224"
                            font.pixelSize: 11
                            text: iaRowItem.rowError
                        }
                    }
                }
            }

            Rectangle {
                id: iaSelectionBar
                objectName: "shelf.free.ia.selectionBar"
                visible: box.iaSelected.length > 0 || (box.batchGetting && box.batchKind === "archive")
                anchors.bottom: iaCreditText.top
                anchors.bottomMargin: 6
                anchors.left: parent.left
                anchors.right: parent.right
                height: visible ? (iaSelectionCol.implicitHeight + 12) : 0
                radius: 6
                color: box.pal ? box.pal.paper : "#f3eee4"
                border.width: 1
                border.color: box.pal ? box.pal.line : "#d5cec0"

                Column {
                    id: iaSelectionCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.margins: 8
                    spacing: 4

                    Flow {
                        width: parent.width
                        spacing: 8

                        Text {
                            id: iaSelectedCountText
                            objectName: "shelf.free.ia.selectedCount"
                            height: 44
                            verticalAlignment: Text.AlignVCenter
                            textFormat: Text.PlainText
                            color: box.pal ? box.pal.ink : "#1c2321"
                            font.pixelSize: 13
                            text: box.iaSelected.length + " selected"
                        }

                        ShelfButton {
                            id: iaEpubBtn
                            objectName: "shelf.free.ia.formatEpub"
                            pal: box.pal
                            compact: true
                            active: box.iaFormat === "epub"
                            enabled: !box.busy
                            text: "EPUB"
                            onClicked: box.setIaFormat("epub")
                        }

                        ShelfButton {
                            id: iaPdfBtn
                            objectName: "shelf.free.ia.formatPdf"
                            pal: box.pal
                            compact: true
                            active: box.iaFormat === "pdf"
                            enabled: !box.busy
                            text: "PDF"
                            onClicked: box.setIaFormat("pdf")
                        }

                        ShelfButton {
                            id: iaGetSelectedBtn
                            objectName: "shelf.free.ia.getSelected"
                            pal: box.pal
                            primary: true
                            compact: true
                            enabled: !box.busy && box.iaSelected.length > 0
                            text: (box.batchGetting && box.batchKind === "archive")
                                ? "Getting…"
                                : Catalog.batchGetButtonLabel(box.iaSelected.length)
                            onClicked: box.startBatchArchiveGet()
                        }

                        ShelfButton {
                            id: iaClearSelectedBtn
                            objectName: "shelf.free.ia.clearSelected"
                            pal: box.pal
                            compact: true
                            enabled: !box.busy && box.iaSelected.length > 0
                            text: "Clear"
                            onClicked: box.clearIaSelection()
                        }
                    }

                    Text {
                        id: iaFormatNoteText
                        objectName: "shelf.free.ia.formatNote"
                        width: parent.width
                        wrapMode: Text.WordWrap
                        textFormat: Text.PlainText
                        color: box.pal ? box.pal.mute : "#5c675f"
                        font.pixelSize: 11
                        text: Catalog.iaFormatNote(box.iaFormat)
                    }
                }
            }

            Text {
                id: iaCreditText
                objectName: "shelf.free.ia.credit"
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                color: box.pal ? box.pal.mute : "#5c675f"
                font.pixelSize: 11
                text: Catalog.iaCreditLine(box.iaCutoff)
            }
        }

        // ---- Part 3: Paper by DOI (OpenAlex) ------------------------------
        Item {
            id: doiPane
            visible: box.tab === "doi"
            anchors.top: topRule.bottom
            anchors.topMargin: 10
            anchors.bottom: bottomRule.top
            anchors.bottomMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right

            Row {
                id: doiSearchRow
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: 8

                FocusScope {
                    id: doiField
                    objectName: "shelf.free.doi"
                    property alias text: doiEdit.text
                    property string placeholder: "10.1038/nature12373 (or one DOI per line)"
                    function focusInput() { doiEdit.forceActiveFocus() }
                    width: Math.max(80, parent.width - doiFindBtn.width - 8)
                    height: 60
                    enabled: !box.busy

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        color: box.pal ? box.pal.white : "#fffcf7"
                        border.width: doiEdit.activeFocus ? 2 : 1
                        border.color: doiEdit.activeFocus
                            ? (box.pal ? box.pal.teal : "#6a838b")
                            : (box.pal ? box.pal.line : "#d5cec0")
                    }

                    Flickable {
                        id: doiEditFlick
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true
                        contentWidth: width
                        contentHeight: Math.max(height, doiEdit.contentHeight)
                        boundsBehavior: Flickable.StopAtBounds

                        TextEdit {
                            id: doiEdit
                            objectName: "shelf.free.doi.input"
                            focus: true
                            width: doiEditFlick.width
                            height: Math.max(doiEditFlick.height, contentHeight)
                            color: box.pal ? box.pal.ink : "#1c2321"
                            selectionColor: box.pal ? box.pal.teal : "#6a838b"
                            font.pixelSize: 13
                            wrapMode: TextEdit.WrapAnywhere
                            selectByMouse: true
                            textFormat: TextEdit.PlainText
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            text: doiField.placeholder
                            textFormat: Text.PlainText
                            color: box.pal ? box.pal.mute : "#5c675f"
                            font.pixelSize: 13
                            elide: Text.ElideRight
                            visible: doiEdit.text.length === 0
                        }
                    }
                }

                ShelfButton {
                    id: doiFindBtn
                    objectName: "shelf.free.doiFind"
                    anchors.top: parent.top
                    pal: box.pal
                    primary: true
                    enabled: !box.busy
                    text: (box.batchGetting && box.batchKind === "doi")
                        ? "Getting…"
                        : (box.findingDoi
                           ? "Finding…"
                           : (box.doiLineCount > 1
                              ? ("Get " + Math.min(Catalog.FREE_BATCH_MAX, box.doiLineCount) + " papers")
                              : "Find"))
                    onClicked: box.startDoiFind()
                }
            }

            Item {
                id: doiStatusBox
                anchors.top: doiSearchRow.bottom
                anchors.topMargin: box.doiStatus.length > 0 ? 6 : 0
                anchors.left: parent.left
                anchors.right: parent.right
                height: box.doiStatus.length > 0 ? doiStatusText.implicitHeight : 0

                ShelfText {
                    id: doiStatusText
                    objectName: "shelf.free.doiStatus"
                    anchors.left: parent.left
                    anchors.right: parent.right
                    visible: text.length > 0
                    wrapMode: Text.WordWrap
                    textFormat: Text.PlainText
                    color: box.pal ? box.pal.tealDeep : "#4f686f"
                    font.pixelSize: 12
                    text: box.doiStatus
                }
            }

            Flickable {
                id: doiBodyFlick
                anchors.top: doiStatusBox.bottom
                anchors.topMargin: 8
                anchors.bottom: doiCreditText.top
                anchors.bottomMargin: 8
                anchors.left: parent.left
                anchors.right: parent.right
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: doiCardCol.implicitHeight

                Column {
                    id: doiCardCol
                    width: doiBodyFlick.width
                    spacing: 8

                    Rectangle {
                        visible: box.doiPaper !== null
                        width: parent.width
                        height: paperInfoCol.implicitHeight + 24
                        radius: 8
                        color: box.pal ? box.pal.paper : "#f3eee4"
                        border.width: 1
                        border.color: box.pal ? box.pal.line : "#d5cec0"

                        Column {
                            id: paperInfoCol
                            x: 12
                            y: 12
                            width: parent.width - 24
                            spacing: 6

                            ShelfText {
                                objectName: "shelf.free.doiTitle"
                                width: parent.width
                                wrapMode: Text.WordWrap
                                textFormat: Text.PlainText
                                color: box.pal ? box.pal.ink : "#1c2321"
                                font.pixelSize: 14
                                font.bold: true
                                text: box.doiPaper ? (box.doiPaper.title || "Untitled paper") : ""
                            }

                            ShelfText {
                                objectName: "shelf.free.doiAuthors"
                                visible: text.length > 0
                                width: parent.width
                                wrapMode: Text.WordWrap
                                textFormat: Text.PlainText
                                color: box.pal ? box.pal.mute : "#5c675f"
                                font.pixelSize: 12
                                text: box.doiPaper ? (box.doiPaper.authors || "") : ""
                            }

                            ShelfText {
                                objectName: "shelf.free.doiYear"
                                visible: !!(box.doiPaper && box.doiPaper.year > 0)
                                width: parent.width
                                textFormat: Text.PlainText
                                color: box.pal ? box.pal.mute : "#5c675f"
                                font.pixelSize: 12
                                text: (box.doiPaper && box.doiPaper.year > 0) ? String(box.doiPaper.year) : ""
                            }

                            ShelfButton {
                                id: getPdfBtn
                                objectName: "shelf.free.getPdf"
                                visible: !!(box.doiPaper && box.doiPaper.pdfUrls && box.doiPaper.pdfUrls.length > 0)
                                pal: box.pal
                                primary: true
                                enabled: !box.busy
                                text: box.downloadingDoi ? "Downloading…" : "Get PDF"
                                onClicked: box.getDoiPdf()
                            }

                            ShelfText {
                                objectName: "shelf.free.noFreeCopy"
                                visible: !!(box.doiPaper && (!box.doiPaper.pdfUrls || box.doiPaper.pdfUrls.length === 0))
                                width: parent.width
                                wrapMode: Text.WordWrap
                                textFormat: Text.PlainText
                                color: box.pal ? box.pal.mute : "#5c675f"
                                font.pixelSize: 12
                                text: Catalog.FREE_DOI_NO_COPY
                            }
                        }
                    }

                    Column {
                        visible: box.doiBatchErrors.length > 0
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: box.doiBatchErrors
                            Rectangle {
                                required property var modelData
                                width: doiCardCol.width
                                height: doiErrCol.implicitHeight + 12
                                radius: 6
                                color: box.pal ? box.pal.paper : "#f3eee4"
                                border.width: 1
                                border.color: box.pal ? box.pal.line : "#d5cec0"

                                Column {
                                    id: doiErrCol
                                    x: 10
                                    y: 6
                                    width: parent.width - 20
                                    spacing: 2

                                    Text {
                                        width: parent.width
                                        elide: Text.ElideRight
                                        textFormat: Text.PlainText
                                        color: box.pal ? box.pal.ink : "#1c2321"
                                        font.pixelSize: 12
                                        text: modelData ? (modelData.doi || "") : ""
                                    }
                                    Text {
                                        width: parent.width
                                        wrapMode: Text.WordWrap
                                        textFormat: Text.PlainText
                                        color: "#8f3224"
                                        font.pixelSize: 11
                                        text: modelData ? (modelData.error || "") : ""
                                    }
                                }
                            }
                        }
                    }

                    Column {
                        visible: box.failedLandingUrl.length > 0
                        width: parent.width
                        spacing: 4

                        ShelfText {
                            width: parent.width
                            wrapMode: Text.WordWrap
                            textFormat: Text.PlainText
                            color: box.pal ? box.pal.mute : "#5c675f"
                            font.pixelSize: 12
                            text: "Paper page (copy to open in your browser):"
                        }

                        Rectangle {
                            width: parent.width
                            height: landingUrlEdit.contentHeight + 16
                            radius: 6
                            color: box.pal ? box.pal.white : "#fffcf7"
                            border.width: 1
                            border.color: box.pal ? box.pal.line : "#d5cec0"

                            TextEdit {
                                id: landingUrlEdit
                                objectName: "shelf.free.landingUrl"
                                x: 8
                                y: 8
                                width: parent.width - 16
                                readOnly: true
                                selectByMouse: true
                                wrapMode: TextEdit.WrapAnywhere
                                textFormat: TextEdit.PlainText
                                color: box.pal ? box.pal.ink : "#1c2321"
                                selectionColor: box.pal ? box.pal.teal : "#6a838b"
                                font.pixelSize: 12
                                font.family: "Public Sans"
                                text: box.failedLandingUrl
                            }
                        }
                    }
                }
            }

            ShelfText {
                id: doiCreditText
                objectName: "shelf.free.doiCredit"
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                wrapMode: Text.WordWrap
                textFormat: Text.PlainText
                color: box.pal ? box.pal.mute : "#5c675f"
                font.pixelSize: 11
                text: Catalog.FREE_DOI_CREDIT
            }
        }

        Rectangle {
            id: bottomRule
            anchors.bottom: footer.top
            anchors.bottomMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: box.pal ? box.pal.line : "#d5cec0"
        }

        Item {
            id: footer
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 44

            ShelfButton {
                id: closeBtn
                objectName: "shelf.free.close"
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                pal: box.pal
                text: (box.downloading || box.batchGetting) ? "Cancel" : "Close"
                onClicked: box.close()
            }
        }
    }
}
