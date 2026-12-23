import QtQuick 2.15
import QtTest 1.2
import QtCore
import "../../src/qml"
import "bytes.js" as Bytes
import "../../src/qml/sandbox_images.js" as SandboxImg

// QML screen tests for shelf card covers: own shared books draw their real
// cover from the file, not the small inline thumbnail.
// Run with tests/run-ui.sh.
Item {
    id: bench
    width: 960
    height: 680

    readonly property string dir: "/tmp/parallel-shelf-tests"

    Component { id: networkMaker; FakeNetwork {} }
    Component { id: installMaker; Install {} }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }

    TestCase {
        id: check
        name: "Covers"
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

        function running(person) {
            var library = person.shelf.library
            tryVerify(function () {
                return library.storageState === "running" && library.deliveryState === "running"
            }, 5000, "Storage and Delivery start")
        }

        function share(person, title, author, path) {
            var library = person.shelf.library
            var before = library.works.length
            library.share(title, author, path)
            tryVerify(function () {
                return !library.sharing && library.works.length === before + 1
            }, 20000, "the work is added")
        }

        function test_own_shared_epub_card_draws_its_own_cover() {
            var epub = dir + "/pride-and-prejudice-pg1342-noimages.epub"
            verify(Bytes.readFile(epub).length > 100000, "Pride and Prejudice EPUB fixture exists")
            var ana = install({ sandboxImagesEnabled: true })
            running(ana)
            share(ana, "Pride and Prejudice", "Jane Austen", epub)
            // The shelf list is rebuilt a moment later (0.3.13 batches rebuilds).
            tryVerify(function () { return ana.shelf.shown.length === 1 }, 5000, "the shelf shows the book")
            var work = ana.shelf.shown[0]
            verify(ana.shelf.library.isMine(work), "a book shared from disk is mine")
            // Test HOME is under /tmp, so there is no dest copy: the book's file is the share.
            compare(ana.shelf.library.destLooksReady(work), false)

            var cover = null
            tryVerify(function () {
                cover = findChild(ana.shelf, "cardCoverImage")
                return cover
                        && String(cover.source).indexOf("image://sandbox-media/") === 0
                        && cover.status === Image.Ready
            }, 20000, "the card cover loads")
            var epubUrl = SandboxImg.lookupCachedSandboxImage(ana.shelf.ensureSandboxRegistry(),
                                                             SandboxImg.epubCoverCacheKey(work.cid))
            verify(epubUrl, "the EPUB's own cover was drawn for the card")
            compare(String(cover.source), epubUrl, "the card shows the EPUB's own cover, not an inline thumbnail")
        }
    }
}
