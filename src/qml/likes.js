.import "catalog.js" as Catalog

// Likes for the pictures readers share (art.js). A like says one thing: this
// picture. It carries no name; its id comes from the picture and a secret only
// its giver has (SharedList.qml), and showing that secret takes it back. A like
// counts for as long as other readers keep a shared picture, thirty days, so
// what hangs by the door changes with time. Nobody can check that a reader
// gives only one: a Shelf gives one for each picture, and that is all.
var TOPIC = "/parallel-shelf/1/likes/json"
var TEST_TOPIC_RE = /^\/parallel-shelf-test\/[a-z0-9-]{1,40}\/catalog\/json$/
var KIND = "art-like"
var DONE_KIND = "art-like-done"
var DAY_MS = 86400000
var KEEP_MS = 30 * DAY_MS
var AGAIN_MS = 10 * DAY_MS  // the network forgets: your own likes are sent again this long after the last time
var KEEP_MAX = 600          // likes kept, and
var EACH_MAX = 200          // for one picture: more are not counted
var GONE_MAX = 2000
var ID_RE = /^[0-9a-f]{32}$/

function topicFor(override) {
    var t = String(override || "")
    return TEST_TOPIC_RE.test(t) ? t.replace(/\/catalog\/json$/, "/likes/json") : TOPIC
}

function said(art) { return "like|" + art }

function entryOf(o) {
    var at = Math.floor(Number(o && o.at) || 0)
    if (!o || !ID_RE.test(String(o.id)) || !ID_RE.test(String(o.art)) || at <= 0) return null
    return { id: String(o.id), art: String(o.art), said: said(String(o.art)), at: at }
}

function likeDocument(e, by) {
    return JSON.stringify({ kind: KIND, v: 1, id: e.id, by: by, art: e.art, at: e.at })
}

function doneDocument(id, secret) {
    return JSON.stringify({ kind: DONE_KIND, v: 1, id: id, secret: secret })
}

// A message heard on the topic, plain JSON or base64: a like, { done, id, secret } or null.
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
    var obj = Catalog.readJson(raw), out = { list: [], gone: [] }
    if (!obj) return out
    if (Array.isArray(obj.gone))
        out.gone = obj.gone.filter(function (g) { return typeof g === "string" && ID_RE.test(g) }).slice(-GONE_MAX)
    if (Array.isArray(obj.list)) obj.list.slice(0, KEEP_MAX).reverse().forEach(function (o) {
        var e = entryOf(o)
        if (!e) return
        if (ID_RE.test(String(o.secret))) {
            e.mine = true
            e.secret = String(o.secret)
            e.sentAt = Math.min(now, Math.floor(Number(o.sentAt) || 0))
        }
        out.list = withLike(out.list, out.gone, e, now) || out.list
    })
    return out
}

function saveText(list, gone) {
    return JSON.stringify({ gone: gone, list: list.map(function (e) {
        var row = { id: e.id, art: e.art, at: e.at }
        if (e.mine) {
            row.secret = e.secret
            row.sentAt = e.sentAt
        }
        return row
    }) })
}

// A new list with this like in it, newest first, or null when nothing changes:
// here already, taken back, too old, yours a second time, or one too many for
// its picture. A clock ahead of ours counts as now.
function withLike(list, gone, e, now) {
    var at = Math.min(e.at, now), each = 0
    if (now - at > KEEP_MS || gone.indexOf(e.id) >= 0) return null
    for (var i = 0; i < list.length; i++) {
        if (list[i].id === e.id || e.mine === true && list[i].mine && list[i].art === e.art) return null
        if (list[i].art === e.art) each++
    }
    if (each >= EACH_MAX && e.mine !== true) return null
    var row = { id: e.id, art: e.art, said: e.said, at: at, mine: e.mine === true, secret: e.mine === true ? e.secret : "",
                sent: e.mine !== true || e.sentAt > 0, sentAt: e.mine === true ? e.sentAt : 0 }
    var k = 0
    while (k < list.length && list[k].at > at) k++
    var next = list.slice(0, k).concat([row], list.slice(k))
    for (var j = next.length - 1; j >= 0 && next.length > KEEP_MAX; j--)
        if (!next[j].mine) next.splice(j, 1)
    return next.indexOf(row) >= 0 ? next : null
}

function withoutLike(list, id) { return list.filter(function (e) { return e.id !== id }) }

function withGone(gone, id) { return gone.indexOf(id) >= 0 ? gone : gone.concat([id]).slice(-GONE_MAX) }

function withSent(list, id, now) {
    return list.map(function (e) { return e.id === id ? Object.assign({}, e, { sent: true, sentAt: now }) : e })
}

function fresh(list, now) {
    var next = list.filter(function (e) { return now - e.at <= KEEP_MS })
    return next.length === list.length ? list : next
}

// How many likes each picture has: { picture's id: number }.
function counts(list) {
    var n = {}
    list.forEach(function (e) { n[e.art] = (n[e.art] || 0) + 1 })
    return n
}

// The picture with the most likes among those that went out in the last thirty
// days, or null when none has one. Of two alike, the newer.
function best(pictures, n, now) {
    var top = null
    pictures.forEach(function (p) {
        if (!p.shared || !n[p.id] || now - p.at > KEEP_MS) return
        if (!top || n[p.id] > n[top.id] || n[p.id] === n[top.id] && (p.at > top.at || p.at === top.at && p.id < top.id)) top = p
    })
    return top
}
