.import "catalog.js" as Catalog

// Share your art: the frame on the wall of the room. A reader paints a picture
// at the easel and keeps it; it stays on this machine until they choose to
// share it. A shared picture carries no name and no key: its id comes from the
// picture and a secret only the painter has (SharedList.qml), and showing that
// secret later takes it down again. Pictures travel on their own Delivery
// topic. A picture is strokes written as letters and digits (room/paint.mjs),
// never an image file.
var TOPIC = "/parallel-shelf/1/art/json"
// A test run moves the catalog to /parallel-shelf-test/<name>/catalog/json
// (Catalog.topicFor); its pictures go beside it and never reach real readers.
var TEST_TOPIC_RE = /^\/parallel-shelf-test\/[a-z0-9-]{1,40}\/catalog\/json$/
var ART_KIND = "art"
var DONE_KIND = "art-done"
var ART_MAX = 16000        // characters in one picture
var KEEP_MAX = 40          // pictures of other readers kept
var MINE_MAX = 12          // of your own
var GONE_MAX = 2000
var DAY_MS = 86400000
var KEEP_MS = 30 * DAY_MS  // other readers' pictures; your own stay until you delete them
var ID_RE = /^[0-9a-f]{32}$/
var ART_RE = /^[0-9A-Za-z](\.[0-9A-Za-z]{2}([0-9A-Za-z]{4})+)+$/

function topicFor(override) {
    var t = String(override || "")
    return TEST_TOPIC_RE.test(t) ? t.replace(/\/catalog\/json$/, "/art/json") : TOPIC
}

// A picture as it may be kept or sent: the right shape and not too long, or "".
function clean(raw) {
    var s = typeof raw === "string" ? raw : ""
    return s.length <= ART_MAX && ART_RE.test(s) ? s : ""
}

function artDocument(id, by, art, at) {
    return JSON.stringify({ kind: ART_KIND, v: 1, id: id, by: by, art: clean(art), at: Math.floor(Number(at) || 0) })
}

function doneDocument(id, secret) {
    return JSON.stringify({ kind: DONE_KIND, v: 1, id: id, secret: secret })
}

// A message heard on the art topic, plain JSON or base64.
// Returns { picture: true, id, by, art, at }, { done: true, id, secret } or null.
function read(body) {
    var obj = Catalog.readJson(body) || Catalog.readJson(Catalog.b64decode(body))
    if (!obj || typeof obj.id !== "string" || !ID_RE.test(obj.id)) return null
    if (obj.kind === DONE_KIND) {
        if (typeof obj.secret !== "string" || !ID_RE.test(obj.secret)) return null
        return { done: true, id: obj.id, secret: obj.secret }
    }
    if (obj.kind !== ART_KIND || !ID_RE.test(String(obj.by))) return null
    var art = clean(obj.art)
    var at = Math.floor(Number(obj.at) || 0)
    if (!art || at <= 0) return null
    return { picture: true, id: obj.id, by: obj.by, art: art, at: at }
}

// What is saved: { list: [...newest first], gone: [ids taken down or hidden], hung: the picture on the wall }.
function readSaved(raw, now) {
    var obj = Catalog.readJson(raw)
    var out = { list: [], gone: [], hung: "" }
    if (!obj) return out
    out.hung = clean(obj.hung)
    var i
    var others = 0
    var mine = 0
    if (Array.isArray(obj.gone)) {
        for (i = 0; i < obj.gone.length && out.gone.length < GONE_MAX; i++)
            if (typeof obj.gone[i] === "string" && ID_RE.test(obj.gone[i])) out.gone.push(obj.gone[i])
    }
    if (Array.isArray(obj.list)) {
        for (i = 0; i < obj.list.length; i++) {
            var e = obj.list[i]
            if (!e || typeof e.id !== "string" || !ID_RE.test(e.id)) continue
            var art = clean(e.art)
            var at = Math.floor(Number(e.at) || 0)
            if (!art || at <= 0) continue
            if (typeof e.secret === "string" && ID_RE.test(e.secret)) {
                if (mine++ >= MINE_MAX) continue
                out.list.push({ id: e.id, art: art, at: at, mine: true, shared: e.shared === true,
                                sent: e.shared === true && e.sent === true, secret: e.secret })
            } else {
                if (now - at > KEEP_MS || others++ >= KEEP_MAX) continue
                out.list.push({ id: e.id, art: art, at: at, mine: false, shared: true, sent: true, secret: "" })
            }
        }
    }
    return out
}

function saveText(list, gone, hung) {
    var rows = []
    var i
    for (i = 0; i < list.length; i++) {
        var e = list[i]
        var row = { id: e.id, art: e.art, at: e.at }
        if (e.mine) {
            row.secret = e.secret
            row.shared = e.shared === true
            row.sent = e.sent === true
        }
        rows.push(row)
    }
    return JSON.stringify({ list: rows, gone: gone, hung: clean(hung) })
}

function indexOfId(list, id) {
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].id === id) return i
    return -1
}

function indexOfArt(list, art) {
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].art === art) return i
    return -1
}

function countMine(list) {
    var n = 0
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].mine) n++
    return n
}

// A new list with this picture in its place by time (newest first), or null
// when nothing changes: already there, taken down, too old, or the very same
// picture again. A clock ahead of ours counts as now.
function withPicture(list, gone, entry, now) {
    if (!entry || !ID_RE.test(String(entry.id || ""))) return null
    if (indexOfId(list, entry.id) >= 0 || gone.indexOf(entry.id) >= 0) return null
    var art = clean(entry.art)
    if (!art || indexOfArt(list, art) >= 0) return null
    var mine = entry.mine === true
    var at = Math.min(Math.floor(Number(entry.at) || 0), now)
    if (at <= 0 || (!mine && now - at > KEEP_MS)) return null
    var row = { id: entry.id, art: art, at: at, mine: mine, shared: mine ? entry.shared === true : true,
                sent: mine ? entry.sent === true : true, secret: mine ? String(entry.secret || "") : "" }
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
    // Past the limit the oldest pictures of others go first; your own stay.
    var others = 0
    for (i = 0; i < next.length; i++)
        if (!next[i].mine) others++
    for (i = next.length - 1; i >= 0 && others > KEEP_MAX; i--) {
        if (!next[i].mine) {
            next.splice(i, 1)
            others--
        }
    }
    return indexOfId(next, row.id) >= 0 ? next : null
}

function withoutPicture(list, id) {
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

// The same list with one of your pictures marked shared, or sent.
function withMark(list, id, shared, sent) {
    var next = []
    var i
    for (i = 0; i < list.length; i++) {
        var e = list[i]
        next.push(e.id === id && e.mine
                  ? { id: e.id, art: e.art, at: e.at, mine: true, shared: shared, sent: shared && sent, secret: e.secret }
                  : e)
    }
    return next
}

// Other readers' pictures older than the gallery keeps drop off; yours stay.
function fresh(list, now) {
    var next = []
    var i
    for (i = 0; i < list.length; i++)
        if (list[i].mine || now - list[i].at <= KEEP_MS) next.push(list[i])
    return next.length === list.length ? list : next
}
