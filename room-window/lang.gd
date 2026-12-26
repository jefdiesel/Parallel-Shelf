extends RefCounted
# The window's texts in Serbian, by the app's own table (serbian.json: serbian.mjs, and own_serbian.json for what only this
# window says) and by its rules (lang.mjs): the whole text, or with something in it, or its parts one by one. What the table
# does not know stays English.
static var on := false
static var whole := {}
static var holes := []
static var known := {}
static var hers := {}                          # what Bagira says: the English line, and her own one in Serbian with how long its recording is (serbian-lines.mjs)

static func start() -> void:
	on = true
	if not whole.is_empty(): return
	if FileAccess.file_exists("res://her_serbian.json"): hers = JSON.parse_string(FileAccess.get_file_as_string("res://her_serbian.json"))
	var mark := RegEx.create_from_string("\\{#?\\}")
	for f in ["res://serbian.json", "res://own_serbian.json"]:
		if not FileAccess.file_exists(f): continue
		var table = JSON.parse_string(FileAccess.get_file_as_string(f))
		if not table is Dictionary: continue
		for k in table:
			if mark.search(k) == null:
				if not whole.has(k): whole[k] = table[k]      # (the app's own word goes first)
				continue
			var is_ := "^"
			var at := 0
			for m in mark.search_all(k):
				is_ += _plain(k.substr(at, m.get_start() - at)) + ("([\\d.,]+)" if m.get_string() == "{#}" else "([\\s\\S]+?)")
				at = m.get_end()
			holes.append([RegEx.create_from_string(is_ + _plain(k.substr(at)) + "$"), table[k], k.contains(" · ")])

static func _plain(s: String) -> String:
	var out := ""
	for c in s: out += "\\" + c if ".*+?^${}()|[]\\".contains(c) else c
	return out
static func _many(n: int, w: Array) -> String:
	var a := absi(n) % 100
	var b := a % 10
	return w[0] if b == 1 and a != 11 else w[1] if b >= 2 and b <= 4 and (a < 12 or a > 14) else w[2]
static var slot := RegEx.create_from_string("\\{(\\d)(t?)(?:\\|([^|}]*)\\|([^|}]*)\\|([^|}]*))?\\}")
static func _fill(to: String, m: RegExMatch) -> String:
	var out := ""
	var at := 0
	for s in slot.search_all(to):
		out += to.substr(at, s.get_start() - at)
		var what := m.get_string(int(s.get_string(1)))
		if s.get_string().contains("|"): out += what + " " + _many(int(what), [s.get_string(3), s.get_string(4), s.get_string(5)])
		elif s.get_string(2) != "":
			var t = _find(what)
			out += what if t == null else t
		else: out += what
		at = s.get_end()
	return out + to.substr(at)
static func _one(s: String) -> Variant:
	if whole.has(s): return whole[s]
	for h in holes:
		var m: RegExMatch = h[0].search(s)
		if m: return _fill(h[1], m)
	return null
static func _find(s: String) -> Variant:
	if whole.has(s): return whole[s]
	var bare := s.strip_edges()
	if bare != s:
		var t = _find(bare) if bare != "" else null
		return null if t == null else s.substr(0, s.find(bare)) + t + s.substr(s.find(bare) + bare.length())
	for h in holes:
		if h[2]:
			var m: RegExMatch = h[0].search(s)
			if m: return _fill(h[1], m)
	for cut in ["\n", "  ·  ", " · "]:
		if s.contains(cut):
			var some := false
			var out := []
			for p in s.split(cut):
				var t = _find(p)
				some = some or t != null
				out.append(p if t == null else t)
			return cut.join(out) if some else null
	var all = _one(s)
	if all != null: return all
	# sentence by sentence, two or more at a time where the table has them so
	var said := Array(RegEx.create_from_string("([.?!…]) (?=[A-Z“])").sub(s, "$1\u0001", true).split("\u0001"))
	var out := []
	var i := 0
	while i < said.size():
		var k := said.size()
		var t = null
		while k > i:
			t = _one(" ".join(said.slice(i, k)))
			if t != null: break
			k -= 1
		if t == null: return null
		out.append(t)
		i = k
	return " ".join(out)

# her Serbian line for this one and its seconds, or nothing
static func her(s: String) -> Array: return hers.get(s, []) if on else []
# of these lines, those she has in Serbian, if there are three of them (ofThese)
static func of_these(all: Array) -> Array:
	var some := all.filter(func(l): return not her(l).is_empty())
	return some if some.size() >= mini(3, all.size()) else all

static func t(s: String) -> String:
	if not on or s == "": return s
	if not known.has(s):
		if known.size() > 800: known.clear()
		known[s] = _find(s)
	return s if known[s] == null else known[s]
