.import "catalog.js" as Catalog

// Book requests: the notes board by the desk of the room. A reader writes a
// book they are looking for on a note and every reader with the Shelf sees it.
// A request carries no name and no key: its id comes from its words and a
// secret only the writer has (SharedList.qml), and showing that secret later is
// how the writer crosses the line out again. Requests travel on their own
// Delivery topic, so a Store page of book lists is never spent on them.
var TOPIC = "/parallel-shelf/1/requests/json"
// A test run moves the catalog to /parallel-shelf-test/<name>/catalog/json
// (Catalog.topicFor); its requests go beside it and never reach real readers.
var TEST_TOPIC_RE = /^\/parallel-shelf-test\/[a-z0-9-]{1,40}\/catalog\/json$/
var ASK_KIND = "book-request"
var DONE_KIND = "book-request-done"
var TEXT_MAX = 120
var KEEP_MAX = 200
var GONE_MAX = 2000
var MINE_MAX = 20
var DAY_MS = 86400000
var KEEP_MS = 60 * DAY_MS
var ID_RE = /^[0-9a-f]{32}$/

function topicFor(override) {
    var t = String(override || "")
    return TEST_TOPIC_RE.test(t) ? t.replace(/\/catalog\/json$/, "/requests/json") : TOPIC
}

function clean(raw) {
    return Catalog.cleanText(raw, TEXT_MAX)
}

// What two lines have in common when they ask for the same thing: the
// letters and digits, lower case, one space between words.
function keyOf(text) {
    return String(text || "").toLowerCase().replace(/[^a-z0-9\u00c0-\uffff]+/g, " ").replace(/^ | $/g, "")
}

// `by`: the hash of the writer's secret, another one for every note.
function askDocument(id, by, text, at) {
    return JSON.stringify({ kind: ASK_KIND, v: 1, id: id, by: by, text: clean(text), at: Math.floor(Number(at) || 0) })
}

function doneDocument(id, secret) {
    return JSON.stringify({ kind: DONE_KIND, v: 1, id: id, secret: secret })
}

// A message heard on the requests topic, plain JSON or base64.
// Returns { ask: true, id, by, text, at }, { done: true, id, secret } or null.
function read(body) {
    var obj = Catalog.readJson(body) || Catalog.readJson(Catalog.b64decode(body))
    if (!obj || typeof obj.id !== "string" || !ID_RE.test(obj.id)) return null
    if (obj.kind === DONE_KIND) {
        if (typeof obj.secret !== "string" || !ID_RE.test(obj.secret)) return null
        return { done: true, id: obj.id, secret: obj.secret }
    }
    if (obj.kind !== ASK_KIND || typeof obj.text !== "string" || !ID_RE.test(String(obj.by))) return null
    var text = clean(obj.text)
    var at = Math.floor(Number(obj.at) || 0)
    if (!text || !keyOf(text) || at <= 0) return null
    return { ask: true, id: obj.id, by: obj.by, text: text, at: at }
}

// The saved ledger: { list: [...newest first], gone: [ids crossed out] }.
function readSaved(raw, now) {
    var obj = Catalog.readJson(raw)
    var out = { list: [], gone: [] }
    if (!obj) return out
    var i
    if (Array.isArray(obj.gone)) {
        for (i = 0; i < obj.gone.length && out.gone.length < GONE_MAX; i++)
            if (typeof obj.gone[i] === "string" && ID_RE.test(obj.gone[i])) out.gone.push(obj.gone[i])
    }
    if (Array.isArray(obj.list)) {
        for (i = 0; i < obj.list.length && out.list.length < KEEP_MAX; i++) {
            var e = obj.list[i]
            if (!e || typeof e.id !== "string" || !ID_RE.test(e.id)) continue
            var text = clean(e.text)
            var at = Math.floor(Number(e.at) || 0)
            if (!text || at <= 0 || now - at > KEEP_MS) continue
            var row = { id: e.id, text: text, at: at, mine: false, sent: true, secret: "" }
            if (typeof e.secret === "string" && ID_RE.test(e.secret)) {
                row.mine = true
                row.secret = e.secret
                row.sent = e.sent === true
            }
            out.list.push(row)
        }
    }
    return out
}

function saveText(list, gone) {
    var rows = []
    var i
    for (i = 0; i < list.length; i++) {
        var e = list[i]
        var row = { id: e.id, text: e.text, at: e.at }
        if (e.mine) {
            row.secret = e.secret
            row.sent = e.sent === true
        }
        rows.push(row)
    }
    return JSON.stringify({ list: rows, gone: gone })
}

function indexOfId(list, id) {
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].id === id) return i
    return -1
}

function hasText(list, text) {
    var k = keyOf(text)
    var i
    for (i = 0; i < list.length; i++)
        if (keyOf(list[i].text) === k) return true
    return false
}

function countMine(list) {
    var n = 0
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].mine) n++
    return n
}

// A new list with this line in its place by time (newest first), or null
// when nothing changes: already there, crossed out, too old, or the same
// words as a line already written. A clock ahead of ours counts as now.
function withLine(list, gone, entry, now) {
    if (!entry || !ID_RE.test(String(entry.id || ""))) return null
    if (indexOfId(list, entry.id) >= 0 || gone.indexOf(entry.id) >= 0) return null
    var at = Math.min(Math.floor(Number(entry.at) || 0), now)
    if (at <= 0 || now - at > KEEP_MS) return null
    var text = clean(entry.text)
    if (!text || hasText(list, text)) return null
    var row = { id: entry.id, text: text, at: at, mine: entry.mine === true, sent: entry.mine === true ? entry.sent === true : true,
                secret: entry.mine === true ? String(entry.secret || "") : "" }
    var next = []
    var placed = false
    var i
    for (i = 0; i < list.length; i++) {
        if (!placed && list[i].at <= at) {
            next.push(row)
            placed = true
        }
        next.push(list[i])
    }
    if (!placed) next.push(row)
    // Past the limit the oldest lines of others go first; your own stay.
    for (i = next.length - 1; i >= 0 && next.length > KEEP_MAX; i--)
        if (!next[i].mine) next.splice(i, 1)
    return indexOfId(next, row.id) >= 0 ? next : null
}

function withoutLine(list, id) {
    var next = []
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].id !== id) next.push(list[i])
    return next
}

function withGone(gone, id) {
    if (gone.indexOf(id) >= 0) return gone
    var next = gone.concat([id])
    while (next.length > GONE_MAX) next.shift()
    return next
}

function withSent(list, id) {
    var next = []
    var i
    for (i = 0; i < list.length; i++) {
        var e = list[i]
        next.push(e.id === id ? { id: e.id, text: e.text, at: e.at, mine: e.mine, sent: true, secret: e.secret } : e)
    }
    return next
}

// Lines older than the ledger keeps drop off.
function fresh(list, now) {
    var next = []
    var i
    for (i = 0; i < list.length; i++)
        if (now - list[i].at <= KEEP_MS) next.push(list[i])
    return next.length === list.length ? list : next
}
