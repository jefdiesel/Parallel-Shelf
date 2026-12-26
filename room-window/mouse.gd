extends RefCounted
# Made by js2gd.mjs from the app's mouse.mjs: change that, not this.
var _marks := []
func _init() -> void:
	pass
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
var HOLE = {"x": (-3.000), "z": 1.010}
var FRONT = [(-2.42), 1.010]
var HID = (-3.17)
var NOSE = (-3.020)
func turn(from = null, to = null, most = null) -> Variant:
	var d = atan2(sin((to - from)), cos((to - from)))
	return (to if (abs(d) <= most) else (from + (sign(d) * most)))
func ease_(from = null, to = null, rate = null, dt = null) -> Variant:
	var v = (from + ((to - from) * min(1, (dt * rate))))
	return (to if (abs((to - v)) < 0.002) else v)
func newMouse(random = null) -> Variant:
	if random == null: random = _random
	return {"x": HID, "y": 0, "z": HOLE.get("z"), "a": 0, "phase": 0, "up": 0, "flat": 0, "do": "home", "t": 0, "wait": (45 + (55 * random.call())), "stay": 0, "way": [], "rest": 0, "crumb": 0, "scared": false, "thanked": false, "cheered": false, "still": true, "vx": 0, "vz": 0, "news": []}
func mouseOut(m = null) -> Variant:
	return (m.get("do") != "home")
func mouseLoose(m = null) -> Variant:
	return ((m.get("do") == "dash") or (m.get("do") == "eat"))
func does(m = null, what = null) -> Variant:
	m.do = what
	m.t = 0
	return null
func mouseFlees(m = null) -> Variant:
	if ((m.get("do") == "home") or (m.get("do") == "flee")):
		return null
	does(m, ("duck" if (_n(m.get("x")) < (HOLE.get("x") + 0.06)) else "flee"))
	m.way = []
	return null
func runs(m = null, dt = null, to = null, speed = null, cat = null, you = null) -> Variant:
	var dx = (to[0] - m.get("x"))
	var dz = (to[1] - m.get("z"))
	var left = sqrt(_sq(dx) + _sq(dz))
	if (left < 0.012):
		return true
	m.a = turn(m.get("a"), (atan2(dz, dx) + ((0.16 * sin((m.get("phase") * 0.21))) * min(1, (left * 4)))), (dt * 15))
	var off = abs(atan2(sin((atan2(dz, dx) - m.get("a"))), cos((atan2(dz, dx) - m.get("a")))))
	var step_ = min(left, ((speed * dt) * max(0.15, (1 - off))))
	if (left < 0.10):
		m.x += ((1.0 * dx / left) * step_)
		m.z += ((1.0 * dz / left) * step_)
	else:
		m.x += (cos(m.get("a")) * step_)
		m.z += (sin(m.get("a")) * step_)
	m.phase += (step_ * 95)
	if (_n(m.get("x")) > (FRONT[0] - 0.05)):
		for of_0 in [[cat, 0.17], [you, 0.17]]:
			var who = _i(of_0, 0)
			var r = _i(of_0, 1)
			if (((not who) or (_n(who.get("y")) > 0.05)) or ((_n(who.get("sit")) > 0.1) and (who != cat))):
				continue
			var ux = (m.get("x") - who.get("x"))
			var uz = (m.get("z") - who.get("z"))
			var d = (sqrt(_sq(ux) + _sq(uz)) if sqrt(_sq(ux) + _sq(uz)) else 1e-3)
			if (d < r):
				var out = min(r, (d + (1.6 * dt)))
				m.x = ((who.get("x") + ((1.0 * ux / d) * out)) - (((1.0 * uz / d) * dt) * 0.8))
				m.z = ((who.get("z") + ((1.0 * uz / d) * out)) + (((1.0 * ux / d) * dt) * 0.8))
	return false
func mouseSpot(clear = null, cat = null, you = null, random = null) -> Variant:
	if random == null: random = _random
	var i = 0
	while (i < 40):
		var x = ((-2.05) + (1.75 * random.call()))
		var z = ((-0.95) + (1.75 * random.call()))
		if (((not clear.call((FRONT[0] + 0.12), FRONT[1], x, z)) or (sqrt(_sq((x - you.get("x"))) + _sq((z - you.get("z")))) < 1.0)) or (sqrt(_sq((x - cat.get("x"))) + _sq((z - cat.get("z")))) < 0.8)):
			i += 1
			continue
		var room = true
		var k = 0
		while ((k < 8) and room):
			room = clear.call(x, z, (x + (0.24 * cos((1.0 * (k * PI) / 4)))), (z + (0.24 * sin((1.0 * (k * PI) / 4)))))
			k += 1
		if room:
			return [x, z]
		i += 1
	return null
func mouseStep(m = null, dt = null, may = null, hunted = null, clear = null, cat = null, you = null, random = null) -> Variant:
	if random == null: random = _random
	if (m.get("do") == "home"):
		if (may and (_less(m, "wait", dt) <= 0)):
			m.x = HID
			m.z = HOLE.get("z")
			m.a = 0
			m.flat = 0
			m.up = m.flat
			m.cheered = false
			m.thanked = m.cheered
			m.scared = m.thanked
			m.stay = (1.6 + (1.8 * random.call()))
			does(m, "peek")
			m.get("news").append("squeak1")
		return (m.get("do") != "home")
	m.t += dt
	m.up = ease_(m.get("up"), (1 if (((m.get("do") == "eat") and (_n(m.get("crumb")) > 0)) or (((m.get("do") == "free") and (_n(m.get("t")) > 0.9)) and (_n(m.get("t")) < 4))) else 0), 9, dt)
	m.flat = ease_(m.get("flat"), (1 if (m.get("do") == "held") else 0), 14, dt)
	var near = sqrt(_sq((you.get("x") - m.get("x"))) + _sq((you.get("z") - m.get("z"))))
	var f_0 = func(wait = null):
		m.x = HID
		m.wait = wait
		does(m, "home")
		m.get("news").append("home")
	var home = f_0
	if (m.get("do") == "peek"):
		m.x += ((NOSE - m.get("x")) * min(1, (dt * 3.5)))
		m.a = ((0.32 * sin((m.get("t") * 2.3))) * min(1, m.get("t")))
		if ((sqrt(_sq((you.get("x") - FRONT[0])) + _sq((you.get("z") - FRONT[1]))) < 0.85) or ((sqrt(_sq((cat.get("x") - FRONT[0])) + _sq((cat.get("z") - FRONT[1]))) < 0.60) and (_n(cat.get("y")) < 0.3))):
			m.scared = true
			does(m, "duck")
		else:
			if (_n(m.get("t")) > _n(m.get("stay"))):
				var to = mouseSpot(clear, cat, you, random)
				if (not to):
					m.scared = true
					does(m, "duck")
					return true
				var at = (func(k = null): return [((FRONT[0] + ((to[0] - FRONT[0]) * k)) + (0.05 * (random.call() - 0.5))), ((FRONT[1] + ((to[1] - FRONT[1]) * k)) + (0.05 * (random.call() - 0.5)))])
				m.way = [FRONT, at.call((0.35 + (0.25 * random.call()))), to]
				m.rest = 0
				does(m, "dash")
				m.get("news").append("out")
	else:
		if (m.get("do") == "duck"):
			m.a = turn(m.get("a"), 0, (dt * 6))
			m.x -= (dt * 0.7)
			if (_n(m.get("x")) <= HID):
				home.call(((25 + (20 * random.call())) if m.get("scared") else (170 + (200 * random.call()))))
		else:
			if (m.get("do") == "dash"):
				if ((near < 0.55) or (_n(m.get("t")) > 9)):
					mouseFlees(m)
					return true
				if (_n(m.get("rest")) > 0):
					m.rest -= dt
				else:
					if runs(m, dt, m.get("way")[0], 1.15, cat, you):
						_shift(m.get("way"))
						m.rest = (0.25 + (0.45 * random.call()))
						if (not m.get("way").size()):
							m.stay = (7 + (4 * random.call()))
							m.crumb = (1.6 + random.call())
							does(m, "eat")
			else:
				if (m.get("do") == "eat"):
					if (near < 0.60):
						mouseFlees(m)
						return true
					if (_n(m.get("crumb")) > 0):
						m.crumb -= dt
						if (_n(m.get("crumb")) <= 0):
							m.rest = (0.5 + (0.4 * random.call()))
							m.way = [[(m.get("x") + (0.05 * (random.call() - 0.5))), (m.get("z") + (0.05 * (random.call() - 0.5)))]]
					else:
						if (m.get("way").size() and runs(m, dt, m.get("way")[0], 0.16, null, null)):
							m.way = []
						else:
							if (_less(m, "rest", dt) <= 0):
								m.crumb = (1.4 + (1.6 * random.call()))
					if (_n(m.get("t")) > (m.get("stay") + (14 if hunted else 0))):
						mouseFlees(m)
				else:
					if (m.get("do") == "held"):
						if ((_n(m.get("t")) > 0.8) and (not m.get("cheered"))):
							m.cheered = true
							m.get("news").append("trill")
						m.phase += ((dt * 5) * (6 if (sin((m.get("t") * 3.1)) > 0.75) else 0))
					else:
						if (m.get("do") == "free"):
							if (_n(m.get("t")) > 0.5):
								m.a = turn(m.get("a"), atan2((cat.get("z") - m.get("z")), (cat.get("x") - m.get("x"))), (dt * 7))
							if ((_n(m.get("t")) > 3.7) and (not m.get("thanked"))):
								m.thanked = true
								m.get("news").append("squeak3")
							if (_n(m.get("t")) > 4.2):
								mouseFlees(m)
						else:
							if (m.get("do") == "flee"):
								if (not m.get("way").size()):
									m.way = ([FRONT, [HOLE.get("x"), HOLE.get("z")], [HID, HOLE.get("z")]] if (_n(m.get("x")) > (FRONT[0] + 0.05)) else [[HOLE.get("x"), HOLE.get("z")], [HID, HOLE.get("z")]])
								if ((_n(m.get("t")) > 6) or runs(m, dt, m.get("way")[0], 1.75, (cat if (_n(m.get("t")) < 2.5) else null), (you if (_n(m.get("t")) < 2.5) else null))):
									if (_n(m.get("t")) > 6):
										home.call(120)
										return false
									_shift(m.get("way"))
									if (not m.get("way").size()):
										home.call((170 + (200 * random.call())))
	return mouseOut(m)
