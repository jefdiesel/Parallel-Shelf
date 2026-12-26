.import "catalog.js" as Catalog

// The leaderboard of the room's dartboard: who finished 501 with the fewest
// darts. A reader who has finished a game may put it up under a name they type
// (nobody checks names, and none is needed to play). With the name go the
// darts themselves, one by one, and every reader's Shelf counts them again: a
// line that is not a whole game of 501, ended on a double, is not read. A
// reader has one line, their best. Scores travel on their own Delivery topic,
// the way the notes of the requests board do (SharedList.qml).
var TOPIC = "/parallel-shelf/1/darts/json"
var TEST_TOPIC_RE = /^\/parallel-shelf-test\/[a-z0-9-]{1,40}\/catalog\/json$/
var KIND = "darts-501"
var DONE_KIND = "darts-501-done"
var FROM = 501
var NAME_MAX = 20
var DARTS_MAX = 150         // a longer game is played, but not put up
var KEEP_MAX = 60
var GONE_MAX = 2000
var DAY_MS = 86400000
var AGAIN_MS = 10 * DAY_MS  // the network forgets: your own line is sent again this long after the last time
var ID_RE = /^[0-9a-f]{32}$/
var DART_RE = /^(0|25|Bull|[TD]?([1-9]|1[0-9]|20))$/

function topicFor(override) {
    var t = String(override || "")
    return TEST_TOPIC_RE.test(t) ? t.replace(/\/catalog\/json$/, "/darts/json") : TOPIC
}

function cleanName(raw) { return Catalog.cleanText(raw, NAME_MAX).replace(/\|/g, "").trim() }

// Two names are one when they differ only in capitals, accents' spelling, spaces or signs.
function nameKey(name) {
    var t = String(name || "").normalize("NFKC").toLowerCase()
    return t.replace(/[^a-z0-9\u00c0-\uffff]+/g, "") || t
}

function worth(dart) {
    if (dart === "Bull") return 50
    var m = dart.charAt(0) === "T" ? 3 : dart.charAt(0) === "D" ? 2 : 1
    return m * Number(m > 1 ? dart.slice(1) : dart)
}

// How many darts a game took, or 0 when these are not one: three to a turn,
// too many put you back to where the turn began, and the last is a double.
function count(darts) {
    var all = String(darts || "").split(" ")
    if (all.length > DARTS_MAX) return 0
    var left = FROM, begun = FROM, inTurn = 0
    for (var i = 0; i < all.length; i++) {
        if (!DART_RE.test(all[i])) return 0
        var next = left - worth(all[i])
        if (next === 0 && (all[i] === "Bull" || all[i].charAt(0) === "D")) return i === all.length - 1 ? all.length : 0
        if (next < 2) { left = begun; inTurn = 0; continue }
        left = next
        if (++inTurn === 3) { begun = left; inTurn = 0 }
    }
    return 0
}

function said(name, darts) { return name + "|" + darts }

function entryOf(o) {
    if (!o || typeof o.id !== "string" || !ID_RE.test(o.id) || typeof o.name !== "string" || typeof o.darts !== "string") return null
    var name = cleanName(o.name), n = count(o.darts), at = Math.floor(Number(o.at) || 0)
    if (!name || name !== o.name || !n || at <= 0) return null
    return { id: o.id, name: name, darts: o.darts, n: n, said: said(name, o.darts), at: at }
}

function scoreDocument(e, by) {
    return JSON.stringify({ kind: KIND, v: 1, id: e.id, by: by, name: e.name, darts: e.darts, at: e.at })
}

function doneDocument(id, secret) {
    return JSON.stringify({ kind: DONE_KIND, v: 1, id: id, secret: secret })
}

// A message heard on the topic, plain JSON or base64: a line, { done, id, secret } or null.
function read(body) {
    var obj = Catalog.readJson(body) || Catalog.readJson(Catalog.b64decode(body))
    if (!obj) return null
    if (obj.kind === DONE_KIND)
        return ID_RE.test(String(obj.id)) && ID_RE.test(String(obj.secret)) ? { done: true, id: String(obj.id), secret: String(obj.secret) } : null
    if (obj.kind !== KIND || !ID_RE.test(String(obj.by))) return null
    var e = entryOf(obj)
    if (e) e.by = String(obj.by)
    return e
}

function readSaved(raw, now) {
    var obj = Catalog.readJson(raw), out = { list: [], gone: [], name: "" }
    if (!obj) return out
    out.name = cleanName(obj.name)
    if (Array.isArray(obj.gone))
        out.gone = obj.gone.filter(function (g) { return typeof g === "string" && ID_RE.test(g) }).slice(-GONE_MAX)
    if (Array.isArray(obj.list)) obj.list.forEach(function (o) {
        var e = entryOf(o)
        if (!e) return
        if (ID_RE.test(String(o.secret))) {
            e.mine = true
            e.secret = String(o.secret)
            e.sentAt = Math.min(now, Math.floor(Number(o.sentAt) || 0))
        }
        out.list = withLine(out.list, out.gone, e, now) || out.list
    })
    return out
}

function saveText(list, gone, name) {
    return JSON.stringify({ name: name, gone: gone, list: list.map(function (e) {
        var row = { id: e.id, name: e.name, darts: e.darts, at: e.at }
        if (e.mine) {
            row.secret = e.secret
            row.sentAt = e.sentAt
        }
        return row
    }) })
}

// The fewest darts first; of two alike, the one who did it first.
function before(a, b) { return a.n !== b.n ? a.n < b.n : a.at !== b.at ? a.at < b.at : a.id < b.id }

// The line that stands under a name, or null.
function named(list, name) {
    var k = nameKey(name)
    for (var i = 0; i < list.length; i++)
        if (nameKey(list[i].name) === k) return list[i]
    return null
}

// A new list with this line in its place, or null when nothing changes: here
// already, taken down, or no better than the last of a full board. A name
// stands on the board once, with its best game (your own line stays yours).
function withLine(list, gone, e, now) {
    if (gone.indexOf(e.id) >= 0 || list.some(function (o) { return o.id === e.id })) return null
    var had = named(list, e.name)
    if (had && !(e.mine === true && had.mine) && (had.mine || !before(e, had))) return null
    if (had) list = withoutLine(list, had.id)
    var row = { id: e.id, name: e.name, darts: e.darts, n: e.n, said: e.said, at: Math.min(e.at, now),
                mine: e.mine === true, secret: e.mine === true ? e.secret : "",
                sent: e.mine !== true || e.sentAt > 0, sentAt: e.mine === true ? e.sentAt : 0 }      // (sent: other readers have it, and must be told when it comes down)
    var next = list.concat([row]).sort(function (a, b) { return before(a, b) ? -1 : 1 })
    for (var i = next.length - 1; i >= 0 && next.length > KEEP_MAX; i--)
        if (!next[i].mine) next.splice(i, 1)
    return next.indexOf(row) >= 0 ? next : null
}

function withoutLine(list, id) { return list.filter(function (e) { return e.id !== id }) }

function withGone(gone, id) { return gone.indexOf(id) >= 0 ? gone : gone.concat([id]).slice(-GONE_MAX) }

function withSent(list, id, now) {
    return list.map(function (e) { return e.id === id ? Object.assign({}, e, { sent: true, sentAt: now }) : e })
}

function mine(list) {
    for (var i = 0; i < list.length; i++)
        if (list[i].mine) return list[i]
    return null
}
