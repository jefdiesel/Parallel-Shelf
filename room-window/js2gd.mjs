// js2gd.mjs <out.gd> <file.mjs> <name> ...: the app's own logic for the 3D window. Takes the named functions and all they
// need from a module and writes them down in the window's language, so that there is one Bagira and not two.
//   node --expose-internals js2gd.mjs logic.gd logic.mjs catStep catBones ...
import { createRequire } from "node:module"
import { readFileSync, writeFileSync } from "node:fs"
const acorn = createRequire(import.meta.url)("internal/deps/acorn/acorn/dist/acorn")
const [out, file, ...roots] = process.argv.slice(2)
const src = readFileSync(file, "utf8"), tree = acorn.parse(src, { ecmaVersion: "latest", sourceType: "module", locations: true })
const fail = (n, why) => { throw new Error(why + " (line " + (n.loc ? n.loc.start.line : "?") + "): " + src.slice(n.start, n.start + 90)) }
const isFn = (n) => n && /Function/.test(n.type)
const kids = (n) => Object.keys(n).filter((k) => !["loc", "b", "own", "fnOf"].includes(k)).flatMap((k) => Array.isArray(n[k]) ? n[k] : [n[k]]).filter((v) => v && typeof v.type === "string")
// --- which of the module is needed ---
const top = new Map(), loose = []
for (let n of tree.body) {
    if (n.type === "ExportNamedDeclaration") n = n.declaration
    if (!n) continue
    if (n.type === "FunctionDeclaration") top.set(n.id.name, { name: n.id.name, fn: n, at: n.start })
    else if (n.type === "VariableDeclaration") for (const d of n.declarations) { if (d.id.type === "Identifier") top.set(d.id.name, { name: d.id.name, fn: d.init && d.init.type === "ArrowFunctionExpression" ? d.init : null, init: d.init, at: d.start }) }
    else if (n.type === "ExpressionStatement") loose.push(n)
}
const names = (n, set = new Set()) => { if (n.type === "Identifier") set.add(n.name); for (const k of kids(n)) names(k, set); return set }
const need = new Set(), queue = roots.slice()
const reach = () => { while (queue.length) { const n = queue.pop(); if (need.has(n) || !top.has(n)) continue; need.add(n); const t = top.get(n); for (const m of names(t.fn || t.init || { type: "x" })) queue.push(m) } }
for (const r of roots) if (!top.has(r)) throw new Error("no " + r + " in " + file)
reach()
const extra = loose.filter((s) => { const e = s.expression, o = e.type === "AssignmentExpression" ? e.left : e.type === "CallExpression" ? e.callee : null; let b = o; while (b && b.type === "MemberExpression") b = b.object; return b && need.has(b.name) })
for (const s of extra) for (const m of names(s)) queue.push(m)
reach()
// --- which name means what: every declaration gets a name of its own, for blocks may not hide one another there ---
const RESERVED = new Set(("abs absf absi acos asin atan atan2 ceil clamp cos sin tan floor max min pow round sign sqrt lerp wrap step range len char ord str int float bool print hash load preload seed is as in and or not if elif else for while match when break continue pass return class class_name extends self super signal func static const enum var await yield assert void PI TAU INF NAN " +
    "name get set free new range script owner position rotation scale notification call connect smoothstep move_toward snapped ease fmod exp log typeof weakref error_string type_string deg_to_rad randf randi trait namespace null true false Array Dictionary String Vector2 Color").split(" "))
const own = (name) => RESERVED.has(name) ? name + "_" : name
class Scope { constructor(up, fn) { this.up = up; this.fn = fn; this.m = new Map() } find(n) { return this.m.get(n) || (this.up && this.up.find(n)) } }
let used
const declare = (scope, id, kind) => { let g = RESERVED.has(id.name) || top.has(id.name) ? id.name + "_" : id.name, k = 2; const base = g; while (used.has(g)) g = base + "_" + k++; used.add(g); const b = { gd: g, fn: scope.fn, sets: 0, inner: false, kind: kind, start: id.start }; scope.m.set(id.name, b); id.b = b; return b }
function patterns(p, f) { if (!p) return; if (p.type === "Identifier") f(p); else if (p.type === "ArrayPattern") p.elements.forEach((e) => patterns(e, f)); else if (p.type === "AssignmentPattern") patterns(p.left, f); else fail(p, "a pattern not known") }
function bind(n, scope) {
    if (!n) return
    const all = (l) => l.forEach((k) => bind(k, scope))
    const hoist = (body) => body.forEach((s) => { if (s.type === "VariableDeclaration") s.declarations.forEach((d) => patterns(d.id, (id) => declare(scope, id, d.init && isFn(d.init) ? "fn" : "var").table = d.id.type === "Identifier" && d.init && d.init.type === "ObjectExpression")); else if (s.type === "FunctionDeclaration") declare(scope, s.id, "fn") })
    switch (n.type) {
    case "Identifier": { const b = scope.find(n.name); if (b) { n.b = b; if (b.fn !== scope.fn) b.inner = true } return }
    case "MemberExpression": bind(n.object, scope); if (n.computed) bind(n.property, scope); return
    case "Property": if (n.computed) bind(n.key, scope); bind(n.value, scope); return
    case "FunctionDeclaration": case "ArrowFunctionExpression": case "FunctionExpression": {
        const s = new Scope(scope, n)
        n.params.forEach((p) => { patterns(p, (id) => declare(s, id, "param")); if (p.type === "AssignmentPattern") bind(p.right, s) })
        const before = scope; scope = s
        if (n.body.type === "BlockStatement") { hoist(n.body.body); n.body.body.forEach((k) => bind(k, s)) } else bind(n.body, s)
        scope = before; return }
    case "BlockStatement": { const s = scope = new Scope(scope, scope.fn); hoist(n.body); n.body.forEach((k) => bind(k, s)); return }
    case "ForStatement": { scope = new Scope(scope, scope.fn); if (n.init && n.init.type === "VariableDeclaration") hoist([n.init]); all([n.init, n.test, n.update, n.body].filter(Boolean)); return }
    case "ForInStatement": case "ForOfStatement": { bind(n.right, scope); scope = new Scope(scope, scope.fn); hoist([n.left]); bind(n.body, scope); return }
    case "VariableDeclarator": bind(n.init, scope); return
    case "AssignmentExpression": case "UpdateExpression": { const l = n.left || n.argument; bind(l, scope); if (l.type === "Identifier" && l.b) l.b.sets++; if (l.type === "ArrayPattern") fail(n, "an assignment to a pattern"); bind(n.right, scope); return }
    default: kids(n).forEach((k) => bind(k, scope)) }
}
// (there a function within a function takes a copy of what it finds outside: what changes is kept in a box of one)
const boxed = (b) => b && b.inner && b.sets > 0
// --- writing it down ---
const known = new Set(); { const c = top.get("newCat"); if (c) (function f(n) { if (n.type === "ReturnStatement" && n.argument.type === "ObjectExpression") n.argument.properties.forEach((p) => known.add(p.key.name || p.key.value)); kids(n).forEach(f) })(c.fn) }
let lines = [], depth = 0, pre = null, counter = 0, after = []
const say = (s) => lines.push("\t".repeat(depth) + s)
const isFloat = (n) => n.type === "Literal" ? typeof n.value === "number" && /[.e]/.test(n.raw) : n.type === "BinaryExpression" ? n.operator === "/" || n.operator === "%" || (/^[+*-]$/.test(n.operator) && (isFloat(n.left) || isFloat(n.right))) : n.type === "UnaryExpression" ? isFloat(n.argument) : n.type === "CallExpression" && n.callee.type === "MemberExpression" && n.callee.object.name === "Math" && /^(sin|cos|hypot|sqrt|atan2?|pow)$/.test(n.callee.property.name)
const isBool = (n) => n.type === "UnaryExpression" ? n.operator === "!" : n.type === "BinaryExpression" ? /^([<>]=?|[!=]==?|in)$/.test(n.operator) : n.type === "LogicalExpression" ? isBool(n.left) && isBool(n.right) : n.type === "Literal" && typeof n.value === "boolean"
const mathName = (n) => n.type === "MemberExpression" && !n.computed && n.object.name === "Math" && !n.object.b ? n.property.name : ""
const literal = (n) => { if (n.value === null) return "null"; if (typeof n.value === "string") return JSON.stringify(n.value); if (typeof n.value === "number") return n.raw.startsWith(".") ? "0" + n.raw : n.raw; return String(n.value) }
function test(n) {                                       // where only yes or no is asked
    if (n.type === "LogicalExpression") return "(" + test(n.left) + (n.operator === "&&" ? " and " : " or ") + test(n.right) + ")"
    if (n.type === "UnaryExpression" && n.operator === "!") return "(not " + test(n.argument) + ")"
    return ex(n)
}
const ref = (b) => boxed(b) ? b.gd + "[0]" : b.gd
function member(n, left) {
    // (a table asked for a word it may not hold gives nothing there, and a fault here)
    const q = n.property
    if (n.computed && !left && !(n.object.b && n.object.b.table) && q.type === "BinaryExpression" && q.operator === "-") return "_i(" + ex(n.object) + ", " + ex(q) + ")"      // (the last of none is nothing)
    if (n.computed) return !left && n.object.b && n.object.b.table ? ex(n.object) + ".get(" + ex(n.property) + ")" : ex(n.object) + "[" + ex(n.property) + "]"
    const p = n.property.name
    if (mathName(n)) { if (p === "PI") return "PI"; if (p === "random") return "_random"; fail(n, "Math." + p) }
    if (p === "length") return ex(n.object) + ".size()"
    if (p === "through") return "_marked(" + ex(n.object) + ")"
    return left || (known.has(p) && n.object.name === "cat") ? ex(n.object) + "." + p : ex(n.object) + '.get("' + p + '")'
}
function call(n) {
    const c = n.callee, m = mathName(c), A = n.arguments
    if (m) {
        const a = A.map(ex)
        if (m === "min" || m === "max") return m + "(" + a.join(", ") + ")"
        if (m === "hypot") return "sqrt(" + a.map((v) => "_sq(" + v + ")").join(" + ") + ")"
        if (m === "round") return "floor(" + a[0] + " + 0.5)"
        const same = { abs: "abs", sin: "sin", cos: "cos", sqrt: "sqrt", atan2: "atan2", atan: "atan", floor: "floor", ceil: "ceil", sign: "sign", pow: "pow", exp: "exp", acos: "acos", asin: "asin", log: "log" }[m]        // (log: added for hoop.mjs, the natural one in both)
        if (!same) fail(n, "Math." + m)
        return same + "(" + a.join(", ") + ")"
    }
    if (c.type === "MemberExpression" && !c.computed) {
        const p = c.property.name
        if (c.object.regex) { const w = /^\^([\w ]+)$/.exec(c.object.regex.pattern); if (!w || p !== "test" || c.object.regex.flags) fail(n, "a pattern not known"); return ex(A[0]) + ".begins_with(" + JSON.stringify(w[1]) + ")" }
        if (c.object.name === "Object" && !c.object.b) { if (p === "keys") return ex(A[0]) + ".keys()"; if (p === "assign") return A.slice(1).reduce((v, x) => "_with(" + v + ", " + ex(x) + ")", ex(A[0])); fail(n, "Object." + p) }
        if (p === "fill" && c.object.type === "NewExpression") return "_fill(" + ex(c.object.arguments[0]) + ", " + ex(A[0]) + ")"
        const o = ex(c.object), a = A.map(ex), one = isFn(A[0]) ? A[0].params.length < 2 : true
        switch (p) {
        case "push": if (a.length > 1) return o + ".append_array([" + a.join(", ") + "])"; return o + ".append(" + a[0] + ")"
        case "unshift": return o + ".push_front(" + a[0] + ")"
        case "shift": return "_shift(" + o + ")"
        case "pop": return "_pop(" + o + ")"
        case "slice": return a.length ? o + ".slice(" + a.join(", ") + ")" : o + ".duplicate()"
        case "concat": return "(" + [o].concat(a).join(" + ") + ")"
        case "some": return one ? o + ".any(" + a[0] + ")" : "_map(" + o + ", " + a[0] + ").any(func(v): return v)"
        case "every": return o + ".all(" + a[0] + ")"
        case "map": case "filter": return one ? o + "." + p + "(" + a[0] + ")" : "_" + p + "(" + o + ", " + a[0] + ")"
        case "reduce": return o + ".reduce(" + a.join(", ") + ")"
        case "splice": return "_splice(" + o + ", " + a[0] + ", " + a[1] + ", [" + a.slice(2).join(", ") + "])"
        case "sort": return o + ".sort_custom(func(a__, b__): return " + a[0] + ".call(a__, b__) < 0)"
        case "get": case "clear": case "has": return o + "." + p + "(" + a.join(", ") + ")"
        case "set": return o + ".set(" + a.join(", ") + ")"
        default: fail(n, "a method not known: " + p) }
    }
    const a = A.map(ex).join(", ")
    if (c.type === "Identifier" && !c.b) { if (!top.has(c.name)) fail(n, "a function not known"); return own(c.name) + "(" + a + ")" }
    return ex(c) + ".call(" + a + ")"
}
function lambda(n) {
    const pats = [], ps = n.params.map((p) => { if (p.type === "AssignmentPattern") return p.left.b.gd + " = " + ex(p.right); if (p.type === "Identifier") return p.b.gd + " = null"; const t = "of_" + counter++; pats.push([p, t]); return t }), b = n.body
    const simple = b.type !== "BlockStatement" && !/Assignment|Update|Sequence/.test(b.type)
    if (simple && !pats.length) { const was = pre; pre = null; const e = ex(b); pre = was; return "(func(" + ps.join(", ") + "): return " + e + ")" }
    if (!pre) fail(n, "a long function where none can stand")
    const at = "f_" + counter++, l = lines, d = depth, p0 = pre; lines = []; depth = 0
    say("var " + at + " = func(" + ps.join(", ") + "):"); depth++
    for (const [p, t] of pats) unpack(p, t)
    n.params.forEach((p) => { const id = p.type === "AssignmentPattern" ? p.left : p; if (id.b && boxed(id.b)) fail(n, "a box for a parameter") })
    if (b.type === "BlockStatement") body(b); else if (simple) { stmt({ type: "ReturnStatement", argument: b }) } else stmt({ type: "ExpressionStatement", expression: b })
    pre = p0; pre.push(...lines); lines = l; depth = d
    return at
}
function unpack(p, from) { p.elements.forEach((e, i) => { if (e) say("var " + e.b.gd + " = " + (boxed(e.b) ? "[" : "") + "_i(" + from + ", " + i + ")" + (boxed(e.b) ? "]" : "")) }) }
function ex(n) {
    switch (n.type) {
    case "Literal": return literal(n)
    case "Identifier": if (n.b) return ref(n.b); if (n.name === "undefined") return "null"; if (n.name === "Infinity") return "INF"; if (!top.has(n.name)) fail(n, "a name not known"); return own(n.name)
    case "MemberExpression": return member(n, false)
    case "ArrayExpression": return "[" + n.elements.map(ex).join(", ") + "]"
    case "ObjectExpression": return "{" + n.properties.map((p) => (p.computed ? ex(p.key) : JSON.stringify(p.key.name === undefined ? String(p.key.value) : p.key.name)) + ": " + ex(p.value)).join(", ") + "}"
    case "UnaryExpression": if (n.operator === "!") return n.argument.type === "UnaryExpression" && n.argument.operator === "!" ? "(true if " + test(n.argument.argument) + " else false)" : "(not " + test(n.argument) + ")"; if (n.operator === "-" || n.operator === "+") return "(" + n.operator + ex(n.argument) + ")"; return fail(n, "an operator")
    case "BinaryExpression": {
        const l = ex(n.left), r = ex(n.right), o = { "===": "==", "!==": "!=" }[n.operator] || n.operator
        if (/^[<>]/.test(o)) { const sure = (n, e) => n.type === "MemberExpression" && !n.computed && /\.get\("\w+"\)$/.test(e) ? "_n(" + e + ")" : e; return "(" + sure(n.left, l) + " " + o + " " + sure(n.right, r) + ")" }      // (what is not there is neither more nor less)
        if (o === "in") return r + ".has(" + l + ")"
        if (o === "%") return "fmod(" + l + ", " + r + ")"
        if (o === "/" && !isFloat(n.left) && !isFloat(n.right)) return "(1.0 * " + l + " / " + r + ")"
        return "(" + l + " " + o + " " + r + ")" }
    case "LogicalExpression": {
        if (isBool(n)) return test(n)
        // (a || (a = b): made first, if it is not there yet)
        if (n.operator === "||" && n.right.type === "AssignmentExpression" && pre && src.slice(n.left.start, n.left.end) === src.slice(n.right.left.start, n.right.left.end)) { pre.push("if not " + ex(n.left) + ": " + lhs(n.right.left) + " = " + ex(n.right.right)); return ex(n.left) }
        const l = ex(n.left), r = ex(n.right); if (/\.call\(/.test(l)) fail(n, "asked twice")
        return n.operator === "&&" ? "(" + r + " if " + test(n.left) + " else " + l + ")" : "(" + l + " if " + test(n.left) + " else " + r + ")" }
    case "ConditionalExpression": return "(" + ex(n.consequent) + " if " + test(n.test) + " else " + ex(n.alternate) + ")"
    case "CallExpression": return call(n)
    case "ArrowFunctionExpression": return lambda(n)
    case "UpdateExpression": { if (n.prefix || !pre || n.unsure) fail(n, "a count in the middle"); const t = "was_" + counter++, v = lhs(n.argument); pre.push("var " + t + " = " + v, v + (n.operator === "++" ? " += 1" : " -= 1")); return t }
    case "AssignmentExpression": if (n.operator === "-=" && n.left.type === "MemberExpression" && !n.left.computed) return "_less(" + ex(n.left.object) + ', "' + n.left.property.name + '", ' + ex(n.right) + ")"; return fail(n, "an assignment in the middle")
    case "NewExpression": if (n.callee.name === "Map") return "{}"; return fail(n, "new")
    default: return fail(n, "not known here: " + n.type) }
}
const put = (s) => { if (pre.length) { const p = pre; pre = []; p.forEach((l) => say(l)) } say(s) }
const lhs = (l) => l.type === "Identifier" ? (l.b ? ref(l.b) : own(l.name)) : member(l, true)
function assign(n) {
    if (n.right.type === "AssignmentExpression") { assign(n.right); const v = lhs(n.right.left); set(n, v); return }
    set(n, ex(n.right))
}
function set(n, v) {
    if (n.left.type === "MemberExpression" && n.left.property.name === "through") return put("_mark(" + ex(n.left.object) + ", " + v + ")")
    if (n.operator === "/=") return put(lhs(n.left) + " = 1.0 * " + lhs(n.left) + " / " + v)
    put(lhs(n.left) + " " + n.operator + " " + v)
}
function block(n) { depth++; const k = lines.length; if (n.type === "BlockStatement") body(n); else stmt(n); if (lines.length === k) say("pass"); depth-- }
function body(n) { n.body.forEach(stmt) }
const once = (n) => { const k = pre.length, t = test(n); if (pre.length > k) fail(n, "a line before a test that is asked again"); return t }
function stmt(n) {
    const was = pre; pre = []
    switch (n.type) {
    case "EmptyStatement": break
    case "BlockStatement": body(n); break
    case "FunctionDeclaration": { const f = lambda(n); put("var " + n.id.b.gd + " = " + f); break }
    case "VariableDeclaration": n.declarations.forEach((d) => {
        if (d.id.type === "ArrayPattern") { const t = "of_" + counter++; put("var " + t + " = " + ex(d.init)); unpack(d.id, t); return }
        const v = d.init ? ex(d.init) : "null"; put("var " + d.id.b.gd + " = " + (boxed(d.id.b) ? "[" + v + "]" : v)) }); break
    case "ExpressionStatement": { const e = n.expression
        if (e.type === "AssignmentExpression") assign(e)
        else if (e.type === "UpdateExpression") put(lhs(e.argument) + (e.operator === "++" ? " += 1" : " -= 1"))
        else if (e.type === "SequenceExpression") e.expressions.forEach((x) => stmt({ type: "ExpressionStatement", expression: x }))
        else put(ex(e)); break }
    case "ReturnStatement": put(n.argument ? "return " + ex(n.argument) : "return null"); break
    case "IfStatement": { put("if " + test(n.test) + ":"); block(n.consequent); if (n.alternate) { say("else:"); block(n.alternate) } break }
    case "ContinueStatement": if (after.length && after[after.length - 1]) stmt(after[after.length - 1]); say("continue"); break
    case "BreakStatement": say("break"); break
    case "WhileStatement": put("while " + once(n.test) + ":"); after.push(null); block(n.body); after.pop(); break
    case "ForStatement": {
        if (n.init) stmt(n.init.type === "VariableDeclaration" ? n.init : { type: "ExpressionStatement", expression: n.init })
        put("while " + (n.test ? once(n.test) : "true") + ":"); const up = n.update ? { type: "ExpressionStatement", expression: n.update } : null
        after.push(up); block(n.body); after.pop(); depth++; if (up) stmt(up); depth--; break }
    case "ForInStatement": case "ForOfStatement": {
        const id = n.left.declarations[0].id, over = ex(n.right) + (n.type === "ForInStatement" ? ".keys()" : "")
        if (id.type === "ArrayPattern") { const t = "of_" + counter++; put("for " + t + " in " + over + ":"); depth++; unpack(id, t); depth-- } else put("for " + id.b.gd + " in " + over + ":")
        after.push(null); block(n.body); after.pop(); break }
    default: fail(n, "a statement not known: " + n.type) }
    pre = was
}
const text = []
for (const t of Array.from(need).map((n) => top.get(n)).sort((a, b) => a.at - b.at)) {
    used = new Set(); lines = []; depth = 0; counter = 0; pre = []
    if (!t.fn) { if (t.init) bind(t.init, new Scope(null, null)); const e = t.init ? ex(t.init) : "null"; if (pre.length) throw new Error("too long for a value: " + t.name); text.push("var " + own(t.name) + " = " + e); continue }
    const f = t.fn; bind(f, new Scope(null, null))
    const late = []
    say("func " + own(t.name) + "(" + f.params.map((p) => { const id = p.type === "AssignmentPattern" ? p.left : p; if (boxed(id.b)) late.push([id.b.gd, null]); if (p.type !== "AssignmentPattern") return id.b.gd + " = null"; if (mathName(p.right) === "random") { late.push([id.b.gd, "_random"]); return id.b.gd + " = null" } return id.b.gd + " = " + ex(p.right) }).join(", ") + ") -> Variant:"); depth = 1
    for (const [g, v] of late) say(v ? "if " + g + " == null: " + g + " = " + v : g + " = [" + g + "]")
    if (f.body.type === "BlockStatement") { body(f.body); if (f.body.body.at(-1)?.type !== "ReturnStatement") say("return null") } else if (/Assignment|Update/.test(f.body.type)) { stmt({ type: "ExpressionStatement", expression: f.body }); say("return null") } else stmt({ type: "ReturnStatement", argument: f.body })
    text.push(lines.join("\n"))
}
used = new Set(); lines = []; depth = 1; pre = []; extra.forEach((s) => { bind(s, new Scope(null, null)); stmt(s) })
writeFileSync(out, `extends RefCounted
# Made by js2gd.mjs from the app's ${file.split("/").pop()}: change that, not this.
var _marks := []
func _init() -> void:
${lines.length ? lines.join("\n") : "\tpass"}
func _random() -> float: return randf()
func _sq(v: float) -> float: return v * v
func _n(v): return NAN if v == null else v
func _i(a, k: int): return a[k] if k >= 0 and k < a.size() else null
func _less(o: Dictionary, k: String, by):
	o[k] -= by
	return o[k]
func _shift(a: Array): return null if a.is_empty() else a.pop_front()
func _pop(a: Array): return null if a.is_empty() else a.pop_back()
func _fill(n: int, v) -> Array:
	var a := []
	a.resize(n)
	a.fill(v)
	return a
func _map(a: Array, f: Callable) -> Array:
	var r := []
	for k in a.size(): r.append(f.call(a[k], k))
	return r
func _with(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
func _splice(a: Array, at: int, less: int, more: Array) -> void:
	for k in less: a.remove_at(at)
	for k in more.size(): a.insert(at + k, more[k])
func _marked(a) -> bool:                                 # (a list there can carry a word of its own: here it is kept beside it)
	for m in _marks: if is_same(m, a): return true
	return false
func _mark(a, on) -> void:
	if not on: return
	_marks.push_front(a)
	if _marks.size() > 8: _marks.pop_back()
` + text.join("\n") + "\n")
console.log(need.size + " names, " + (text.join("\n").split("\n").length) + " lines")
