import QtQuick 2.15
import QtTest 1.2
import QtCore
import "../../src/qml"
import "../../src/qml/catalog.js" as Catalog

// Screen tests for "Find a free book" (Project Gutenberg + OpenAlex by DOI).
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
                fb.close()
            }
        }
    }
}
