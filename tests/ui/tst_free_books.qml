import QtQuick 2.15
import QtTest 1.2
import QtCore
import "../../src/qml"
import "../../src/qml/catalog.js" as Catalog
import "bytes.js" as Bytes

// Screen tests for "Find a free book" (Project Gutenberg, Internet Archive, OpenAlex by DOI).
Item {
    id: bench
    width: 1280
    height: 680

    readonly property string dir: "/tmp/parallel-shelf-tests"
    readonly property string epubPath: dir + "/pride-and-prejudice-pg1342-noimages.epub"
    readonly property string pdfPath: dir + "/farewell-to-westphalia-foss-edition.pdf"

    Component { id: networkMaker; FakeNetwork {} }
    Component { id: installMaker; Install {} }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }

    TestCase {
        id: check
        name: "FreeBooks"
        when: windowShown

        property var network: null
        property var memory: null

        function initTestCase() {
            Qt.application.organization = "parallel-shelf-tests"
            Qt.application.domain = "parallel-shelf.test"
            memory = memoryMaker.createObject(bench)
        }

        function forget() {
            memory.setValue("catalog", "")
            memory.setValue("shelf", "")
            memory.setValue("locals", "")
            memory.setValue("holds", "")
            memory.setValue("epoch", "")
            memory.setValue("downloaded", "")
            memory.setValue("textFontSize", 17)
            memory.setValue("readingPositions", "")
            memory.setValue("overrides", "")
            memory.setValue("withdrawn", "")
            memory.setValue("kept", "")
            memory.sync()
        }

        function init() {
            forget()
            network = createTemporaryObject(networkMaker, bench)
        }

        function cleanup() {
            compare(network.mistakes, [], "calls the real modules would refuse")
        }

        function install(options) {
            var made = createTemporaryObject(installMaker, bench, { network: network })
            var name
            for (name in options || {}) made.basecamp[name] = options[name]
            return made
        }

        // Core calls go out on the next tick (core call queue): wait until the
        // held call has reached the fake before letting it answer.
        function flushFree(person, count) {
            tryVerify(function () { return person.basecamp.heldFreeBookSteps.length >= (count || 1) }, 5000,
                      "the free-book call reached the core")
            person.basecamp.flushFreeBookCalls(count)
        }

        function openFreeBooks(person) {
            waitForRendering(person.shelf.gutenbergButton)
            mouseClick(person.shelf.gutenbergButton)
            tryVerify(function () {
                return person.shelf.uploadPanel.picking
                    && person.shelf.uploadPanel.picker
                    && person.shelf.uploadPanel.picker.bookSearchInput !== undefined
            }, 3000, "FreeBooks panel opens")
            waitForRendering(person.shelf.uploadPanel.picker)
            return person.shelf.uploadPanel.picker
        }

        function test_gutenberg_search_get_fills_add_form_and_enables_share() {
            var rows = [
                { id: 1342, title: "Pride and Prejudice", authors: "Austen, Jane, 1775-1817", language: "en", issued: "1998-06-01" },
                { id: 17489, title: "Les Misérables", authors: "Hugo, Victor, 1802-1885", language: "fr", issued: "2006-01-01" }
            ]
            var pgFiles = {}
            pgFiles["1342"] = {
                path: epubPath,
                filename: "Pride and Prejudice - pg1342.epub",
                contentType: "application/epub+zip",
                source: "Project Gutenberg"
            }
            var ana = install({
                sandboxImagesEnabled: true,
                holdFreeBookCalls: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 78500, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            fb.bookSearchInput.text = "austen pride"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)

            // Immediate feedback: first use updates catalog and disables controls.
            compare(fb.busy, true)
            compare(fb.bookSearchButton.enabled, false)
            compare(fb.bookSearchButton.text, "Searching…")
            compare(fb.bookStatusLabel.text, Catalog.FREE_CATALOG_UPDATING)

            // Complete freeCatalogUpdate -> starts freeCatalogSearch
            flushFree(ana, 1)
            tryVerify(function () { return fb.bookStatusLabel.text === "Searching…" }, 3000,
                      "catalog update finishes and search begins")
            compare(fb.busy, true)
            compare(fb.bookSearchButton.enabled, false)

            // Complete freeCatalogSearch -> shows row
            flushFree(ana, 1)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 1 }, 3000,
                      "search shows matching row")
            compare(fb.bookRows[0].title, "Pride and Prejudice")
            compare(fb.bookRows[0].authors, "Austen, Jane, 1775-1817")
            compare(fb.bookSearchButton.enabled, true)

            // Press Get -> immediate busy feedback, disabled button
            var getBtn = null
            tryVerify(function () {
                getBtn = findChild(fb, "shelf.free.get.1342")
                return getBtn !== null && getBtn.visible
            }, 3000, "Get button rendered for #1342")
            waitForRendering(getBtn)
            mouseClick(getBtn)

            compare(fb.busy, true)
            compare(getBtn.enabled, false)
            compare(getBtn.text, "Downloading…")

            // Complete fetchGutenbergToDir -> verifies SHA-256, closes FreeBooks, fills Add form
            flushFree(ana, 1)
            tryVerify(function () {
                return !up.picking && !up.fetchingChain && up.pathInput.text.length > 0
            }, 10000, "FreeBooks closes and Add form is filled")

            compare(up.titleInput.text, "Pride and Prejudice")
            compare(up.authorInput.text, "Austen, Jane, 1775-1817")
            compare(up.titleAuto, false)
            compare(up.authorAuto, false)
            verify(up.pathInput.text.indexOf("Pride and Prejudice - pg1342.epub") >= 0,
                   "staged path has sanitized Gutenberg filename")
            verify(up.chainSizeLabel.text.indexOf("from Project Gutenberg") >= 0,
                   "size line attributes Project Gutenberg")
            compare(up.shareButton.enabled, true)
            var dataDir = String(ana.shelf.library.files ? ana.shelf.library.files.coreDataDir : "")
            verify(dataDir.indexOf("parallel-shelf-stage-") < 0,
                   "the staging folder is not remembered as the data folder: " + dataDir)

            // Empty search result shows plain message. The Add form covers the
            // shelf's Gutenberg button: close it first, as a person would.
            ana.basecamp.holdFreeBookCalls = false
            waitForRendering(up.cancelButton)
            mouseClick(up.cancelButton)
            tryVerify(function () { return !ana.shelf.adding }, 3000, "Add form closed")
            fb = openFreeBooks(ana)
            fb.bookSearchInput.text = "zzzz-no-such-book"
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookStatusLabel.text === Catalog.FREE_BOOKS_EMPTY }, 3000,
                      "empty search shows plain message")
        }

        // The panel re-lays out when a paper loads (its status line
        // changes); a click sent before that lands where the button was.
        function clickWhenDrawn(item) {
            waitForItemPolished(item)
            waitForRendering(item)
            mouseClick(item)
        }

        function test_doi_no_free_copy_and_fallback_pdf_and_all_fail() {
            var dois = {}
            dois["10.1038/closed123"] = {
                doi: "10.1038/closed123",
                title: "Paywalled Discovery",
                authors: "Alice Smith, Bob Jones",
                year: 2022,
                isOa: false,
                pdfUrls: [],
                landingUrl: "https://doi.org/10.1038/closed123"
            }
            dois["10.1038/open456"] = {
                doi: "10.1038/open456",
                title: "Open Access Paper",
                authors: "Alice Smith, Bob Jones, Carol Lee et al.",
                year: 2024,
                isOa: true,
                pdfUrls: [
                    "https://journal.example.org/html-not-pdf",
                    "https://repo.example.org/paper.pdf"
                ],
                landingUrl: "https://journal.example.org/article/456"
            }
            dois["10.1038/allfail789"] = {
                doi: "10.1038/allfail789",
                title: "Web Page Only Paper",
                authors: "Dana Cruz",
                year: 2023,
                isOa: true,
                pdfUrls: ["https://journal.example.org/broken-pdf"],
                landingUrl: "https://journal.example.org/article/789"
            }
            var pdfs = {}
            pdfs["https://journal.example.org/html-not-pdf"] = {
                error: "This link gives a web page, not a PDF.",
                landingUrl: "https://journal.example.org/article/456"
            }
            pdfs["https://repo.example.org/paper.pdf"] = {
                path: pdfPath,
                filename: "Open Access Paper.pdf",
                contentType: "application/pdf",
                source: "OpenAlex (open access)"
            }
            pdfs["https://journal.example.org/broken-pdf"] = {
                error: "This link gives a web page, not a PDF.",
                landingUrl: "https://journal.example.org/article/789"
            }

            var ana = install({
                sandboxImagesEnabled: true,
                openAccessDois: dois,
                pdfUrlFiles: pdfs
            })
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            // Switch to DOI tab
            mouseClick(fb.doiTabButton)
            compare(fb.tab, "doi")

            // 1. DOI with no free copy shows the plain message
            fb.doiInput.text = "https://doi.org/10.1038/closed123"
            mouseClick(fb.doiFindButton)
            tryVerify(function () { return !fb.busy && fb.doiPaper !== null }, 3000, "closed paper loaded")
            compare(fb.doiStatusLabel.text, Catalog.FREE_DOI_NO_COPY)
            compare(fb.getPdfButton.visible, false)
            var noCopyLabel = findChild(fb, "shelf.free.noFreeCopy")
            verify(noCopyLabel !== null && noCopyLabel.visible, "no free copy message visible")

            // 2. DOI where every PDF link fails shows plain error + selectable landing URL,
            //    and leaves no half-filled Add form.
            fb.doiInput.text = "10.1038/allfail789"
            mouseClick(fb.doiFindButton)
            tryVerify(function () {
                return !fb.busy && fb.doiPaper !== null && fb.doiPaper.doi === "10.1038/allfail789"
            }, 3000, "allfail paper loaded")
            verify(fb.getPdfButton.visible, "Get PDF shown when pdfUrls non-empty")
            clickWhenDrawn(fb.getPdfButton)
            tryVerify(function () {
                return !fb.busy && fb.failedLandingUrl.length > 0
            }, 5000, "failed PDF download shows landing URL")
            compare(fb.doiStatusLabel.text, "This link gives a web page, not a PDF.")
            compare(fb.landingUrlInput.text, "https://journal.example.org/article/789")
            compare(fb.landingUrlInput.readOnly, true)
            compare(fb.landingUrlInput.selectByMouse, true)
            compare(up.note, "This link gives a web page, not a PDF.")
            compare(up.pathInput.text, "")
            compare(up.titleInput.text, "")
            compare(up.authorInput.text, "")

            // 3. DOI where first pdfUrl fails and second succeeds fills the Add form
            fb.doiInput.text = "10.1038/open456"
            mouseClick(fb.doiFindButton)
            tryVerify(function () {
                return !fb.busy && fb.doiPaper !== null && fb.doiPaper.doi === "10.1038/open456"
            }, 3000, "open456 paper loaded")
            clickWhenDrawn(fb.getPdfButton)
            tryVerify(function () {
                return !up.picking && !up.fetchingChain && up.pathInput.text.length > 0
            }, 10000, "second PDF URL succeeds and fills Add form")
            compare(up.titleInput.text, "Open Access Paper")
            compare(up.authorInput.text, "Alice Smith, Bob Jones, Carol Lee et al.")
            verify(up.chainSizeLabel.text.indexOf("from OpenAlex (open access)") >= 0,
                   "size line attributes OpenAlex")
            compare(up.shareButton.enabled, true)
        }

        function test_failed_gutenberg_and_cancel_mid_download_leave_no_half_filled_form() {
            var rows = [
                { id: 99, title: "Broken Book", authors: "Author, Test", language: "en", issued: "2000-01-01" },
                { id: 1342, title: "Pride and Prejudice", authors: "Austen, Jane", language: "en", issued: "1998-06-01" }
            ]
            var pgFiles = {}
            pgFiles["99"] = { error: "Could not reach Project Gutenberg." }
            pgFiles["1342"] = {
                path: epubPath,
                filename: "Pride and Prejudice - pg1342.epub",
                contentType: "application/epub+zip",
                source: "Project Gutenberg"
            }

            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 2, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            // 1. Failed Gutenberg download shows plain error and leaves form empty
            fb.bookSearchInput.text = "broken"
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 1 }, 3000)
            var badBtn = findChild(fb, "shelf.free.get.99")
            verify(badBtn !== null)
            mouseClick(badBtn)
            tryVerify(function () {
                return !fb.busy && fb.bookStatusLabel.text === "Could not reach Project Gutenberg."
            }, 5000, "failed Gutenberg download shows plain error")
            compare(up.note, "Could not reach Project Gutenberg.")
            compare(up.pathInput.text, "")
            compare(up.titleInput.text, "")
            compare(up.authorInput.text, "")

            // 2. Cancel during an in-flight download must not half-fill the Add form
            fb.bookSearchInput.text = "pride"
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 1 }, 3000)

            ana.basecamp.holdFreeBookCalls = true
            var goodBtn = findChild(fb, "shelf.free.get.1342")
            verify(goodBtn !== null)
            mouseClick(goodBtn)
            compare(fb.busy, true)
            compare(fb.closeButton.text, "Cancel")

            // User cancels while download is still in flight
            mouseClick(fb.closeButton)
            compare(up.picking, false)
            compare(ana.shelf.library.fetchingChain, false)

            // Late response arrives after cancel -> must be ignored completely
            flushFree(ana)
            wait(80)
            compare(up.pathInput.text, "")
            compare(up.titleInput.text, "")
            compare(up.authorInput.text, "")
            compare(up.chosen, "")
        }

        function test_gutenberg_shelf_closes_with_its_search() {
            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: [],
                freeCatalogUpdateResult: { rows: 0, fetchedAt: 1734600000 }
            })
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel
            verify(ana.shelf.adding, "Gutenberg Shelf opens the search over the Add form")
            mouseClick(fb.closeButton)
            compare(up.picking, false)
            tryVerify(function () { return !ana.shelf.adding }, 3000,
                      "closing the search without a book closes the Add form too")
            mouseClick(ana.shelf.addButton)
            tryVerify(function () { return up.visible }, 3000, "Add to the shelf still opens the form")
            compare(up.picking, false, "Add to the shelf opens the form, not the search")
        }

        function test_cancel_after_get_discards_the_download() {
            var rows = [
                { id: 1342, title: "Pride and Prejudice", authors: "Austen, Jane", language: "en", issued: "1998-06-01" }
            ]
            var pgFiles = {}
            pgFiles["1342"] = {
                path: epubPath,
                filename: "Pride and Prejudice - pg1342.epub",
                contentType: "application/epub+zip",
                source: "Project Gutenberg"
            }
            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 1, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel
            fb.bookSearchInput.text = "pride"
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 1 }, 3000)
            mouseClick(findChild(fb, "shelf.free.get.1342"))
            tryVerify(function () { return !up.picking && up.pathInput.text.length > 0 }, 10000,
                      "Add form is filled")
            var staged = up.pathInput.text
            compare(ana.basecamp.discardCalls.length, 0, "nothing is deleted while the form is open")
            mouseClick(up.cancelButton)
            tryVerify(function () { return ana.basecamp.discardCalls.length === 1 }, 3000,
                      "Cancel deletes the unshared download")
            compare(ana.basecamp.discardCalls[0], staged)
            compare(ana.shelf.library.fetchedForAdd, "")
        }

        function test_free_books_fits_narrow_medium_and_wide_widths() {
            var widths = [390, 700, 1280]
            var i
            for (i = 0; i < widths.length; i++) {
                var w = widths[i]
                var ana = install({
                    sandboxImagesEnabled: true,
                    freeCatalogRows: [
                        { id: 17489, title: "Les Misérables", authors: "Hugo, Victor", language: "fr", issued: "2006-01-01" }
                    ],
                    freeCatalogUpdateResult: { rows: 1, fetchedAt: 1734600000 }
                })
                ana.width = w
                ana.shelf.width = w
                var fb = openFreeBooks(ana)
                waitForRendering(fb)
                verify(fb.width > 0 && fb.width <= w, "FreeBooks fits within width " + w)
                verify(fb.bookSearchInput.width >= 80, "search field usable at width " + w)
                verify(fb.bookSearchButton.x + fb.bookSearchButton.width <= fb.width,
                       "search button does not clip at width " + w)
                verify(fb.closeButton.visible && fb.closeButton.height >= 44,
                       "close button tap target valid at width " + w)
                // Also test switching to DOI tab at this width
                mouseClick(fb.doiTabButton)
                compare(fb.tab, "doi")
                verify(fb.doiInput.width >= 80, "DOI field usable at width " + w)
                verify(fb.doiFindButton.x + fb.doiFindButton.width <= fb.width,
                       "DOI Find button does not clip at width " + w)
                // And the Internet Archive tab
                waitForRendering(fb.iaTabButton)
                mouseClick(fb.iaTabButton)
                compare(fb.tab, "ia")
                verify(fb.iaSearchInput.width >= 80, "Internet Archive field usable at width " + w)
                verify(fb.iaSearchButton.x + fb.iaSearchButton.width <= fb.width,
                       "Internet Archive Search button does not clip at width " + w)
                verify(fb.iaCreditLabel.visible && fb.iaCreditLabel.height > 0,
                       "Internet Archive credit line shown at width " + w)
                fb.close()
            }
        }

        // ---- Internet Archive ---------------------------------------------

        function iaCoverBase64() {
            var path = decodeURIComponent(String(Qt.resolvedUrl("../fixtures/real-thumb.jpg")).replace(/^file:\/\//, ""))
            var raw = Bytes.readFile(path)
            return raw ? Bytes.base64(raw) : ""
        }

        function iaRowsFixture() {
            // The first rows of the saved real search (tests/fixtures/ia/search-pride.json), as iaSearch gives them.
            return [
                { id: "prideprejudice00aust", title: "Pride and prejudice",
                  authors: "Austen, Jane, 1775-1817; Thomson, Hugh, 1860-1920, ill", year: 1894, language: "eng", downloads: 322410 },
                { id: "prideprejudiceno00austuoft", title: "Pride and prejudice : a novel",
                  authors: "Austen, Jane, 1775-1817", year: 1833, language: "eng", downloads: 28510 },
                { id: "bwb_KS-179-237", title: "Pride and prejudice",
                  authors: "Austen, Jane, 1775-1817", year: 1900, language: "eng", downloads: 22172 }
            ]
        }

        function test_ia_search_pick_two_get_pdf_review_and_share() {
            var files = {}
            files["prideprejudice00aust"] = {
                title: "Pride and prejudice",
                epub: { path: epubPath },
                pdf: { base64: Qt.btoa("%PDF-1.4\n% Pride and prejudice, 1894 scan\n%%EOF\n") }
            }
            files["prideprejudiceno00austuoft"] = {
                title: "Pride and prejudice : a novel",
                pdf: { base64: Qt.btoa("%PDF-1.4\n% Pride and prejudice, a novel, 1833 scan\n%%EOF\n") }
            }
            var cover = iaCoverBase64()
            verify(cover.length > 1000, "cover JPEG fixture read")
            var ana = install({
                sandboxImagesEnabled: true,
                iaSearchRows: iaRowsFixture(),
                archiveFiles: files,
                iaCoverBase64: cover
            })
            running(ana)
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            waitForRendering(fb.iaTabButton)
            mouseClick(fb.iaTabButton)
            compare(fb.tab, "ia")
            compare(fb.iaCreditLabel.text, Catalog.iaCreditLine(Catalog.iaCutoffYear()))
            verify(fb.iaCreditLabel.text.indexOf("Books from the Internet Archive (archive.org). Only books published ") === 0,
                   "credit line names the Internet Archive and the cutoff year")

            // Search: immediate feedback, then rows with title, author and year.
            fb.iaSearchInput.text = "pride austen"
            ana.basecamp.holdFreeBookCalls = true
            waitForRendering(fb.iaSearchButton)
            mouseClick(fb.iaSearchButton)
            compare(fb.busy, true)
            compare(fb.iaSearchButton.enabled, false)
            compare(fb.iaSearchButton.text, "Searching…")
            compare(fb.iaStatusLabel.text, "Searching…")
            // The call can wait a moment behind the app's own start-up core reads (Library's core queue).
            tryVerify(function () { return countCalls(ana, "parallel_shelf_core", "iaSearch") === 1 }, 5000,
                      "the search reaches the core")
            ana.basecamp.flushFreeBookCalls(1)
            tryVerify(function () { return !fb.busy && fb.iaRows.length === 3 }, 3000, "3 Internet Archive rows found")
            compare(countCalls(ana, "parallel_shelf_core", "iaSearch"), 1, "one request per search press")
            compare(fb.iaStatusLabel.text, "3 books found.")
            compare(fb.iaSearchButton.text, "Search")
            var meta = null
            tryVerify(function () {
                meta = findChild(fb, "shelf.free.ia.meta.prideprejudice00aust")
                return meta !== null && meta.visible
            }, 3000, "row for prideprejudice00aust drawn")
            compare(meta.text, "Austen, Jane, 1775-1817; Thomson, Hugh, 1860-1920, ill · 1894")
            // Covers come through the core for drawn rows; nothing is downloaded.
            tryVerify(function () {
                var img = findChild(fb, "shelf.free.ia.cover.prideprejudice00aust")
                return img !== null && String(img.source).length > 0
            }, 5000, "row shows the archive.org cover")
            compare(countCalls(ana, "parallel_shelf_core", "fetchArchiveToDir"), 0, "searching downloads no book")
            compare(countCalls(ana, "parallel_shelf_core", "iaFiles"), 0, "searching reads no book details")

            // Pick two books, then PDF.
            var c1 = findChild(fb, "shelf.free.ia.check.prideprejudice00aust")
            var c2 = findChild(fb, "shelf.free.ia.check.prideprejudiceno00austuoft")
            verify(c1 && c2, "check boxes drawn")
            waitForRendering(c1)
            mouseClick(c1)
            mouseClick(c2)
            compare(fb.iaSelected.length, 2)
            compare(fb.iaSelectedCountLabel.text, "2 selected")
            compare(fb.iaGetSelectedButton.text, "Get 2 books")
            compare(fb.iaFormat, "epub", "EPUB is the default")
            compare(fb.iaFormatNoteLabel.text, Catalog.FREE_IA_FORMAT_EPUB_NOTE)
            waitForRendering(fb.iaPdfButton)
            mouseClick(fb.iaPdfButton)
            compare(fb.iaFormat, "pdf")
            compare(fb.iaPdfButton.active, true)
            compare(fb.iaFormatNoteLabel.text, Catalog.FREE_IA_FORMAT_PDF_NOTE)

            // Get: immediate feedback and step progress, one book at a time.
            waitForRendering(fb.iaGetSelectedButton)
            mouseClick(fb.iaGetSelectedButton)
            compare(fb.batchGetting, true)
            compare(fb.iaGetSelectedButton.enabled, false)
            compare(fb.iaGetSelectedButton.text, "Getting…")
            compare(fb.iaPdfButton.enabled, false, "format is fixed while getting")
            compare(fb.iaStatusLabel.text, "Getting 1 of 2: Pride and prejudice…")
            tryVerify(function () { return countCalls(ana, "parallel_shelf_core", "fetchArchiveToDir") === 1 }, 5000,
                      "the first download reaches the core")
            ana.basecamp.flushFreeBookCalls(1)
            tryVerify(function () { return fb.iaStatusLabel.text === "Getting 2 of 2: Pride and prejudice : a novel…" }, 5000,
                      "step 2 progress shown")
            ana.basecamp.holdFreeBookCalls = false
            ana.basecamp.flushFreeBookCalls()

            var asked = []
            var i
            for (i = 0; i < ana.basecamp.calls.length; i++) {
                var call = ana.basecamp.calls[i]
                if (call.module === "parallel_shelf_core" && call.method === "fetchArchiveToDir")
                    asked.push(call.args[0] + ":" + call.args[1])
            }
            compare(asked, ["prideprejudice00aust:pdf", "prideprejudiceno00austuoft:pdf"])

            // Staged and shown in the review list like Gutenberg books.
            tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 2 }, 8000,
                      "Add window switches to the review list with 2 books")
            compare(ana.shelf.library.works.length, 0, "nothing shared before pressing Share")
            var meta0 = findChild(up, "shelf.add.batchMeta.0")
            verify(meta0 && meta0.text.indexOf("from Internet Archive") >= 0, "row credits the Internet Archive")
            verify(String(up.batchItems[0].path).indexOf(".pdf") > 0, "the PDF was staged")
            compare(up.batchItems[0].title, "Pride and prejudice")
            compare(up.batchItems[0].author, "Austen, Jane, 1775-1817; Thomson, Hugh, 1860-1920, ill")
            compare(up.batchShareButton.text, "Share 2 books")
            compare(up.batchShareButton.enabled, true)

            waitForRendering(up.batchShareButton)
            mouseClick(up.batchShareButton)
            compare(up.batchSharing, true)
            compare(up.batchShareButton.enabled, false)
            tryVerify(function () { return !up.batchSharing && ana.shelf.library.works.length === 2 }, 20000,
                      "both Internet Archive books shared")
            compare(up.batchItems[0].status, "shared")
            compare(up.batchItems[1].status, "shared")
            var works = ana.shelf.library.works
            for (i = 0; i < works.length; i++) {
                verify(String(works[i].filename).indexOf(".pdf") > 0, "shared as a PDF: " + works[i].filename)
                verify(works[i].cover && String(works[i].cover).length > 0,
                       "shared with the archive.org cover: " + works[i].title)
            }
        }

        function test_ia_core_errors_show_plainly() {
            var rows = [
                { id: "lendingonly00", title: "A Lending Only Book", authors: "Some Author", year: 1925, language: "eng" }
            ]
            var files = {}
            files["lendingonly00"] = { error: "This book is lending-only on the Internet Archive, so it cannot be downloaded." }
            var ana = install({
                sandboxImagesEnabled: true,
                iaSearchRows: rows,
                iaSearchError: "The Internet Archive is busy; try again in a minute.",
                archiveFiles: files
            })
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel
            waitForRendering(fb.iaTabButton)
            mouseClick(fb.iaTabButton)

            waitForRendering(fb.iaSearchButton)
            mouseClick(fb.iaSearchButton)
            compare(fb.iaStatusLabel.text, "Type a title or author to search.")
            compare(countCalls(ana, "parallel_shelf_core", "iaSearch"), 0, "an empty search asks nothing")

            fb.iaSearchInput.text = "lending"
            mouseClick(fb.iaSearchButton)
            tryVerify(function () {
                return !fb.busy && fb.iaStatusLabel.text === "The Internet Archive is busy; try again in a minute."
            }, 3000, "a search error from the core is shown plainly")
            compare(fb.iaRows.length, 0)
            compare(fb.iaSearchButton.enabled, true)
            compare(fb.iaSearchButton.text, "Search")

            ana.basecamp.iaSearchError = ""
            mouseClick(fb.iaSearchButton)
            tryVerify(function () { return !fb.busy && fb.iaRows.length === 1 }, 3000, "search works again")
            var check1 = null
            tryVerify(function () {
                check1 = findChild(fb, "shelf.free.ia.check.lendingonly00")
                return check1 !== null && check1.visible
            }, 3000)
            waitForRendering(check1)
            mouseClick(check1)
            compare(fb.iaGetSelectedButton.text, "Get 1 book")
            mouseClick(fb.iaGetSelectedButton)
            tryVerify(function () {
                return !fb.busy && fb.iaStatusLabel.text === "This book is lending-only on the Internet Archive, so it cannot be downloaded."
            }, 5000, "a download error from the core is shown plainly")
            var rowErr = findChild(fb, "shelf.free.ia.rowError.lendingonly00")
            verify(rowErr && rowErr.visible && rowErr.text.indexOf("lending-only") >= 0, "the row says why")
            verify(fb.picking, "the search stays open")
            compare(up.batchItems.length, 0, "nothing staged")
            compare(ana.shelf.library.fetchingChain, false)
            compare(fb.iaGetSelectedButton.enabled, true, "Get can be pressed again")

            fb.iaSearchInput.text = "zzzz-no-such-book"
            mouseClick(fb.iaSearchButton)
            tryVerify(function () { return !fb.busy && fb.iaStatusLabel.text === Catalog.FREE_IA_EMPTY }, 3000,
                      "no match says so plainly")
        }

        function countCalls(person, module, method) {
            var n = 0
            var i
            for (i = 0; i < person.basecamp.calls.length; i++) {
                var c = person.basecamp.calls[i]
                if (c.module === module && c.method === method) n++
            }
            return n
        }

        function running(person) {
            tryVerify(function () {
                return person.shelf.library.storageState === "running"
                    && person.shelf.library.deliveryState === "running"
            }, 5000, "Storage and Delivery start")
        }

        function test_select_three_get_review_and_share_three() {
            var rows = [
                { id: 101, title: "Alpha Tale", authors: "Author One", language: "en", issued: "2001-01-01" },
                { id: 102, title: "Beta Tale", authors: "Author Two", language: "en", issued: "2002-01-01" },
                { id: 103, title: "Gamma Tale", authors: "Author Three", language: "fr", issued: "2003-01-01" }
            ]
            var pgFiles = {
                "101": { base64: Qt.btoa("Alpha book text content 101"), filename: "alpha-101.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "102": { base64: Qt.btoa("Beta book text content 102"), filename: "beta-102.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "103": { base64: Qt.btoa("Gamma book text content 103"), filename: "gamma-103.txt", contentType: "text/plain", source: "Project Gutenberg" }
            }
            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 3, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            running(ana)
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            fb.bookSearchInput.text = "tale"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 3 }, 3000, "3 Gutenberg rows found")

            var fetchesBefore = countCalls(ana, "parallel_shelf_core", "fetchGutenbergToDir")
            var c1 = findChild(fb, "shelf.free.check.101")
            var c2 = findChild(fb, "shelf.free.check.102")
            var c3 = findChild(fb, "shelf.free.check.103")
            verify(c1 && c2 && c3, "checkboxes rendered for all 3 rows")
            waitForRendering(c1)
            mouseClick(c1)
            mouseClick(c2)
            mouseClick(c3)
            compare(fb.selectedBooks.length, 3)
            compare(fb.selectedCountLabel.text, "3 selected")
            compare(fb.getSelectedButton.text, "Get 3 books")
            compare(countCalls(ana, "parallel_shelf_core", "fetchGutenbergToDir"), fetchesBefore,
                    "ticking rows never downloads anything")

            // Hold core calls to verify immediate click feedback & step progress text
            ana.basecamp.holdFreeBookCalls = true
            waitForRendering(fb.getSelectedButton)
            mouseClick(fb.getSelectedButton)
            compare(fb.batchGetting, true)
            compare(fb.getSelectedButton.enabled, false)
            compare(fb.getSelectedButton.text, "Getting…")
            compare(fb.bookStatusLabel.text, "Getting 1 of 3: Alpha Tale…")

            flushFree(ana, 1)
            tryVerify(function () { return fb.bookStatusLabel.text === "Getting 2 of 3: Beta Tale…" }, 5000,
                      "step 2 progress shown")
            flushFree(ana, 1)
            tryVerify(function () { return fb.bookStatusLabel.text === "Getting 3 of 3: Gamma Tale…" }, 5000,
                      "step 3 progress shown")
            ana.basecamp.holdFreeBookCalls = false
            ana.basecamp.flushFreeBookCalls()

            // Review list opens with all 3 books; nothing shared yet
            tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 3 }, 8000,
                      "Add window switches to Review list with 3 books")
            compare(ana.shelf.library.works.length, 0, "nothing shared before pressing Share 3 books")
            var warn = findChild(up, "shelf.add.batchWarning")
            verify(warn && warn.visible && warn.text.indexOf("Only add a work you have the right to share") >= 0,
                   "rights note stays visible in review mode")
            var meta0 = findChild(up, "shelf.add.batchMeta.0")
            verify(meta0 && meta0.text.indexOf("from Project Gutenberg") >= 0, "row shows Project Gutenberg credit")
            compare(up.batchShareButton.text, "Share 3 books")
            compare(up.batchShareButton.enabled, true)

            // Edit row 0 title before sharing
            var title0 = findChild(up, "shelf.add.batchTitle.0")
            verify(title0 !== null)
            title0.text = "Alpha Tale Edited"

            // Press Share 3 books -> immediate feedback, then all 3 share sequentially
            waitForRendering(up.batchShareButton)
            mouseClick(up.batchShareButton)
            compare(up.batchSharing, true)
            compare(up.batchShareButton.enabled, false)
            compare(up.batchShareButton.text, "Sharing…")

            tryVerify(function () { return !up.batchSharing && ana.shelf.library.works.length === 3 }, 15000,
                      "all 3 books shared sequentially")
            compare(up.batchItems[0].status, "shared")
            compare(up.batchItems[1].status, "shared")
            compare(up.batchItems[2].status, "shared")
            var foundEdited = false
            var wi
            for (wi = 0; wi < ana.shelf.library.works.length; wi++) {
                if (ana.shelf.library.works[wi].title === "Alpha Tale Edited") foundEdited = true
            }
            verify(foundEdited, "edited title from review list was shared")
        }

        function test_batch_failed_get_skipped_remove_retry_failed_and_cancel_discards_unshared() {
            var rows = [
                { id: 201, title: "Good One", authors: "Auth A", language: "en", issued: "2001-01-01" },
                { id: 202, title: "Broken Two", authors: "Auth B", language: "en", issued: "2002-01-01" },
                { id: 203, title: "Good Three", authors: "Auth C", language: "en", issued: "2003-01-01" },
                { id: 204, title: "Remove Four", authors: "Auth D", language: "en", issued: "2004-01-01" }
            ]
            var pgFiles = {
                "201": { base64: Qt.btoa("Good book one content 201"), filename: "good-201.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "202": { error: "Could not reach Project Gutenberg." },
                "203": { base64: Qt.btoa("Good book three content 203"), filename: "good-203.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "204": { base64: Qt.btoa("Remove book four content 204"), filename: "remove-204.txt", contentType: "text/plain", source: "Project Gutenberg" }
            }
            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 4, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            running(ana)
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            fb.bookSearchInput.text = "auth"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 4 }, 3000)

            mouseClick(findChild(fb, "shelf.free.check.201"))
            mouseClick(findChild(fb, "shelf.free.check.202"))
            mouseClick(findChild(fb, "shelf.free.check.203"))
            mouseClick(findChild(fb, "shelf.free.check.204"))
            compare(fb.selectedBooks.length, 4)

            waitForRendering(fb.getSelectedButton)
            mouseClick(fb.getSelectedButton)
            // Failed #202 is skipped; 3 good books reach Review list
            tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 3 }, 10000,
                      "failed book skipped and 3 good books reach Review")
            compare(fb.rowErrors["202"], "Could not reach Project Gutenberg.")

            // Remove row 2 (#204) via ✕ -> discards its staged download
            var removedPath = up.batchItems[2].path
            var rmBtn = findChild(up, "shelf.add.batchRemove.2")
            verify(rmBtn !== null)
            waitForRendering(rmBtn)
            mouseClick(rmBtn)
            tryVerify(function () { return ana.basecamp.discardCalls.indexOf(removedPath) >= 0 }, 3000,
                      "removing row discards its staged download")
            compare(up.batchItems.length, 2)
            compare(up.batchShareButton.text, "Share 2 books")

            // Share 2 books where first fails upload and second succeeds
            var path0 = up.batchItems[0].path
            var path1 = up.batchItems[1].path
            ana.basecamp.failNextUploadUrls = 1
            waitForRendering(up.batchShareButton)
            mouseClick(up.batchShareButton)
            tryVerify(function () { return !up.batchSharing }, 12000, "first share pass completes")
            compare(up.batchItems[0].status, "failed")
            compare(up.batchItems[1].status, "shared")
            compare(ana.shelf.library.works.length, 1)
            compare(up.batchShareButton.text, "Try again")

            // Retry failed only: zero new Gutenberg downloads, reuses staged file
            var fetchCountBeforeRetry = countCalls(ana, "parallel_shelf_core", "fetchGutenbergToDir")
            ana.basecamp.failNextUploadUrls = 1 // fail again so we can test Cancel discarding only unshared
            waitForRendering(up.batchShareButton)
            mouseClick(up.batchShareButton)
            tryVerify(function () { return !up.batchSharing }, 12000, "retry pass completes")
            compare(countCalls(ana, "parallel_shelf_core", "fetchGutenbergToDir"), fetchCountBeforeRetry,
                    "Try again never downloads again")
            compare(up.batchItems[0].status, "failed")
            compare(up.batchItems[1].status, "shared")

            // Cancel discards ONLY unshared path0, never shared path1, and keeps shared book on shelf
            waitForRendering(up.batchCancelButton)
            mouseClick(up.batchCancelButton)
            tryVerify(function () { return !up.visible && ana.basecamp.discardCalls.indexOf(path0) >= 0 }, 3000,
                      "Cancel discards unshared staged download")
            compare(ana.basecamp.discardCalls.indexOf(path1), -1, "Cancel never discards shared book's file")
            compare(ana.shelf.library.works.length, 1, "shared book stays shared after Cancel")
        }

        function test_cancel_discards_all_unshared_books_in_review() {
            var rows = [
                { id: 301, title: "Unsent One", authors: "Writer", language: "en", issued: "2001-01-01" },
                { id: 302, title: "Unsent Two", authors: "Writer", language: "en", issued: "2002-01-01" },
                { id: 303, title: "Unsent Three", authors: "Writer", language: "en", issued: "2003-01-01" }
            ]
            var pgFiles = {
                "301": { base64: Qt.btoa("Unsent 301"), filename: "u301.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "302": { base64: Qt.btoa("Unsent 302"), filename: "u302.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "303": { base64: Qt.btoa("Unsent 303"), filename: "u303.txt", contentType: "text/plain", source: "Project Gutenberg" }
            }
            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 3, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            running(ana)
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            fb.bookSearchInput.text = "unsent"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 3 }, 3000)

            mouseClick(findChild(fb, "shelf.free.check.301"))
            mouseClick(findChild(fb, "shelf.free.check.302"))
            mouseClick(findChild(fb, "shelf.free.check.303"))
            waitForRendering(fb.getSelectedButton)
            mouseClick(fb.getSelectedButton)
            tryVerify(function () { return !up.picking && up.batchItems.length === 3 }, 10000)

            var paths = [up.batchItems[0].path, up.batchItems[1].path, up.batchItems[2].path]
            compare(ana.basecamp.discardCalls.length, 0)
            waitForRendering(up.batchCancelButton)
            mouseClick(up.batchCancelButton)
            tryVerify(function () { return ana.basecamp.discardCalls.length === 3 }, 3000,
                      "Cancel discards all 3 unshared staged downloads")
            verify(ana.basecamp.discardCalls.indexOf(paths[0]) >= 0)
            verify(ana.basecamp.discardCalls.indexOf(paths[1]) >= 0)
            verify(ana.basecamp.discardCalls.indexOf(paths[2]) >= 0)
            compare(ana.shelf.library.fetchedBatchForAdd.length, 0)
        }

        function test_batch_book_already_on_the_shelf_is_done_not_failed() {
            var rows = [
                { id: 401, title: "Twice Tale", authors: "Same Author", language: "en", issued: "2001-01-01" },
                { id: 402, title: "Twice Tale", authors: "Same Author", language: "en", issued: "2002-01-01" }
            ]
            var pgFiles = {
                "401": { base64: Qt.btoa("Twice tale edition 401"), filename: "twice-401.txt", contentType: "text/plain", source: "Project Gutenberg" },
                "402": { base64: Qt.btoa("Twice tale edition 402"), filename: "twice-402.txt", contentType: "text/plain", source: "Project Gutenberg" }
            }
            var ana = install({
                sandboxImagesEnabled: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 2, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            running(ana)
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            fb.bookSearchInput.text = "twice"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 2 }, 3000, "2 Gutenberg rows found")
            mouseClick(findChild(fb, "shelf.free.check.401"))
            mouseClick(findChild(fb, "shelf.free.check.402"))
            waitForRendering(fb.getSelectedButton)
            mouseClick(fb.getSelectedButton)
            tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 2 }, 10000,
                      "review list with both books")

            waitForRendering(up.batchShareButton)
            mouseClick(up.batchShareButton)
            tryVerify(function () { return !up.batchSharing && up.batchItems[1].status !== "ready"
                                    && up.batchItems[1].status !== "sharing" }, 15000, "batch share ends")
            compare(up.batchItems[0].status, "shared")
            compare(up.batchItems[1].status, "already",
                    "the same book again is already on the shelf: done, not failed")
            compare(ana.shelf.library.works.length, 1)
            compare(findChild(up, "shelf.add.batchStatus.1").text, "Already on your shelf")
            compare(up.batchShareButton.visible, false, "no Share or Try again left")
            compare(up.batchCancelButton.text, "Done")
            verify(up.batchNoteLabel.text.indexOf("1 was already on your shelf.") >= 0, up.batchNoteLabel.text)
            verify(up.batchNoteLabel.text.indexOf("Try again") < 0, "no Try again in the note")

            var dup = up.batchItems[1].path
            var discardsBefore = ana.basecamp.discardCalls.length
            waitForRendering(up.batchCancelButton)
            mouseClick(up.batchCancelButton)
            tryVerify(function () { return ana.basecamp.discardCalls.length > discardsBefore }, 3000,
                      "Done deletes the duplicate download")
            verify(ana.basecamp.discardCalls.indexOf(dup) >= 0, "the duplicate is what gets deleted")
            compare(ana.shelf.library.works.length, 1, "the shared book stays shared")
        }

        function test_share_uploads_while_stuck_downloadManifest_never_answers() {
            var rows = [
                { id: 401, title: "Pride Behind Stuck Lookup", authors: "Austen, Jane", language: "en", issued: "1998-06-01" }
            ]
            var pgFiles = {
                "401": { base64: Qt.btoa("Pride text payload for stuck lookup test"), filename: "pride-401.txt", contentType: "text/plain", source: "Project Gutenberg" }
            }
            var ana = install({
                sandboxImagesEnabled: true,
                hangDownloadManifest: true,
                freeCatalogRows: rows,
                freeCatalogUpdateResult: { rows: 1, fetchedAt: 1734600000 },
                gutenbergFiles: pgFiles
            })
            running(ana)
            var lib = ana.shelf.library
            var up = ana.shelf.uploadPanel

            // Kick off a background manifest lookup that never answers, plus a second queued work
            lib.scheduleRetryWork({ id: "stuck-1", cid: "zDvStuckManifestCid1111111111111111111111", title: "Stuck 1", filename: "s1.pdf" })
            lib.scheduleRetryWork({ id: "stuck-2", cid: "zDvStuckManifestCid2222222222222222222222", title: "Stuck 2", filename: "s2.pdf" })
            lib.runBgRetry()
            tryVerify(function () { return countCalls(ana, "storage_module", "downloadManifest") === 1 }, 3000,
                      "first background downloadManifest sent")
            // Calling runBgRetry again must NOT pile up a second downloadManifest while first is in flight
            lib.runBgRetry()
            wait(50)
            compare(countCalls(ana, "storage_module", "downloadManifest"), 1,
                    "never more than one background lookup in flight")

            // Get a free book and share it while the stuck manifest lookup still never answers
            var fb = openFreeBooks(ana)
            fb.bookSearchInput.text = "pride"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 1 }, 3000)
            mouseClick(findChild(fb, "shelf.free.get.401"))
            tryVerify(function () { return !up.picking && up.pathInput.text.length > 0 }, 8000)
            var staged = up.pathInput.text

            // Hold uploadUrl acceptance briefly to prove "Waiting for Logos Storage…" is shown
            ana.basecamp.holdUploadUrl = true
            waitForRendering(up.shareButton)
            mouseClick(up.shareButton)
            tryVerify(function () { return lib.sharing && lib.shareStage === "waiting" }, 5000,
                      "share enters waiting stage before Storage accepts uploadUrl")
            compare(up.noteLabel.text, "Waiting for Logos Storage…")

            // While sharing, runBgRetry and background checks must not start any Storage calls
            var manifestsBefore = countCalls(ana, "storage_module", "downloadManifest")
            var downloadsBefore = countCalls(ana, "storage_module", "downloadToUrl")
            lib.bgStorageSlot = null
            lib.bgManifestCid = ""
            lib.runBgRetry()
            lib.fetchCatalogCover("zDvCoverCidDuringShare1111111111111111111", function () {})
            wait(50)
            compare(countCalls(ana, "storage_module", "downloadManifest"), manifestsBefore,
                    "no background downloadManifest starts during share")
            compare(countCalls(ana, "storage_module", "downloadToUrl"), downloadsBefore,
                    "no background cover downloadToUrl starts during share")

            // Let Storage accept uploadUrl -> share succeeds even though manifest never answered
            ana.basecamp.holdUploadUrl = false
            ana.basecamp.flushUploadUrl()
            tryVerify(function () { return !lib.sharing && lib.works.length === 1 }, 10000,
                      "share uploads and finishes while stuck manifest lookup never answered")
            compare(lib.works[0].title, "Pride Behind Stuck Lookup")
            compare(ana.basecamp.discardCalls.indexOf(staged), -1, "shared staged file was kept")
        }

        function test_multi_doi_lines_go_to_review_and_failed_share_keeps_staged_file() {
            var dois = {
                "10.1038/oa1": {
                    doi: "10.1038/oa1", title: "Paper One", authors: "Alice", year: 2024, isOa: true,
                    pdfUrls: ["https://repo.example.org/p1.pdf"], landingUrl: "https://doi.org/10.1038/oa1"
                },
                "10.1038/closed2": {
                    doi: "10.1038/closed2", title: "Closed Two", authors: "Bob", year: 2023, isOa: false,
                    pdfUrls: [], landingUrl: "https://doi.org/10.1038/closed2"
                },
                "10.1038/oa3": {
                    doi: "10.1038/oa3", title: "Paper Three", authors: "Carol", year: 2025, isOa: true,
                    pdfUrls: ["https://repo.example.org/p3.pdf"], landingUrl: "https://doi.org/10.1038/oa3"
                }
            }
            var pdfs = {
                "https://repo.example.org/p1.pdf": {
                    base64: Qt.btoa("%PDF-1.4\n% Paper One\n/Type /Page\n%%EOF\n"),
                    filename: "paper-one.pdf", source: "OpenAlex (open access)"
                },
                "https://repo.example.org/p3.pdf": {
                    base64: Qt.btoa("%PDF-1.4\n% Paper Three\n/Type /Page\n%%EOF\n"),
                    filename: "paper-three.pdf", source: "OpenAlex (open access)"
                }
            }
            var ana = install({
                sandboxImagesEnabled: true,
                openAccessDois: dois,
                pdfUrlFiles: pdfs
            })
            running(ana)
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            mouseClick(fb.doiTabButton)
            compare(fb.tab, "doi")
            fb.doiInput.text = "10.1038/oa1\n10.1038/closed2\n10.1038/oa3"
            compare(fb.doiFindButton.text, "Get 3 papers")
            waitForRendering(fb.doiFindButton)
            mouseClick(fb.doiFindButton)
            tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 2 }, 10000,
                      "2 open-access DOIs enter the Review list while closed DOI is skipped")
            compare(up.batchItems[0].title, "Paper One")
            compare(up.batchItems[1].title, "Paper Three")
            var meta0 = findChild(up, "shelf.add.batchMeta.0")
            verify(meta0 && meta0.text.indexOf("from OpenAlex") >= 0)

            // Cancel batch review and verify single-share failure keeps staged file for immediate retry
            waitForRendering(up.batchCancelButton)
            mouseClick(up.batchCancelButton)
            tryVerify(function () { return !up.visible }, 3000)

            ana.basecamp.gutenbergFiles = {
                "501": { base64: Qt.btoa("Retry single share payload 501"), filename: "r501.txt", contentType: "text/plain", source: "Project Gutenberg" }
            }
            ana.basecamp.freeCatalogRows = [
                { id: 501, title: "Retry Single", authors: "Jane", language: "en", issued: "2000-01-01" }
            ]
            fb = openFreeBooks(ana)
            mouseClick(findChild(fb, "shelf.free.tabBooks"))
            fb.bookSearchInput.text = "retry"
            waitForRendering(fb.bookSearchButton)
            mouseClick(fb.bookSearchButton)
            tryVerify(function () { return !fb.busy && fb.bookRows.length === 1 }, 3000)
            mouseClick(findChild(fb, "shelf.free.get.501"))
            tryVerify(function () { return !up.picking && up.pathInput.text.length > 0 }, 8000)
            var staged = up.pathInput.text
            var fetchBefore = countCalls(ana, "parallel_shelf_core", "fetchGutenbergToDir")

            // First Share fails with timeout -> staged file MUST stay intact
            ana.basecamp.failNextUploadUrls = 1
            waitForRendering(up.shareButton)
            mouseClick(up.shareButton)
            tryVerify(function () { return !ana.shelf.library.sharing && up.note.length > 0 }, 5000,
                      "failed share reports error")
            compare(ana.basecamp.discardCalls.indexOf(staged), -1, "staged file kept on failure")
            compare(up.pathInput.text, staged)

            // Pressing Share again works without downloading again
            waitForRendering(up.shareButton)
            mouseClick(up.shareButton)
            tryVerify(function () { return !ana.shelf.library.sharing && ana.shelf.library.works.length === 1 }, 10000,
                      "second Share succeeds reusing staged file")
            compare(countCalls(ana, "parallel_shelf_core", "fetchGutenbergToDir"), fetchBefore,
                    "no second Gutenberg download on retry")
        }

        function fixtureBase64(rel) {
            var path = decodeURIComponent(String(Qt.resolvedUrl(rel)).replace(/^file:\/\//, ""))
            var raw = Bytes.readFile(path)
            return raw ? Bytes.base64(raw) : ""
        }

        function makeCoverPdf(relPath, tag) {
            var stream = "0.1 0.2 0.5 rg 10 10 180 280 re f\n% " + String(tag || "cover") + "\n"
            var objs = [
                "1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n",
                "2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n",
                "3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 200 300] /Contents 4 0 R >>\nendobj\n",
                "4 0 obj\n<< /Length " + stream.length + " >>\nstream\n" + stream + "endstream\nendobj\n"
            ]
            var body = "%PDF-1.4\n"
            var offs = [0]
            var i
            for (i = 0; i < objs.length; i++) {
                offs.push(body.length)
                body += objs[i]
            }
            var xrefAt = body.length
            body += "xref\n0 " + (objs.length + 1) + "\n0000000000 65535 f \n"
            for (i = 1; i < offs.length; i++) {
                var s = String(offs[i])
                while (s.length < 10) s = "0" + s
                body += s + " 00000 n \n"
            }
            body += "trailer\n<< /Size " + (objs.length + 1) + " /Root 1 0 R >>\nstartxref\n" + xrefAt + "\n%%EOF\n"
            var full = dir + "/" + relPath
            var written = false
            Bytes.writeFile(full, body, function () { written = true })
            tryVerify(function () { return written }, 5000)
            return full
        }

        function test_ia_blank_or_tiny_cover_falls_back_to_book_cover() {
            var blankB64 = fixtureBase64("../fixtures/blank-thumb.jpg")
            verify(blankB64.length > 100, "blank-thumb.jpg fixture read")
            var blankBytes = Catalog.b64decode(blankB64)
            var tinyB64 = Qt.btoa("\xff\xd8\xff\xe0\x00\x10JFIF\x00\x01\x01\x00\x00\x01\x00\x01\x00\x00\xff\xd9")
            var ownPdf = makeCoverPdf("ia-own-cover.pdf")

            function shareIaPdfWithCover(iaId, title, coverB64, label) {
                var files = {}
                files[iaId] = {
                    title: title,
                    pdf: { path: ownPdf }
                }
                var rows = [
                    { id: iaId, title: title, authors: "Jarrad Hope", year: 1894, language: "eng", downloads: 100 }
                ]
                var ana = install({
                    sandboxImagesEnabled: true,
                    iaSearchRows: rows,
                    archiveFiles: files,
                    iaCoverBase64: coverB64
                })
                running(ana)
                var fb = openFreeBooks(ana)
                var up = ana.shelf.uploadPanel

                waitForRendering(fb.iaTabButton)
                mouseClick(fb.iaTabButton)
                fb.iaSearchInput.text = title
                waitForRendering(fb.iaSearchButton)
                mouseClick(fb.iaSearchButton)
                tryVerify(function () { return !fb.busy && fb.iaRows.length === 1 }, 5000, label + ": search found book")
                var cb = null
                tryVerify(function () {
                    cb = findChild(fb, "shelf.free.ia.check." + iaId)
                    return cb !== null && cb.visible
                }, 3000)
                waitForRendering(cb)
                mouseClick(cb)
                waitForRendering(fb.iaPdfButton)
                mouseClick(fb.iaPdfButton)
                waitForRendering(fb.iaGetSelectedButton)
                mouseClick(fb.iaGetSelectedButton)
                tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 1 }, 10000,
                          label + ": PDF staged")
                waitForRendering(up.batchShareButton)
                mouseClick(up.batchShareButton)
                tryVerify(function () { return !up.batchSharing && ana.shelf.library.works.length === 1 }, 20000,
                          label + ": book shared")

                var work = ana.shelf.library.works[0]
                verify(work && work.cover && String(work.cover).length > 0,
                       label + ": shared book has a cover")
                var uploaded = network.files[work.cover]
                verify(uploaded && uploaded.length > 24, label + ": cover bytes are in Storage")
                compare(Catalog.isPng(uploaded), true,
                        label + ": shared cover is the book's own rendered PNG, not the IA placeholder JPEG")
                verify(uploaded !== blankBytes, label + ": blank IA placeholder was not shared")
                ana.destroy()
                wait(50)
            }

            shareIaPdfWithCover("blankplaceholder00", "Blank Cover Book", blankB64, "blank IA cover")
            shareIaPdfWithCover("tinyplaceholder00", "Tiny Cover Book", tinyB64, "tiny IA cover")
        }

        function test_ia_archive_id_by_path_cleared_after_share() {
            var pdf1 = makeCoverPdf("ia-leak-1.pdf", "book1")
            var pdf2 = makeCoverPdf("ia-leak-2.pdf", "book2")
            var pdf3 = makeCoverPdf("ia-leak-3.pdf", "book3")
            var cover = iaCoverBase64()
            var files = {}
            files["singlebook00"] = { title: "Single IA Book", pdf: { path: pdf1 } }
            files["batchbook01"] = { title: "Batch IA One", pdf: { path: pdf2 } }
            files["batchbook02"] = { title: "Batch IA Two", pdf: { path: pdf3 } }
            var rows = [
                { id: "singlebook00", title: "Single IA Book", authors: "Author A", year: 1890, language: "eng", downloads: 50 },
                { id: "batchbook01", title: "Batch IA One", authors: "Author B", year: 1891, language: "eng", downloads: 40 },
                { id: "batchbook02", title: "Batch IA Two", authors: "Author C", year: 1892, language: "eng", downloads: 30 }
            ]
            var ana = install({
                sandboxImagesEnabled: true,
                iaSearchRows: rows,
                archiveFiles: files,
                iaCoverBase64: cover
            })
            running(ana)
            var lib = ana.shelf.library
            var fb = openFreeBooks(ana)
            var up = ana.shelf.uploadPanel

            // Single IA share via batch flow (1 book) and direct library.share() both clear archiveIdByPath.
            waitForRendering(fb.iaTabButton)
            mouseClick(fb.iaTabButton)
            fb.iaSearchInput.text = "IA"
            waitForRendering(fb.iaSearchButton)
            mouseClick(fb.iaSearchButton)
            tryVerify(function () { return !fb.busy && fb.iaRows.length === 3 }, 5000)

            var c1 = findChild(fb, "shelf.free.ia.check.batchbook01")
            var c2 = findChild(fb, "shelf.free.ia.check.batchbook02")
            verify(c1 && c2)
            waitForRendering(c1)
            mouseClick(c1)
            mouseClick(c2)
            waitForRendering(fb.iaPdfButton)
            mouseClick(fb.iaPdfButton)
            waitForRendering(fb.iaGetSelectedButton)
            mouseClick(fb.iaGetSelectedButton)
            tryVerify(function () { return !up.picking && up.batchMode && up.batchItems.length === 2 }, 10000)
            var p1 = Catalog.pathOf(up.batchItems[0].path)
            var p2 = Catalog.pathOf(up.batchItems[1].path)
            compare(lib.archiveIdByPath[p1], "batchbook01", "staged batch book 1 recorded in archiveIdByPath")
            compare(lib.archiveIdByPath[p2], "batchbook02", "staged batch book 2 recorded in archiveIdByPath")

            waitForRendering(up.batchShareButton)
            mouseClick(up.batchShareButton)
            tryVerify(function () { return !up.batchSharing && lib.works.length === 2 }, 20000)
            compare(Object.keys(lib.archiveIdByPath).length, 0,
                    "batch share drops archiveIdByPath entries after sharing")

            // Direct single share of an IA-staged file also drops its entry.
            var singleReady = ""
            var onReady = function (stagedPath) { singleReady = stagedPath }
            lib.freeBookReady.connect(onReady)
            lib.startFreeBookFetch("archive", "singlebook00", "Single IA Book", "Author A", "", false, "pdf")
            tryVerify(function () { return singleReady.length > 0 }, 8000, "single IA book staged")
            lib.freeBookReady.disconnect(onReady)
            var ps = Catalog.pathOf(singleReady)
            compare(lib.archiveIdByPath[ps], "singlebook00", "staged single book recorded in archiveIdByPath")
            lib.share("Single IA Book", "Author A", ps)
            tryVerify(function () { return !lib.sharing && lib.works.length === 3 }, 20000, "single IA book shared")
            compare(Object.keys(lib.archiveIdByPath).length, 0,
                    "single share drops archiveIdByPath entry after sharing")
        }
    }
}
