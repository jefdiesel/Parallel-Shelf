// The app's texts in another language. `make(table)` gives a function that turns an English text into the table's:
// the whole text, or a text with something in it ("{} books have arrived"), or its parts one by one (at a "·", at a
// new line, at the end of a sentence). What the table does not know stays English, so a new text is never lost.
//   "Saved to {}": "Sačuvano u {1}"           what stood there
//   "Privacy: {}": "Privatnost: {1t}"        ... translated as well
//   "{#} books": "{1|knjiga|knjige|knjiga}"  a number, and the word that goes with it
export function plural(n, one, few, many) {
  const a = Math.abs(n) % 100, b = a % 10
  return b === 1 && a !== 11 ? one : b >= 2 && b <= 4 && (a < 12 || a > 14) ? few : many
}
export function make(table) {
  const whole = new Map(), holes = []
  for (const k in table) {
    if (!/\{#?\}/.test(k)) whole.set(k, table[k])
    else holes.push([new RegExp("^" + k.split(/(\{#?\})/).map((t) => t === "{}" ? "([^]+?)" : t === "{#}" ? "([\\d.,]+)" : t.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join("") + "$"), table[k]])
  }
  const joined = holes.filter((h) => / · /.test(h[0].source))      // texts with a "·" that belong together
  const known = new Map()
  const fill = (to, m) => to.replace(/\{(\d)(t?)(?:\|([^|}]*)\|([^|}]*)\|([^|}]*))?\}/g, (_, i, t, one, few, many) =>
    one !== undefined ? m[i] + " " + plural(parseInt(m[i], 10) || 0, one, few, many) : t ? find(m[i]) || m[i] : m[i])
  function one(s) {
    if (whole.has(s)) return whole.get(s)
    for (const [is, to] of holes) { const m = is.exec(s); if (m) return fill(to, m) }
    return null
  }
  function find(s) {                                         // null: the table does not know it
    if (whole.has(s)) return whole.get(s)
    const bare = s.trim()
    if (bare !== s) { const t = bare ? find(bare) : null; return t === null ? null : s.slice(0, s.indexOf(bare)) + t + s.slice(s.indexOf(bare) + bare.length) }
    for (const [is, to] of joined) { const m = is.exec(s); if (m) return fill(to, m) }
    for (const cut of ["\n", "  ·  ", " · "]) if (s.indexOf(cut) >= 0) {
      const parts = s.split(cut), to = parts.map(find)
      return to.some((t) => t !== null) ? to.map((t, i) => t === null ? parts[i] : t).join(cut) : null
    }
    const all = one(s)
    if (all !== null) return all
    const said = s.replace(/([.?!…]) (?=[A-Z“])/g, "$1\u0001").split("\u0001"), out = []        // sentence by sentence, two or more at a time where the table has them so
    for (let i = 0; i < said.length;) {
      let t = null, k = said.length
      for (; k > i; k--) { t = one(said.slice(i, k).join(" ")); if (t !== null) break }
      if (t === null) return null
      out.push(t); i = k
    }
    return out.join(" ")
  }
  return (s) => {
    if (typeof s !== "string" || !/[A-Za-z]/.test(s)) return s
    let t = known.get(s)
    if (t === undefined) { if (known.size > 800) known.clear(); t = find(s); known.set(s, t) }
    return t === null ? s : t
  }
}
