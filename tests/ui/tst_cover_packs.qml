import QtQuick 2.15
import QtTest 1.2
import QtCore
import TestFileBytes 1.0
import "../../src/qml"
import "bytes.js" as Bytes
import "../../src/qml/catalog.js" as Catalog

// Small covers travel in packs on Storage, named in the book list.
Item {
    id: bench
    width: 960
    height: 680

    Component { id: networkMaker; FakeNetwork {} }
    Component { id: installMaker; Install {} }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }

    TestCase {
        name: "CoverPacks"
        when: windowShown

        property var network: null
        property var memory: null
        property string run: String(Date.now())     // packs of an earlier run are still on disk

        function initTestCase() {
            Qt.application.organization = "parallel-shelf-tests"
            Qt.application.domain = "parallel-shelf.test"
            memory = memoryMaker.createObject(bench)
        }

        function init() {
            forget()
            network = createTemporaryObject(networkMaker, bench)
        }

        function cleanup() {
            compare(network.mistakes, [], "calls the real modules would refuse")
        }

        function forget() {
            ["catalog", "shelf", "locals", "holds", "epoch", "downloaded", "overrides", "withdrawn", "kept",
             "privates", "dests", "packs", "stored", "drawnCovers"].forEach(function (k) { memory.setValue(k, "") })
            memory.sync()
        }

        function install(privacy) {
            var one = createTemporaryObject(installMaker, bench, { network: network, privacy: privacy })
            var lib = one.shelf.library
            lib.files.coreDataDir = Catalog.folderOf(TestFileBytes.holdFile("zDvCoreFolder"))
            lib.fetchPollIntervalMs = 60
            lib.privateWarmUpMs = 0
            lib.packStepMs = 50
            lib.packAgainMs = 100
            lib.routeMs = 1500
            lib.routeAgainMs = 60
            tryVerify(function () { return lib.storageState === "running" && lib.deliveryState === "running" }, 5000)
            return one
        }

        function file(name, bytes) {
            var written = false, path = "/tmp/parallel-shelf-tests/" + name
            Bytes.writeFile(path, bytes, function () { written = true })
            tryVerify(function () { return written }, 5000)
            return path
        }

        function share(lib, n) {
            var before = lib.works.length
            lib.share("Pack Book " + n, "Ana", file("pack-" + n + ".txt", "Ana's book " + n))
            tryVerify(function () { return !lib.sharing && lib.works.length === before + 1 }, 20000, "shared")
        }

        function picture(n) { return Catalog.b64encode("\x89PNG\r\n\x1a\n" + Array(60).join("cover " + n + " " + run)) }

        function book(n) {
            return { id: "pack-" + n, title: "Pack Book " + n, author: "Ana", kind: "book", filename: n + ".txt",
                     cid: network.put("Book number " + n), size: 13, addedAt: 1000 + n }
        }

        // Somebody's list, naming a pack.
        function announce(works, packOf) {
            network.send(null, Catalog.TOPIC, Catalog.catalogPointer(network.put(Catalog.catalogDocument(works, null, packOf)), works, { packOf: packOf }))
        }

        function asks(one, cid) {
            return one.basecamp.calls.filter(function (c) {
                return c.module === "storage_module" && c.method === "downloadToUrl" && (!cid || c.args[0] === cid)
            }).map(function (c) { return [c.args[4], c.args[5]] })
        }

        function packsStored() {
            return Object.keys(network.files).filter(function (cid) { return network.files[cid].indexOf("parallel-shelf-covers") > 0 })
        }

        function test_covers_are_sent_in_a_pack_and_come_through_the_mixnet() {
            var ana = install(false), lib = ana.shelf.library
            share(lib, 1)
            share(lib, 2)
            // Nobody else says where the covers of her books are.
            announce(lib.works, new Map([[lib.works[0].cid, ["zDvJunkPack", 900]], [lib.works[1].cid, ["zDvJunkPack", 900]]]))
            wait(300)
            compare(lib.packOf.size, 0)
            function cover(n) {
                lib.works = lib.works.map(function (w) { return w.title === "Pack Book " + n ? Object.assign({}, w, { coverPng: picture(n) }) : w })
            }
            cover(1)
            lib.sendPack()
            tryVerify(function () { return lib.sentPacks().length === 1 && !lib.catalogBusy }, 8000, "sent, and the list again")
            cover(2)
            lib.sendPack()
            tryVerify(function () { return lib.sentPacks().length === 1 && lib.sentPacks()[0][2].length === 2 && !lib.catalogBusy }, 8000,
                      "a small pack is made anew with the next cover")
            compare(packsStored().length, 2)
            var pack = lib.sentPacks()[0][0], old = packsStored().filter(function (cid) { return cid !== pack })[0]
            tryCompare(ana.basecamp.advertised, old, false)
            verify(lib.wantedReadvertiseCids().indexOf(pack) >= 0, "offered again after a restart")
            var sent = ana.basecamp.calls.length
            lib.sendPack()
            compare(ana.basecamp.calls.length, sent, "nothing new, nothing sent")

            // Ben's switch is on. The covers do not ride along in the message.
            var works = lib.works.map(function (w) { return Object.assign({}, w, { coverPng: "" }) }), packOf = lib.packOf
            verify(Catalog.readAnnouncement(network.history[network.history.length - 1].body).packs.has(works[0].cid), "named in her message")
            ana.destroy()
            tryVerify(function () { return !ana.shelf }, 5000, "gone, and her last list with it")
            forget()
            network.history = []
            announce(works, packOf)
            var ben = install(true), his = ben.shelf.library
            function has(n) { return his.works.some(function (w) { return w.title === "Pack Book " + n && w.coverPng === picture(n) }) }
            tryVerify(function () { return has(1) && has(2) }, 10000, "both covers are here")
            compare(asks(ben, pack), [[true, false]], "asked once, through the mixnet, and not offered on")
            works.forEach(function (w) { compare(asks(ben, w.cid), [], "no book was fetched") })

            // The pack stays on this computer: the next start asks nobody.
            his.works = his.works.map(function (w) { return Object.assign({}, w, { coverPng: "" }) })
            his.packLooked = {}
            his.fetchNextPack()
            tryVerify(function () { return has(1) && has(2) }, 5000)
            compare(asks(ben, pack).length, 1)
        }

        function test_with_the_switch_off_a_pack_comes_directly() {
            var one = book(3), pack = Catalog.coverPack([Object.assign({ coverPng: picture(3) }, one)]), cid = network.put(pack)
            var ben = install(false), lib = ben.shelf.library
            announce([one], new Map([[one.cid, [cid, pack.length]]]))
            tryVerify(function () { return lib.works.some(function (w) { return w.coverPng === picture(3) }) }, 8000)
            compare(asks(ben, cid), [[false, true]])
        }

        // In the room no card shows a cover: nothing is asked for one by one, whatever the switch says.
        function test_in_the_room_covers_come_in_packs_only() {
            var one = Object.assign(book(4), { cover: "zDvRoomCover4" }), other = Object.assign(book(5), { cover: "zDvRoomCover5" })
            var pack = Catalog.coverPack([Object.assign({ coverPng: picture(4) }, one)]), cid = network.put(pack)
            var ben = install(false), lib = ben.shelf.library
            ben.shelf.roomOpen = true
            announce([one, other], new Map([[one.cid, [cid, pack.length]]]))
            tryVerify(function () { return lib.works.some(function (w) { return w.coverPng === picture(4) }) }, 8000)
            wait(3500)
            compare(asks(ben).map(function (a) { return a.join() }), ["false,true"], "the pack, and nothing else")
            compare(asks(ben, cid).length, 1)
        }

        // Who downloads a book and shares it on also shares its picture, so it outlives the first sharer.
        function test_a_book_shared_on_brings_its_picture_along() {
            var a = book(30), b = book(31), c = book(32), all = [a, b, c]
            var hers = Catalog.coverPack(all.map(function (w, i) { return Object.assign({ coverPng: picture(30 + i) }, w) }))
            var first = network.put(hers), named = new Map(all.map(function (w) { return [w.cid, [first, hers.length]] }))
            var ben = install(true), lib = ben.shelf.library
            announce(all, named)
            tryVerify(function () { return lib.works.filter(function (w) { return w.coverPng }).length === 3 }, 10000)
            lib.sendPack()
            compare(lib.sentPacks(), [], "nothing of his own to add yet")
            lib.setPrivate(b.cid, true)
            lib.keepWork(lib.workByCid(a.cid), file("kept-a.txt", "Book number 30"), "")
            lib.keepWork(lib.workByCid(b.cid), file("kept-b.txt", "Book number 31"), "")
            tryVerify(function () { return !lib.catalogBusy }, 8000)
            lib.sendPack()
            tryVerify(function () { return lib.sentPacks().length === 1 && !lib.catalogBusy }, 8000, "his own pack")
            var his = lib.sentPacks()[0]
            compare(his[2], [a.cid], "the book he shares on, not the private one, and none he only heard of")
            verify(Catalog.readCoverPack(network.files[his[0]]).get(a.cid) === picture(30))
            verify(lib.wantedReadvertiseCids().indexOf(his[0]) >= 0, "offered to others")
            compare(lib.packOf.get(a.cid)[0], his[0], "and named in what he sends")

            // Storage deletes it after 30 days, like everything: it is made again.
            var left = Object.assign({}, network.files)
            delete left[his[0]]
            network.files = left
            lib.packSendMs = 50
            lib.renewStepMs = 20
            lib.renewIn(1)
            tryVerify(function () { return !!network.files[his[0]] && !lib.catalogBusy }, 10000, "at the same address")
            compare(lib.sentPacks(), [his])
            ben.destroy()
            tryVerify(function () { return !ben.shelf }, 5000, "gone, and his last list with it")
            forget()

            // The first sharer is gone, her pack with her. The next one gets the picture from his.
            network.history = []
            var files = Object.assign({}, network.files)
            delete files[first]
            network.files = files
            var cleo = install(true), other = cleo.shelf.library
            other.packAgainMs = 3000
            Bytes.writeFile(other.coverDestPath(first), "", function () {})
            announce([a], new Map([[a.cid, [first, hers.length]]]))
            tryVerify(function () { return other.packTries[first] >= 1 && other.packNow === "" }, 20000, "hers does not come")
            announce([a], new Map([[a.cid, [his[0], his[1]]]]))
            tryVerify(function () { return other.packOf.get(a.cid)[0] === his[0] }, 1500, "after one try, not three")
            tryVerify(function () { return other.works.some(function (w) { return w.cid === a.cid && w.coverPng === picture(30) }) }, 10000, "his does")
        }

        function test_a_later_book_finds_its_cover_in_the_pack_that_is_here() {
            var a = book(10), b = book(11)
            var pack = Catalog.coverPack([Object.assign({ coverPng: picture(10) }, a), Object.assign({ coverPng: picture(11) }, b)])
            var at = [network.put(pack), pack.length], ben = install(true), lib = ben.shelf.library
            function has(w) { return lib.works.some(function (here) { return here.cid === w.cid && here.coverPng }) }
            announce([a], new Map([[a.cid, at]]))
            tryVerify(function () { return has(a) }, 8000)
            announce([b], new Map([[b.cid, at]]))
            tryVerify(function () { return has(b) }, 8000)
            compare(asks(ben, at[0]).length, 1, "fetched once")
        }

        function test_a_book_no_longer_shared_leaves_its_pack() {
            var ana = install(false), lib = ana.shelf.library
            share(lib, 4)
            share(lib, 5)
            lib.works = lib.works.map(function (w) { return Object.assign({}, w, { coverPng: picture(w.title.slice(-1)) }) })
            lib.sendPack()
            tryVerify(function () { return lib.sentPacks().length === 1 && !lib.catalogBusy }, 8000)
            var first = lib.sentPacks()[0][0], gone = lib.works[0].cid
            lib.stopSharing(lib.works[0])
            tryVerify(function () { return lib.works.length === 1 && !lib.stoppingShare && !lib.catalogBusy }, 10000)
            lib.sendPack()
            tryVerify(function () { return lib.sentPacks().length === 1 && lib.sentPacks()[0][0] !== first && !lib.catalogBusy }, 8000)
            verify(lib.sentPacks()[0][2].indexOf(gone) < 0)
            verify(network.files[lib.sentPacks()[0][0]].indexOf(gone) < 0)
            tryCompare(ana.basecamp.advertised, first, false)
        }

        // A lookup through the mixnet can take minutes, or find nobody at first. It goes on in the
        // background: downloadToUrl would give up after 30 s, and Storage answers nothing meanwhile.
        function test_a_pack_is_found_first_and_a_missing_one_holds_up_no_other() {
            var a = book(40), b = book(41), gone = "zDvGonePack" + Date.now()
            var pack = Catalog.coverPack([Object.assign({ coverPng: picture(41) }, b)]), cid = network.put(pack)
            var ben = install(true), lib = ben.shelf.library
            lib.packAgainMs = 60000
            ben.basecamp.routesLost = 2
            announce([a, b], new Map([[a.cid, [gone, 900]], [b.cid, [cid, pack.length]]]))
            tryVerify(function () { return lib.works.some(function (w) { return w.cid === b.cid && w.coverPng === picture(41) }) }, 10000)
            compare(asks(ben, cid), [[true, false]], "downloaded once, when it was found")
            compare(asks(ben, gone), [], "nothing to download")
            wait(500)
            compare(lib.packTries[gone], 1, "and it rests before the next try")
            ben.basecamp.calls.filter(function (c) { return c.method === "downloadManifest" }).forEach(function (c) {
                compare([c.args[1], c.args[2]], [true, false], "looked for through the mixnet only")
            })
        }

        // Anybody can send a list. A pack that lies is not used, and not asked for forever.
        function test_a_bad_pack_is_not_used() {
            var ben = install(true), lib = ben.shelf.library
            var a = book(6), b = book(7), c = book(8), d = book(9)
            function made(works) { return Catalog.coverPack(works.map(function (w) { return Object.assign({ coverPng: picture(6) }, w) })) }
            var broken = made([a]).replace("[[", "[[1],["), film = Array(200000).join("film film ")
            var missing = "zDvNobodyHasThisPack" + Date.now()
            announce([a, b, c, d], new Map([[a.cid, [network.put(broken), broken.length]], [b.cid, [network.put(film), 900]],
                                            [c.cid, [missing, 900]], [d.cid, [network.put(made([a, d])), made([a, d]).length]]]))
            tryVerify(function () { return lib.works.some(function (w) { return w.cid === d.cid && w.coverPng }) }, 12000,
                      "the good one behind the bad ones is still used")
            tryVerify(function () { return lib.packTries[missing] === 3 && !lib.routes[missing] }, 12000)
            wait(1000)
            tryVerify(function () { return lib.packNow === "" }, 12000)
            wait(300)
            verify(lib.packTries[missing] === 3 && lib.packNow === "", "given up")
            compare(asks(ben, missing), [])
            compare(asks(ben, network.put(broken)).length, 1)
            verify(asks(ben, network.put(film)).length <= 3)
            verify(ben.basecamp.calls.some(function (k) { return k.method === "downloadCancel" && k.args[0] === network.put(film) }), "too big: stopped")
            verify(!lib.works.some(function (w) { return (w.cid === b.cid || w.cid === c.cid) && w.coverPng }))
            asks(ben).forEach(function (how) { compare(how, [true, false], "nothing in the open") })
        }

        // A full pack of the biggest covers must not hold up the screen.
        function test_a_full_pack_is_read_quickly() {
            var ben = install(true), lib = ben.shelf.library, works = [], filler = Array(12000).join("x")
            for (var i = 0; i < 100; i++) works.push(book(100 + i))
            announce(works)
            tryVerify(function () { return lib.works.length >= 100 }, 8000)
            // Not made with coverPack: that would leave every cover checked already.
            var text = JSON.stringify({ kind: "parallel-shelf-covers", version: 1, covers: works.map(function (w, n) {
                return [w.cid, Catalog.b64encode(("\x89PNG\r\n\x1a\n" + n + filler).slice(0, 12000))]
            }) })
            var t0 = Date.now(), covers = Catalog.readCoverPack(text), read = Date.now() - t0
            lib.takePack("zDvFullPack", text)
            console.log("a pack of " + text.length + " characters: read in " + read + " ms, on the shelf in " + (Date.now() - t0 - read) + " ms")
            compare(covers.size, 100)
            compare(lib.works.filter(function (w) { return w.coverPng }).length, 100)
        }
    }
}
