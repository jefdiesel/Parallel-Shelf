import QtQuick
import QtTest
import "../../src/qml/room"

// The wiki computer's screen by itself: what it opens, how it finds its way back, and how it stays live. The pages come
// from `lib` here; the room gives it only its colours and its type.
Item {
    id: bench
    width: 1200; height: 760
    QtObject {
        id: theRoom; property bool inFront: true
        property color ink: "#152521"; property color paper: "#F5F5EF"; property color signal: "#FFD328"; property color fog: "#DBDDD7"; property color grey: "#848E88"
        property color moss: "#616E69"; property color slate: "#475651"; property color night: "#0A1210"; property color outline: "#80F5F5EF"; property color steel: "#5F797C"; property color plum: "#48373F"; property color tan: "#A18863"
        property string serif: "serif"; property string sans: "sans-serif"; property string mono: "monospace"; property int labelWeight: Font.Medium
        function thin(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    }
    QtObject {
        id: theLib
        property var pages: ({})
        property var asked: []
        property bool down: false
        property bool old: false            // the core does not know the call
        property var held: null             // a list: answers wait in it
        function wikiRead(path, done) {
            asked = asked.concat([path])
            var p = pages[path], a = old ? { ok: false, page: null, older: true, error: "Reading Parallel Wiki needs a newer Parallel Shelf Core: update it in Basecamp." } : down ? { ok: false, page: null, error: "Could not reach Parallel Wiki." } : p ? { ok: true, page: JSON.parse(JSON.stringify(p)), error: "" } : { ok: false, page: null, error: "There is no such page on Parallel Wiki." }
            if (held) held.push(function () { done(a) }); else done(a)
        }
    }
    Component { id: maker; Wiki { room: theRoom; lib: theLib } }

    TestCase {
        name: "Wiki"
        when: windowShown
        function words(n, what) { var l = []; for (var i = 0; i < n; i++) l.push({ t: "p", q: false, s: what + " " + i + ": a few words of it, long enough to stand on a line of their own" }); return l }
        function edit(name, when) { return { t: "row", kind: "edit", sec: "in Circles", how: "N", size: "(+1)", who: "someone", d: "(why)", l: [], s: name, p: "/wiki/circles/" + name.toLowerCase(), w: when, x: "in Circles", n: "", g: "" } }
        function page(path, title, blocks, article) { return { crumbs: [["Wiki", "/"]], path: path, title: title, by: "", updated: "3 Oct 2026", minutes: 2, article: !!article, blocks: blocks } }
        property var wiki: null
        function init() {
            failOnWarning(/Wiki\.qml/)
            theLib.down = false; theLib.held = null; theLib.asked = []
            theLib.pages = ({ "/": page("/", "Parallel Wiki", [{ t: "p", q: false, s: "See <a href=\"/wiki/circles/aba\">Aba</a> or <a href=\"https://example.org/x\">outside</a>" }, { t: "row", kind: "page", s: "Playbooks", p: "/wiki/playbooks", n: "15", d: "How to", l: ["one"], x: "How to", w: "", g: "" }, { t: "row", kind: "place", s: "Berlin", p: "/wiki/circles/berlin", g: "Germany", d: "Circles", l: [], x: "" },
                                { t: "topics", l: [{ s: "tools", p: "/tags/tools", n: "3" }] }, { t: "facts", l: [["Where", "Here"]] }, { t: "cells", h: ["N", "What"], c: ["1", "<b>x</b>"] }, { t: "code", q: false, s: "a  b\nc" }, { t: "li", n: 1, m: "1.", q: true, s: "one" }, { t: "h", n: 2, s: "Head" }]),
                           "/recent": page("/recent", "Recent changes", [edit("Aba", "1 Oct 2026, 10:00"), edit("Jos", "1 Oct 2026, 09:00")]),
                           "/resources": page("/resources", "The library", words(60, "Line")),
                           "/wiki/circles/aba": page("/wiki/circles/aba", "Aba", words(40, "Aba"), true),
                           "/wiki/playbooks": page("/wiki/playbooks", "Playbooks", words(3, "Playbook")),
                           "/search?q=parallel%20polis": page("/search?q=parallel%20polis", "Search", words(2, "Found")) })
            wiki = createTemporaryObject(maker, bench)
            wiki.shown = true
            tryCompare(wiki, "opacity", 1, 3000)
        }
        function part(name) { var it = findChild(wiki, name); verify(it, name); return it }
        function press(it) { verify(waitForRendering(wiki)); mouseClick(it, it.width / 2, it.height / 2) }

        function test_it_opens_on_the_main_page_and_every_kind_of_line_shows() {
            compare(part("wiki.title").text, "Parallel Wiki"); compare(wiki.changes.length, 2); compare(wiki.news.length, 0, "what was there before you came is not news")
            verify(part("wiki.live").text.indexOf("Live") === 0, part("wiki.live").text)
            compare(part("wiki.address").text, "https://parallelwiki.org")
            for (var i = 0; i < wiki.page.blocks.length; i++) { var l = part("wiki.line." + i); verify(l.item && l.height > 10 && l.item.width > 0, "line " + i + " (" + wiki.page.blocks[i].t + ")"); verify(l.width <= part("wiki.list").width) }
        }
        // The Logos type, each face in its role: the title and the headings in the display face, whichever the room has for it;
        // smaller heads, running text and names in Public Sans; heads of columns, code and the address in the mono.
        function test_each_typeface_has_its_role() {
            theLib.pages["/wiki/circles/aba"] = page("/wiki/circles/aba", "Aba", [{ t: "h", n: 2, s: "Two" }, { t: "h", n: 3, s: "Three" }, { t: "h", n: 4, s: "Four" }, { t: "p", q: false, s: "Running text" }, { t: "code", q: false, s: "code" }, { t: "cells", f: true, h: ["N", "What"], c: ["1", "cell"] }], true)
            wiki.go("/wiki/circles/aba"); compare(part("wiki.title").text, "Aba")
            function face(it, text) { if (it.text === text && it.font !== undefined) return it.font; for (var i = 0; i < it.children.length; i++) { var f = face(it.children[i], text); if (f) return f } return null }
            var is = function (it, text, family, weight) { var f = face(it, text); verify(f, text); compare(f.family, family, text); if (weight !== undefined) compare(f.weight, weight, text) }
            compare(part("wiki.title").font.family, theRoom.serif); compare(part("wiki.title").font.weight, Font.Normal)
            is(part("wiki.home"), "Parallel Wiki", theRoom.serif, Font.Normal)
            is(part("wiki.line.0"), "Two", theRoom.serif, Font.Normal)
            is(part("wiki.line.1"), "Three", theRoom.sans, Font.Normal); is(part("wiki.line.2"), "Four", theRoom.sans, Font.DemiBold)
            is(part("wiki.line.3"), "Running text", theRoom.sans); is(part("wiki.line.4"), "code", theRoom.mono)
            is(part("wiki.line.5"), "WHAT", theRoom.mono); is(part("wiki.line.5"), "cell", theRoom.sans)
            compare(part("wiki.address").font.family, theRoom.mono)
        }
        function test_words_from_a_page_stay_words() {
            var odd = edit("<b>A</b> & B", "<i>10:00</i>"); odd.sec = "in <img src='x.png'> &lt;"
            wiki.changes = [odd]
            verify(part("wiki.last").text.indexOf("<u>&lt;b>A&lt;/b> &amp; B</u> in &lt;img src='x.png'> &amp;lt;, &lt;i>10:00") > 0, part("wiki.last").text)
            // the names of a table's columns: capitals, and no marks
            var cells = wiki.page.blocks.findIndex(function (b) { return b.t === "cells" }), it = part("wiki.line." + cells).item
            compare(it.plain("<b>Name</b> &amp; place"), "NAME & PLACE"); compare(it.plain("a &lt;img&gt;"), "A <IMG>")
        }
        function test_you_find_your_way_and_back_to_where_you_were() {
            press(part("wiki.tab.0")); compare(part("wiki.title").text, "The library")
            tryCompare(part("wiki.list"), "atTop", false, 2000)
            var y = part("wiki.list").contentY; mouseWheel(part("wiki.list"), 300, 200, 0, -600); tryVerify(function () { return part("wiki.list").contentY > y + 40 }, 2000, "the wheel moves it")
            tryCompare(part("wiki.list"), "moving", false, 3000); part("wiki.list").positionViewAtIndex(30, ListView.Beginning)
            press(part("wiki.change.0")); compare(wiki.at, "/wiki/circles/aba"); compare(part("wiki.title").text, "Aba"); tryVerify(function () { var l = part("wiki.list"); return Math.abs(l.contentY - l.originY) < 1 && part("wiki.title").mapToItem(l, 0, 0).y > 20 }, 2000, "a new page begins at its very top")
            verify(part("wiki.say").text.indexOf("Updated 3 Oct 2026") === 0)
            press(part("wiki.back")); compare(wiki.at, "/resources")
            tryVerify(function () { return part("wiki.list").indexAt(4, part("wiki.list").contentY + 4) === 30 }, 2000, "at the line you left it")
            press(part("wiki.back")); compare(wiki.at, "/"); compare(wiki.trail.length, 0)
            press(part("wiki.line.1")); compare(wiki.at, "/wiki/playbooks", "a row leads to its page")
            part("wiki.field").text = " parallel  polis"; press(part("wiki.search")); compare(wiki.at, "/search?q=parallel%20polis"); compare(part("wiki.title").text, "Search")
        }
        function test_a_link_out_of_the_wiki_is_only_shown() {
            wiki.follow("https://example.org/x"); compare(wiki.at, "/"); compare(part("wiki.address").text, "https://example.org/x")
            wiki.follow("/wiki/circles/aba"); compare(wiki.at, "/wiki/circles/aba"); compare(part("wiki.address").text, "https://parallelwiki.org/wiki/circles/aba")
            wiki.go("javascript:alert(1)"); wiki.go("//evil.example"); compare(wiki.at, "/wiki/circles/aba", "and what is no page here is not asked for")
        }
        function test_it_stays_live() {
            wiki.go("/wiki/circles/aba"); tryCompare(part("wiki.list"), "atTop", false, 2000); part("wiki.list").positionViewAtIndex(20, ListView.Beginning)
            theLib.asked = []; wiki.listen(); compare(theLib.asked, ["/recent"], "one question, when nothing has changed"); compare(wiki.news.length, 0)
            // another page is edited: it is said, and what you read stays as it is
            theLib.pages["/recent"].blocks.unshift(edit("Jos", "1 Oct 2026, 11:00")); theLib.asked = []; wiki.listen()
            compare(theLib.asked, ["/recent"]); compare(wiki.news.length, 1); compare(wiki.freshPage, false); verify(wiki.isNew(wiki.changes[0]) && !wiki.isNew(wiki.changes[1]))
            // the one before you is: it is fetched again, and you stay at your line
            theLib.pages["/recent"].blocks.unshift(edit("Aba", "1 Oct 2026, 11:30")); theLib.pages["/wiki/circles/aba"].blocks[39].s = "A new last line"; theLib.asked = []; wiki.listen()
            compare(theLib.asked, ["/recent", "/wiki/circles/aba"]); compare(wiki.page.blocks[39].s, "A new last line"); compare(wiki.freshPage, true); compare(wiki.news.length, 2)
            tryVerify(function () { return part("wiki.list").indexAt(4, part("wiki.list").contentY + 4) === 20 }, 2000, "at the line you were reading")
            verify(part("wiki.say").text.indexOf("Edited just now: this is the new page") === 0)
            // the list of edits itself, open, is brought up to date as it comes
            wiki.go("/recent"); theLib.pages["/recent"].blocks.unshift(edit("Uyo", "1 Oct 2026, 12:00")); wiki.listen(); compare(wiki.page.blocks[0].s, "Uyo")
        }
        function test_it_asks_only_while_it_is_open_and_less_often_when_nobody_answers() {
            var beat = part("wiki.beat")
            compare(beat.interval, 60000); theLib.down = true
            wiki.listen(); compare(beat.interval, 120000); for (var i = 0; i < 8; i++) wiki.listen()
            compare(beat.interval, 600000, "never less often than every ten minutes"); verify(part("wiki.live").text.indexOf("Site not reached") === 0); compare(wiki.error, "", "and what you read stays")
            wiki.go("/wiki/playbooks"); compare(wiki.error, "Could not reach Parallel Wiki."); compare(part("wiki.error").visible, true)
            theLib.down = false; wiki.go("/wiki/playbooks"); compare(wiki.error, ""); wiki.listen(); compare(beat.interval, 60000)
            wiki.shown = false; compare(beat.running, false)
        }
        // An older core: the line at the top says what the page says, not that the site was not reached.
        function test_an_older_core_is_said_in_both_places() {
            theLib.old = true; wiki.listen()
            compare(part("wiki.live").text, "Needs a newer Parallel Shelf Core")
            wiki.go("/wiki/playbooks"); compare(wiki.error, "Reading Parallel Wiki needs a newer Parallel Shelf Core: update it in Basecamp.")
            theLib.old = false; wiki.go("/wiki/playbooks"); wiki.listen()
            verify(part("wiki.live").text.indexOf("Live") === 0, part("wiki.live").text); compare(wiki.error, "")
        }
        function test_an_answer_that_comes_late_does_not_take_your_page_away() {
            theLib.held = []; wiki.go("/resources"); wiki.go("/wiki/playbooks"); compare(wiki.busy, true)
            var l = theLib.held; theLib.held = null
            l[1](); compare(part("wiki.title").text, "Playbooks"); compare(wiki.busy, false)
            l[0](); compare(part("wiki.title").text, "Playbooks", "the first one asked for came last")
            theLib.held = []; wiki.go("/resources"); compare(part("wiki.title").text, "The library", "a page read before is there at once"); theLib.held = null
        }
        function test_without_the_app_it_says_so() {
            var alone = createTemporaryObject(maker, bench, { lib: null }); alone.shown = true
            verify(alone.error.indexOf("The room is running on its own") === 0); compare(alone.page, null)
        }
    }
}
