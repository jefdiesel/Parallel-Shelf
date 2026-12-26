import QtQuick
import QtTest
import QtCore
import "../../src/qml"

// The app in Serbian: the switch, the texts that change with it, and what stays as readers wrote it.
Item {
    id: bench
    width: 1400; height: 900
    FakeNetwork { id: network }
    Component { id: memoryMaker; Settings { category: "parallel_shelf_v1" } }
    Component { id: installMaker; Install { network: network; privacy: true } }
    TestCase {
        name: "Language"
        when: windowShown
        function find(reader, name) { return findChild(reader.shelf, name) }
        property var memory: null
        function initTestCase() {
            Qt.application.organization = "parallel-shelf-tests"
            Qt.application.domain = "parallel-shelf.test"
            memory = memoryMaker.createObject(bench)
        }
        function init() { memory.setValue("serbian", false); memory.sync() }
        function cleanup() { Lang.serbian = false; memory.setValue("serbian", false); memory.sync() }

        function test_the_switch_changes_what_is_shown_at_once_and_is_kept() {
            var reader = createTemporaryObject(installMaker, bench), lib = reader.shelf.library
            var walkIn = find(reader, "shelf.roomToggle"), toggle = find(reader, "shelf.languageToggle")
            verify(walkIn); verify(toggle)
            compare(walkIn.text, "Walk in"); compare(toggle.text, "Srpski"); verify(!lib.serbian)
            lib.setSerbian(true)
            compare(walkIn.text, "Uđi"); compare(toggle.text, "English"); verify(lib.serbian)
            lib.setSerbian(false)
            compare(walkIn.text, "Walk in"); compare(toggle.text, "Srpski")
        }

        function test_a_title_is_never_translated() {
            Lang.serbian = true
            compare(Lang.t("Download"), "Preuzmi")
            compare(Lang.t("Download “Close”"), "Preuzmi „Close“")
            compare(Lang.t("Finished in 24 darts. Your best so far."), "Gotovo iz 24 strelice. Tvoj najbolji rezultat do sada.")      // sentence by sentence
            Lang.serbian = false
            compare(Lang.t("Download"), "Download")
        }

        // What the reader says instead of a page.
        function test_the_readers_messages_are_translated() {
            var reader = createTemporaryObject(installMaker, bench), said = find(reader, "readerNoteText")
            reader.shelf.readingNote = "Could not open this EPUB."; compare(said.text, "Could not open this EPUB.")
            reader.shelf.library.setSerbian(true); compare(said.text, "Ovaj EPUB nije mogao da se otvori.")
            reader.shelf.readingNote = "Opening…"; compare(said.text, "Otvaram…")
            reader.shelf.library.setSerbian(false); compare(said.text, "Opening…")
        }

        // Bagira's Serbian voice is an extra: offered when Serbian is chosen, where the room can be drawn; the answer is kept.
        function test_her_voice_is_offered_in_the_bookcases_too() {
            var reader = createTemporaryObject(installMaker, bench), lib = reader.shelf.library
            memory.setValue("voiceLater", false); lib.voiceLater = false
            var ask = find(reader, "shelf.voice.dialog"), adds = function () { return reader.basecamp.calls.filter(function (c) { return c.method === "fetchExtra" }).length }
            verify(ask && !ask.visible)
            reader.shelf.canDrawRoom = false
            lib.setSerbian(true); tryCompare(lib, "herVoice", "none", 5000); verify(!ask.visible, "no room, no Bagira")
            reader.shelf.canDrawRoom = true
            verify(ask.visible); compare(find(reader, "shelf.voice.later").text, "Ne sada"); compare(find(reader, "shelf.voice.download").text, "Preuzmi")
            verify(ask.x >= 0 && ask.y >= 0 && ask.x + ask.width <= reader.width && ask.y + ask.height <= reader.height)
            find(reader, "shelf.voice.later").clicked()
            verify(!ask.visible && lib.voiceLater); compare(adds(), 0, "nothing is fetched")
            lib.setSerbian(false); lib.setSerbian(true); verify(ask.visible, "chosen again, offered again")
            reader.shelf.forceActiveFocus(); keyClick(Qt.Key_Escape); verify(!ask.visible, "Esc is Not now")
            reader.basecamp.extraError = { voice: "It is not there to download at the moment." }
            lib.setSerbian(false); lib.setSerbian(true); find(reader, "shelf.voice.download").clicked()
            verify(!ask.visible); tryVerify(function () { return Lang.t(reader.shelf.notice) === "Njen glas nije stigao: Trenutno ne može da se preuzme." }, 3000, reader.shelf.notice)
            reader.basecamp.voiceFound = true                        // (put into Downloads by hand)
            lib.setSerbian(false); lib.setSerbian(true); find(reader, "shelf.voice.download").clicked()
            tryCompare(lib, "herVoice", "here", 3000)
            lib.herVoice = "none"; reader.basecamp.voiceHere = reader.basecamp.voiceFound = false; reader.basecamp.extraError = ({})
            lib.setSerbian(false); lib.setSerbian(true); find(reader, "shelf.voice.download").clicked()
            tryCompare(lib, "herVoice", "here", 3000); compare(Lang.t(reader.shelf.notice), "Stigao je Bagirin glas na srpskom.")
            lib.setSerbian(false); lib.setSerbian(true); verify(!ask.visible)
            lib.setSerbian(false)          // (what an app was left in is what the next one opens in)
        }

        function test_the_room_changes_too() {
            var reader = createTemporaryObject(installMaker, bench)
            reader.shelf.canDrawRoom = true
            reader.shelf.openRoom()
            tryVerify(function () { return reader.shelf.roomView.item && reader.shelf.roomView.item.mode === "menu" }, 25000)
            var room = reader.shelf.roomView.item, walk = findChild(room, "hero.roam"), language = findChild(room, "hero.language")
            compare(walk.label, "Walk around"); compare(language.label, "Srpski")
            language.clicked()
            compare(walk.label, "Prošetaj"); compare(language.label, "English")
            compare(findChild(room, "hero.room.by.still").text, "Slika")
            room.panel = "desk"
            tryVerify(function () { return room.panel === "desk" })
            language.clicked()
            compare(walk.label, "Walk around")
        }
    }
}
