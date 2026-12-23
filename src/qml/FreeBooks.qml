import QtQuick 2.15
import "catalog.js" as Catalog

// Search Project Gutenberg public-domain books or look up legal open-access
// papers by DOI through OpenAlex. All network calls run inside parallel_shelf_core.
Item {
    id: box

    property var pal: ({ paper: "#f3eee4", white: "#fffcf7", line: "#d5cec0", ink: "#1c2321",
                         mute: "#5c675f", teal: "#6a838b", tealDeep: "#4f686f", paperDeep: "#e7dfd0" })
    property var library: null
    property bool picking: false
    property string tab: "books" // "books" or "doi"

    property bool updatingCatalog: false
    property bool searchingBooks: false
    property bool findingDoi: false
    property bool downloading: false
    property string downloadingId: ""
    property bool downloadingDoi: false
    property int opGen: 0

    property var bookRows: []
    property string bookStatus: ""
    property bool bookSearched: false

    property var doiPaper: null
    property string doiStatus: ""
    property string failedLandingUrl: ""

    readonly property bool busy: updatingCatalog || searchingBooks || findingDoi
                                 || downloading || !!(library && library.fetchingChain)

    property alias doiTabButton: doiTabBtn
    property alias bookSearchInput: bookSearchField
    property alias bookSearchButton: bookSearchBtn
    property alias bookStatusLabel: bookStatusText
    property alias doiInput: doiField
    property alias doiFindButton: doiFindBtn
    property alias doiStatusLabel: doiStatusText
    property alias getPdfButton: getPdfBtn
    property alias landingUrlInput: landingUrlEdit
    property alias closeButton: closeBtn

    function open() {
        picking = true
        failedLandingUrl = ""
        if (tab === "books")
            focusBookSearch()
        else
            focusDoiField()
    }

    function close() {
        opGen++
        if (library && library.fetchingChain
                && typeof library.cancelChainFetch === "function") {
            library.cancelChainFetch()
        }
        updatingCatalog = false
        searchingBooks = false
        findingDoi = false
        downloading = false
        downloadingId = ""
        downloadingDoi = false
        picking = false
        bookSearchField.focus = false
        doiField.focus = false
    }

    function focusBookSearch() {
        bookSearchField.focusInput()
        Qt.callLater(function () {
            if (box.picking && box.tab === "books")
                bookSearchField.focusInput()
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
        if (tab === "books")
            focusBookSearch()
        else
            focusDoiField()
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
        box.library.startFreeBookFetch("gutenberg", String(row.id), row.title || "", row.authors || "", "")
    }

    function startDoiFind() {
        if (box.busy) return
        var raw = String(doiField.text || "").replace(/^\s+|\s+$/g, "")
        if (!raw) {
            box.doiStatus = "Enter a DOI to look up a paper."
            return
        }
        if (!box.library || typeof box.library.openAccessByDoi !== "function") {
            box.doiStatus = "DOI lookup is not available right now."
            return
        }
        var gen = ++box.opGen
        box.findingDoi = true
        box.doiPaper = null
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
            box.doiPaper.landingUrl || ""
        )
    }

    Connections {
        target: box.library
        ignoreUnknownSignals: true
        function onFreeBookReady() {
            box.downloading = false
            box.downloadingId = ""
            box.downloadingDoi = false
            box.picking = false
        }
        function onFreeBookFailed(why, landingUrl) {
            var wasDoi = box.downloadingDoi || box.tab === "doi"
            box.downloading = false
            box.downloadingId = ""
            box.downloadingDoi = false
            if (wasDoi) {
                box.doiStatus = why || "Could not download a PDF for this paper."
                box.failedLandingUrl = landingUrl || (box.doiPaper ? (box.doiPaper.landingUrl || "") : "")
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
                anchors.bottom: bookCreditText.top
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

                    readonly property string langTag: Catalog.showLanguageTag(modelData ? modelData.language : "")
                    readonly property bool thisDownloading: box.downloading && box.downloadingId === String(modelData ? modelData.id : "")

                    width: bookList.width
                    height: 54
                    radius: 6
                    color: (index % 2 === 0)
                        ? (box.pal ? box.pal.paper : "#f3eee4")
                        : "transparent"

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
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

        // ---- Part 2: Paper by DOI (OpenAlex) ------------------------------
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

                ShelfField {
                    id: doiField
                    objectName: "shelf.free.doi"
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(80, parent.width - doiFindBtn.width - 8)
                    pal: box.pal
                    enabled: !box.busy
                    placeholder: "10.1038/nature12373 or https://doi.org/…"
                    onAccepted: box.startDoiFind()
                }

                ShelfButton {
                    id: doiFindBtn
                    objectName: "shelf.free.doiFind"
                    anchors.verticalCenter: parent.verticalCenter
                    pal: box.pal
                    primary: true
                    enabled: !box.busy
                    text: box.findingDoi ? "Finding…" : "Find"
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
                text: box.downloading ? "Cancel" : "Close"
                onClicked: box.close()
            }
        }
    }
}
