import QtQuick
import "node.mjs" as Node

// This machine's blockchain node, for the desk's right computer: what it says, and the orders it takes.
// Asked of the Logos Blockchain module on this computer, the one the Blockchain app brings and shows, never of a
// website. Basecamp starts that module with this app where it is installed (metadata.json: optional), so the node
// can be turned on from here. Where it is not the question simply finds nobody. While its screen is closed only what everybody
// can see of a chain is read; rewards and the balance are asked for while you look at them. It never sends money
// and never reads a key: that is the Blockchain app's.
Item {
    id: link
    visible: false
    property var lib: null
    property bool live: false           // in the app (on its own the room shows sample figures)
    property bool watching: false       // its screen is open
    property bool logWanted: false      // and its log with it,
    property int logLines: 1            // so many of its last lines

    property var chain: null            // as Node.chainOf reads it, with peers and the clock; null: no node here
    property real settledAt: 0          // when it was first seen with every block, and not online yet (Node.settling)
    property bool there: false          // the module answers, whether a node runs in it or not
    property string doing: ""           // "start", "stop" or "restart" while that is under way
    property string order: ""           // the button whose answer is awaited
    property string said: ""            // what came of the last one
    property bool bad: false
    property var mining: null           // { on, paid, auto, accounts }
    property int mined: -1              // mined rewards waiting
    property var rewards: null          // for blocks made: { waiting, total }
    property string funds: ""           // the balance of all its accounts, in lepta
    property var stake: null            // what is old enough to win a block: { total, notes }
    property string peerId: ""
    property string network: ""
    property string part: ""            // its part in the Blend network
    property var blocks: []             // the newest first
    property var lines: []              // its log
    property string logSays: ""

    readonly property string stage: doing === "stop" ? "stopping" : chain ? (chain.state === "Online" ? "online" : "syncing")
        : doing ? "starting" : there ? "off" : "away"
    readonly property bool online: stage === "online"
    property int waiting: 0                // questions not answered yet
    property bool missed: false
    property real asked: 0
    property real started: 0

    function reach() { const api = live && lib ? lib.bridge || lib.host : null; return !!api && typeof api.callModuleAsync === "function" && typeof lib.callVia === "function" }
    function call(method, args, done, ms) {
        waiting++
        lib.callVia("blockchain_module", method, args, (raw) => { waiting = Math.max(0, waiting - 1); done(Node.answer(raw)) }, ms || 4000)
    }
    // (put down only when it is another answer than the last: what is drawn from it stays as it is, also under a finger)
    function put(name, value) { if (JSON.stringify(link[name]) !== JSON.stringify(value)) link[name] = value }
    function add(more) { if (chain) chain = Object.assign({}, chain, more) }

    function ask() {
        if (!reach()) return
        asked = Date.now()
        call("get_cryptarchia_info", [], (a) => {
            // (with its screen open one question lost on the way does not empty it)
            if (!a.ok && chain && watching && !missed && !/not running/i.test(a.error)) { missed = true; return }
            missed = false
            const now = a.ok ? Node.chainOf(a.value, chain) : null
            there = !!now || /not running/i.test(a.error)
            if (!now) { gone(); return }
            if (doing === "start" || doing === "restart") { doing = ""; tell("The node is running.", false) }
            chain = now
            call("get_network_info", [], (r) => { if (r.ok && r.value) add({ peers: Node.whole(r.value.n_peers), links: Node.whole(r.value.n_connections) }) })
            call("get_time_info", [], (r) => { const c = r.ok ? Node.clockOf(r.value) : null; if (c && chain) add({ epoch: c.epoch, now: c.now, genesis: c.genesis, tick: c.tick, slot: Math.max(chain.slot, c.now) }); if (Node.settling(chain)) { if (!settledAt) settledAt = Date.now() } else settledAt = 0 })
            if (watching) more()
            if (chain.state === "Online") settledAt = 0
        })
    }
    function gone() { chain = null; settledAt = 0; mining = null; mined = -1; rewards = null; funds = ""; stake = null; part = ""; blocks = [] }
    // What only its own screen shows. The questions about mining and rewards wait inside the node until it is
    // online, and hold up every other one: so not before.
    function more() {
        if (!network) call("get_chain_id", [], (r) => { if (r.ok && typeof r.value === "string") network = r.value.slice(0, 60) })
        if (!peerId) files((f) => call("get_peer_id", [f.config], (r) => { if (r.ok && typeof r.value === "string") peerId = r.value.slice(0, 80) }))
        if (!chain || chain.state !== "Online") return
        call("wallet_get_leader_aged_notes", [""], (r) => put("stake", r.ok && r.value && Array.isArray(r.value.notes) ? { total: String(r.value.total_value || ""), notes: r.value.notes.length } : null))
        call("pow_status", [], (r) => { put("mining", r.ok ? Node.miningOf(r.value) : null) })
        call("pow_claimable_rewards", [], (r) => { mined = r.ok && r.value ? Node.whole(r.value.claimable_tickets) : -1 })
        call("wallet_get_claimable_vouchers", [], (r) => { put("rewards", r.ok && r.value && Array.isArray(r.value.vouchers) ? { waiting: r.value.vouchers.length, total: String(r.value.total_claimable || "") } : null) })
        call("blend_info", [], (r) => { part = r.ok && r.value && r.value.node_id ? (r.value.core_info ? "Core" : "Edge") : "" })
        call("wallet_get_known_addresses", [], (r) => {
            const list = r.ok && Array.isArray(r.value) ? r.value : []
            if (!list.length || list.length > 32) { funds = ""; return }
            const has = []; let left = list.length
            for (const one of list) call("wallet_get_balance", [String(one)], (b) => { has.push(b.ok ? String(b.value) : "?"); if (--left === 0) funds = Node.sum(has) })
        })
        if (chain.tip) back(chain.tip, chain.height, [], blocks)
    }
    // the last blocks, from the newest back: those already here are not asked for again
    function back(id, height, list, known) {
        const had = known.find((b) => b.id === id)
        const next = (b) => {
            if (!b) { if (list.length) put("blocks", list); return }
            list.push(b)
            if (list.length >= 12 || height <= 1) put("blocks", list); else back(b.parent, height - 1, list, known)
        }
        if (had) next(had); else call("get_block", [id], (r) => next(r.ok ? Node.blockOf(r.value, id, height) : null))
    }

    // --- the orders ---
    function tell(words, wrong) { said = words; bad = !!wrong; hush.restart() }
    Timer { id: hush; interval: 14000; onTriggered: link.said = "" }
    function start() { if (stage === "off" && !order) begin("start") }
    function begin(what) {
        doing = what; said = ""; peerId = ""
        files((f) => {
            started = Date.now()
            // (its answer comes when it has caught up with what it has stored, which can take minutes)
            call("start", [f.config, f.deployment], (r) => {
                if (doing !== what) return
                if (!r.ok && !/already running/i.test(r.error)) { doing = ""; tell(Node.plain(r.error), true); return }
                started = Date.now(); ask()
            }, 900000)
        }, (error) => { doing = ""; tell(/file chosen/.test(error) ? error + " Choose it again in the Blockchain app." : "No node is set up yet. The Blockchain app sets one up.", true) })
    }
    // where its settings are, as the Blockchain app saved it
    function files(then, otherwise) {
        lib.callVia("parallel_shelf_core", "nodeFiles", [], (raw) => {
            const f = Node.answer(raw)
            if (f.ok && f.value && f.value.config) then({ config: String(f.value.config), deployment: String(f.value.deployment || "") }); else if (otherwise) otherwise(f.error)
        }, 8000)
    }
    // Basecamp opens it, or offers to install it
    function openApp() {
        const api = live && lib ? lib.host : null
        if (!api || typeof api.request !== "function") { tell("Open Blockchain from Basecamp's sidebar.", false); return }
        api.request("basecamp.apps.launch", { app: "blockchain_ui" }, (res) => { if (!res || !res.ok) tell("Open Blockchain from Basecamp's sidebar.", false) })
    }
    // (a node told to stop in its first moments can hang: so it is given ten seconds)
    function stop(again) {
        if (!chain || order || doing) return
        if (Date.now() - started < 10000) { tell("It has only just started. Give it ten seconds.", false); return }
        doing = "stop"; said = ""
        call("stop", [], (r) => {
            doing = ""
            if (!r.ok && !/not running/i.test(r.error)) { tell(Node.plain(r.error), true); ask(); return }
            gone(); there = true
            if (again) begin("restart"); else tell("The node has stopped.", false)
        }, 90000)
    }
    function send(key, method, args, words) {
        if (!online || order || doing) return
        order = key; said = ""
        call(method, args, (r) => { order = ""; tell(r.ok ? words : Node.plain(r.error), !r.ok); ask() }, 60000)
    }
    function mine(on) { send("mine", on ? "pow_start_mining" : "pow_stop_mining", [], on ? "Mining has begun." : "Mining has stopped.") }
    function collectAlone(on) { send("auto", on ? "pow_start_auto_claim" : "pow_stop_auto_claim", [], on ? "Auto-claim is on: tickets are claimed by themselves." : "Auto-claim is off: tickets wait for you, and expire.") }
    function collectMined() { send("mined", "pow_claim", [""], "Claim submitted. It arrives with one of the next blocks.") }
    function collectMade() { send("made", "leader_claim", [], "Claim submitted. It arrives with one of the next blocks.") }

    function readLog() {
        if (!reach()) return
        lib.callVia("parallel_shelf_core", "nodeLog", [logLines], (raw) => {
            const a = Node.answer(raw), was = lines
            if (!a.ok || !Array.isArray(a.value)) { lines = []; logSays = /written no log/.test(a.error) ? a.error : "The node's log could not be read."; return }
            logSays = ""
            if (was.length !== a.value.length || was[was.length - 1] !== a.value[a.value.length - 1]) lines = a.value
        }, 8000)
    }
    onWatchingChanged: if (watching) { said = ""; if (live) ask() }
    onLogWantedChanged: if (logWanted) readLog()
    onLogLinesChanged: if (logWanted) readLog()
    // Often only while its screen is open or something is under way; never a second round over one not answered yet.
    property bool near: false
    property bool awake: false
    Timer {
        interval: link.doing ? 3000 : link.watching ? 10000 : link.chain && link.near ? 20000 : 90000
        repeat: true; triggeredOnStart: true; running: link.awake
        onTriggered: if (!link.waiting || (!link.doing && Date.now() - link.asked > 90000) || (link.doing && Date.now() - link.asked > 8000)) link.ask()
    }
    Timer { interval: 4000; repeat: true; running: link.awake && link.logWanted; onTriggered: link.readLog() }
}
