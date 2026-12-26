extends RefCounted
# Made by js2gd.mjs from the app's hoop.mjs: change that, not this.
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
var RING = {"x": 0, "y": 1.72, "z": 2.125, "r": 0.105, "t": 0.005}
var BOARD = {"y0": 1.705, "y1": 1.985, "hx": 0.20, "z": 2.262}
var BALL_R = 0.045
var HOME = [0.76, BALL_R, 2.17]
var G = 9.8
var NET = 0.17
var DOOR_Z = 2.3
var CEILING = 2.88
var FRAME = [[(-0.61), 0, 2.1, (-0.49), 2.32, 2.3], [0.49, 0, 2.1, 0.61, 2.32, 2.3], [(-0.61), 2.2, 2.1, 0.61, 2.32, 2.3]]
var PLATE = [(-BOARD.get("hx")), BOARD.get("y0"), BOARD.get("z"), BOARD.get("hx"), BOARD.get("y1"), DOOR_Z]
func throwTo(from = null, to = null, steep = null) -> Variant:
	var dx = (to[0] - from[0])
	var dz = (to[2] - from[2])
	var far = sqrt(_sq(dx) + _sq(dz))
	var t = sqrt(max(0.01, (1.0 * (2 * ((far * steep) - (to[1] - from[1]))) / G)))
	return [(1.0 * dx / t), (1.0 * (steep * far) / t), (1.0 * dz / t)]
var STEEP = 1.50
var HER_STEEP = 2.6
var MARK = 0.70
func strength(held = null) -> Variant:
	var t = fmod((held / 1.05), 2)
	return (t if (t < 1) else (2 - t))
func pushed(v = null, s = null) -> Variant:
	var k = (0.72 + (0.4 * s))
	return v.map((func(c = null): return (c * k)))
func aimed(x = null, y = null) -> Variant:
	var k = max(0, min(1, (((y - RING.get("y")) - 0.04) / 0.08)))
	return [x, y, (RING.get("z") + (((BOARD.get("z") - BALL_R) - RING.get("z")) * k))]
func sway(clock = null) -> Variant:
	return [((0.010 * sin((clock * 1.7))) + (0.005 * sin(((clock * 3.9) + 1)))), (0.006 * sin(((clock * 2.3) + 2)))]
func newBall(at = null, v = null) -> Variant:
	return {"x": at[0], "y": at[1], "z": at[2], "vx": v[0], "vy": v[1], "vz": v[2], "q": [0, 0, 0, 1], "spin": [(4 if (v[2] < 0) else (-6)), 0, 0], "hit": "", "in": false, "down": 0, "net": 0, "news": []}
func off(b = null, nx = null, ny = null, nz = null, deep = null, bounce = null, what = null) -> Variant:
	b.x += (nx * deep)
	b.y += (ny * deep)
	b.z += (nz * deep)
	var v = (((b.get("vx") * nx) + (b.get("vy") * ny)) + (b.get("vz") * nz))
	if (v >= 0):
		return null
	var k = ((1 + bounce) if (v < (-0.25)) else 1)
	b.vx -= ((k * v) * nx)
	b.vy -= ((k * v) * ny)
	b.vz -= ((k * v) * nz)
	if (v < (-0.35)):
		b.get("news").append([what, min(1, (1.0 * (-v) / 4))])
		b.vx *= 0.97
		b.vz *= 0.97
	if ((what != "floor") and (not b.get("in"))):
		b.hit = what
	b.spin = [((1.0 * ((ny * b.get("vz")) - (nz * b.get("vy"))) / BALL_R) * 0.9), ((1.0 * ((nz * b.get("vx")) - (nx * b.get("vz"))) / BALL_R) * 0.9), ((1.0 * ((nx * b.get("vy")) - (ny * b.get("vx"))) / BALL_R) * 0.9)]
	return null
func box(b = null, s = null, bounce = null, what = null) -> Variant:
	var x = (b.get("x") - max(s[0], min(s[3], b.get("x"))))
	var y = (b.get("y") - max(s[1], min(s[4], b.get("y"))))
	var z = (b.get("z") - max(s[2], min(s[5], b.get("z"))))
	var d = sqrt(_sq(x) + _sq(y) + _sq(z))
	if ((d < BALL_R) and (d > 1e-9)):
		off(b, (1.0 * x / d), (1.0 * y / d), (1.0 * z / d), (BALL_R - d), bounce, what)
	return null
func ballStep(b = null, dt = null) -> Variant:
	var n = max(1, ceil((dt * 480)))
	var h = (1.0 * dt / n)
	var i = 0
	while (i < n):
		var was = b.get("y")
		b.vy -= (G * h)
		b.x += (b.get("vx") * h)
		b.y += (b.get("vy") * h)
		b.z += (b.get("vz") * h)
		if (_n(b.get("y")) < BALL_R):
			off(b, 0, 1, 0, (BALL_R - b.get("y")), 0.66, "floor")
			b.down = (b.get("down") if b.get("down") else 1e-6)
			var k = exp(((-h) * 0.9))
			b.vx *= k
			b.vz *= k
		if (_n(b.get("y")) > (CEILING - BALL_R)):
			off(b, 0, (-1), 0, ((b.get("y") - CEILING) + BALL_R), 0.5, "wall")
		if (_n(b.get("z")) > (DOOR_Z - BALL_R)):
			off(b, 0, 0, (-1), ((b.get("z") - DOOR_Z) + BALL_R), 0.5, "wall")
		if (_n(b.get("z")) > 1.9):
			for s_2 in FRAME:
				box(b, s_2, 0.5, "wall")
			box(b, PLATE, 0.62, "board")
		var x_2 = (b.get("x") - RING.get("x"))
		var z_2 = (b.get("z") - RING.get("z"))
		var far = (sqrt(_sq(x_2) + _sq(z_2)) if sqrt(_sq(x_2) + _sq(z_2)) else 1e-9)
		var u = (far - RING.get("r"))
		var v = (b.get("y") - RING.get("y"))
		var d = sqrt(_sq(u) + _sq(v))
		if ((d < (BALL_R + RING.get("t"))) and (d > 1e-9)):
			off(b, (((1.0 * x_2 / far) * u) / d), (1.0 * v / d), (((1.0 * z_2 / far) * u) / d), ((BALL_R + RING.get("t")) - d), 0.42, "ring")
		if ((((not b.get("in")) and (was >= _n(RING.get("y")))) and (_n(b.get("y")) < _n(RING.get("y")))) and (far < _n(RING.get("r")))):
			b.in = true
			b.net = 1
			b.get("news").append(["net", 1])
		if (((b.get("in") and (_n(b.get("y")) < _n(RING.get("y")))) and (_n(b.get("y")) > (RING.get("y") - NET))) and (far < _n(RING.get("r")))):
			var k_2 = exp(((-h) * 16))
			b.vx *= k_2
			b.vz *= k_2
			if (_n(b.get("vy")) < (-1.5)):
				b.vy += (((-1.5) - b.get("vy")) * (1 - exp(((-h) * 22))))
			if (far > 0.035):
				b.x -= ((((1.0 * x_2 / far) * (far - 0.035)) * h) * 14)
				b.z -= ((((1.0 * z_2 / far) * (far - 0.035)) * h) * 14)
		i += 1
	if b.get("down"):
		b.down += dt
	b.net = (1 if (b.get("in") and (_n(b.get("y")) > (RING.get("y") - NET))) else max(0, (b.get("net") - (dt * 2.6))))
	var s = sqrt(_sq(b.get("spin")[0]) + _sq(b.get("spin")[1]) + _sq(b.get("spin")[2]))
	var a = (1.0 * (s * dt) / 2)
	var w = ((sin(a) / s) if (s > 1e-6) else 0)
	var of_0 = b.get("spin").map((func(c = null): return (c * w)))
	var px = _i(of_0, 0)
	var py = _i(of_0, 1)
	var pz = _i(of_0, 2)
	var pw = cos(a)
	var of_1 = b.get("q")
	var x = _i(of_1, 0)
	var y = _i(of_1, 1)
	var z = _i(of_1, 2)
	var r = _i(of_1, 3)
	var q = [((((pw * x) + (px * r)) + (py * z)) - (pz * y)), ((((pw * y) - (px * z)) + (py * r)) + (pz * x)), ((((pw * z) + (px * y)) - (py * x)) + (pz * r)), ((((pw * r) - (px * x)) - (py * y)) - (pz * z))]
	var l = sqrt(_sq(q[0]) + _sq(q[1]) + _sq(q[2]) + _sq(q[3]))
	b.q = q.map((func(c_2 = null): return (1.0 * c_2 / l)))
	return null
func worth(b = null) -> Variant:
	return ((1 if b.get("hit") else 2) if b.get("in") else 0)
func settled(b = null) -> Variant:
	return ((_n(b.get("y")) < ((RING.get("y") - NET) - 0.25)) if b.get("in") else (_n(b.get("down")) > 0))
var TO = 7
func newGame() -> Variant:
	return {"who": 1, "points": [0, 0], "thrown": [0, 0], "row": [0, 0], "last": (-1), "winner": (-1)}
func threw(g = null, value = null) -> Variant:
	var n = {"who": (1 - g.get("who")), "points": g.get("points").duplicate(), "thrown": g.get("thrown").duplicate(), "row": g.get("row").duplicate(), "last": value, "winner": (-1)}
	var me = g.get("who")
	n.get("points")[me] += value
	n.get("thrown")[me] += 1
	n.get("row")[me] = ((g.get("row")[me] + 1) if value else 0)
	if (((n.get("thrown")[0] == n.get("thrown")[1]) and (max(n.get("points")[0], n.get("points")[1]) >= TO)) and (n.get("points")[0] != n.get("points")[1])):
		n.winner = (0 if (n.get("points")[0] > n.get("points")[1]) else 1)
		n.who = me
	return n
func lastBall(g = null) -> Variant:
	return ((((g.get("who") == 0) and (_n(g.get("winner")) < 0)) and (g.get("points")[1] >= TO)) and (g.get("points")[1] > g.get("points")[0]))
var SLAM = [0, (-6.0), 0]
var DROP = [0, (-2.6), 0]
var HERS_FIRST = 0.075
var HERS_BEST = 0.040
var HERS_LOOSE = 0.125
func herNext(aim = null, youWon = null) -> Variant:
	return max(HERS_BEST, min(HERS_LOOSE, (aim * (0.86 if youWon else 1.13))))
func strays(by = null, random = null) -> Variant:
	if random == null: random = _random
	var r = (by * sqrt(((-2) * log((1 - (random.call() * 0.999))))))
	var a = (6.2832 * random.call())
	return [(r * cos(a)), (r * sin(a))]
func herThrow(from = null, aim = null, random = null) -> Variant:
	if random == null: random = _random
	var s = strays(aim, random)
	return throwTo(from, [(RING.get("x") + s[0]), RING.get("y"), ((RING.get("z") + 0.01) + s[1])], HER_STEEP)
