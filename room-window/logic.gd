extends RefCounted
# Made by js2gd.mjs from the app's logic.mjs: change that, not this.
var _marks := []
func _init() -> void:
	CAT_PLACES.toyA = {"at": [0, 0, 0], "visit": true}
	CAT_PLACES.toyB = {"at": [0, 0, 0], "visit": true}
	_splice(CAT_WAYS, (CAT_WAYS.size() - 1), 0, [["toyA", "mid", "walk"], ["toyA", "mid", "walk"], ["toyB", "mid", "walk"], ["toyB", "mid", "walk"]])
	TARGETS.append(CAT_TARGET)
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
var ROOM = {"x0": (-3.0), "x1": 2.3, "z0": (-2.3), "z1": 2.3, "h": 3.1}
var EYE = 1.45
var RADIUS = 0.26
var WALK = 2.3
var SLOW = 1.25
var ACCEL = 14
var FRICTION = 11
var JUMP = 3.1
var GRAVITY = 9.8
var TURN = 2.4
var DESK_CHAIR = 9
var SOLIDS = [[(-3.0), (-2.62), (-2.25), 0.85], [(-1.59), (-0.91), (-1.99), (-1.39)], [(-3.0), (-2.65), 1.20, 2.14], [(-1.91), 0.56, (-2.3), (-1.41)], [0.72, 1.68, (-2.3), (-1.98)], [1.54, 2.22, (-0.40), 0.28], [1.77, 2.13, (-2.13), (-1.77)], [1.42, 2.21, 0.50, 1.36], [0.83, 1.27, 0.96, 1.40], [(-0.76), (-0.28), (-1.41), (-0.94)], [1.05, 1.43, 0.53, 0.91], [2.0, 2.3, 1.34, 2.3]]
func setDeskChair(out = null) -> Variant:
	var box = SOLIDS[DESK_CHAIR]
	box[2] = ((-1.41) + (((-1.24) + 1.41) * out))
	box[3] = ((-0.94) + (((-0.64) + 0.94) * out))
	return null
var TURNED = [{"x": 1.55, "z": (-1.13), "hx": 0.52, "z0": (-0.44), "z1": 0.42, "c": 0.764842, "s": (-0.644218)}]
var TARGETS = [["shelves", 1, [(-3.0), 0.0, (-2.25), (-2.62), 2.15, (-0.25)]], ["mine", 16, [(-3.0), 0.0, (-0.15), (-2.62), 2.15, 0.85]], ["desk", 2, [(-1.91), 0.0, (-2.3), 0.56, 1.22, (-1.41)]], ["desk", 2, [(-0.79), 0.0, (-1.41), (-0.25), 0.88, (-0.94)]], ["pc", 2, [(-1.38), 0.83, (-2.26), (-0.98), 1.20, (-1.74)]], ["pc", 2, [(-1.41), 0.80, (-1.70), (-0.95), 0.83, (-1.54)]], ["wiki", 2, [(-0.72), 0.83, (-2.26), (-0.32), 1.20, (-1.74)]], ["wiki", 2, [(-0.75), 0.80, (-1.70), (-0.29), 0.83, (-1.54)]], ["node", 2, [(-0.06), 0.83, (-2.26), 0.34, 1.20, (-1.74)]], ["painting", 3, [0.66, 1.41, (-2.3), 1.78, 2.29, (-2.22)]], ["chair", 4, [0.88, 0.0, (-1.8), 2.23, 1.06, (-0.47)]], ["yours", 4, [0.72, 0.0, (-2.3), 1.68, 0.81, (-1.98)]], ["walkman", 5, [1.767, 0.72, (-0.299), 1.898, 0.95, (-0.165)]], ["walkman", 5, [1.706, 0.72, (-0.224), 1.838, 0.95, (-0.091)]], ["walkman", 5, [1.646, 0.72, (-0.149), 1.778, 0.95, (-0.016)]], ["walkman", 5, [1.586, 0.72, (-0.075), 1.717, 0.95, 0.059]], ["walkman", 5, [1.836, 0.72, (-0.388), 2.047, 0.77, (-0.179)]], ["walkman", 5, [1.62, 0.28, (-0.33), 2.14, 0.41, 0.21]], ["", 0, [1.996, 0.72, (-0.236), 2.182, 0.98, (-0.099)]], ["artwork", 7, [2.24, 1.28, (-1.45), 2.3, 2.31, (-0.25)]], ["requests", 8, [(-2.62), 0.86, (-2.3), (-1.91), 2.06, (-2.24)], 4.6], ["weblink", 21, [(-1.585), 0.23, (-1.95), (-1.45), 0.67, (-1.56)]], ["weblink", 21, [(-1.57), 0.80, (-1.93), (-1.39), 1.06, (-1.66)]], ["mixnet", 20, [(-2.64), 1.07, (-0.28), (-2.49), 1.43, (-0.12)]], ["mixnet", 20, [(-2.68), 0.0, (-0.25), (-2.61), 1.90, (-0.15)]], ["requests", 8, [(-1.91), 0.0, (-2.24), (-1.585), 1.26, (-1.41)]], ["delivery", 9, [(-1.45), 0.0, (-1.99), (-0.91), 0.74, (-1.385)]], ["privacy", 10, [(-0.90), 1.22, 2.245, (-0.70), 1.44, 2.3]], ["party", 11, [0.70, 1.22, 2.245, 0.90, 1.44, 2.3]], ["liked", 18, [1.02, 1.28, 2.24, 2.22, 2.31, 2.3]], ["contributors", 12, [(-2.34), 1.18, 2.25, (-1.36), 2.52, 2.3], 4.6], ["darts", 17, [(-3.0), 1.40, 1.00, (-2.76), 2.17, 2.15], 4.6], ["hoop", 19, [(-0.21), 1.53, 1.99, 0.21, 2.0, 2.3]], ["hoop", 19, [0.70, 0.0, 2.10, 0.82, 0.11, 2.23]], ["walkman", 5, [1.562, 0.72, (-0.20), 1.652, 0.795, (-0.105)]], ["easel", 14, [1.54, 0.86, 0.46, 1.82, 1.60, 1.38]], ["easel", 14, [1.05, 0.0, 0.53, 1.43, 0.86, 0.91]], ["canvases", 15, [2.0, 0.0, 1.34, 2.3, 0.80, 2.3]], ["rakija", 13, [1.655, 0.72, 0.045, 1.832, 1.03, 0.23]], ["rakija", 13, [1.40, 0.0, 0.06, 2.30, 1.75, 0.46], 0, true]]
var DOORWAY = [[(-0.61), 0, 2.1, (-0.49), 2.32, 2.3], [0.49, 0, 2.1, 0.61, 2.32, 2.3], [(-0.61), 2.2, 2.1, 0.61, 2.32, 2.3], [(-0.20), 1.705, 2.262, 0.20, 1.985, 2.3]]
var RIM = {"x": 0, "y": 1.72, "z": 2.125, "r": 0.105, "wall": 2.262}
var LEAP_G = 9.8
var SLAM_CROUCH = 0.24
var SWING = 7.5
var GRIP = 0.35
var REACH = 0.164
var SHX = 0.098
var SHY = 0.184
var LEAP_TURN = [0.10, 0.88]
var SPOTS = {"door": {"x": 0, "z": 1.85, "yaw": 0, "pitch": (-0.02)}, "shelves": {"x": (-1.3), "z": (-0.70), "yaw": 1.5708, "pitch": (-0.05), "show": "shelves"}, "hatch": {"x": (-1.18), "z": 0.0, "yaw": 0, "pitch": (-0.46), "show": "delivery"}, "easel": {"x": 0.56, "z": 1.04, "yaw": (-1.39), "pitch": (-0.15), "show": "collection"}, "darts": {"x": (-0.46), "z": 1.575, "yaw": 1.5708, "pitch": 0.080, "show": "darts"}, "hoop": {"x": 0, "z": 0.05, "yaw": PI, "pitch": 0.045, "show": "hoop", "full": true}, "dunk": {"x": (-0.95), "z": 0.75, "yaw": (-2.54), "pitch": (-0.12), "full": true}, "dunkC": {"x": (-0.40), "z": (-0.10), "yaw": 4.40, "pitch": (-0.18), "full": true}, "dunkPick": {"x": 0.50, "z": 1.52, "yaw": 0.50, "pitch": (-0.30), "full": true}, "dunkS": {"x": (-1.15), "z": 0.05, "yaw": 1.85, "pitch": 0.30, "full": true}, "desk": {"x": (-0.68), "z": 0.05, "yaw": 0, "pitch": (-0.04), "show": "desk"}, "chair": {"x": 0.75, "z": (-0.03), "yaw": (-0.63), "pitch": (-0.20), "show": "chair"}}
var SEATS = {"easel": {"x": 1.05, "z": 1.18, "yaw": (-1.309), "pitch": 0.09, "drop": 0.30, "up": {"x": 0.50, "z": 1.18}}, "chair": {"x": 1.479, "z": (-1.047), "yaw": 2.44, "pitch": (-0.16), "drop": 0.36, "up": {"x": 0.94, "z": (-0.40)}, "listen": {"yaw": (-2.84), "pitch": (-0.34)}}, "desk": {"x": (-0.52), "z": (-1.03), "yaw": 0, "pitch": (-0.20), "drop": 0.30, "up": {"x": (-0.52), "z": (-0.42)}}}
func glideToSeat(p = null, s = null, now = null, look_ = null) -> Variant:
	var yaw = (look_.get("yaw") if look_ else s.get("yaw"))
	var pitch = (look_.get("pitch") if look_ else s.get("pitch"))
	var dyaw = (yaw - p.get("yaw"))
	dyaw = atan2(sin(dyaw), cos(dyaw))
	var way = glideWay(p, s.get("up").get("x"), s.get("up").get("z"))
	var dist = way.get("len")
	var walk_ = max(120, min(1300, (dist * 430)))
	var turn = max(0, min(620, ((abs(dyaw) * 260) - (walk_ * 0.4))))
	var lower = 880
	return {"name": "", "t0": now, "dur": ((walk_ + turn) + lower), "way": way, "walk": walk_, "turn": turn, "lower": lower, "sitK": 0, "via": {"x": s.get("up").get("x"), "z": s.get("up").get("z")}, "from": {"x": p.get("x"), "z": p.get("z"), "yaw": p.get("yaw"), "pitch": p.get("pitch")}, "to": {"x": s.get("x"), "z": s.get("z"), "yaw": (p.get("yaw") + dyaw), "pitch": pitch}}
func glideUp(p = null, s = null, now = null) -> Variant:
	return {"name": "", "t0": now, "dur": 520, "from": {"x": p.get("x"), "z": p.get("z"), "yaw": p.get("yaw"), "pitch": p.get("pitch")}, "to": {"x": s.get("up").get("x"), "z": s.get("up").get("z"), "yaw": p.get("yaw"), "pitch": p.get("pitch")}}
func newPlayer() -> Variant:
	return {"x": 0, "y": 0, "z": SPOTS.get("door").get("z"), "vx": 0, "vz": 0, "vy": 0, "yaw": 0, "pitch": SPOTS.get("door").get("pitch")}
func doorEdge(x = null) -> Variant:
	var a = abs(x)
	return ((1.85 - (0.07 * smooth01(((a - 0.10) / 0.20)))) if (a < 0.90) else min((ROOM.get("z1") - RADIUS), (1.78 + ((a - 0.90) * 2))))
func footClear(ax = null, az = null, bx = null, bz = null, R = (RADIUS - 0.01)) -> Variant:
	var n = max(2, ceil((sqrt(_sq((bx - ax)) + _sq((bz - az))) / 0.06)))
	var i = 0
	while (i <= n):
		var x = (ax + (1.0 * ((bx - ax) * i) / n))
		var z = (az + (1.0 * ((bz - az) * i) / n))
		if (z > ((doorEdge(x) + RADIUS) - R)):
			return false
		for s in SOLIDS:
			if ((((x > (s[0] - R)) and (x < (s[1] + R))) and (z > (s[2] - R))) and (z < (s[3] + R))):
				return false
		for t in TURNED:
			var lx = ((t.get("c") * (x - t.get("x"))) - (t.get("s") * (z - t.get("z"))))
			var lz = ((t.get("s") * (x - t.get("x"))) + (t.get("c") * (z - t.get("z"))))
			if (((abs(lx) < (t.get("hx") + R)) and (lz > (t.get("z0") - R))) and (lz < (t.get("z1") + R))):
				return false
		i += 1
	return true
var CORNERS = [[(-0.2), 0.3], [0, 0.95], [0.7, 0.2], [(-1.4), (-0.5)], [(-1.9), 0.8], [0.6, 1.75], [(-1.7), 1.6], [0.12, (-0.6)], [(-0.7), 0.0], [(-0.9), 0.9], [0.75, (-0.35)], [0.3, 1.35], [0.45, 0.6], [1.3, 1.72], [1.15, 0.05], [0.63, (-1.0)], [(-2.17), (-1.15)]]
var cornersSee = null
func wayFound(ax = null, az = null, bx = null, bz = null) -> Variant:
	return (waySought(ax, az, bx, bz, (RADIUS - 0.01)) if waySought(ax, az, bx, bz, (RADIUS - 0.01)) else waySought(ax, az, bx, bz, (RADIUS - 0.08)))
func waySought(ax = null, az = null, bx = null, bz = null, R = null) -> Variant:
	if footClear(ax, az, bx, bz, R):
		return [[bx, bz]]
	if (not cornersSee):
		cornersSee = CORNERS.map((func(c = null): return CORNERS.map((func(d = null): return (footClear(c[0], c[1], d[0], d[1]) if (c != d) else (c != d))))))
	var far = (func(c_2 = null, x = null, z = null): return sqrt(_sq((c_2[0] - x)) + _sq((c_2[1] - z))))
	var out = CORNERS.map((func(c_3 = null): return footClear(ax, az, c_3[0], c_3[1], R)))
	var into = CORNERS.map((func(c_4 = null): return footClear(c_4[0], c_4[1], bx, bz)))
	var best = null
	var bestD = 1e9
	var i = 0
	while (i < CORNERS.size()):
		if (not out[i]):
			i += 1
			continue
		var di = far.call(CORNERS[i], ax, az)
		if (into[i] and ((di + far.call(CORNERS[i], bx, bz)) < bestD)):
			bestD = (di + far.call(CORNERS[i], bx, bz))
			best = [CORNERS[i], [bx, bz]]
		var k = 0
		while (k < CORNERS.size()):
			if ((not into[k]) or (not cornersSee[i][k])):
				k += 1
				continue
			var d_2 = ((di + far.call(CORNERS[i], CORNERS[k][0], CORNERS[k][1])) + far.call(CORNERS[k], bx, bz))
			if (d_2 < (bestD - 0.05)):
				bestD = d_2
				best = [CORNERS[i], CORNERS[k], [bx, bz]]
			k += 1
		i += 1
	return best
func wayTo(ax = null, az = null, bx = null, bz = null) -> Variant:
	return (wayFound(ax, az, bx, bz) if wayFound(ax, az, bx, bz) else [[bx, bz]])
func collide(p = null) -> Variant:
	if ((p.get("cat") and (_n(p.get("cat").get("y")) < 0.3)) and (p.get("cat").get("mode") != "rub")):
		var dx = (p.get("x") - p.get("cat").get("x"))
		var dz = (p.get("z") - p.get("cat").get("z"))
		var d = sqrt(_sq(dx) + _sq(dz))
		if ((d < 0.38) and (d > 1e-4)):
			p.x = (p.get("cat").get("x") + ((1.0 * dx / d) * 0.38))
			p.z = (p.get("cat").get("z") + ((1.0 * dz / d) * 0.38))
	p.x = max((ROOM.get("x0") + RADIUS), min((ROOM.get("x1") - RADIUS), p.get("x")))
	p.z = max((ROOM.get("z0") + RADIUS), min((ROOM.get("z1") - RADIUS), p.get("z")))
	for of_0 in SOLIDS:
		var a = _i(of_0, 0)
		var b = _i(of_0, 1)
		var c = _i(of_0, 2)
		var d_2 = _i(of_0, 3)
		var ax = (a - RADIUS)
		var bx = (b + RADIUS)
		var cz = (c - RADIUS)
		var dz_2 = (d_2 + RADIUS)
		if ((((_n(p.get("x")) > ax) and (_n(p.get("x")) < bx)) and (_n(p.get("z")) > cz)) and (_n(p.get("z")) < dz_2)):
			var out = [[(p.get("x") - ax), "x", ax], [(bx - p.get("x")), "x", bx], [(p.get("z") - cz), "z", cz], [(dz_2 - p.get("z")), "z", dz_2]]
			out.sort_custom(func(a__, b__): return (func(u = null, v = null): return (u[0] - v[0])).call(a__, b__) < 0)
			p[out[0][1]] = out[0][2]
			if (out[0][1] == "x"):
				p.vx = 0
			else:
				p.vz = 0
	for t in TURNED:
		var dx_2 = (p.get("x") - t.get("x"))
		var dz_3 = (p.get("z") - t.get("z"))
		var lx = ((t.get("c") * dx_2) - (t.get("s") * dz_3))
		var lz = ((t.get("s") * dx_2) + (t.get("c") * dz_3))
		var ax_2 = ((-t.get("hx")) - RADIUS)
		var bx_2 = (t.get("hx") + RADIUS)
		var cz_2 = (t.get("z0") - RADIUS)
		var ez = (t.get("z1") + RADIUS)
		if ((((lx > ax_2) and (lx < bx_2)) and (lz > cz_2)) and (lz < ez)):
			var out_2 = [[(lx - ax_2), 0, ax_2], [(bx_2 - lx), 0, bx_2], [(lz - cz_2), 1, cz_2], [(ez - lz), 1, ez]]
			out_2.sort_custom(func(a__, b__): return (func(u_2 = null, v_2 = null): return (u_2[0] - v_2[0])).call(a__, b__) < 0)
			var vx = ((t.get("c") * p.get("vx")) - (t.get("s") * p.get("vz")))
			var vz = ((t.get("s") * p.get("vx")) + (t.get("c") * p.get("vz")))
			if (out_2[0][1] == 0):
				lx = out_2[0][2]
				vx = 0
			else:
				lz = out_2[0][2]
				vz = 0
			p.x = ((t.get("x") + (t.get("c") * lx)) + (t.get("s") * lz))
			p.z = ((t.get("z") - (t.get("s") * lx)) + (t.get("c") * lz))
			p.vx = ((t.get("c") * vx) + (t.get("s") * vz))
			p.vz = (((-t.get("s")) * vx) + (t.get("c") * vz))
	var edge = doorEdge(p.get("x"))
	if (_n(p.get("z")) > edge):
		p.z = edge
		p.vz = min(0, p.get("vz"))
	return null
func walk(p = null, keys = null, dt = null, turn = 1) -> Variant:
	var f = ((1 if keys.get("fwd") else 0) - (1 if keys.get("back") else 0))
	var s = ((1 if keys.get("right") else 0) - (1 if keys.get("left") else 0))
	p.yaw += (((((1 if keys.get("turnL") else 0) - (1 if keys.get("turnR") else 0)) * TURN) * turn) * dt)
	var speed = (SLOW if keys.get("slow") else WALK)
	var fx = (-sin(p.get("yaw")))
	var fz = (-cos(p.get("yaw")))
	var rx = cos(p.get("yaw"))
	var rz = (-sin(p.get("yaw")))
	var tx = ((fx * f) + (rx * s))
	var tz = ((fz * f) + (rz * s))
	var n = sqrt(_sq(tx) + _sq(tz))
	if (n > 0):
		var pace = ((speed * (0.78 if (f < 0) else 1)) * (0.72 if (f == 0) else 1))
		tx = ((1.0 * tx / n) * pace)
		tz = ((1.0 * tz / n) * pace)
	var k = min(1, (dt * (ACCEL if (n > 0) else FRICTION)))
	p.vx += ((tx - p.get("vx")) * k)
	p.vz += ((tz - p.get("vz")) * k)
	if ((n == 0) and ((abs(p.get("vx")) + abs(p.get("vz"))) < 0.03)):
		p.vx = 0
		p.vz = 0
	p.x += (p.get("vx") * dt)
	p.z += (p.get("vz") * dt)
	collide(p)
	return null
func jump(p = null) -> Variant:
	if (_n(p.get("y")) <= 0):
		p.vy = JUMP
	return null
func fall(p = null, dt = null) -> Variant:
	if ((_n(p.get("y")) > 0) or (_n(p.get("vy")) > 0)):
		p.vy -= (GRAVITY * dt)
		p.y = max(0, (p.get("y") + (p.get("vy") * dt)))
		if (p.get("y") == 0):
			p.vy = 0
	return null
var NECK = 1.22
var NECK_EASY = 0.85
func neck(p = null, turn = null) -> Variant:
	if (((p.get("sit") if p.get("sit") else 0) <= 0.15) or (p.get("seatYaw") == null)):
		return turn
	var off = (p.get("yaw") - p.get("seatYaw"))
	off = atan2(sin(off), cos(off))
	if (((turn * off) > 0) and (abs(off) > NECK_EASY)):
		turn *= max(0, (1.0 * (NECK - abs(off)) / (NECK - NECK_EASY)))
	return (max((-NECK), min(NECK, (off + turn))) - off)
func lowest(p = null) -> Variant:
	if ((p.get("sit") if p.get("sit") else 0) <= 0.15):
		return (-1.45)
	if (p.get("seatYaw") == null):
		return (-1.0)
	var off = (p.get("yaw") - p.get("seatYaw"))
	off = abs(atan2(sin(off), cos(off)))
	var t = max(0, min(1, ((off - 0.45) / (NECK - 0.45))))
	return ((-1.0) + (((0.50 * t) * t) * (3 - (2 * t))))
func look(p = null, dx = null, dy = null, sens = 0.0024) -> Variant:
	p.yaw += neck(p, ((-dx) * sens))
	p.pitch = max(lowest(p), min(1.45, (p.get("pitch") - (dy * sens))))
	return null
func glideWay(p = null, x = null, z = null, up = null) -> Variant:
	var a = ([up.get("x"), up.get("z")] if up else [p.get("x"), p.get("z")])
	var pts = [[p.get("x"), p.get("z")]]
	if up:
		pts.append(a)
	for c in wayTo(a[0], a[1], x, z):
		pts.append(c)
	var len_ = 0
	var at = [0]
	var i = 1
	while (i < pts.size()):
		len_ += sqrt(_sq((pts[i][0] - _i(pts, (i - 1))[0])) + _sq((pts[i][1] - _i(pts, (i - 1))[1])))
		at.append(len_)
		i += 1
	return {"pts": pts, "at": at, "len": len_}
func onWay(w = null, k = null) -> Variant:
	var d = (k * w.get("len"))
	var i = 1
	while (i < w.get("pts").size()):
		if ((d <= w.get("at")[i]) or (i == (w.get("pts").size() - 1))):
			var part = (w.get("at")[i] - _i(w.get("at"), (i - 1)))
			var e = (min(1, (1.0 * (d - _i(w.get("at"), (i - 1))) / part)) if (part > 1e-6) else 1)
			return [(_i(w.get("pts"), (i - 1))[0] + ((w.get("pts")[i][0] - _i(w.get("pts"), (i - 1))[0]) * e)), (_i(w.get("pts"), (i - 1))[1] + ((w.get("pts")[i][1] - _i(w.get("pts"), (i - 1))[1]) * e))]
		i += 1
	return _i(w.get("pts"), (w.get("pts").size() - 1))
func glideTo(p = null, name_ = null, now = null, up = null) -> Variant:
	var s = SPOTS[name_]
	var dyaw = (s.get("yaw") - p.get("yaw"))
	dyaw = atan2(sin(dyaw), cos(dyaw))
	var way = glideWay(p, s.get("x"), s.get("z"), up)
	var dist = way.get("len")
	return {"name": name_, "way": way, "t0": now, "dur": max(900, min(2600, (600 + (dist * 420)))), "from": {"x": p.get("x"), "z": p.get("z"), "yaw": p.get("yaw"), "pitch": p.get("pitch")}, "to": {"x": s.get("x"), "z": s.get("z"), "yaw": (p.get("yaw") + dyaw), "pitch": s.get("pitch")}}
func ease_(t = null) -> Variant:
	return ((((4 * t) * t) * t) if (t < 0.5) else (1 - (pow((((-2) * t) + 2), 3) / 2)))
func glideStep(p = null, g = null, now = null) -> Variant:
	if g.get("via"):
		var ms = (now - g.get("t0"))
		var t_2 = min(1, (1.0 * ms / g.get("dur")))
		var a = ease_(min(1, (1.0 * ms / g.get("walk"))))
		var b = ease_(min(1, (1.0 * ms / (g.get("walk") + g.get("turn")))))
		var c = ease_(max(0, min(1, (1.0 * ((ms - g.get("walk")) - g.get("turn")) / g.get("lower")))))
		var on = onWay(g.get("way"), a)
		p.x = (on[0] + ((g.get("to").get("x") - g.get("via").get("x")) * c))
		p.z = (on[1] + ((g.get("to").get("z") - g.get("via").get("z")) * c))
		p.yaw = (g.get("from").get("yaw") + ((g.get("to").get("yaw") - g.get("from").get("yaw")) * b))
		p.pitch = ((g.get("from").get("pitch") + ((g.get("to").get("pitch") - g.get("from").get("pitch")) * b)) - (0.20 * sin((PI * c))))
		g.sitK = c
		p.vz = 0
		p.vx = p.vz
		return (t_2 >= 1)
	var t = min(1, (1.0 * (now - g.get("t0")) / g.get("dur")))
	var e = ease_(t)
	if g.get("way"):
		var on_2 = onWay(g.get("way"), e)
		p.x = on_2[0]
		p.z = on_2[1]
	else:
		p.x = (g.get("from").get("x") + ((g.get("to").get("x") - g.get("from").get("x")) * e))
		p.z = (g.get("from").get("z") + ((g.get("to").get("z") - g.get("from").get("z")) * e))
	p.yaw = (g.get("from").get("yaw") + ((g.get("to").get("yaw") - g.get("from").get("yaw")) * e))
	p.pitch = (g.get("from").get("pitch") + ((g.get("to").get("pitch") - g.get("from").get("pitch")) * e))
	p.vz = 0
	p.vx = p.vz
	if ((p.get("cat") and (_n(p.get("cat").get("y")) < 0.3)) and (t < 0.96)):
		var dx = (p.get("x") - p.get("cat").get("x"))
		var dz = (p.get("z") - p.get("cat").get("z"))
		var d = sqrt(_sq(dx) + _sq(dz))
		if ((d < 0.34) and (d > 1e-4)):
			p.x = (p.get("cat").get("x") + ((1.0 * dx / d) * 0.34))
			p.z = (p.get("cat").get("z") + ((1.0 * dz / d) * 0.34))
	return (t >= 1)
var HALF = (1.0 * PI / 2)
var LAP_TOP = 0.585
var CAT_PLACES = {"mid": {"at": [(-0.20), 0, 0.30], "rest": ["sit", "lie"]}, "desk0": {"at": [(-1.45), 0, (-1.00)]}, "cases": {"at": [(-2.20), 0, (-0.40)], "rest": ["sit", "lie"]}, "nook": {"at": [(-2.20), 0, 1.68], "rest": ["sit", "lie"], "face": 0.35}, "door": {"at": [0.00, 0, 1.85], "rest": ["sit"], "face": (-HALF)}, "easel0": {"at": [0.56, 0, 1.18], "rest": ["sit"], "face": 0}, "stoolA": {"at": [0.86, 0, 0.72]}, "switch0": {"at": [(-0.80), 0, 1.95], "rest": ["sit"], "face": (-1.03), "tour": true}, "tour0": {"at": [0.00, 0, 0.75], "rest": ["sit"], "face": HALF, "tour": true}, "partyA": {"at": [0.74, 0, 1.52], "last": 9}, "swat": {"at": [0.80, 0.98, 2.04], "high": true}, "party0": {"at": [0.80, 0, 2.00], "rest": ["sit"], "face": (-2.40), "tour": true}, "dunk0": {"at": [0.55, 0, 0.10], "rest": ["sit"], "face": 2.73, "tour": true}, "dunkA": {"at": [0, 0, 1.10], "last": 9}, "dunkR": {"at": [0.68, 0, (-0.80)], "rest": ["sit"], "face": 3.00, "tour": true}, "dunkB": {"at": [(-0.52), 0, 1.86], "last": 9}, "dunk": {"at": [0, 1.54, 1.90], "high": true, "top": true}, "dunkC": {"at": [0.137, 1.54, 1.963], "high": true, "top": true, "last": 99}, "dunkS": {"at": [(-0.165), 1.54, 2.00], "high": true, "top": true, "last": 99}, "you": {"at": [0, 0, 0.9], "rest": ["sit"], "visit": true}, "here": {"at": [0, 0, 0], "rest": ["sit"], "visit": true}, "beside": {"at": [0, 0, 0], "rest": ["sit"], "visit": true}, "beside2": {"at": [0, 0, 0], "rest": ["sit"], "visit": true}, "chair0": {"at": [0.92, 0, (-0.52)], "rest": ["sit"], "face": (-0.75), "tour": true}, "bowls0": {"at": [(-2.16), 0, 0.95]}, "bowl": {"at": [(-2.555), 0, 1.495], "rest": ["stand"], "face": PI, "dish": "food"}, "water": {"at": [(-2.555), 0, 1.285], "rest": ["stand"], "face": PI, "dish": "water"}, "rug": {"at": [0.60, 0, 0.22], "rest": ["lie", "sit"]}, "desk": {"at": [(-1.50), 0.80, (-1.56)], "rest": ["sit", "lie"], "face": HALF, "high": true}, "sill": {"at": [(-1.65), 1.32, (-2.315)], "rest": ["sit"], "face": 0, "look": (-1.15), "high": true}, "top1": {"at": [(-2.80), 2.15, (-1.85)], "rest": ["lie", "sit"], "face": HALF, "look": (-0.9), "high": true}, "top2": {"at": [(-2.80), 2.15, (-0.55)], "rest": ["lie"], "face": HALF, "look": (-0.9), "high": true}, "top3": {"at": [(-2.80), 2.15, 0.52], "rest": ["lie", "sit"], "face": (-HALF), "look": 0.9, "high": true}, "seat": {"at": [1.511, 0.485, (-1.084)], "rest": ["lie", "sit"], "face": 2.270, "seat": "chair", "high": true}, "back": {"at": [1.743, 1.035, (-1.359)], "rest": ["lie"], "face": 0.700, "look": 0.6, "hang": true, "high": true}, "stool": {"at": [1.05, 0.468, 1.18], "rest": ["sit", "lie"], "face": 0, "seat": "easel", "high": true}, "office0": {"at": [(-1.14), 0, (-1.16)]}, "office": {"at": [(-0.52), 0.462, (-1.21)], "rest": ["sit", "lie"], "face": (-1.05), "claws": HALF, "over": 0.12, "seat": "desk", "high": true}, "lap": {"at": [(-0.52), LAP_TOP, (-1.19)], "rest": ["sit", "lie"], "face": 0, "over": 0.14, "lap": true, "high": true}}
var CAT_WAYS = [["mid", "desk0", "walk"], ["mid", "cases", "walk"], ["mid", "nook", "walk"], ["mid", "door", "walk"], ["mid", "easel0", "walk"], ["mid", "chair0", "walk"], ["mid", "rug", "walk"], ["cases", "desk0", "walk"], ["cases", "nook", "walk"], ["nook", "door", "walk"], ["nook", "bowl", "walk"], ["cases", "bowl", "walk"], ["nook", "water", "walk"], ["bowls0", "water", "walk"], ["bowls0", "bowl", "walk"], ["bowls0", "cases", "walk"], ["door", "easel0", "walk"], ["rug", "chair0", "walk"], ["desk0", "office0", "walk"], ["mid", "office0", "walk"], ["office0", "office", "jump"], ["office0", "lap", "jump"], ["desk", "lap", "jump"], ["desk0", "desk", "jump"], ["desk", "sill", "jump"], ["sill", "top1", "jump"], ["top1", "top2", "walk"], ["top2", "top3", "walk"], ["top3", "cases", "drop"], ["chair0", "seat", "jump"], ["seat", "back", "jump"], ["stoolA", "stool", "jump"], ["chair0", "back", "jump"], ["switch0", "tour0", "walk"], ["switch0", "nook", "walk"], ["switch0", "door", "walk"], ["switch0", "cases", "walk"], ["tour0", "partyA", "walk"], ["mid", "partyA", "walk"], ["door", "partyA", "walk"], ["stool", "swat", "jump", 1], ["partyA", "swat", "jump", 1], ["swat", "party0", "fall"], ["party0", "switch0", "walk", 1], ["dunkR", "chair0", "walk"], ["dunkR", "rug", "walk"], ["dunkR", "mid", "walk"], ["dunkA", "dunk", "jump", 1], ["dunk", "door", "fall"], ["stool", "dunkC", "jump", 1], ["dunkC", "door", "fall"], ["top3", "dunkS", "jump", 1], ["dunkS", "door", "fall"], ["desk0", "chair0", "walk"], ["chair0", "easel0", "walk"], ["tour0", "mid", "walk"], ["tour0", "door", "walk"], ["tour0", "nook", "walk"], ["tour0", "easel0", "walk"], ["you", "mid", "walk"]]
func catClear(ax = null, az = null, bx = null, bz = null, less = 0) -> Variant:
	var n = max(2, ceil((sqrt(_sq((bx - ax)) + _sq((bz - az))) / 0.05)))
	var i = 0
	while (i <= n):
		var x = (ax + (1.0 * ((bx - ax) * i) / n))
		var z = (az + (1.0 * ((bz - az) * i) / n))
		if ((((x < ((ROOM.get("x0") + 0.15) - less)) or (x > ((ROOM.get("x1") - 0.15) + less))) or (z < ((ROOM.get("z0") + 0.15) - less))) or (z > ((ROOM.get("z1") - 0.15) + less))):
			return false
		for s in SOLIDS:
			if ((((x > ((s[0] - 0.10) + less)) and (x < ((s[1] + 0.10) - less))) and (z > ((s[2] - 0.10) + less))) and (z < ((s[3] + 0.10) - less))):
				return false
		if (z > ((DOORWAY[0][2] - 0.10) + less)):
			var k = 0
			while (k < 2):
				if ((x > ((DOORWAY[k][0] - 0.10) + less)) and (x < ((DOORWAY[k][3] + 0.10) - less))):
					return false
				k += 1
		for t in TURNED:
			if (sqrt(_sq((x - t.get("x"))) + _sq((z - t.get("z")))) < (0.66 - less)):
				return false
		i += 1
	return true
func catVisit(cat = null, you = null) -> Variant:
	for turn in [0, 0.7, (-0.7), 1.4, (-1.4)]:
		var a = (you.get("yaw") + turn)
		var x = (you.get("x") - (sin(a) * 0.55))
		var z = (you.get("z") - (cos(a) * 0.55))
		if (not catClear(x, z, x, z)):
			continue
		var best = null
		var bestD = 1e9
		for n in CAT_PLACES.keys():
			var p = CAT_PLACES[n]
			if ((p.get("visit") or p.get("tour")) or (p.get("at")[1] != 0)):
				continue
			var d = sqrt(_sq((p.get("at")[0] - x)) + _sq((p.get("at")[2] - z)))
			if ((d < bestD) and catClear(p.get("at")[0], p.get("at")[2], x, z)):
				best = n
				bestD = d
		if (not best):
			continue
		CAT_PLACES.get("you").at = [x, 0, z]
		CAT_WAYS[(CAT_WAYS.size() - 1)] = ["you", best, "walk"]
		return true
	return false
var waysKnown = {}
var waysKnownFor = null
func catFixed(from = null) -> Variant:
	var chair = SOLIDS[DESK_CHAIR][3]
	if (chair != waysKnownFor):
		waysKnown.clear()
		waysKnownFor = chair
	var out = waysKnown.get(from)
	if out:
		return out
	out = []
	var has = {}
	for of_0 in CAT_WAYS:
		var a = _i(of_0, 0)
		var b = _i(of_0, 1)
		var how = _i(of_0, 2)
		var oneWay = _i(of_0, 3)
		if (CAT_PLACES[a].get("visit") or CAT_PLACES[b].get("visit")):
			continue
		if (a == from):
			out.append([b, ("jump" if (how == "drop") else how)])
			has[b] = 1
		else:
			if ((((b == from) and (how != "drop")) and (how != "fall")) and (not oneWay)):
				out.append([a, how])
				has[a] = 1
	var p = CAT_PLACES[from]
	if (p.get("at")[1] == 0):
		for n in CAT_PLACES.keys():
			var q = CAT_PLACES[n]
			if ((((((n != from) and (not has.get(n))) and (not q.get("visit"))) and (q.get("at")[1] == 0)) and (n != "party0")) and catClear(p.get("at")[0], p.get("at")[2], q.get("at")[0], q.get("at")[2])):
				out.append([n, "walk"])
	waysKnown.set(from, out)
	return out
func catWays(from = null, to = null) -> Variant:
	var p = CAT_PLACES[from]
	var out = ([] if p.get("visit") else catFixed(from).duplicate())
	var f_0 = func(n = null):
		var q = CAT_PLACES[n]
		return (catClear(p.get("at")[0], p.get("at")[2], q.get("at")[0], q.get("at")[2]) if ((((n != from) and (q.get("at")[1] == 0)) and (p.get("at")[1] == 0)) and (n != "party0")) else ((((n != from) and (q.get("at")[1] == 0)) and (p.get("at")[1] == 0)) and (n != "party0")))
	var moving = f_0
	if p.get("visit"):
		for n_2 in CAT_PLACES.keys():
			if (((not CAT_PLACES[n_2].get("visit")) or (n_2 == to)) and moving.call(n_2)):
				out.append([n_2, "walk"])
	else:
		if ((to != null) and CAT_PLACES[to].get("visit")):
			if moving.call(to):
				out.append([to, "walk"])
	for of_1 in CAT_WAYS:
		var a = _i(of_1, 0)
		var b = _i(of_1, 1)
		var how = _i(of_1, 2)
		var n_3 = (b if (a == from) else (a if (b == from) else ""))
		if ((n_3 and (p.get("visit") or (CAT_PLACES[n_3].get("visit") and (n_3 == to)))) and (not out.any((func(w = null): return (w[0] == n_3))))):
			out.append([n_3, how])
	return out
func catThrough(p = null, q = null, you = null, near = 0.42) -> Variant:
	if ((not you) or ((p[1] > 1.6) and (q[1] > 1.6))):
		return false
	var dx = (q[0] - p[0])
	var dz = (q[2] - p[2])
	var l = ((dx * dx) + (dz * dz))
	var t = (max(0, min(1, (1.0 * (((you.get("x") - p[0]) * dx) + ((you.get("z") - p[2]) * dz)) / l))) if (l > 0) else 0)
	return ((t >= 0.001) and (sqrt(_sq(((you.get("x") - p[0]) - (dx * t))) + _sq(((you.get("z") - p[2]) - (dz * t)))) < (min(0.28, near) if (t > 0.999) else near)))
func catTakes(p = null, q = null, how = null) -> Variant:
	var far = sqrt(_sq((q[0] - p[0])) + _sq((q[2] - p[2])))
	return ((0.06 + (1.0 * far / (0.8 if (p[1] > 1) else 1.2))) if (how == "walk") else (0.5 if (how == "fall") else ((1.0 + (0.13 * abs((q[1] - p[1])))) + (0.16 * far))))
func catPath(from = null, to = null, you = null) -> Variant:
	if (from == to):
		return []
	var cost = {from: 0}
	var back = {}
	var done = {}
	while true:
		var at = null
		for n in cost.keys():
			if ((not done.get(n)) and ((at == null) or (cost.get(n) < cost.get(at)))):
				at = n
		if ((at == null) or (at == to)):
			break
		done[at] = true
		var p = CAT_PLACES[at].get("at")
		for of_0 in catWays(at, to):
			var next = _i(of_0, 0)
			var how = _i(of_0, 1)
			if (done.get(next) or ((CAT_PLACES[next].get("visit") or CAT_PLACES[next].get("lap")) and (next != to))):
				continue
			var q = CAT_PLACES[next].get("at")
			var c = (((cost.get(at) + catTakes(p, q, how)) + (CAT_PLACES[next].get("last") if CAT_PLACES[next].get("last") else 0)) + (1000 if (((not CAT_PLACES[at].get("lap")) and (not CAT_PLACES[next].get("lap"))) and catThrough(p, q, you)) else 0))
			if ((not cost.has(next)) or (c < cost.get(next))):
				cost[next] = c
				back[next] = [at, how]
	if (not cost.has(to)):
		return []
	var path = []
	var at_2 = to
	while back.get(at_2):
		path.push_front([at_2, back.get(at_2)[1]])
		at_2 = back.get(at_2)[0]
	if (cost.get(to) >= 1000):
		_mark(path, true)
	return path
var BESIDE = 0.31
func catNear(from = null, to = null) -> Variant:
	return ((BESIDE - 0.02) if (from.begins_with("beside") or to.begins_with("beside")) else 0.42)
func catBeside(a = null, b = null, you = null) -> Variant:
	for less in [0, 0.05]:
		var ok = (func(p = null, q = null): return (catClear(p[0], p[1], q[0], q[1], less) if (not catThrough([p[0], 0, p[1]], [q[0], 0, q[1]], you, BESIDE)) else (not catThrough([p[0], 0, p[1]], [q[0], 0, q[1]], you, BESIDE))))
		var long = (func(p_2 = null, q_2 = null): return sqrt(_sq((q_2[0] - p_2[0])) + _sq((q_2[1] - p_2[1]))))
		var out = []
		var home = []
		var best = null
		var least = 1e9
		for r in [0.46, 0.58]:
			var k = 0
			while (k < 24):
				var p_3 = [(you.get("x") + (r * cos((1.0 * (k * PI) / 12)))), (you.get("z") + (r * sin((1.0 * (k * PI) / 12))))]
				var from = ok.call(a, p_3)
				var on = ok.call(p_3, b)
				if from:
					out.append(p_3)
				if on:
					home.append(p_3)
				if ((from and on) and ((long.call(a, p_3) + long.call(p_3, b)) < least)):
					least = (long.call(a, p_3) + long.call(p_3, b))
					best = [p_3]
				k += 1
		if (not best):
			for p_4 in out:
				for q_3 in home:
					var l = ((long.call(a, p_4) + long.call(p_4, q_3)) + long.call(q_3, b))
					if ((l < least) and ok.call(p_4, q_3)):
						least = l
						best = [p_4, q_3]
		if best:
			return best
	return null
func catPast(at = null, path = null, you = null) -> Variant:
	var i = 0
	while (((i < path.size()) and (i < 4)) and (path[i][1] == "walk")):
		var p = CAT_PLACES[path[i][0]]
		if (((p.get("visit") and (path[i][0] != "here")) and (i == (path.size() - 1))) or p.get("lap")):
			return null
		var by = catBeside([at[0], at[2]], [p.get("at")[0], p.get("at")[2]], you)
		if (not by):
			i += 1
			continue
		var f_0 = func(q = null, k = null):
			var n = ("beside2" if k else "beside")
			CAT_PLACES[n].at = [q[0], 0, q[1]]
			return [n, "walk"]
		return (_map(by, f_0) + path.slice(i))
		i += 1
	return null
func catLasts(at = null, path = null) -> Variant:
	var t = 0
	for of_0 in path:
		var n = _i(of_0, 0)
		var how = _i(of_0, 1)
		t += catTakes(at, CAT_PLACES[n].get("at"), how)
		at = CAT_PLACES[n].get("at")
	return t
func catRounds(cat = null, from = null, path = null, you = null) -> Variant:
	var at = [cat.x, cat.y, cat.z]
	var other = catPath(from, _i(path, (path.size() - 1))[0], you)
	var past = (catPast(at, path, you) if (cat.y < 0.02) else null)
	var free_ = ((other.size() > 0) and (not _marked(other)))
	return ((past if (catLasts(at, past) <= catLasts(at, other)) else other) if (past and free_) else (past if past else (other if free_ else null)))
var WAY_REST = 60
var ROUNDS = 2
func catSays(cat = null, how = null) -> Variant:
	if (((cat.heeds or cat.get("dunks")) or (cat.wayRest > 0)) or (cat.still < 0.2)):
		return null
	cat.wayRest = WAY_REST
	cat.inWay = how
	return null
func catGivesUp(cat = null) -> Variant:
	cat.leg = null
	cat.path = []
	cat.leaves = true
	cat.shy = 25
	return null
func catAway(cat = null, taken = null, you = null, random = null) -> Variant:
	var far = (func(p = null, q = null): return sqrt(_sq((p[0] - q.get("x"))) + _sq((p[2] - q.get("z")))))
	var ways = []
	for n in CAT_PLACES.keys():
		var p_2 = CAT_PLACES[n]
		if (((((((not p_2.get("rest")) or p_2.get("visit")) or p_2.get("lap")) or p_2.get("tour")) or (n == cat.place)) or (taken and (p_2.get("seat") == taken))) or (far.call(p_2.get("at"), you) < 1.3)):
			continue
		var way = catPath(cat.place, n, you)
		if ((not way.size()) or _marked(way)):
			continue
		var at = [cat.x, cat.y, cat.z]
		var ok = true
		for of_0 in way:
			var to = _i(of_0, 0)
			var b = CAT_PLACES[to].get("at")
			if (far.call(b, you) < min(0.75, far.call(at, you))):
				ok = false
			at = b
		if ok:
			ways.append(way)
	return (ways[floor((random.call() * ways.size()))] if ways.size() else [])
func catFinds(cat = null, to = null, you = null) -> Variant:
	var way = catPath(cat.place, to, you)
	if ((((not _marked(way)) or (to == "you")) or (to == "lap")) or CAT_PLACES[cat.place].get("lap")):
		return way
	var plain = catPath(cat.place, to)
	var at = [cat.x, cat.y, cat.z]
	var i = 0
	while (i < plain.size()):
		var next = CAT_PLACES[plain[i][0]].get("at")
		if catThrough(at, next, you):
			var past = (catPast(at, plain.slice(i), you) if (at[1] < 0.02) else null)
			return ((plain.slice(0, i) + past) if past else way)
		at = next
		i += 1
	return way
var GAPS = [[1.54, 2.3, 0.28, 0.50], [0.56, 0.72, (-2.3), (-1.98)]]
var GAPS_TURNED = [{"x": 1.55, "z": (-1.13), "hx": 0.86, "z0": (-1.60), "z1": (-0.20), "c": 0.764842, "s": (-0.644218)}]
var TOPS = [{"top": 2.15, "off": [1, 0]}, {"top": 0.74, "off": [0, 1]}, {"top": 0.10, "off": [1, 0]}, {"top": 0.80, "off": [0, 1]}, {"top": 0.72, "off": [0, 1]}, {"top": 0.72, "off": [(-1), 0]}, {"top": 1.67, "off": [(-0.6), 0.8]}, {"top": 0.92, "off": [(-1), 0]}, {"top": 0.462, "off": [0, 1]}, {"top": 0.46, "off": [(-1), 0]}, {"top": 0.55, "off": [(-1), 0]}, {"top": 0.76, "off": [(-1), 0]}]
var TURNED_TOPS = [{"top": 0.46, "off": [(-0.644218), 0.764842]}]
var ABOVE = [[(-1.40), 0.80, (-2.29), (-0.96), 1.205, (-1.74), 0, 1], [(-0.74), 0.80, (-2.29), (-0.30), 1.205, (-1.74), 0, 1], [(-0.08), 0.80, (-2.29), 0.36, 1.205, (-1.74), 0, 1], [(-1.775), 0.80, (-1.915), (-1.709), 0.905, (-1.855), 0, 1], [1.73, 0.72, 0.135, 1.82, 1.02, 0.225, (-1), 0], [1.955, 0.72, 0.04, 2.075, 1.05, 0.16, (-1), 0], [1.295, 0.55, 0.605, 1.375, 0.66, 0.685, (-1), 0]]
var DESK_CHAIR_BACK = [0, 0.46, 0, 0, 0.89, 0, (-1), 0]
var ABOVE_TURNED = [{"x": 1.7421, "z": (-0.12), "c": (-0.628174), "s": (-0.778073), "box": [(-0.20), 0.72, (-0.05), 0.20, 0.945, 0.05], "off": [(-1), 0]}, {"x": 2.0868, "z": (-0.1705), "c": (-0.830054), "s": (-0.557684), "box": [(-0.10), 0.72, (-0.045), 0.10, 0.974, 0.035], "off": [(-1), 0]}, {"x": 1.68, "z": 0.92, "c": 0.258819, "s": (-0.965926), "box": [(-0.70), 0.92, (-0.80), 0.70, 1.53, 0.02], "within": 7, "off": [(-0.965926), 0.258819]}, {"x": 1.05, "z": 1.18, "c": (-0.258819), "s": 0.965926, "box": [(-0.19), 0.462, (-0.27), 0.19, 0.88, (-0.19)], "off": [0, 1]}, {"x": 1.55, "z": (-1.13), "c": 0.764842, "s": (-0.644218), "box": [(-0.52), 0.46, (-0.44), (-0.31), 0.655, 0.40], "off": [(-0.644218), 0.764842]}, {"x": 1.55, "z": (-1.13), "c": 0.764842, "s": (-0.644218), "box": [0.31, 0.46, (-0.44), 0.52, 0.655, 0.40], "off": [(-0.644218), 0.764842]}, {"x": 1.55, "z": (-1.13), "c": 0.764842, "s": (-0.644218), "box": [(-0.52), 0.46, (-0.44), 0.52, 1.03, (-0.19)], "off": [(-0.644218), 0.764842]}]
var SLOT = 0.18
var STEP_MOST = (1.0 * 1 / 100)
func ballBox(b = null, p = null, v = null, x0 = null, y0 = null, z0 = null, x1 = null, y1 = null, z1 = null, R = null, back = null, hit = null) -> Variant:
	var a = (p[0] - (x0 - R))
	var c = ((x1 + R) - p[0])
	var d = (p[2] - (z0 - R))
	var e = ((z1 + R) - p[2])
	var up = ((y1 + R) - p[1])
	var dn = ((p[1] - (y0 - R)) if (y0 > 0) else INF)
	if ((((((a <= 0) or (c <= 0)) or (d <= 0)) or (e <= 0)) or (up <= 0)) or (dn <= 0)):
		return 0
	var least = min(a, c, d, e, up, dn)
	if (least == up):
		p[1] = (y1 + R)
		if (v[1] < 0):
			v[1] = (((-v[1]) * (b.get("bounce") if b.get("bounce") else 0.42)) if (v[1] < (-0.7)) else 0)
		return 2
	if (least == dn):
		p[1] = (y0 - R)
		v[1] = ((-abs(v[1])) * back)
		return 1
	if (least == a):
		p[0] = (x0 - R)
		v[0] = ((-abs(v[0])) * back)
		hit[0] = (-1)
		hit[1] = 0
	else:
		if (least == c):
			p[0] = (x1 + R)
			v[0] = (abs(v[0]) * back)
			hit[0] = 1
			hit[1] = 0
		else:
			if (least == d):
				p[2] = (z0 - R)
				v[2] = ((-abs(v[2])) * back)
				hit[0] = 0
				hit[1] = (-1)
			else:
				p[2] = (z1 + R)
				v[2] = (abs(v[2]) * back)
				hit[0] = 0
				hit[1] = 1
	return 1
func newBall() -> Variant:
	return {"x": (-1.70), "y": 0.05, "z": 1.36, "vx": 0, "vy": 0, "vz": 0, "q": [0.23, (-0.35), 0.12, 0.90], "still": true, "grip": 2.4, "bounce": 0.14, "wall": 0.24}
func ballRolls(b = null, dx = null, dz = null) -> Variant:
	var far = sqrt(_sq(dx) + _sq(dz))
	if ((not b.get("q")) or (far < 1e-7)):
		return null
	var h = ((1.0 * far / (b.get("r") if b.get("r") else 0.05)) / 2)
	var s = (sin(h) / far)
	var x = (dz * s)
	var z = ((-dx) * s)
	var w = cos(h)
	var q = b.get("q")
	var n = [(((w * q[0]) + (x * q[3])) - (z * q[1])), (((w * q[1]) + (z * q[0])) - (x * q[2])), (((w * q[2]) + (z * q[3])) + (x * q[1])), (((w * q[3]) - (x * q[0])) - (z * q[2]))]
	var l = sqrt(_sq(n[0]) + _sq(n[1]) + _sq(n[2]) + _sq(n[3]))
	b.q = [(1.0 * n[0] / l), (1.0 * n[1] / l), (1.0 * n[2] / l), (1.0 * n[3] / l)]
	return null
func ballStep(b = null, dt = null, cat = null) -> Variant:
	if b.get("still"):
		return false
	var n = max(1, ceil(((1.0 * dt / STEP_MOST) - 1e-9)))
	var i = 0
	while ((i < n) and (not b.get("still"))):
		ballStepOne(b, (1.0 * dt / n), cat)
		i += 1
	return true
func ballStepOne(b = null, dt = null, cat = null) -> Variant:
	var R = (b.get("r") if b.get("r") else 0.05)
	var WALL = (b.get("wall") if b.get("wall") else 0.5)
	b.vy -= (9.8 * dt)
	b.x += (b.get("vx") * dt)
	b.y += (b.get("vy") * dt)
	b.z += (b.get("vz") * dt)
	if (_n(b.get("y")) < R):
		b.y = R
		b.vy = (((-b.get("vy")) * (b.get("bounce") if b.get("bounce") else 0.42)) if (_n(b.get("vy")) < (-0.7)) else 0)
	var down = ((_n(b.get("y")) <= (R + 1e-4)) and (b.get("vy") == 0))
	if down:
		var sp = sqrt(_sq(b.get("vx")) + _sq(b.get("vz")))
		var less = ((b.get("grip") if b.get("grip") else 1.25) * dt)
		if (sp <= less):
			b.vx = 0
			b.vz = 0
		else:
			b.vx *= (1.0 * (sp - less) / sp)
			b.vz *= (1.0 * (sp - less) / sp)
	if (cat and (cat.mode == "rest")):
		for s in [0.09, (-0.09)]:
			var dx = ((b.get("x") - cat.x) - (s * cos(cat.a)))
			var dy = ((b.get("y") - cat.y) - 0.13)
			var dz = ((b.get("z") - cat.z) - (s * sin(cat.a)))
			var d = (sqrt(_sq(dx) + _sq(dy) + _sq(dz)) if sqrt(_sq(dx) + _sq(dy) + _sq(dz)) else 1)
			var near = (0.10 + R)
			if (d >= near):
				continue
			var nx = (1.0 * dx / d)
			var ny = (1.0 * dy / d)
			var nz = (1.0 * dz / d)
			var v_2 = (((b.get("vx") * nx) + (b.get("vy") * ny)) + (b.get("vz") * nz))
			b.x += (nx * (near - d))
			b.y = max(R, (b.get("y") + (ny * (near - d))))
			b.z += (nz * (near - d))
			if (v_2 < 0):
				b.vx -= ((1.25 * v_2) * nx)
				b.vy -= ((1.25 * v_2) * ny)
				b.vz -= ((1.25 * v_2) * nz)
	var lx0 = (ROOM.get("x0") + R)
	var lx1 = (ROOM.get("x1") - R)
	var lz0 = (ROOM.get("z0") + R)
	var lz1 = (ROOM.get("z1") - R)
	if (_n(b.get("x")) < lx0):
		b.x = lx0
		b.vx = (abs(b.get("vx")) * WALL)
	else:
		if (_n(b.get("x")) > lx1):
			b.x = lx1
			b.vx = ((-abs(b.get("vx"))) * WALL)
	if (_n(b.get("z")) < lz0):
		b.z = lz0
		b.vz = (abs(b.get("vz")) * WALL)
	else:
		if (_n(b.get("z")) > lz1):
			b.z = lz1
			b.vz = ((-abs(b.get("vz"))) * WALL)
	var low = (_n(b.get("y")) < 0.20)
	var ROLL = 0.9
	if low:
		for s_2 in GAPS:
			var a = (b.get("x") - (s_2[0] - R))
			var c = ((s_2[1] + R) - b.get("x"))
			var d_2 = (b.get("z") - (s_2[2] - R))
			var e = ((s_2[3] + R) - b.get("z"))
			if ((((a <= 0) or (c <= 0)) or (d_2 <= 0)) or (e <= 0)):
				continue
			if (s_2[1] >= _n(ROOM.get("x1"))):
				if ((a < R) and (_n(b.get("vx")) > 0)):
					b.x = (s_2[0] - R)
					b.vx = 0
				else:
					b.vx = min(b.get("vx"), (-ROLL))
			else:
				if ((e < R) and (_n(b.get("vz")) < 0)):
					b.z = (s_2[3] + R)
					b.vz = 0
				else:
					b.vz = max(b.get("vz"), ROLL)
	var p = [b.get("x"), b.get("y"), b.get("z")]
	var v = [b.get("vx"), b.get("vy"), b.get("vz")]
	var hit = [0, 0]
	var long = ((b.get("aloft") if b.get("aloft") else 0) > 0.7)
	var on = null
	var met = null
	var i = 0
	while (i < SOLIDS.size()):
		var s_3 = SOLIDS[i]
		var t = TOPS[i]
		var x0 = ((-INF) if ((s_3[0] - ROOM.get("x0")) < SLOT) else s_3[0])
		var x1 = (INF if ((ROOM.get("x1") - s_3[1]) < SLOT) else s_3[1])
		var z0 = ((-INF) if ((s_3[2] - ROOM.get("z0")) < SLOT) else s_3[2])
		var z1 = (INF if ((ROOM.get("z1") - s_3[3]) < SLOT) else s_3[3])
		if ((ballBox(b, p, v, x0, (t.get("from") if t.get("from") else 0), z0, x1, t.get("top"), z1, R, WALL, hit) == 2) and (v[1] == 0)):
			on = t.get("off")
		i += 1
	var chair = SOLIDS[DESK_CHAIR]
	var cb = DESK_CHAIR_BACK
	cb[0] = (chair[0] + 0.03)
	cb[3] = (chair[1] - 0.03)
	cb[2] = (chair[3] - 0.10)
	cb[5] = chair[3]
	var i_2 = 0
	while (i_2 <= ABOVE.size()):
		var s_4 = (ABOVE[i_2] if (i_2 < ABOVE.size()) else cb)
		if (long and (p[1] < ((s_4[4] + R) - 1e-6))):
			i_2 += 1
			continue
		var how = ballBox(b, p, v, s_4[0], s_4[1], s_4[2], s_4[3], s_4[4], s_4[5], R, WALL, hit)
		if ((how == 2) and (v[1] == 0)):
			on = [s_4[6], s_4[7]]
		else:
			if (how == 1):
				met = [hit[0], hit[1]]
		i_2 += 1
	if (p[2] > (DOORWAY[0][2] - R)):
		for s_5 in DOORWAY:
			ballBox(b, p, v, s_5[0], s_5[1], s_5[2], s_5[3], s_5[4], INF, R, WALL, hit)
	b.x = p[0]
	b.y = p[1]
	b.z = p[2]
	b.vx = v[0]
	b.vy = v[1]
	b.vz = v[2]
	for of_0 in [[GAPS_TURNED, 0], [TURNED, WALL], [ABOVE_TURNED, WALL]]:
		var list = _i(of_0, 0)
		var back = _i(of_0, 1)
		var i_3 = 0
		while (i_3 < list.size()):
			var t_2 = list[i_3]
			var dx_2 = (b.get("x") - t_2.get("x"))
			var dz_2 = (b.get("z") - t_2.get("z"))
			var lx = ((t_2.get("c") * dx_2) - (t_2.get("s") * dz_2))
			var lz = ((t_2.get("s") * dx_2) + (t_2.get("c") * dz_2))
			var vx = ((t_2.get("c") * b.get("vx")) - (t_2.get("s") * b.get("vz")))
			var vz = ((t_2.get("s") * b.get("vx")) + (t_2.get("c") * b.get("vz")))
			if (list == GAPS_TURNED):
				if (not low):
					i_3 += 1
					continue
				if (((_n(b.get("x")) > SOLIDS[4][1]) and (_n(b.get("x")) < (SOLIDS[6][0] + R))) and (_n(b.get("z")) < (SOLIDS[4][3] + R))):
					b.vz = max(b.get("vz"), ROLL)
					i_3 += 1
					continue
				var a_2 = ((lx + t_2.get("hx")) + R)
				var c_2 = ((t_2.get("hx") + R) - lx)
				var d_3 = ((lz - t_2.get("z0")) + R)
				var e_2 = ((t_2.get("z1") + R) - lz)
				if (((((a_2 <= 0) or (c_2 <= 0)) or (d_3 <= 0)) or (e_2 <= 0)) or ((abs(lx) < (TURNED[0].get("hx") + R)) and (lz > (TURNED[0].get("z0") - R)))):
					i_3 += 1
					continue
				var out = ((-1) if (lx < 0) else 1)
				var edge = min(a_2, c_2, e_2)
				if ((edge < R) and ((vz < 0) if (edge == e_2) else ((vx * out) < 0))):
					if (edge == e_2):
						lz = (t_2.get("z1") + R)
						vz = 0
					else:
						lx = (out * (t_2.get("hx") + R))
						vx = 0
				else:
					vx = (out * max(ROLL, (vx * out)))
					vz = max(vz, 0)
			else:
				var q = [lx, b.get("y"), lz]
				var w = [vx, b.get("vy"), vz]
				var box = (t_2.get("box") if t_2.get("box") else [(-t_2.get("hx")), 0, t_2.get("z0"), t_2.get("hx"), TURNED_TOPS[i_3].get("top"), t_2.get("z1")])
				if ((t_2.get("box") and long) and (_n(b.get("y")) < ((box[4] + R) - 1e-6))):
					i_3 += 1
					continue
				if (t_2.get("within") != null):
					var o = SOLIDS[t_2.get("within")]
					if ((((_n(b.get("x")) <= (o[0] - R)) or (_n(b.get("x")) >= ((o[1] + R) + SLOT))) or (_n(b.get("z")) <= (o[2] - R))) or (_n(b.get("z")) >= (o[3] + R))):
						i_3 += 1
						continue
				var how_2 = ballBox(b, q, w, box[0], box[1], box[2], box[3], box[4], box[5], R, back, hit)
				if (not how_2):
					i_3 += 1
					continue
				if ((how_2 == 2) and (w[1] == 0)):
					on = (t_2.get("off") if t_2.get("off") else TURNED_TOPS[i_3].get("off"))
				else:
					if ((how_2 == 1) and t_2.get("box")):
						met = [((t_2.get("c") * hit[0]) + (t_2.get("s") * hit[1])), (((-t_2.get("s")) * hit[0]) + (t_2.get("c") * hit[1]))]
				lx = q[0]
				lz = q[2]
				vx = w[0]
				vz = w[2]
				b.y = q[1]
				b.vy = w[1]
			b.x = ((t_2.get("x") + (t_2.get("c") * lx)) + (t_2.get("s") * lz))
			b.z = ((t_2.get("z") - (t_2.get("s") * lx)) + (t_2.get("c") * lz))
			b.vx = ((t_2.get("c") * vx) + (t_2.get("s") * vz))
			b.vz = (((-t_2.get("s")) * vx) + (t_2.get("c") * vz))
			i_3 += 1
	b.x = max(lx0, min(lx1, b.get("x")))
	b.z = max(lz0, min(lz1, b.get("z")))
	if (on and (_n(b.get("y")) > (R + 1e-4))):
		var sp_2 = sqrt(_sq(b.get("vx")) + _sq(b.get("vz")))
		var less_2 = ((b.get("grip") if b.get("grip") else 1.25) * dt)
		var push = (((b.get("grip") if b.get("grip") else 1.25) + 1.5) * dt)
		var l = sqrt(_sq(on[0]) + _sq(on[1]))
		if (sp_2 <= less_2):
			b.vx = 0
			b.vz = 0
		else:
			b.vx *= (1.0 * (sp_2 - less_2) / sp_2)
			b.vz *= (1.0 * (sp_2 - less_2) / sp_2)
		b.vx += ((1.0 * on[0] / l) * push)
		b.vz += ((1.0 * on[1] / l) * push)
		if (met and ((1.0 * ((met[0] * on[0]) + (met[1] * on[1])) / l) < (-0.5))):
			var tx = (-met[1])
			var tz = met[0]
			var side = ((tx * on[0]) + (tz * on[1]))
			var to = (sign(side) if (abs(side) > (0.05 * l)) else (1 if (((tx * (-b.get("x"))) + (tz * (-b.get("z")))) >= 0) else (-1)))
			b.vx += ((tx * to) * push)
			b.vz += ((tz * to) * push)
		if (sqrt(_sq(b.get("vx")) + _sq(b.get("vz"))) < 0.08):
			b.aloft = ((b.get("aloft") if b.get("aloft") else 0) + dt)
	else:
		if down:
			b.aloft = 0
	ballRolls(b, (b.get("vx") * dt), (b.get("vz") * dt))
	if ((down and (b.get("vx") == 0)) and (b.get("vz") == 0)):
		b.still = true
	return true
func tossTreat(b = null, from = null, eye = null, f = null, cat = null) -> Variant:
	var w = [(cat.x - eye[0]), ((cat.y + 0.2) - eye[1]), (cat.z - eye[2])]
	var along = (((w[0] * f[0]) + (w[1] * f[1])) + (w[2] * f[2]))
	var x = cat.x
	var z = cat.z
	var short = 0.25
	if ((along <= 0) or (sqrt(_sq((w[0] - (along * f[0]))) + _sq((w[1] - (along * f[1]))) + _sq((w[2] - (along * f[2])))) > 0.35)):
		var h = max(1e-6, sqrt(_sq(f[0]) + _sq(f[2])))
		var ux = (1.0 * f[0] / h)
		var uz = (1.0 * f[2] / h)
		var wall = min((1.0 * (((ROOM.get("x0") + 0.2) if (ux < 0) else (ROOM.get("x1") - 0.2)) - eye[0]) / (ux if ux else 1e-6)), (1.0 * (((ROOM.get("z0") + 0.2) if (uz < 0) else (ROOM.get("z1") - 0.2)) - eye[2]) / (uz if uz else 1e-6)))
		var d_2 = max(0, min(max(0.5, ((1.0 * (eye[1] * h) / (-f[1])) if (f[1] < 0) else 4)), 4, wall))
		x = (eye[0] + (ux * d_2))
		z = (eye[2] + (uz * d_2))
		short = 0
	var dx = (x - from[0])
	var dz = (z - from[2])
	var far = max(1e-6, sqrt(_sq(dx) + _sq(dz)))
	var d = max(0, (far - short))
	var T = min(0.9, max(0.4, (0.35 + (0.18 * d))))
	b.x = from[0]
	b.y = from[1]
	b.z = from[2]
	b.still = false
	b.vy = (((((4.9 * T) * T) - from[1]) + b.get("r")) / T)
	var air = T
	var v = ((9.8 * T) - b.get("vy"))
	while (v > 0.7):
		v *= b.get("bounce")
		air += ((2 * v) / 9.8)
	var speed = (b.get("grip") * (sqrt(((air * air) + (1.0 * (2 * d) / b.get("grip")))) - air))
	b.vx = ((1.0 * dx / far) * speed)
	b.vz = ((1.0 * dz / far) * speed)
	return null
var WOOL_DT = (1.0 * 1 / 120)
func ballRest(ball = null) -> Variant:
	var b = _with({}, ball)
	var i = 0
	while ((i < 720) and (not b.get("still"))):
		ballStep(b, WOOL_DT)
		i += 1
	return [b.get("x"), b.get("z")]
func catPlay(cat = null, bx = null, bz = null, off = 0.25) -> Variant:
	if (cat.mode != "rest"):
		return false
	var name_ = ("toyB" if (cat.place == "toyA") else "toyA")
	var slot = (CAT_WAYS.size() - (5 if (name_ == "toyA") else 3))
	var best = null
	var bestD = 1e9
	var spot = null
	var i = 0
	while (i < 8):
		var a = (1.0 * (i * PI) / 4)
		var x = (bx + (cos(a) * off))
		var z = (bz + (sin(a) * off))
		if (not catClear(x, z, x, z)):
			i += 1
			continue
		for n in CAT_PLACES.keys():
			var p = CAT_PLACES[n]
			if ((p.get("visit") or p.get("tour")) or (p.get("at")[1] != 0)):
				continue
			var d = (sqrt(_sq((p.get("at")[0] - x)) + _sq((p.get("at")[2] - z))) + (0.6 * sqrt(_sq((p.get("at")[0] - cat.x)) + _sq((p.get("at")[2] - cat.z)))))
			if ((d < bestD) and catClear(p.get("at")[0], p.get("at")[2], x, z)):
				best = n
				bestD = d
				spot = [x, z]
		i += 1
	if (not best):
		return false
	CAT_PLACES[name_].at = [spot[0], 0, spot[1]]
	CAT_PLACES[name_].face = atan2((bz - spot[1]), (bx - spot[0]))
	CAT_WAYS[slot] = [name_, best, "walk"]
	CAT_WAYS[(slot + 1)] = ([name_, cat.place, "walk"] if (((cat.y == 0) and (cat.place != name_)) and catClear(cat.x, cat.z, spot[0], spot[1])) else [name_, best, "walk"])
	cat.hurry = true
	return catSend(cat, name_)
var CAT_TARGET = ["cat", 17, [0, (-9), 0, 0, (-9), 0]]
func newCat(place = "rug") -> Variant:
	var p = CAT_PLACES[place]
	return {"x": p.get("at")[0], "y": p.get("at")[1], "z": p.get("at")[2], "a": (2.2 if (p.get("face") == null) else p.get("face")), "sit": 0, "lie": 1, "phase": HALF, "head": 0, "air": 0, "gait": 0, "pitch": 0, "blink": 0, "hang": (1 if p.get("hang") else 0), "place": place, "pose": "lie", "mode": "rest", "wait": 9, "path": [], "leg": null, "t": 0, "blinkIn": 3, "purr": 0, "speed": 0, "talk": 0, "mouth": 0, "voice": "", "voiceIn": 70, "meow": 0, "still": 0, "youAt": null, "greet": false, "inWay": "", "asked": 0, "tries": 0, "wayRest": 0, "shy": 0, "hurry": false, "tour": false, "heeds": false, "crouch": 0, "gallop": 0, "bound": 0, "wag": 0, "paws": null, "game": null, "fast": false, "moved": true, "nod": 0, "tilt": 0, "stalk": 0, "wiggle": 0, "eat": 0, "high": 0, "nap": 0, "curl": 0, "asleep": false, "slept": 0, "bow": 0, "bowT": 0, "claw": 0, "clawT": 0, "clawed": false, "bout": null, "urge": 1, "peek": 0, "land": 0, "lean": 0, "hook": 0, "round": 1, "proud": 0.22, "rub": null, "rubbed": false, "wash": 0, "washIn": 45, "hold": 0, "caught": 0, "breath": 0, "happy": 0, "wide": 0.42, "slow": 0, "slowIn": 6, "earIn": 4, "earSide": false, "earR": 0, "earL": 0, "restT": 0, "glance": 0, "glanceTo": [0, 0], "mark": null, "feed": 0, "petted": 0, "petAmount": 0, "act": "", "actT": 0, "sees": null, "seesT": 0, "headAt": null, "called": false, "lapIn": 6, "lapDown": 0}
func catTurn(from = null, to = null, most = null) -> Variant:
	var d = (to - from)
	while (d > PI):
		d -= (2 * PI)
	while (d < (-PI)):
		d += (2 * PI)
	return (to if (abs(d) <= most) else (from + (sign(d) * most)))
func catEase(from = null, to = null, rate = null, dt = null) -> Variant:
	var v = (from + ((to - from) * min(1, (dt * rate))))
	return (to if (abs((to - v)) < 0.002) else v)
func catOff(to = null, from = null) -> Variant:
	var d = (to - from)
	while (d > PI):
		d -= (2 * PI)
	while (d < (-PI)):
		d += (2 * PI)
	return d
func smooth01(v = null) -> Variant:
	v = max(0, min(1, v))
	return ((v * v) * (3 - (2 * v)))
var WASH = 7.4
var CLAW = {"start": 0.30, "top": 0.392, "off": 0.030, "lift": 0.19, "edge": 0.415}
func clawBout(random = null) -> Variant:
	if random == null: random = _random
	var b = {"pulls": [], "stop": 0, "stopped": 0, "stretch": 0, "end": 0}
	var r = (func(a = null, z = null): return (a + ((z - a) * random.call())))
	var t = [CLAW.get("start")]
	var paw = [(0 if (random.call() < 0.5) else 1)]
	var f_0 = func(secs = null, down = null, gap = null):
		b.get("pulls").append({"paw": paw[0], "at": t[0], "secs": secs, "down": down, "top": (CLAW.get("top") - r.call(0, 0.022))})
		t[0] += ((0.62 * secs) + gap)
		paw[0] = (1 - paw[0])
	var pull = f_0
	var i = (2 if (random.call() < 0.5) else 3)
	while (i > 0):
		pull.call(r.call(0.48, 0.64), r.call(0.095, 0.115), r.call(0.08, 0.20))
		i -= 1
	var i_2 = (3 + floor((random.call() * 3)))
	while (i_2 > 0):
		pull.call(r.call(0.25, 0.32), r.call(0.075, 0.095), r.call(0.05, 0.11))
		i_2 -= 1
	t[0] += 0.32
	b.stop = t[0]
	clawHold(b, t[0])
	t[0] += r.call(1.2, 1.7)
	b.stopped = t[0]
	pull.call(r.call(0.70, 0.85), 0.125, 0.34)
	_i(b.get("pulls"), (b.get("pulls").size() - 1)).top = CLAW.get("edge")
	if (random.call() < 0.6):
		b.stretch = (t[0] + 0.1)
		t[0] += 1.45
	else:
		t[0] += 0.1
	b.end = t[0]
	return b
func clawHold(b = null, at = null) -> Variant:
	var i = 0
	while (i < 2):
		b.get("pulls").append({"paw": i, "at": at, "secs": 0.05, "down": 0, "top": CLAW.get("edge")})
		i += 1
	return null
func clawDrag(v = null) -> Variant:
	return (((0.05 * v) / 0.14) if (v < 0.14) else (0.05 + (0.95 * smooth01(((v - 0.14) / 0.86)))))
func clawSeen(cat = null) -> Variant:
	var b = cat.bout
	if ((((not b) or (not (cat.claw > 0.5))) or b.get("seen")) or cat.clawed):
		return false
	var now = cat.clawT
	var last = b.get("pulls").filter((func(p = null): return (_n(p.get("at")) <= now)))
	var next = ((1 - _i(last, (last.size() - 1)).get("paw")) if last.size() else 0)
	for p_2 in last:
		if ((p_2.get("at") + p_2.get("secs")) > now):
			p_2.down *= clawDrag((1.0 * (now - p_2.get("at")) / p_2.get("secs")))
			p_2.secs = (now - p_2.get("at"))
	b.pulls = last
	b.seen = now
	b.stop = (now + 0.24)
	b.stopped = (now + 1.15)
	b.stretch = 0
	if (not last.any((func(p_3 = null): return (p_3.get("down") == 0)))):
		clawHold(b, b.get("stop"))
	b.get("pulls").append({"paw": next, "at": b.get("stopped"), "secs": 0.95, "down": 0.125, "top": CLAW.get("edge")})
	b.end = (b.get("stopped") + 1.35)
	return true
func clawPaw(b = null, paw = null, t = null) -> Variant:
	var last = null
	var next = null
	for p in b.get("pulls"):
		if (p.get("paw") == paw):
			if (_n(p.get("at")) <= t):
				last = p
			else:
				if (not next):
					next = p
	var low = ((last.get("top") - last.get("down")) if last else (next.get("top") if next else CLAW.get("top")))
	if (last and (t < (last.get("at") + last.get("secs")))):
		var v_2 = (1.0 * (t - last.get("at")) / last.get("secs"))
		var w = clawDrag(v_2)
		return [(last.get("top") - (last.get("down") * w)), 0, (sin((PI * min(1, (v_2 * 1.15)))) if last.get("down") else 0)]
	var goal = ({"at": b.get("stretch"), "top": (CLAW.get("top") + 0.012)} if (b.get("stretch") and (t > (b.get("stretch") - CLAW.get("lift")))) else next)
	if ((not goal) or (not last)):
		return [(goal.get("top") if (goal and (not last)) else low), 0, 0]
	var free_ = max(0.02, min(CLAW.get("lift"), ((goal.get("at") - last.get("at")) - last.get("secs"))))
	var v = max(0, min(1, (1.0 * ((t - goal.get("at")) + free_) / free_)))
	return [(low + ((goal.get("top") - low) * smooth01(v))), (CLAW.get("off") * sin((PI * v))), 0]
func catChoose(cat = null, taken = null, random = null) -> Variant:
	if random == null: random = _random
	var names = CAT_PLACES.keys().filter((func(n = null): return ((not (taken and (CAT_PLACES[n].get("seat") == taken))) if ((((CAT_PLACES[n].get("rest") and (not CAT_PLACES[n].get("visit"))) and (not CAT_PLACES[n].get("lap"))) and (not CAT_PLACES[n].get("tour"))) and (n != cat.place)) else ((n != cat.place) if (((CAT_PLACES[n].get("rest") and (not CAT_PLACES[n].get("visit"))) and (not CAT_PLACES[n].get("lap"))) and (not CAT_PLACES[n].get("tour"))) else ((not CAT_PLACES[n].get("tour")) if ((CAT_PLACES[n].get("rest") and (not CAT_PLACES[n].get("visit"))) and (not CAT_PLACES[n].get("lap"))) else ((not CAT_PLACES[n].get("lap")) if (CAT_PLACES[n].get("rest") and (not CAT_PLACES[n].get("visit"))) else ((not CAT_PLACES[n].get("visit")) if CAT_PLACES[n].get("rest") else CAT_PLACES[n].get("rest"))))))))
	var weights = names.map((func(n_2 = null): return (1.6 if CAT_PLACES[n_2].get("high") else 1.0)))
	var r = (random.call() * weights.reduce((func(a = null, b = null): return (a + b)), 0))
	var i = 0
	while (i < names.size()):
		r -= weights[i]
		if (r <= 0):
			return names[i]
		i += 1
	return _i(names, (names.size() - 1))
var CAT_DOES = {"nap": true, "wash": true, "stretch": true, "rub": true}
func catStep(cat = null, dt = null, you = null, taken = null, random = null) -> Variant:
	if random == null: random = _random
	var was = [cat.x, cat.y, cat.z, cat.a, cat.sit, cat.lie, cat.phase, cat.head, cat.air, cat.gait, cat.pitch, cat.blink, cat.hang, cat.mouth, cat.nod, cat.tilt, cat.stalk, cat.eat, cat.nap, cat.bow, cat.land, cat.wash, cat.lean, cat.proud, cat.petAmount, cat.claw, cat.clawT]
	var seated = ((taken == "desk") and ((you.get("sit") if you.get("sit") else 0) > 0.25))
	if ((CAT_PLACES[cat.place].get("lap") and (cat.mode == "rest")) and (not seated)):
		var o = CAT_PLACES.get("office").get("at")
		cat.place = "office"
		cat.lapDown = (cat.y - o[1])
		cat.x = o[0]
		cat.z = o[2]
		cat.purr = 0
		cat.wait = max(cat.wait, 8)
	else:
		if (((((cat.place == "office") and (cat.mode == "rest")) and seated) and (not cat.bout)) and (not (cat.claw > 0.01))):
			var o_2 = CAT_PLACES.get("lap").get("at")
			cat.place = "lap"
			cat.x = o_2[0]
			cat.y = o_2[1]
			cat.z = o_2[2]
			cat.restT = 3
	if (cat.lapDown > 0):
		cat.lapDown = (max(0, (cat.lapDown - (dt * 0.5))) if ((cat.place == "office") and (cat.mode == "rest")) else 0)
		if ((cat.place == "office") and (cat.mode == "rest")):
			cat.y = (CAT_PLACES.get("office").get("at")[1] + (1.0 * (cat.lapDown * cat.lapDown) / (LAP_TOP - CAT_PLACES.get("office").get("at")[1])))
	var here = CAT_PLACES[cat.place]
	var mark = cat.mark
	var dish = ((cat.mode == "rest") if ((here.get("dish") and (not cat.tour)) and (not cat.called)) else ((not cat.called) if (here.get("dish") and (not cat.tour)) else ((not cat.tour) if here.get("dish") else here.get("dish"))))
	var sitTo = 0
	var lieTo = 0
	var gaitTo = 0
	var stalkTo = 0
	var eatTo = 0
	var napTo = 0
	var bowTo = 0
	var clawTo = 0
	var peekTo = 0.35
	var landRate = 6
	var leanTo = 0
	var hookTo = 0
	var look_ = null
	cat.t += dt
	if (cat.wayRest > 0):
		cat.wayRest -= dt
	if (cat.shy > 0):
		cat.shy -= dt
	if (cat.youAt and (sqrt(_sq((you.get("x") - cat.youAt[0])) + _sq((you.get("z") - cat.youAt[1]))) < 0.02)):
		cat.still += dt
	else:
		cat.still = 0
		cat.youAt = [you.get("x"), you.get("z")]
	if (cat.get("warm") and (cat.mode != "rise")):
		cat.warm = false
	var talking = (cat.talk > 0)
	var dx = (you.get("x") - cat.x)
	var dz = (you.get("z") - cat.z)
	var apart = sqrt(_sq(dx) + _sq(dz))
	var pace = sqrt(_sq((you.get("vx") if you.get("vx") else 0)) + _sq((you.get("vz") if you.get("vz") else 0)))
	var eyes = [you.get("x"), (((EYE + (you.get("y") if you.get("y") else 0)) - (you.get("sit") if you.get("sit") else 0)) - (you.get("low") if you.get("low") else 0)), you.get("z")]
	var busy = (((((((talking if talking else cat.tour) if (talking or cat.tour) else cat.called) if ((talking or cat.tour) or cat.called) else (true if mark else false)) if (((talking or cat.tour) or cat.called) or (not (not mark))) else cat.feed) if ((((talking or cat.tour) or cat.called) or (not (not mark))) or cat.feed) else (cat.purr > 0)) if (((((talking or cat.tour) or cat.called) or (not (not mark))) or cat.feed) or (cat.purr > 0)) else (cat.crouch > 0)) if ((((((talking or cat.tour) or cat.called) or (not (not mark))) or cat.feed) or (cat.purr > 0)) or (cat.crouch > 0)) else cat.act)
	var lapOpen = ((not cat.feed) if ((((seated and (not cat.tour)) and (not talking)) and (not cat.called)) and (not mark)) else ((not mark) if (((seated and (not cat.tour)) and (not talking)) and (not cat.called)) else ((not cat.called) if ((seated and (not cat.tour)) and (not talking)) else ((not talking) if (seated and (not cat.tour)) else ((not cat.tour) if seated else seated)))))
	var headed = (_i(cat.path, (cat.path.size() - 1))[0] if cat.path.size() else (cat.leg.get("to") if cat.leg else cat.place))
	if (not lapOpen):
		cat.lapIn = 6
	else:
		if (((headed != "lap") and (cat.mode != "play")) and (not ((cat.mode == "rest") and ((((dish or (cat.wash > 0)) or (cat.crouch > 0)) or (cat.purr > 0)) or cat.act)))):
			cat.lapIn -= (dt * (0.3 if cat.asleep else 1))
	if (((lapOpen and (cat.lapIn <= 0)) and (headed != "lap")) and ((cat.mode == "go") or (cat.mode == "rise"))):
		cat.lapAsk = ((cat.get("lapAsk") if cat.get("lapAsk") else 0) - dt)
		if (_n(cat.get("lapAsk")) <= 0):
			cat.lapAsk = 0.7
			catRedirect(cat, "lap", you)
	if talking:
		cat.talk -= dt
		if (cat.mode == "rise"):
			cat.mode = "rest"
		if ((cat.mode == "go") and (not cat.leg)):
			cat.path = []
	if (cat.mode != "rest"):
		cat.restT = 0
	if (cat.mode == "rest"):
		cat.restT += dt
		if talking:
			cat.pose = "sit"
			cat.purr = 0
			cat.wait = max(cat.wait, (cat.talk + 2))
			taken = ""
		if cat.tour:
			cat.pose = ("stand" if (mark and (not talking)) else "sit")
			cat.wait = max(cat.wait, 6)
			if ((not taken) or (here.get("seat") != taken)):
				taken = ""
		if ((((cat.pose == "stand") and (not cat.tour)) and (not here.get("dish"))) and (not cat.feed)):
			cat.pose = (here.get("rest")[0] if here.get("rest") else "sit")
		if (((here.get("lap") and seated) and (not talking)) and (not cat.tour)):
			cat.pose = ("sit" if ((cat.restT < 2.6) or (_n(cat.get("lapSaid")) > 0)) else "lie")
			cat.purr = max(cat.purr, 1.2)
			cat.lapSaid = max(0, ((cat.get("lapSaid") if cat.get("lapSaid") else 0) - dt))
		else:
			if (here.get("lap") and talking):
				cat.lapSaid = 1.2
		sitTo = (1 if (cat.pose == "sit") else 0)
		lieTo = (1 if (cat.pose == "lie") else 0)
		if cat.feed:
			eatTo = 1
			lieTo = 0
			sitTo = lieTo
			cat.high = 0
		else:
			if dish:
				var r = fmod(cat.restT, 8)
				lieTo = 0
				sitTo = lieTo
				cat.high = 1
				if (((cat.restT < 24) and (r > 0.6)) and (r < 6.6)):
					eatTo = 1
				else:
					if (cat.restT >= 24):
						cat.wait = min(cat.wait, 0.4)
						cat.washIn = min(cat.washIn, 1.5)
		if ((cat.tour and (not cat.get("warm"))) and (cat.bowT > 0)):
			cat.bowT -= dt
			cat.a = catTurn(cat.a, atan2((you.get("z") - cat.z), (you.get("x") - cat.x)), (dt * 5))
			bowTo = (1 if ((cat.bowT < 1.65) and (cat.bowT > 0.45)) else 0)
			lieTo = 0
			sitTo = lieTo
		if (cat.crouch > 0):
			cat.crouch -= dt
			stalkTo = 1
			lieTo = 0
			sitTo = lieTo
		cat.wait -= dt
		var near = (0.5 if talking else apart)
		var sees = (cat.sees if (cat.seesT > 0) else null)
		if sees:
			cat.seesT -= dt
			cat.a = catTurn(cat.a, atan2((sees[2] - cat.z), (sees[0] - cat.x)), (dt * 4))
		else:
			if talking:
				var to = (atan2(dz, dx) - cat.a)
				while (to > PI):
					to -= (2 * PI)
				while (to < (-PI)):
					to += (2 * PI)
				if (abs(to) > 0.75):
					cat.a += (sign(to) * min((abs(to) - 0.75), (dt * 1.6)))
		if (cat.act == "away"):
			look_ = {"yaw": ((-0.95) if (catOff(atan2(dz, dx), cat.a) > 0) else 0.95), "nod": (-0.05)}
		else:
			if (cat.act == "duck"):
				look_ = {"yaw": ((-0.35) if (catOff(atan2(dz, dx), cat.a) > 0) else 0.35), "nod": (-0.55)}
			else:
				if (cat.act == "push"):
					look_ = {"at": [eyes[0], (eyes[1] - 0.25), eyes[2]]}
				else:
					if ((cat.act == "pocket") and (cat.actT > 0.6)):
						look_ = {"at": [(you.get("x") + (0.15 * cos((you.get("yaw") if you.get("yaw") else 0)))), 0.85, (you.get("z") - (0.15 * sin((you.get("yaw") if you.get("yaw") else 0))))]}
					else:
						if sees:
							look_ = {"at": sees}
						else:
							if mark:
								look_ = {"at": mark}
							else:
								if (cat.heeds or ((near < 2.6) and (busy or (cat.glance <= 0)))):
									look_ = {"at": eyes}
								else:
									if (cat.glance > 0):
										look_ = {"yaw": cat.glanceTo[0], "nod": cat.glanceTo[1]}
									else:
										look_ = {"yaw": (here.get("look") if here.get("look") else 0), "nod": ((-0.10) if here.get("look") else 0)}
		cat.glance -= dt
		if ((cat.glance < (-(5 if (near < 2.6) else 3.5))) and (not busy)):
			if (random.call() < 0.7):
				cat.glance = (0.9 + (random.call() * 2.2))
				cat.glanceTo = [max((-1.25), min(1.25, (((here.get("look") if here.get("look") else 0) * 0.5) + ((random.call() - 0.5) * 2.2)))), ((-0.25) + (random.call() * 0.5))]
			else:
				cat.glance = 0
		if (cat.purr > 0):
			cat.purr -= dt
			cat.wait = max(cat.wait, 4)
		var stirs = ((busy if busy else ((apart < 1.3) and (pace > 0.9))) if (busy or ((apart < 1.3) and (pace > 0.9))) else ((here.get("seat") == taken) if taken else taken))
		if (((((CAT_DOES.get("nap") and (cat.pose == "lie")) and (cat.lie > 0.97)) and (not stirs)) and (cat.restT > 22)) and ((cat.asleep or (apart > 1.3)) or (cat.still > 8))):
			if ((cat.nap == 0) and (not cat.asleep)):
				cat.asleep = true
				cat.curl = (0 if ((here.get("hang") or (cat.place == "sill")) or (random.call() < 0.3)) else 1)
				cat.wait = max(cat.wait, (45 + (random.call() * 80)))
			napTo = 1
			cat.slept += dt
			cat.voiceIn = max(cat.voiceIn, 12)
		else:
			if cat.asleep:
				cat.asleep = false
				cat.restT = min(cat.restT, 4)
		if (cat.wash > 0):
			if (((cat.pose != "sit") or (cat.crouch > 0)) or cat.feed):
				cat.wash = max(cat.wash, (WASH - 0.35))
			var seen = (busy if busy else ((apart < 1.4) and (pace > 0.5)))
			if ((seen and (not cat.hold)) and (cat.wash < (WASH - 0.6))):
				cat.hold = (0.5 if (talking or cat.called) else 1.5)
			if (cat.hold > 0):
				cat.hold -= dt
				if (cat.hold <= 0):
					cat.hold = 0
					cat.wash = ((WASH - ((0.5 * cat.wash) / 0.45)) if (cat.wash < 0.45) else (WASH - 0.5))
			else:
				cat.wash += dt
			if (cat.wash >= WASH):
				cat.wash = 0
				cat.hold = 0
				cat.washIn = (60 + (random.call() * 110))
			else:
				cat.wait = max(cat.wait, ((WASH - cat.wash) + 2))
		else:
			if ((((CAT_DOES.get("wash") and (cat.pose == "sit")) and (cat.sit > 0.97)) and (not busy)) and (not ((apart < 1.4) and (pace > 0.5)))):
				cat.washIn -= dt
				if (cat.washIn <= 0):
					cat.wash = 0.001
		if (((((((not busy) and (near < 1.7)) and (cat.still > 2.2)) and (cat.restT > 1.4)) and (cat.nap == 0)) and (cat.wash == 0)) and (cat.glance <= 0)):
			cat.slowIn -= dt
			if (cat.slowIn <= 0):
				cat.slow = 1.6
				cat.slowIn = (8 + (random.call() * 7))
				cat.glance = 0
		if ((lapOpen and (cat.lapIn <= 0)) and (not here.get("lap"))):
			cat.wait = min(cat.wait, 0)
		if cat.called:
			cat.wait = max(cat.wait, 3)
			taken = ""
		if (taken and (here.get("seat") == taken)):
			cat.wait = 0
			cat.hurry = true
		else:
			if ((((((not here.get("high")) and (near < (0.7 if (pace > 1) else 0.3))) and (cat.purr <= 0)) and (not cat.called)) and (cat.place != "you")) and (not cat.tour)):
				cat.wait = min(cat.wait, 0.15)
				cat.hurry = true
		if (cat.wait <= 0):
			var to_2 = null
			cat.tries = 0
			if (cat.shy > 0):
				pass
			else:
				if ((lapOpen and (cat.lapIn <= 0)) and (not here.get("lap"))):
					var way = catPath(cat.place, "lap", you)
					if (way.size() and (not _marked(way))):
						to_2 = "lap"
					else:
						cat.lapIn = 4
			if (to_2 or (cat.shy > 0)):
				pass
			else:
				if (random.call() < 0.36):
					if (taken == "chair"):
						to_2 = "back"
					else:
						if (taken == "desk"):
							to_2 = "desk"
						else:
							if (taken == "easel"):
								to_2 = "easel0"
							else:
								if ((((not taken) and (cat.still > 5)) and (cat.place != "you")) and catVisit(cat, you)):
									to_2 = "you"
					if (to_2 == cat.place):
						to_2 = null
			if ((((((not to_2) and (not (cat.shy > 0))) and (taken != "desk")) and (cat.place != "office")) and ((cat.urge > 0) or (cat.slept > 12))) and (random.call() < 0.55)):
				to_2 = "office"
			cat.path = (catAway(cat, taken, you, random) if (cat.shy > 0) else catFinds(cat, (to_2 if to_2 else catChoose(cat, taken, random)), you))
			if (_marked(cat.path) and (to_2 == "back")):
				to_2 = (null if (cat.place == "chair0") else "chair0")
				cat.path = (catPath(cat.place, to_2, you) if to_2 else [])
			if _marked(cat.path):
				cat.path = []
			cat.greet = (((not (not to_2)) and (to_2 != "office")) and (cat.path.size() > 0))
			if cat.path.size():
				cat.mode = "rise"
				cat.bowT = (1.7 if ((CAT_DOES.get("stretch") and (not cat.hurry)) and (cat.slept > 12)) else 0)
				if (cat.slept > 12):
					cat.urge = 1
				cat.slept = 0
			else:
				cat.wait = (5 if (cat.shy > 0) else 3)
		if ((cat.heeds and (cat.mode == "rest")) and (abs(catOff(atan2(dz, dx), cat.a)) > 0.35)):
			cat.mode = "rise"
			cat.path = []
			cat.bowT = 0
	else:
		if (cat.mode == "rise"):
			if (((cat.tour or cat.hurry) or cat.fast) and (not cat.get("warm"))):
				cat.bowT = 0
			if (cat.wash > 0):
				cat.wash = (max(cat.wash, (WASH - 0.35)) + dt)
				cat.hold = 0
				if (cat.wash >= WASH):
					cat.wash = 0
			if ((((cat.sit + cat.lie) + cat.nap) < (0.12 if cat.get("warm") else (0.5 if cat.hurry else (0.3 if cat.tour else 0.04)))) and (cat.wash == 0)):
				if (cat.bowT > 0):
					cat.bowT -= dt
					bowTo = (1 if (cat.bowT > 0.45) else 0)
					look_ = {"yaw": 0, "nod": 0.12}
				if ((cat.bowT <= 0) and (cat.bow < 0.25)):
					cat.mode = "go"
					cat.leg = null
					cat.warm = false
		else:
			if (cat.mode == "rub"):
				var r_2 = cat.rub
				var d = catRound(r_2, (r_2.get("s") + 0.01))
				var c = catRound(r_2, r_2.get("s"))
				var left = (r_2.get("long") - r_2.get("s"))
				var wanted = (((cat.tour if cat.tour else cat.called) if (cat.tour or cat.called) else talking) if ((cat.tour or cat.called) or talking) else mark)
				if (cat.still < 0.05):
					cat.rub = null
					cat.mode = "go"
					cat.place = "here"
					CAT_PLACES.get("here").at = [cat.x, 0, cat.z]
					cat.leg = null
					cat.path = []
				else:
					cat.speed += ((((1.0 if wanted else 0.46) * min(1, (0.25 + (left * 3)))) - cat.speed) * min(1, (dt * 4)))
					r_2.s = min(r_2.get("long"), (r_2.get("s") + (cat.speed * dt)))
					cat.x = c[0]
					cat.z = c[1]
					cat.a = catTurn(cat.a, atan2((d[1] - c[1]), (d[0] - c[0])), (dt * 4.5))
					gaitTo = 0.9
					catGoes(cat, (cat.speed * dt))
					hookTo = 1
					var close = min(1, (min((r_2.get("s") - 0.15), (left - 0.15)) * 5))
					leanTo = ((0.26 * r_2.get("side")) * max(0, close))
					look_ = {"yaw": ((0.5 * r_2.get("side")) * max(0, close)), "nod": 0.25}
					if (left < 0.004):
						cat.rub = null
						cat.mode = "go"
						cat.leg = null
						cat.path = []
			else:
				if (cat.mode == "play"):
					var g = catGame(cat, dt, you, random)
					sitTo = (g.get("sit") if g.get("sit") else 0)
					lieTo = (g.get("lie") if g.get("lie") else 0)
					stalkTo = (g.get("stalk") if g.get("stalk") else 0)
					gaitTo = (g.get("gait") if g.get("gait") else 0)
					look_ = (g.get("look") if g.get("look") else null)
				else:
					if (cat.mode == "go"):
						var end = (_i(cat.path, (cat.path.size() - 1))[0] if cat.path.size() else (cat.leg.get("to") if cat.leg else cat.place))
						if (taken and (CAT_PLACES[end].get("seat") == taken)):
							cat.path = []
							if ((cat.leg and (CAT_PLACES[cat.leg.get("to")].get("seat") == taken)) and (cat.leg.get("t") == 0)):
								cat.leg = null
						if (CAT_PLACES[end].get("lap") and (not seated)):
							cat.path = []
							if ((cat.leg and CAT_PLACES[cat.leg.get("to")].get("lap")) and (cat.leg.get("t") == 0)):
								cat.leg = null
						var off = (func(to_3 = null): return catOff(to_3, cat.a))
						var held = false
						if ((((((not cat.leg) and cat.path.size()) and (cat.path[0][0] != "you")) and (not CAT_PLACES[cat.path[0][0]].get("lap"))) and (not here.get("lap"))) and catThrough([cat.x, cat.y, cat.z], CAT_PLACES[cat.path[0][0]].get("at"), you, catNear(cat.place, cat.path[0][0]))):
							var passing = ((cat.still < 0.25) and ((cat.get("heldFor") if cat.get("heldFor") else 0) < 0.9))
							var tired = (((not cat.tour) if (not cat.tour) else cat.get("free")) if (cat.tries >= ROUNDS) else (cat.tries >= ROUNDS))
							var again = (((not passing) and (not tired)) and (((not cat.get("lookedAt")) or (sqrt(_sq((you.get("x") - cat.get("lookedAt")[0])) + _sq((you.get("z") - cat.get("lookedAt")[1]))) > 0.05)) or ((cat.get("heldFor") - cat.get("lookedAt")[2]) > 0.5)))
							var round_ = (catRounds(cat, cat.place, cat.path, you) if again else null)
							if again:
								cat.lookedAt = [you.get("x"), you.get("z"), (cat.get("heldFor") if cat.get("heldFor") else 0)]
							if round_:
								cat.path = round_
								cat.tries += 1
								catSays(cat, "round")
							else:
								if ((not passing) and (not tired)):
									catSays(cat, "barred")
								held = true
								look_ = {"at": eyes}
								cat.barred = true
								cat.speed = 0
								cat.heldFor = ((cat.get("heldFor") if cat.get("heldFor") else 0) + dt)
								if ((_n(cat.get("heldFor")) > (cat.asked if cat.asked else (0.4 if (tired and (not passing)) else 1.0))) and ((not cat.tour) or cat.get("free"))):
									catGivesUp(cat)
									held = false
						if (not held):
							cat.heldFor = 0
							cat.lookedAt = null
							if ((cat.leg or cat.path.size()) and (not (cat.leg and (_n(cat.leg.get("stuck")) > 0)))):
								cat.barred = false
								cat.asked = 0
						if ((not cat.leg) and (not held)):
							var next = _shift(cat.path)
							if (not next):
								var p_2 = CAT_PLACES[cat.place]
								var before = ((p_2.get("claws") != null) and (cos(off.call(p_2.get("claws"))) > 0.1))
								if (before and (not cat.path.size())):
									sitTo = 1
								if ((((((((CAT_DOES.get("rub") and cat.greet) and (cat.place == "you")) and (not cat.tour)) and (not talking)) and (cat.still > 1)) and (not (_n(you.get("sit")) > 0.1))) and (not (_n(you.get("y")) > 0))) and (not cat.rubbed)):
									cat.rubbed = true
									cat.rub = catRoundYou(cat, you)
									if cat.rub:
										cat.mode = "rub"
										cat.speed *= 0.5
								else:
									if (((((((p_2.get("claws") != null) and (not cat.clawed)) and ((not talking) or cat.bout)) and (not cat.tour)) and (not cat.called)) and (not mark)) and (taken != p_2.get("seat"))):
										if (not cat.bout):
											if ((cat.urge > 0) or (random.call() < 0.35)):
												cat.bout = clawBout(random)
											else:
												cat.clawed = true
											cat.urge = 0
										else:
											if ((cat.claw == 0) and (abs(off.call(p_2.get("claws"))) > 0.04)):
												if ((not before) or (cat.sit > 0.85)):
													cat.a = catTurn(cat.a, p_2.get("claws"), (dt * 3.0))
												gaitTo = 0.5
												cat.phase += (dt * 8)
												cat.speed = 0
											else:
												var b = cat.bout
												cat.speed = 0
												clawTo = 1
												cat.clawT += dt
												var at = cat.clawT
												var up = ((at > (b.get("stop") - 0.15)) and (at < (b.get("stopped") + 0.9)))
												var eyesOn = ((b.get("seen") if b.get("seen") else (at < (b.get("stopped") + 0.45))) if (at > (b.get("stop") - 0.05)) else (at > (b.get("stop") - 0.05)))
												peekTo = (1 if up else 0.35)
												look_ = ({"at": eyes} if eyesOn else ({"yaw": 0, "nod": 0.62} if (b.get("stretch") and (at > _n(b.get("stretch")))) else {"yaw": (0.16 * sin((cat.t * 1.1))), "nod": 0.34}))
												if ((((not b.get("seen")) and (at > 0.8)) and (apart < 1.35)) and (pace > 0.35)):
													clawSeen(cat)
												if (at >= _n(b.get("end"))):
													cat.clawed = true
													cat.leaves = (not b.get("stretch"))
									else:
										if (cat.claw > 0.05):
											cat.speed = 0
										else:
											if ((cat.heeds or ((cat.place == "you") and (not cat.tour))) and (abs(off.call(atan2(dz, dx))) > 0.10)):
												cat.a = catTurn(cat.a, atan2(dz, dx), (dt * 3.4))
												gaitTo = 0.5
												cat.phase += (dt * 7)
												cat.speed = 0
											else:
												if ((((p_2.get("face") != null) and (not talking)) and (((not cat.tour) or (cat.place == "toyA")) or (cat.place == "toyB"))) and (abs(off.call(p_2.get("face"))) > 0.04)):
													cat.a = catTurn(cat.a, p_2.get("face"), (dt * (5.5 if mark else 3.0)))
													gaitTo = 0.5
													cat.phase += (dt * 8)
													cat.speed = 0
													if mark:
														look_ = {"at": mark}
												else:
													cat.mode = "rest"
													cat.speed = 0
													cat.hurry = false
													cat.rubbed = false
													cat.restT = 0
													cat.slowIn = min(cat.slowIn, 1.2)
													if cat.greet:
														cat.greet = false
														if (random.call() < 0.6):
															cat.voice = ("trill" if (random.call() < 0.5) else "meow")
															if (cat.voice == "meow"):
																cat.meow = 0.8
														cat.voiceIn = max(cat.voiceIn, 40)
													cat.pose = (p_2.get("rest")[floor((random.call() * p_2.get("rest").size()))] if ((p_2.get("rest") and (not talking)) and (not cat.tour)) else ("stand" if (cat.tour and mark) else "sit"))
													cat.wait = ((35 if p_2.get("high") else 18) + (random.call() * (70 if p_2.get("high") else 30)))
													if cat.get("leaves"):
														cat.leaves = false
														cat.pose = "sit"
														cat.wait = 0.5
							else:
								var to_4 = CAT_PLACES[next[0]].get("at")
								var fall_ = (next[1] == "fall")
								cat.clawT = 0
								cat.clawed = false
								cat.bout = null
								cat.leaves = false
								cat.leg = {"to": next[0], "how": ("jump" if fall_ else next[1]), "from": [cat.x, cat.y, cat.z], "at": to_4, "t": 0, "turned": fall_, "quick": fall_, "heavy": ((true if CAT_PLACES[cat.place].get("top") else false) if fall_ else fall_), "far": sqrt(_sq((to_4[0] - cat.x)) + _sq((to_4[2] - cat.z))), "rise": (to_4[1] - cat.y), "over": max((CAT_PLACES[next[0]].get("over") if CAT_PLACES[next[0]].get("over") else 0), (CAT_PLACES[cat.place].get("over") if CAT_PLACES[cat.place].get("over") else 0))}
						if cat.leg:
							var g_2 = cat.leg
							var want = atan2((g_2.get("at")[2] - cat.z), (g_2.get("at")[0] - cat.x))
							var err = off.call(want)
							if (g_2.get("how") == "walk"):
								var left_2 = sqrt(_sq((g_2.get("at")[0] - cat.x)) + _sq((g_2.get("at")[2] - cat.z)))
								var runs = ((((not (not cat.get("dunks"))) and (not (not DUNKS[cat.get("dunks")].get("dives")))) and (cat.path.size() > 0)) and (cat.path[0][1] == "jump"))
								var last = ((cat.path.size() == 0) or ((cat.path[0][1] != "walk") and (not cat.fast)))
								cat.a = catTurn(cat.a, want, ((dt * (1.5 + (1.3 * min(1, abs(err))))) * (1.7 if mark else (3 if runs else 1))))
								var facing = max(0.10, (1 - (abs(err) / 1.1)))
								var paceTo = ((((0.38 if (cat.y > 1) else 0.58) * (2.4 if cat.fast else (2.2 if cat.tour else 1))) * facing) * (min(1, (0.25 + (left_2 * 3.2))) if last else 1))
								var ux = (you.get("x") - cat.x)
								var uz = (you.get("z") - cat.z)
								var ud = sqrt(_sq(ux) + _sq(uz))
								var turned = false
								if mark:
									look_ = {"at": mark}
								else:
									if (cat.greet and (ud < 2.2)):
										look_ = {"at": eyes}
								if ((((((cat.y < 0.02) and (g_2.get("to") != "you")) and (ud < 0.6)) and (ud > 1e-4)) and ((((ux * cos(cat.a)) + (uz * sin(cat.a))) / ud) > 0.3)) and catThrough([cat.x, 0, cat.z], g_2.get("at"), you, catNear(cat.place, g_2.get("to")))):
									paceTo = 0
									cat.speed *= max(0, (1 - (dt * 14)))
									look_ = {"at": eyes}
									g_2.held = ((g_2.get("held") if g_2.get("held") else 0) + dt)
									g_2.stuck = ((g_2.get("stuck") if g_2.get("stuck") else 0) + dt)
									var passing_2 = ((cat.still < 0.25) and (_n(g_2.get("stuck")) < 0.9))
									var tired_2 = (((not cat.tour) if (not cat.tour) else cat.get("free")) if (cat.tries >= ROUNDS) else (cat.tries >= ROUNDS))
									if ((not passing_2) and (_n(g_2.get("held")) > (0.4 if g_2.get("looked") else 0.15))):
										g_2.held = 0
										g_2.looked = true
										CAT_PLACES.get("here").at = [cat.x, 0, cat.z]
										var round__2 = (null if tired_2 else catRounds(cat, "here", ([[g_2.get("to"), "walk"]] + cat.path), you))
										if round__2:
											cat.place = "here"
											cat.leg = null
											cat.path = round__2
											turned = true
											cat.tries += 1
											catSays(cat, "round")
										else:
											if ((_n(g_2.get("stuck")) > (cat.asked if cat.asked else (0.4 if tired_2 else 1.0))) and ((not cat.tour) or cat.get("free"))):
												cat.place = "here"
												catGivesUp(cat)
												turned = true
											else:
												if (not tired_2):
													catSays(cat, "barred")
												cat.barred = true
								else:
									g_2.stuck = 0
								if (runs and (paceTo > 0)):
									paceTo = (2.6 * facing)
								cat.speed += ((paceTo - cat.speed) * min(1, (dt * (6 if mark else (5 if runs else 3.5)))))
								var go = min(left_2, (cat.speed * dt))
								var near_2 = min(1, (left_2 / 0.18))
								var dx_2 = ((cos(cat.a) * near_2) + (((1.0 * (g_2.get("at")[0] - cat.x) / left_2) if (left_2 > 1e-5) else 0) * (1 - near_2)))
								var dz_2 = ((sin(cat.a) * near_2) + (((1.0 * (g_2.get("at")[2] - cat.z) / left_2) if (left_2 > 1e-5) else 0) * (1 - near_2)))
								var dl = (sqrt(_sq(dx_2) + _sq(dz_2)) if sqrt(_sq(dx_2) + _sq(dz_2)) else 1)
								cat.x += ((1.0 * dx_2 / dl) * go)
								cat.z += ((1.0 * dz_2 / dl) * go)
								catGoes(cat, go)
								gaitTo = min(1, (0.35 + (cat.speed / 0.4)))
								if (runs or (cat.get("dunks") and cat.gallop)):
									cat.gallop = (smooth01(((cat.speed - 0.7) / 0.7)) if runs else 0)
									cat.bound = fmod(((cat.bound if cat.bound else 0) + (((go * 2) * PI) / 0.72)), (2 * PI))
									cat.y = ((0.030 * cat.gallop) * max(0, sin(cat.bound)))
								if ((not turned) and ((left_2 - go) < (0.005 if last else 0.08))):
									if last:
										cat.x = g_2.get("at")[0]
										cat.z = g_2.get("at")[2]
									cat.place = g_2.get("to")
									cat.leg = null
							else:
								if ((((not g_2.get("turned")) and cat.get("dunks")) and DUNKS[cat.get("dunks")].get("dives")) and CAT_PLACES[g_2.get("to")].get("top")):
									g_2.turned = true
								else:
									if (not g_2.get("turned")):
										cat.a = catTurn(cat.a, want, (dt * (14 if cat.gallop else (6.5 if cat.fast else (4.5 if cat.hurry else (1.4 + (1.5 * min(1, abs(err)))))))))
										gaitTo = 0.5
										cat.phase += (dt * 8)
										cat.speed = 0
										look_ = {"at": g_2.get("at")}
										if (abs(off.call(want)) < 0.03):
											g_2.turned = true
									else:
										if (cat.get("dunks") and CAT_PLACES[g_2.get("to")].get("top")):
											if DUNKS[cat.get("dunks")].get("dives"):
												diveStep(cat, g_2, dt)
												look_ = null
											else:
												if (not g_2.get("slam")):
													g_2.slam = slamPlan(cat, g_2)
												var s = g_2.get("slam")
												g_2.t += dt
												look_ = {"at": [RIM.get("x"), (RIM.get("y") + 0.08), RIM.get("z")]}
												if (_n(s.get("hung")) >= 0):
													s.hung += dt
													look_ = null
													var p_3 = slamAt(s, s.get("hung"))
													cat.x = p_3[0]
													cat.y = p_3[1]
													cat.z = p_3[2]
													cat.pitch = p_3[3]
													cat.a = s.get("a")
													cat.air = 1
													cat.sit = 0
													slamPaws(cat, s, 1)
													if (_n(s.get("hung")) >= _n(s.get("hold"))):
														cat.leg = null
														cat.dunks = null
												else:
													if (_n(g_2.get("t")) < SLAM_CROUCH):
														cat.sit = catEase(cat.sit, 0.5, 11, dt)
														cat.land = ((0.9 * smooth01((g_2.get("t") / 0.14))) / (1 - min(0.5, (dt * 7))))
														cat.a = catTurn(cat.a, s.get("a"), (dt * 4))
													else:
														var t = min(s.get("T"), (g_2.get("t") - SLAM_CROUCH))
														var u = (1.0 * t / s.get("T"))
														var vy = (s.get("v0") - (LEAP_G * t))
														g_2.u = u
														cat.x = (g_2.get("from")[0] + ((s.get("at")[0] - g_2.get("from")[0]) * u))
														cat.z = (g_2.get("from")[2] + ((s.get("at")[2] - g_2.get("from")[2]) * u))
														cat.y = ((g_2.get("from")[1] + (s.get("v0") * t)) - (((0.5 * LEAP_G) * t) * t))
														if cat.get("leapSpin"):
															cat.a = (s.get("a") + ((2 * PI) * smooth01((1.0 * (u - LEAP_TURN[0]) / (LEAP_TURN[1] - LEAP_TURN[0])))))
														else:
															cat.a = catTurn(cat.a, s.get("a"), (dt * 4))
														var near_3 = smooth01(((u - 0.60) / 0.30))
														var along = max((-1.0), min(1.2, (atan2(vy, (1.0 * s.get("far") / s.get("T"))) * 0.85)))
														cat.pitch = catEase(cat.pitch, (along + ((s.get("at")[3] - along) * near_3)), (16 + (14 * near_3)), dt)
														cat.air = smooth01((t / 0.09))
														cat.sit = catEase(cat.sit, 0, 16, dt)
														slamPaws(cat, s, smooth01((1.0 * (u - (0.84 if cat.get("leapSpin") else 0.62)) / (0.16 if cat.get("leapSpin") else 0.32))))
														if (u >= 1):
															cat.x = s.get("at")[0]
															cat.y = s.get("at")[1]
															cat.z = s.get("at")[2]
															cat.pitch = s.get("at")[3]
															cat.a = s.get("a")
															cat.leapSpin = 0
															cat.place = g_2.get("to")
															s.hung = 0
															slamPaws(cat, s, 1)
										else:
											if cat.gallop:
												cat.gallop = 0
												g_2.get("from")[1] = 0
												g_2.dash = true
											var crouch = (0 if g_2.get("quick") else (0.04 if g_2.get("dash") else (0.10 if cat.fast else (0.14 if cat.hurry else 0.36))))
											var time = (sqrt((1.0 * (2 * abs(g_2.get("rise"))) / LEAP_G)) if g_2.get("heavy") else ((0.34 + (0.13 * abs(g_2.get("rise")))) + (0.16 * g_2.get("far"))))
											var drops = ((_n(g_2.get("rise")) < (-0.3)) and (not g_2.get("quick")))
											g_2.t += dt
											look_ = {"at": [g_2.get("at")[0], (g_2.get("at")[1] + 0.12), g_2.get("at")[2]]}
											if (_n(g_2.get("t")) < crouch):
												if drops:
													stalkTo = 0.6
												else:
													sitTo = 0.42
													cat.sit = catEase(cat.sit, 0.42, 9, dt)
											else:
												var u_2 = min(1, (1.0 * (g_2.get("t") - crouch) / time))
												var arc = (0 if g_2.get("heavy") else (((0.10 + (0.10 * g_2.get("far"))) if (_n(g_2.get("rise")) > 0) else (0.06 + (0.14 * g_2.get("far")))) + g_2.get("over")))
												g_2.u = u_2
												var yOf = (func(v = null): return ((g_2.get("from")[1] + (g_2.get("rise") * ((1 - ((1 - v) * (1 - v))) if (_n(g_2.get("rise")) > 0) else (v * v)))) + (((arc * 4) * v) * (1 - v))))
												cat.x = (g_2.get("from")[0] + ((g_2.get("at")[0] - g_2.get("from")[0]) * u_2))
												cat.z = (g_2.get("from")[2] + ((g_2.get("at")[2] - g_2.get("from")[2]) * u_2))
												cat.y = yOf.call(u_2)
												if ((((cat.fast and (u_2 > 0.25)) and cat.path.size()) and (cat.path[0][1] == "jump")) and (not (cat.get("dunks") and DUNKS[cat.get("dunks")].get("dives")))):
													var n = CAT_PLACES[cat.path[0][0]].get("at")
													cat.a = catTurn(cat.a, atan2((n[2] - g_2.get("at")[2]), (n[0] - g_2.get("at")[0])), (dt * 6.5))
												cat.air = (1 if (g_2.get("heavy") and (u_2 < 0.5)) else ((1 - ((0.40 * (u_2 - 0.5)) * 2)) if (drops and (u_2 > 0.5)) else sin((PI * u_2))))
												cat.sit = catEase(cat.sit, (0.30 if ((u_2 > 0.72) and (not drops)) else 0), 12, dt)
												var slope = ((yOf.call(min(1, (u_2 + 0.02))) - yOf.call(max(0, (u_2 - 0.02)))) / (0.04 * max(0.2, g_2.get("far"))))
												if (g_2.get("heavy") and cat.paws):
													var w = (cat.paws[0][3] - (dt * 7))
													if ((w <= 0) or (u_2 >= 1)):
														cat.paws = null
													else:
														cat.paws[1][3] = w
														cat.paws[0][3] = cat.paws[1][3]
												if g_2.get("heavy"):
													cat.pitch = catEase(cat.pitch, (1.15 * pow((1 - u_2), 1.6)), 16, dt)
												else:
													cat.pitch = catEase(cat.pitch, ((max((-0.9), min(0.9, (atan(slope) * 0.75))) * ((1 - (0.95 * (u_2 - 0.5))) if (drops and (u_2 > 0.5)) else sin((PI * u_2)))) * (0.45 if g_2.get("quick") else 1)), 14, dt)
												if (u_2 >= 1):
													cat.x = g_2.get("at")[0]
													cat.y = g_2.get("at")[1]
													cat.z = g_2.get("at")[2]
													if (not drops):
														cat.air = 0
													cat.land = (1 if (drops or g_2.get("heavy")) else 0.35)
													cat.place = g_2.get("to")
													cat.leg = null
													if (((_n(g_2.get("rise")) > 0.3) and (not talking)) and (random.call() < 0.15)):
														cat.voice = "trill"
	var flies = (cat.game.get("flies") if ((cat.mode == "play") and (not (not cat.game))) else ((cat.mode == "play") and (not (not cat.game))))
	var going = (flies if flies else (cat.leg.get("turned") if (((cat.mode == "go") and cat.leg) and (cat.leg.get("how") == "jump")) else ((cat.leg.get("how") == "jump") if ((cat.mode == "go") and cat.leg) else (cat.leg if (cat.mode == "go") else (cat.mode == "go")))))
	if (not going):
		cat.sit = catEase(cat.sit, sitTo, (9 if cat.hurry else 4.2), dt)
		cat.lie = catEase(cat.lie, lieTo, (8 if cat.hurry else 3.4), dt)
		cat.air = catEase(cat.air, 0, 9, dt)
	cat.gait = catEase(cat.gait, gaitTo, 5, dt)
	if ((not flies) and (not (((cat.mode == "go") and cat.leg) and (cat.leg.get("how") == "jump")))):
		cat.pitch = catEase(cat.pitch, 0, 10, dt)
	if ((gaitTo == 0) and (cat.gait == 0)):
		cat.phase = HALF
	cat.stalk = catEase(cat.stalk, stalkTo, 8, dt)
	cat.wiggle = catEase(cat.wiggle, (1 if (stalkTo and (cat.crouch < 0.6)) else 0), 8, dt)
	cat.eat = catEase(cat.eat, eatTo, (5 if eatTo else 6), dt)
	cat.nap += max(((-dt) * 2.6), min((dt * 0.36), (napTo - cat.nap)))
	cat.claw = catEase(cat.claw, clawTo, (4.5 if clawTo else 6), dt)
	cat.peek = (catEase(cat.peek, peekTo, 7, dt) if (clawTo or (cat.claw > 0.05)) else 0)
	cat.bow = catEase(cat.bow, bowTo, 6, dt)
	cat.land = catEase(cat.land, 0, 7, dt)
	cat.round = catEase(cat.round, (1 if ((sitTo or lieTo) or ((cat.mode == "rest") and ((cat.sit + cat.lie) > 0.5))) else 0), 2.8, dt)
	cat.lean = catEase(cat.lean, leanTo, 5, dt)
	cat.hook = catEase(cat.hook, hookTo, 4, dt)
	cat.caught = catEase(cat.caught, (1 if ((cat.hold > 0) or ((cat.wash > (WASH - 0.5)) and (cat.caught > 0.5))) else 0), 12, dt)
	cat.proud = catEase(cat.proud, (0 if (mark or (cat.fast and (not cat.tour))) else (1 if (((cat.greet or cat.tour) or (cat.mode == "rub")) or (cat.petted > 0)) else 0.22)), 3, dt)
	var p = (cat.petted if cat.petted else 0)
	cat.petAmount = ((smooth01(((p - 0.12) / 0.14)) * (1 - smooth01(((p - 0.80) / 0.17)))) if (p > 0) else 0)
	catLooks(cat, dt, look_)
	cat.hang = catEase(cat.hang, (1 if ((cat.mode == "rest") and here.get("hang")) else 0), 3, dt)
	if cat.act:
		cat.actT += dt
		if (cat.actT > 1.3):
			cat.act = ""
			cat.actT = 0
	cat.breath = fmod((cat.breath + (dt * (1.75 if (cat.nap > 0.5) else (5.5 if (cat.speed > 0.9) else 2.7)))), (2 * PI))
	cat.earIn -= dt
	if (cat.earIn < (-0.16)):
		cat.earIn = (2.5 + (random.call() * 7))
		cat.earSide = (random.call() < 0.5)
	var flick = (0.55 if (cat.earIn < 0) else 0)
	var ears = ((((0.42 * cat.petAmount) + (0.16 * cat.stalk)) + (0.30 * cat.nap)) + (0.35 if (((cat.act == "away") or (cat.act == "duck")) or (clawTo and cat.bout.get("seen"))) else 0))
	cat.earR = catEase(cat.earR, (ears + (flick if cat.earSide else 0)), 16, dt)
	cat.earL = catEase(cat.earL, (ears + (0 if cat.earSide else flick)), 16, dt)
	cat.blinkIn -= dt
	if (cat.slow > 0):
		cat.slow -= dt
	var slow = (cat.slow > 0.62)
	var bliss = ((cat.clawT < (cat.bout.get("stretch") + 1.10)) if ((clawTo and cat.bout.get("stretch")) and (cat.clawT > (cat.bout.get("stretch") + 0.15))) else ((cat.clawT > (cat.bout.get("stretch") + 0.15)) if (clawTo and cat.bout.get("stretch")) else (cat.bout.get("stretch") if clawTo else clawTo)))
	var shut = (1 if ((cat.nap > 0.55) or bliss) else (1 if slow else (0.62 if (cat.purr > 0) else (1 if ((cat.blinkIn < 0) and (cat.blinkIn > (-0.16))) else 0))))
	if (cat.blinkIn < (-0.16)):
		cat.blinkIn = (2.5 + (random.call() * 5))
	cat.happy = catEase(cat.happy, (1 if (((cat.purr > 0) or (cat.slow > 0)) or (cat.nap > 0.3)) else 0), (1 if ((cat.blink > 0.05) and (cat.happy > 0.5)) else 12), dt)
	cat.blink = catEase(cat.blink, shut, (5 if ((cat.nap > 0.3) or (cat.slow > 0)) else 22), dt)
	cat.wide = catEase(cat.wide, (0.98 if ((cat.stalk > 0.3) or (cat.crouch > 0)) else (0.82 if mark else (0.22 if (cat.place == "sill") else (0.55 if (cat.purr > 0) else 0.42)))), 3, dt)
	cat.voiceIn -= dt
	if ((((cat.voiceIn <= 0) and (cat.mode == "rest")) and (not talking)) and (cat.purr <= 0)):
		var r_3 = random.call()
		cat.voice = ("trill" if (r_3 < 0.24) else ("chirrup" if (r_3 < 0.40) else "meow"))
		cat.voiceIn = (45 + (random.call() * 70))
		if (cat.voice == "meow"):
			cat.meow = 0.8
	if (cat.meow > 0):
		cat.meow -= dt
	var says = (((cat.sit > 0.8) if (talking and (cat.mode == "rest")) else ((cat.mode == "rest") if talking else talking)) if (cat.get("says") == null) else cat.get("says"))
	cat.sayT = (((cat.get("sayT") if cat.get("sayT") else 0) + dt) if says else 0)
	var say = ((max(0, sin((cat.get("sayT") * 13))) * (1 if (sin((cat.get("sayT") * 2.3)) > (-0.55)) else 0)) if says else (sin((PI * min(1, (cat.meow / 0.8)))) if (cat.meow > 0) else ((0.95 * sin((PI * min(1, (((cat.clawT - cat.bout.get("stretch")) - 0.25) / 0.85))))) if ((clawTo and cat.bout.get("stretch")) and (cat.clawT > (cat.bout.get("stretch") + 0.25))) else (0.30 if ((cat.wash > 0.4) and (not cat.hold)) else ((0.35 + (0.35 * sin((cat.t * 14)))) if (cat.eat > 0.7) else 0)))))
	cat.mouth = catEase(cat.mouth, say, 30, dt)
	var now = [cat.x, cat.y, cat.z, cat.a, cat.sit, cat.lie, cat.phase, cat.head, cat.air, cat.gait, cat.pitch, cat.blink, cat.hang, cat.mouth, cat.nod, cat.tilt, cat.stalk, cat.eat, cat.nap, cat.bow, cat.land, cat.wash, cat.lean, cat.proud, cat.petAmount, cat.claw, cat.clawT]
	cat.moved = (((cat.mode == "play") and (cat.game.get("do") != "wait")) if ((cat.mode == "play") and (cat.game.get("do") != "wait")) else _map(now, (func(v_2 = null, i = null): return (abs((v_2 - was[i])) > 1e-5))).any(func(v): return v))
	CAT_TARGET[2] = [(cat.x - 0.20), cat.y, (cat.z - 0.20), (cat.x + 0.20), (cat.y + 0.36), (cat.z + 0.20)]
	return cat.moved
func catGoes(cat = null, far = null) -> Variant:
	var g = catStride(cat.speed)
	cat.phase += (1.0 * (((far * 2) * PI) * g.get("down")) / ((2 * g.get("reach")) * max(0.45, cat.gait)))
	return null
func catLooks(cat = null, dt = null, look_ = null) -> Variant:
	var yaw = 0
	var nod = 0
	var tilt = 0
	if (look_ and look_.get("at")):
		var h = (cat.headAt if (cat.headAt and (sqrt(_sq((cat.headAt[0] - cat.x)) + _sq((cat.headAt[2] - cat.z))) < 0.4)) else catFace(cat))
		var dx = (look_.get("at")[0] - h[0])
		var dy = (look_.get("at")[1] - h[1])
		var dz = (look_.get("at")[2] - h[2])
		var to = catOff(atan2(dz, dx), cat.a)
		if (abs(to) < (2.7 if (abs(cat.head) > 0.6) else 2.3)):
			yaw = max((-1.30), min(1.30, to))
		nod = max((-0.75), min(0.62, (atan2(dy, max(0.12, sqrt(_sq(dx) + _sq(dz)))) - cat.pitch)))
		if (cat.act == "push"):
			nod += 0.12
			tilt = (0.22 * sin((cat.t * 5)))
	else:
		if look_:
			yaw = look_.get("yaw")
			nod = look_.get("nod")
	var r = (7.5 if ((abs((yaw - cat.head)) + abs((nod - cat.nod))) > 0.5) else 5.5)
	cat.head = catEase(cat.head, yaw, r, dt)
	cat.nod = catEase(cat.nod, nod, r, dt)
	cat.tilt = catEase(cat.tilt, tilt, 5, dt)
	return null
func catRoundYou(cat = null, you = null) -> Variant:
	var fx = (-sin((you.get("yaw") if you.get("yaw") else 0)))
	var fz = (-cos((you.get("yaw") if you.get("yaw") else 0)))
	var c = [(you.get("x") + (fx * 0.12)), (you.get("z") + (fz * 0.12))]
	for side in [1, (-1)]:
		var r = {"c": c, "f": [fx, fz], "side": side, "s": 0, "long": 0, "pts": [[cat.x, cat.z]], "at": [0]}
		var a0 = atan2((cat.z - c[1]), (cat.x - c[0]))
		var i = 3
		while (i <= 45):
			var a = (a0 + (((1.0 * (side * i) / 48) * 2) * PI))
			var ca = cos(a)
			var sa = sin(a)
			var f = ((ca * fx) + (sa * fz))
			var x = (1 / sqrt((((f * f) / (0.31 * 0.31)) + ((1 - (f * f)) / (0.265 * 0.265)))))
			r.get("pts").append([(c[0] + (ca * x)), (c[1] + (sa * x))])
			i += 1
		r.get("pts").append([cat.x, cat.z])
		var ok = true
		var i_2 = 1
		while ((i_2 < r.get("pts").size()) and ok):
			var p = _i(r.get("pts"), (i_2 - 1))
			var q = r.get("pts")[i_2]
			r.long += sqrt(_sq((q[0] - p[0])) + _sq((q[1] - p[1])))
			r.get("at").append(r.get("long"))
			ok = catClear(p[0], p[1], q[0], q[1])
			i_2 += 1
		if ok:
			return r
	return null
func catRound(r = null, s = null) -> Variant:
	s = max(0, min(r.get("long"), s))
	var i = 1
	while ((i < (r.get("at").size() - 1)) and (r.get("at")[i] < s)):
		i += 1
	var k = (1.0 * (s - _i(r.get("at"), (i - 1))) / max(1e-6, (r.get("at")[i] - _i(r.get("at"), (i - 1)))))
	var p = _i(r.get("pts"), (i - 1))
	var q = r.get("pts")[i]
	return [(p[0] + ((q[0] - p[0]) * k)), (p[1] + ((q[1] - p[1]) * k))]
func catPoseOf(trunk = null, right = null, left = null) -> Variant:
	return (trunk + right + (left if left else _map(right, (func(v = null, i = null): return ((-v) if (fmod(i, 3) == 2) else v)))))
var CAT_STAND = catPoseOf([0.085, 0.212, 0, (-0.112), 0.216, 0, 0.186, 0.296, 0, (-0.0135), 0.204, 0], [0.098, 0.184, 0.034, 0.086, 0.128, 0.036, 0.098, 0.014, 0.036, (-0.118), 0.204, 0.038, (-0.078), 0.132, 0.044, (-0.152), 0.088, 0.042, (-0.136), 0.014, 0.042])
var CAT_SIT = catPoseOf([0.036, 0.186, 0, (-0.070), 0.084, 0, 0.082, 0.306, 0, (-0.017), 0.147, 0], [0.070, 0.150, 0.031, 0.088, 0.096, 0.030, 0.096, 0.016, 0.029, (-0.078), 0.086, 0.044, 0.008, 0.080, 0.060, (-0.046), 0.026, 0.058, 0.030, 0.016, 0.054])
var CAT_LIE = catPoseOf([0.080, 0.084, 0, (-0.104), 0.080, 0, 0.168, 0.154, 0, (-0.012), 0.068, 0], [0.092, 0.070, 0.040, 0.062, 0.034, 0.048, 0.160, 0.016, 0.036, (-0.108), 0.070, 0.048, (-0.040), 0.058, 0.068, (-0.112), 0.026, 0.064, (-0.048), 0.016, 0.062])
var CAT_STALK = catPoseOf([0.085, 0.098, 0, (-0.108), 0.160, 0, 0.206, 0.128, 0, (-0.012), 0.124, 0], [0.098, 0.080, 0.042, 0.050, 0.078, 0.056, 0.112, 0.014, 0.038, (-0.114), 0.150, 0.042, (-0.056), 0.092, 0.056, (-0.136), 0.062, 0.050, (-0.100), 0.014, 0.048])
var CAT_EAT = catPoseOf([0.080, 0.136, 0, (-0.112), 0.200, 0, 0.202, 0.078, 0, (-0.014), 0.166, 0], [0.090, 0.112, 0.042, 0.048, 0.082, 0.056, 0.082, 0.014, 0.042, (-0.118), 0.188, 0.040, (-0.072), 0.120, 0.046, (-0.150), 0.082, 0.043, (-0.132), 0.014, 0.043])
var CAT_BOWL = catPoseOf([0.080, 0.114, 0, (-0.100), 0.104, 0, 0.224, 0.134, 0, (-0.012), 0.102, 0], [0.090, 0.094, 0.040, 0.050, 0.062, 0.054, 0.090, 0.015, 0.038, (-0.106), 0.096, 0.046, (-0.044), 0.076, 0.066, (-0.116), 0.036, 0.058, (-0.066), 0.014, 0.056])
var CAT_NAP = catPoseOf([0.078, 0.080, 0, (-0.104), 0.078, 0, 0.152, 0.064, 0, (-0.012), 0.066, 0], [0.090, 0.064, 0.040, 0.060, 0.032, 0.050, 0.150, 0.015, 0.027, (-0.108), 0.070, 0.048, (-0.040), 0.058, 0.068, (-0.112), 0.026, 0.064, (-0.048), 0.016, 0.062])
var CAT_BOW = catPoseOf([0.094, 0.112, 0, (-0.106), 0.234, 0, 0.190, 0.160, 0, (-0.008), 0.172, 0], [0.108, 0.092, 0.038, 0.116, 0.032, 0.044, 0.204, 0.014, 0.038, (-0.112), 0.222, 0.038, (-0.082), 0.146, 0.044, (-0.142), 0.090, 0.042, (-0.128), 0.014, 0.042])
func clawWall(y = null) -> Variant:
	return (0.092 + (0.194 * y))
var CAT_CLAW = catPoseOf([0.040, 0.268, 0, (-0.082), 0.160, 0, 0.068, 0.368, 0, (-0.028), 0.209, 0], [0.064, 0.252, 0.034, 0.110, 0.210, 0.044, 0.150, 0.330, 0.034, (-0.088), 0.150, 0.042, (-0.020), 0.112, 0.052, (-0.098), 0.086, 0.046, (-0.072), 0.014, 0.048])
var CAT_PEEK = catPoseOf([0.050, 0.306, 0, (-0.052), 0.174, 0, 0.076, 0.420, 0, (-0.006), 0.239, 0], [0.080, 0.293, 0.034, 0.122, 0.262, 0.044, 0.190, 0.402, 0.036, (-0.060), 0.166, 0.042, (-0.004), 0.118, 0.052, (-0.088), 0.088, 0.046, (-0.072), 0.014, 0.048])
var CAT_CURL = catPoseOf([0.060, 0.068, (-0.022), (-0.070), 0.066, 0.040, 0.046, 0.058, 0.076, (-0.024), 0.070, (-0.038)], [0.066, 0.056, 0.012, 0.050, 0.028, 0.034, 0.030, 0.016, 0.056, (-0.058), 0.056, 0.066, (-0.014), 0.046, 0.080, (-0.030), 0.024, 0.098, 0.012, 0.016, 0.100], [0.070, 0.050, (-0.010), 0.040, 0.024, 0.020, 0.012, 0.016, 0.044, (-0.066), 0.050, 0.030, (-0.020), 0.040, 0.044, (-0.044), 0.020, 0.070, (-0.006), 0.014, 0.084])
var CAT_TAIL = 0.043
func tailUp(a = null) -> Variant:
	return a.map((func(d = null): return [0, (1.0 * (d * PI) / 180)]))
func tailRound(a = null, dip = null) -> Variant:
	return _map(a, (func(d = null, i = null): return [(1.0 * (d * PI) / 180), (dip[i] if (i < dip.size()) else 0)]))
var TAIL_UP = tailUp([14, 36, 56, 71, 82, 88, 92])
var TAIL_EASY = tailUp([(-22), (-20), (-8), 10, 30, 44, 52])
var TAIL_STALK = tailUp([(-34), (-30), (-16), (-4), 2, 4, 6])
var TAIL_BOW = tailUp([34, 58, 76, 88, 98, 108, 116])
var TAIL_HOOK = tailUp([40, 66, 82, 94, 112, 142, 172])
var TAIL_ROUND = tailRound([58, 98, 138, 166, 180, 190, 200], [(-0.32), (-0.24), (-0.06)])
var TAIL_HANG = tailRound([84, 90, 90, 90, 90, 90, 90], [(-0.58), (-0.62), (-0.72), (-0.98), (-1.30), (-1.52), (-1.571)])
var TAIL_CURL = tailRound([109, 144, 167, 189, 213, 234, 256], [(-0.20), (-0.08)])
func catStride(speed = null) -> Variant:
	var v = max(0, speed)
	var q = max(0, min(1, ((v - 0.80) / 0.35)))
	var trot = ((q * q) * (3 - (2 * q)))
	return {"reach": (0.088 + (0.022 * min(1, (v / 1.2)))), "down": (0.64 - (0.17 * trot)), "trot": trot}
func pawAt(u = null, down = null) -> Variant:
	u -= floor(u)
	if (u < down):
		return [(1 - (1.0 * (2 * u) / down)), 0]
	var v = (1.0 * (u - down) / (1 - down))
	return [((-1) + (((2 * v) * v) * (3 - (2 * v)))), sin((PI * v))]
var bP = _fill(54, 0)
var bO = _fill(192, 0)
var bT = [[0, 0], [0, 0], [0, 0], [0, 0], [0, 0], [0, 0], [0, 0]]
func bMix(pose = null, w = null) -> Variant:
	if (w > 0):
		var i = 0
		while (i < 54):
			bP[i] += ((pose[i] - bP[i]) * w)
			i += 1
	return null
func bTail(shape = null, w = null) -> Variant:
	if (w > 0):
		var i = 0
		while (i < 7):
			var k = 0
			while (k < 2):
				bT[i][k] += ((shape[i][k] - bT[i][k]) * w)
				k += 1
			i += 1
	return null
func bJoint(ax = null, ay = null, bx = null, by = null, la = null, lb = null, side = null) -> Variant:
	var dx = (bx - ax)
	var dy = (by - ay)
	var d = sqrt(_sq(dx) + _sq(dy))
	var most = ((la + lb) * 0.999)
	if (d < 1e-5):
		return [ax, ay]
	dx = 1.0 * dx / d
	dy = 1.0 * dy / d
	d = max((abs((la - lb)) + 0.001), min(most, d))
	var k = (1.0 * (((la * la) - (lb * lb)) + (d * d)) / (2 * d))
	var h = sqrt(max(0, ((la * la) - (k * k))))
	return [((ax + (dx * k)) - ((dy * h) * side)), ((ay + (dy * k)) + ((dx * h) * side))]
func washAt(w = null) -> Variant:
	var up = (smooth01((w / 0.45)) * (1 - smooth01(((w - (WASH - 0.5)) / 0.5))))
	var wipes = (((w - 2.2) / 0.75) if ((w > 2.2) and (w < 4.45)) else (((w - 5.4) / 0.75) if ((w > 5.4) and (w < 6.9)) else (-1)))
	var wipe = (0 if (wipes < 0) else min(1, (min(((w - 5.4) if (w > 5) else (w - 2.2)), ((6.9 - w) if (w > 5) else (4.45 - w))) * 6)))
	var u = (0 if (wipes < 0) else (wipes - floor(wipes)))
	return {"up": up, "wipe": wipe, "over": (0.5 - (0.5 * cos(((2 * PI) * u)))), "lick": sin((((2 * PI) * 2.9) * w))}
var HAT_OFF = [2027, 0, 14]
var HAT_BEND = [(-0.0130), 0.0870, (-0.0190)]
var HAT_LONG = 0.032
var HAT_LAY = [(-0.0150), 0.0690, (-0.0452)]
var HAT_CLEAR = 0.0815
func hatSwing(cat = null, X = null, Y = null, Z = null, P = null, t = null) -> Variant:
	var ca = cos(cat.a)
	var sa = sin(cat.a)
	var cp = cos(cat.pitch)
	var sp = sin(cat.pitch)
	var f_0 = func(q = null):
		var x = (((P[6] + (X[0] * q[0])) + (Y[0] * q[1])) + (Z[0] * q[2]))
		var y = ((((P[7] + (X[1] * q[0])) + (Y[1] * q[1])) + (Z[1] * q[2])) - 0.17)
		var z = (((P[8] + (X[2] * q[0])) + (Y[2] * q[1])) + (Z[2] * q[2]))
		var u = ((cp * x) - (sp * y))
		return [((cat.x + (ca * u)) - (sa * z)), (((cat.y + (sp * x)) + (cp * y)) + 0.17), ((cat.z + (sa * u)) + (ca * z))]
	var world = f_0
	var head = world.call([0, 0, 0])
	var ax = [world.call([1, 0, 0]), world.call([0, 1, 0]), world.call([0, 0, 1])].map((func(p = null): return _map(p, (func(v = null, i = null): return (v - head[i])))))
	var at = (func(q_2 = null): return _map(head, (func(v_2 = null, i_2 = null): return (((v_2 + (ax[0][i_2] * q_2[0])) + (ax[1][i_2] * q_2[1])) + (ax[2][i_2] * q_2[2])))))
	var inHead = (func(p_2 = null): return ax.map((func(a = null): return (((a[0] * (p_2[0] - head[0])) + (a[1] * (p_2[1] - head[1]))) + (a[2] * (p_2[2] - head[2]))))))
	var from = at.call(HAT_BEND)
	var lay = at.call(HAT_LAY)
	var h = cat.get("hatEnd")
	var dt = ((t - h.get("t")) if h else (-1))
	if ((((not h) or (dt < 0)) or (dt > 0.25)) or (sqrt(_sq((from[0] - h.get("from")[0])) + _sq((from[1] - h.get("from")[1])) + _sq((from[2] - h.get("from")[2]))) > 0.5)):
		cat.hatEnd = {"p": lay.duplicate(), "v": [0, 0, 0], "from": from.duplicate(), "t": t}
		h = cat.hatEnd
	else:
		if (dt > 0):
			var n = max(1, ceil((dt * 240)))
			var s = (1.0 * dt / n)
			var was = h.get("from").duplicate()
			var p_3 = h.get("p")
			var v_3 = h.get("v")
			var i_3 = [1]
			while (i_3[0] <= n):
				var o = p_3.duplicate()
				var f = _map(from, (func(x_2 = null, j = null): return (was[j] + (1.0 * ((x_2 - was[j]) * i_3[0]) / n))))
				var keep = exp(((-5.5) * s))
				var j_2 = 0
				while (j_2 < 3):
					v_3[j_2] = ((v_3[j_2] + ((((-9.8) if (j_2 == 1) else 0) + (150 * (lay[j_2] - p_3[j_2]))) * s)) * keep)
					p_3[j_2] += (v_3[j_2] * s)
					j_2 += 1
				var d = _map(p_3, (func(x_3 = null, j_3 = null): return (x_3 - f[j_3])))
				var l = (sqrt(_sq(d[0]) + _sq(d[1]) + _sq(d[2])) if sqrt(_sq(d[0]) + _sq(d[1]) + _sq(d[2])) else 1)
				var j_4 = 0
				while (j_4 < 3):
					p_3[j_4] = (f[j_4] + ((1.0 * d[j_4] / l) * HAT_LONG))
					j_4 += 1
				var e = _map(p_3, (func(x_4 = null, j_5 = null): return (x_4 - head[j_5])))
				var r = (sqrt(_sq(e[0]) + _sq(e[1]) + _sq(e[2])) if sqrt(_sq(e[0]) + _sq(e[1]) + _sq(e[2])) else 1)
				if (r < HAT_CLEAR):
					var j_6 = 0
					while (j_6 < 3):
						p_3[j_6] = (head[j_6] + ((1.0 * e[j_6] / r) * HAT_CLEAR))
						j_6 += 1
				var j_7 = 0
				while (j_7 < 3):
					v_3[j_7] = max((-6), min(6, (1.0 * (p_3[j_7] - o[j_7]) / s)))
					j_7 += 1
				i_3[0] += 1
			h.from = from
			h.t = t
	return inHead.call(h.get("p"))
func catBones(cat = null, t = null) -> Variant:
	var s = cat.sit
	var l = cat.lie
	var k = (cat.stalk if cat.stalk else 0)
	var e = (cat.eat if cat.eat else 0)
	var eh = (cat.high if cat.high else 0)
	var n = (cat.nap if cat.nap else 0)
	var cu = (cat.curl if cat.curl else 0)
	var bw = (cat.bow if cat.bow else 0)
	var air = cat.air
	var gait = cat.gait
	var land = (cat.land if cat.land else 0)
	var P = bP
	var pet = (cat.petted if cat.petted else 0)
	var hang = cat.hang
	var i = 0
	while (i < 54):
		P[i] = (((CAT_STAND[i] * ((1 - s) - l)) + (CAT_SIT[i] * s)) + (CAT_LIE[i] * l))
		i += 1
	bMix(CAT_STALK, k)
	bMix(CAT_EAT, (e * (1 - eh)))
	bMix(CAT_BOWL, (e * eh))
	bMix(CAT_NAP, (n * (1 - cu)))
	bMix(CAT_CURL, (n * cu))
	bMix(CAT_BOW, bw)
	var cl = (cat.claw if cat.claw else 0)
	var hooked = [0, 0]
	bMix(CAT_CLAW, cl)
	bMix(CAT_PEEK, (cl * (cat.peek if cat.peek else 0)))
	if (cl > 0):
		var b = cat.bout
		var R = (clawPaw(b, 0, cat.clawT) if b else [CLAW.get("top"), 0, 0])
		var L = (clawPaw(b, 1, cat.clawT) if b else [CLAW.get("top"), 0, 0])
		var hard = (R[2] + L[2])
		var over = (R[2] - L[2])
		var st = ((smooth01(((cat.clawT - b.get("stretch")) / 0.45)) * (1 - smooth01((((cat.clawT - b.get("stretch")) - 1.0) / 0.35)))) if (b and b.get("stretch")) else 0)
		P[0] += (((0.007 * hard) - (0.012 * st)) * cl)
		P[1] += ((((-0.010) * hard) + (0.004 * st)) * cl)
		P[2] += ((0.009 * over) * cl)
		P[5] -= ((0.006 * over) * cl)
		P[4] -= ((0.012 * st) * cl)
		P[3] -= ((0.018 * st) * cl)
		P[6] += (((0.003 * hard) - (0.006 * st)) * cl)
		P[7] += ((((-0.007) * hard) + (0.004 * st)) * cl)
		P[8] += ((0.006 * over) * cl)
		P[10] -= ((0.014 * st) * cl)
		var i_2 = 0
		while (i_2 < 2):
			var o = (12 + (21 * i_2))
			var q = (R if (i_2 == 0) else L)
			var y = q[0]
			var edge = max(0, min(1, ((y - 0.372) / 0.040)))
			var x = (((clawWall(y) - 0.015) + ((0.036 * edge) * edge)) - q[1])
			hooked[i_2] = edge
			P[o] += ((((0.008 * ((y - CLAW.get("top")) + 0.10)) / 0.10) + (0.007 * hard)) * cl)
			P[(o + 1)] += ((((0.012 * ((y - CLAW.get("top")) + 0.07)) / 0.07) - (0.008 * hard)) * cl)
			P[(o + 6)] += ((x - P[(o + 6)]) * cl)
			P[(o + 7)] += ((y - P[(o + 7)]) * cl)
			var el = bJoint(P[o], P[(o + 1)], P[(o + 6)], P[(o + 7)], 0.0573, 0.1146, (-1))
			var ux = (P[(o + 6)] - P[o])
			var uy = (P[(o + 7)] - P[(o + 1)])
			var d2 = max(1e-6, ((ux * ux) + (uy * uy)))
			var al = (1.0 * (((el[0] - P[o]) * ux) + ((el[1] - P[(o + 1)]) * uy)) / d2)
			var mx = (P[o] + (ux * al))
			var my = (P[(o + 1)] + (uy * al))
			var h = sqrt(_sq((el[0] - mx)) + _sq((el[1] - my)))
			var out = (1.05 * smooth01((h / 0.055)))
			var co = cos(out)
			P[(o + 3)] += (((mx + ((el[0] - mx) * co)) - P[(o + 3)]) * cl)
			P[(o + 4)] += (((my + ((el[1] - my) * co)) - P[(o + 4)]) * cl)
			P[(o + 5)] += ((((1 if (i_2 == 0) else (-1)) * (0.030 + (h * sin(out)))) - P[(o + 5)]) * cl)
			i_2 += 1
	var free_ = (((((((1 - cl) * max(0, ((1 - s) - l))) * (1 - k)) * (1 - e)) * (1 - n)) * (1 - bw)) * (1 - air))
	var T = (2 * PI)
	var g = catStride((cat.speed if cat.speed else 0))
	var c0 = (1.0 * cat.phase / T)
	var A = (g.get("reach") * gait)
	var toe = [1, 0, 1, 0, 1, 0, 1, 0]
	P[1] -= ((0.006 * gait) * free_)
	P[4] -= ((0.004 * gait) * free_)
	P[10] -= ((0.005 * gait) * free_)
	P[1] += (((0.0030 * sin((2 * cat.phase))) * gait) * free_)
	P[4] -= (((0.0030 * sin((2 * cat.phase))) * gait) * free_)
	P[5] += (((0.0055 * sin(cat.phase)) * gait) * free_)
	P[11] -= (((0.0045 * sin(cat.phase)) * gait) * free_)
	P[7] += ((((-0.012) - (0.010 * (1 - (cat.proud if cat.proud else 0)))) * gait) * free_)
	P[6] += ((0.004 * gait) * free_)
	if (land > 0):
		P[1] -= (0.040 * land)
		P[4] -= (0.012 * land)
		P[7] -= (0.030 * land)
		P[10] -= (0.026 * land)
	if (k > 0):
		P[5] += (((0.011 * k) * sin((cat.t * 23))) * (cat.wiggle if cat.wiggle else 0))
	var wag = (k * (cat.wag if cat.wag else 0))
	if (wag > 0):
		var w = sin((cat.t * 24))
		P[5] += ((0.020 * wag) * w)
		P[11] += ((0.009 * wag) * w)
		P[4] += ((0.006 * wag) * (1 - (w * w)))
		var i_3 = 0
		while (i_3 < 2):
			var o_2 = (12 + (21 * i_3))
			var up = ((0.013 * wag) * max(0, ((-w) if (i_3 == 0) else w)))
			P[(o_2 + 11)] += ((0.019 * wag) * w)
			P[(o_2 + 14)] += ((0.013 * wag) * w)
			P[(o_2 + 17)] += ((0.006 * wag) * w)
			P[(o_2 + 16)] += up
			P[(o_2 + 19)] += up
			i_3 += 1
	var i_4 = 0
	while (i_4 < 2):
		var o_3 = (12 + (21 * i_4))
		var right = (i_4 == 0)
		var f = pawAt((c0 - ((0.75 + (0.25 * g.get("trot"))) if right else (0.25 + (0.25 * g.get("trot"))))), g.get("down"))
		var h_2 = pawAt((c0 - (0.5 if right else 0)), g.get("down"))
		P[o_3] += (((0.38 * A) * f[0]) * free_)
		P[(o_3 + 1)] += ((((((0.006 * (1 - (f[0] * f[0]))) * ((-0.6) if (f[1] > 0) else 1)) - (0.034 * land)) * gait) * free_) - (((0.034 * land) * free_) * (1 - gait)))
		P[(o_3 + 6)] += ((A * f[0]) * free_)
		P[(o_3 + 7)] += (((0.030 * f[1]) * gait) * free_)
		P[(o_3 + 9)] += (((0.10 * A) * h_2[0]) * free_)
		P[(o_3 + 10)] += ((((((-0.004) * gait) * (1 if (h_2[1] > 0) else 0)) * h_2[1]) - (0.010 * land)) * free_)
		P[(o_3 + 18)] += ((A * h_2[0]) * free_)
		P[(o_3 + 19)] += (((0.028 * h_2[1]) * gait) * free_)
		if (free_ > 0.01):
			var el_2 = bJoint(P[o_3], P[(o_3 + 1)], P[(o_3 + 6)], P[(o_3 + 7)], 0.0573, 0.1146, (-1))
			P[(o_3 + 3)] += ((el_2[0] - P[(o_3 + 3)]) * free_)
			P[(o_3 + 4)] += ((el_2[1] - P[(o_3 + 4)]) * free_)
			var tilt = ((-0.21) - (((0.32 * h_2[0]) + (0.55 * h_2[1])) * gait))
			var hx = (P[(o_3 + 18)] + (0.0757 * sin(tilt)))
			var hy = (P[(o_3 + 19)] + (0.0757 * cos(tilt)))
			P[(o_3 + 15)] += ((hx - P[(o_3 + 15)]) * free_)
			P[(o_3 + 16)] += ((hy - P[(o_3 + 16)]) * free_)
			var kn = bJoint(P[(o_3 + 9)], P[(o_3 + 10)], P[(o_3 + 15)], P[(o_3 + 16)], 0.0824, 0.0862, 1)
			P[(o_3 + 12)] += ((kn[0] - P[(o_3 + 12)]) * free_)
			P[(o_3 + 13)] += ((kn[1] - P[(o_3 + 13)]) * free_)
		var df = ((((-0.95) * f[1]) * gait) * free_)
		var dh = ((((-0.75) * h_2[1]) * gait) * free_)
		toe[(4 * i_4)] = cos(df)
		toe[((4 * i_4) + 1)] = sin(df)
		toe[((4 * i_4) + 2)] = cos(dh)
		toe[((4 * i_4) + 3)] = sin(dh)
		i_4 += 1
	if (cl > 0):
		var i_5 = 0
		while (i_5 < 2):
			var u = (1.37 - (1.0 * hooked[i_5]))
			toe[(4 * i_5)] += ((cos(u) - toe[(4 * i_5)]) * cl)
			toe[((4 * i_5) + 1)] += ((sin(u) - toe[((4 * i_5) + 1)]) * cl)
			i_5 += 1
	var ga = ((cat.gallop if cat.gallop else 0) * free_)
	if (ga > 0):
		var s1 = sin((cat.bound if cat.bound else 0))
		var c1 = cos((cat.bound if cat.bound else 0))
		P[0] += ((0.008 * s1) * ga)
		P[3] -= ((0.016 * s1) * ga)
		P[1] += (((0.011 * c1) - 0.012) * ga)
		P[4] += ((((-0.012) * c1) - 0.008) * ga)
		P[10] += ((((-0.010) * s1) - 0.004) * ga)
		P[6] += (0.022 * ga)
		P[7] += (((-0.050) + (0.004 * c1)) * ga)
		var i_6 = 0
		while (i_6 < 2):
			var o_4 = (12 + (21 * i_6))
			var late = (0 if (i_6 == 0) else 0.42)
			var sf = sin(((cat.bound if cat.bound else 0) - late))
			var sh_2 = sin((((cat.bound if cat.bound else 0) + 0.25) - late))
			var hh = cos((((cat.bound if cat.bound else 0) + 0.25) - late))
			var f_0 = func(j = null, x_2 = null, y_2 = null):
				P[(o_4 + j)] += ((x_2 - P[(o_4 + j)]) * ga)
				P[((o_4 + j) + 1)] += ((y_2 - P[((o_4 + j) + 1)]) * ga)
			var to = f_0
			var lift = max(0, cos((((cat.bound if cat.bound else 0) - late) + 0.55)))
			var near = max(0, (-s1))
			var z = (1 if (i_6 == 0) else (-1))
			to.call(0, (0.098 + (0.016 * sf)), (0.176 + (0.011 * c1)))
			to.call(6, (0.090 + (0.112 * sf)), (0.015 + (0.054 * lift)))
			to.call(9, ((-0.118) - (0.012 * s1)), (0.192 - (0.010 * c1)))
			to.call(18, ((-0.086) - (0.136 * sh_2)), (0.015 + (0.046 * max(0, (-hh)))))
			P[(o_4 + 8)] += (((z * (0.034 - (0.014 * near))) - P[(o_4 + 8)]) * ga)
			P[(o_4 + 5)] += (((z * 0.036) - P[(o_4 + 5)]) * ga)
			P[(o_4 + 20)] += (((z * (0.042 + (0.022 * near))) - P[(o_4 + 20)]) * ga)
			P[(o_4 + 17)] += (((z * (0.043 + (0.014 * near))) - P[(o_4 + 17)]) * ga)
			var el_3 = bJoint(P[o_4], P[(o_4 + 1)], P[(o_4 + 6)], P[(o_4 + 7)], 0.0573, 0.1146, (-1))
			to.call(3, el_3[0], el_3[1])
			var tilt_2 = (((-0.21) - (0.42 * sh_2)) - (0.35 * max(0, (-hh))))
			to.call(15, (P[(o_4 + 18)] + (0.0757 * sin(tilt_2))), (P[(o_4 + 19)] + (0.0757 * cos(tilt_2))))
			var kn_2 = bJoint(P[(o_4 + 9)], P[(o_4 + 10)], P[(o_4 + 15)], P[(o_4 + 16)], 0.0824, 0.0862, 1)
			to.call(12, kn_2[0], kn_2[1])
			var df_2 = (((-0.9) * lift) * ga)
			var dh_2 = (((-0.9) * max(0, (-hh))) * ga)
			toe[(4 * i_6)] = cos(df_2)
			toe[((4 * i_6) + 1)] = sin(df_2)
			toe[((4 * i_6) + 2)] = cos(dh_2)
			toe[((4 * i_6) + 3)] = sin(dh_2)
			i_6 += 1
	if (air > 0):
		var i_7 = 0
		while (i_7 < 2):
			var o_5 = (12 + (21 * i_7))
			var z_2 = (1 if (i_7 == 0) else (-1))
			var C = [P[0], P[1]]
			var H = [P[3], P[4]]
			var f_1 = func(j_2 = null, x_3 = null, y_3 = null, zz = null):
				P[(o_5 + j_2)] += ((x_3 - P[(o_5 + j_2)]) * air)
				P[((o_5 + j_2) + 1)] += ((y_3 - P[((o_5 + j_2) + 1)]) * air)
				P[((o_5 + j_2) + 2)] += (((zz * z_2) - P[((o_5 + j_2) + 2)]) * air)
			var to_2 = f_1
			to_2.call(3, (C[0] + 0.075), (C[1] - 0.052), 0.036)
			to_2.call(6, (C[0] + 0.150), (C[1] - 0.088), 0.032)
			to_2.call(12, (H[0] - 0.035), (H[1] - 0.070), 0.050)
			to_2.call(15, (H[0] - 0.120), (H[1] - 0.062), 0.046)
			to_2.call(18, (H[0] - 0.178), (H[1] - 0.092), 0.044)
			toe[(4 * i_7)] += ((0.80 - toe[(4 * i_7)]) * air)
			toe[((4 * i_7) + 1)] += (((-0.60) - toe[((4 * i_7) + 1)]) * air)
			toe[((4 * i_7) + 2)] += (((-0.55) - toe[((4 * i_7) + 2)]) * air)
			toe[((4 * i_7) + 3)] += (((-0.83) - toe[((4 * i_7) + 3)]) * air)
			i_7 += 1
	P[6] += (0.030 * air)
	P[7] -= (0.020 * air)
	var dv = (cat.get("dive") if cat.get("dive") else 0)
	if (dv > 0):
		P[6] += (((P[0] + 0.128) - P[6]) * dv)
		P[7] += (((P[1] - 0.012) - P[7]) * dv)
		var i_8 = 0
		while (i_8 < 2):
			var o_6 = (12 + (21 * i_8))
			var z_3 = (1 if (i_8 == 0) else (-1))
			for of_2 in [[12, (-0.060), (-0.034), 0.040], [15, (-0.135), (-0.020), 0.030], [18, (-0.205), (-0.030), 0.026]]:
				var j_3 = _i(of_2, 0)
				var x_4 = _i(of_2, 1)
				var y_4 = _i(of_2, 2)
				var w_2 = _i(of_2, 3)
				P[(o_6 + j_3)] += (((P[3] + x_4) - P[(o_6 + j_3)]) * dv)
				P[((o_6 + j_3) + 1)] += (((P[4] + y_4) - P[((o_6 + j_3) + 1)]) * dv)
				P[((o_6 + j_3) + 2)] += (((w_2 * z_3) - P[((o_6 + j_3) + 2)]) * dv)
			i_8 += 1
	var br = sin((cat.breath if cat.breath else 0))
	var rib = ((0.0016 * br) * (1 + (0.9 * n)))
	var bel = ((0.0024 * sin(((cat.breath if cat.breath else 0) - 0.5))) * (1 + (0.9 * n)))
	var yaw = cat.head
	var nod = (cat.nod if cat.nod else 0)
	var roll = (cat.tilt if cat.tilt else 0)
	if ((n * cu) > 0):
		yaw += (((2.25 - yaw) * n) * cu)
		nod += ((((-0.30) - nod) * n) * cu)
		roll += (((0.34 - roll) * n) * cu)
	if ((n * (1 - cu)) > 0):
		var w_3 = (n * (1 - cu))
		yaw += ((0.38 - yaw) * w_3)
		nod += (((-0.10) - nod) * w_3)
		roll += ((0.16 - roll) * w_3)
	if (e > 0):
		yaw *= (1 - e)
		nod += (((((-0.78) if (eh > 0.5) else (-0.58)) + (0.055 * sin((cat.t * (9 if (eh > 0.5) else 14))))) - nod) * e)
		P[7] += ((0.004 * sin((cat.t * (9 if (eh > 0.5) else 14)))) * e)
	if (pet > 0):
		var w_4 = sin((pet * 28.25))
		var m = (cat.petAmount if cat.petAmount else 0)
		P[6] += ((0.004 + (0.0015 * w_4)) * m)
		P[7] += ((0.009 + (0.0030 * w_4)) * m)
		P[8] += ((0.0035 * w_4) * m)
		roll += ((0.10 + (0.05 * w_4)) * m)
		nod += (0.10 * m)
	if (cat.mouth > 0):
		P[7] += (0.0022 * cat.mouth)
	var wa = null
	var wUp = 0
	if ((cat.wash > 0) and (s > 0.5)):
		wa = washAt(cat.wash)
		wUp = (wa.get("up") * smooth01(((s - 0.5) * 2.5)))
		var held = (cat.caught if cat.caught else 0)
		var lick = (wa.get("lick") * (1 - held))
		P[6] += (0.004 * wUp)
		P[7] -= ((0.016 * wUp) * (1 - (0.6 * held)))
		var wp = (wa.get("wipe") * (1 - held))
		nod += ((((((((-0.42) + (0.12 * lick)) * (1 - wp)) + (((-0.50) + (0.30 * wa.get("over"))) * wp)) * (1 - held)) + (nod * held)) - nod) * wUp)
		yaw += ((((((0.16 * (1 - wp)) - (0.10 * wp)) * (1 - held)) + (yaw * held)) - yaw) * wUp)
		roll += (((((0.06 * (1 - wp)) + (0.42 * wp)) * (1 - held)) - roll) * wUp)
	var cn = cos(nod)
	var sn = sin(nod)
	var ch = cos(yaw)
	var sh = sin(yaw)
	var cr = cos(roll)
	var sr = sin(roll)
	var dx = (((0.034 * cn) - (0.024 * sn)) - 0.034)
	var dy = (((0.034 * sn) + (0.024 * cn)) - 0.024)
	var turn = (0.45 * (1 - (n * cu)))
	P[6] += (dx * (1 - (n * cu)))
	P[7] += dy
	P[8] += ((0.034 * sh) * turn)
	P[6] += ((0.034 * (ch - 1)) * turn)
	var X = [(cn * ch), sn, (cn * sh)]
	var Y0 = [((-sn) * ch), cn, ((-sn) * sh)]
	var Z0 = [(-sh), 0, ch]
	var Y = [((Y0[0] * cr) + (Z0[0] * sr)), ((Y0[1] * cr) + (Z0[1] * sr)), ((Y0[2] * cr) + (Z0[2] * sr))]
	var Z = [((Z0[0] * cr) - (Y0[0] * sr)), ((Z0[1] * cr) - (Y0[1] * sr)), ((Z0[2] * cr) - (Y0[2] * sr))]
	var lean = (cat.lean if cat.lean else 0)
	if (lean != 0):
		var i_9 = 0
		while (i_9 < 54):
			P[(i_9 + 2)] += (lean * max(0, (P[(i_9 + 1)] - 0.03)))
			i_9 += 3
	if (wUp > 0):
		var D = [P[6], P[7], P[8]]
		var at = (func(a = null, b_2 = null, c = null): return [(((D[0] + (X[0] * a)) + (Y[0] * b_2)) + (Z[0] * c)), (((D[1] + (X[1] * a)) + (Y[1] * b_2)) + (Z[1] * c)), (((D[2] + (X[2] * a)) + (Y[2] * b_2)) + (Z[2] * c))])
		var wp_2 = (wa.get("wipe") * (1 - (cat.caught if cat.caught else 0)))
		var li = at.call(0.066, ((-0.026) - (0.006 * wa.get("lick"))), 0.006)
		var ov = at.call(((-0.016) + (0.060 * wa.get("over"))), (0.056 - (0.070 * wa.get("over"))), (0.044 - (0.010 * wa.get("over"))))
		var held_2 = (cat.caught if cat.caught else 0)
		var rest = [0.128, 0.226, 0.034]
		var i_10 = 0
		while (i_10 < 3):
			var v = ((((li[i_10] * (1 - wp_2)) + (ov[i_10] * wp_2)) * (1 - held_2)) + (rest[i_10] * held_2))
			P[(18 + i_10)] += ((v - P[(18 + i_10)]) * wUp)
			i_10 += 1
		P[12] += (0.010 * wUp)
		P[13] += (0.012 * wUp)
		P[14] += (0.004 * wUp)
		var el_4 = [((P[12] + 0.040) + (0.012 * wp_2)), ((P[13] - 0.034) + (0.030 * wp_2)), ((P[14] + 0.022) + (0.014 * wp_2))]
		var i_11 = 0
		while (i_11 < 3):
			P[(15 + i_11)] += ((el_4[i_11] - P[(15 + i_11)]) * wUp)
			i_11 += 1
		toe[0] += ((0.30 - toe[0]) * wUp)
		toe[1] += ((((0.90 * (1 - held_2)) - (0.75 * held_2)) - toe[1]) * wUp)
	if cat.paws:
		var i_12 = 0
		while (i_12 < 2):
			if (cat.paws[i_12][3] > 0):
				catPaw(P, (12 + (21 * i_12)), (4 * i_12), cat.paws[i_12], toe)
			i_12 += 1
	var i_13 = 0
	while (i_13 < 7):
		var u_2 = (cat.proud if cat.proud else 0)
		var j_4 = 0
		while (j_4 < 2):
			bT[i_13][j_4] = (TAIL_EASY[i_13][j_4] + ((TAIL_UP[i_13][j_4] - TAIL_EASY[i_13][j_4]) * u_2))
			j_4 += 1
		i_13 += 1
	bTail(TAIL_HOOK, (cat.hook if cat.hook else 0))
	var rd = (min(1, (s + l)) if (cat.round == null) else cat.round)
	bTail(TAIL_ROUND, (rd * (1 - hang)))
	bTail(TAIL_HANG, (rd * hang))
	bTail(TAIL_STALK, k)
	bTail(TAIL_STALK, ((e * 0.6) * (1 - rd)))
	bTail(TAIL_CURL, (n * cu))
	bTail(TAIL_BOW, bw)
	if cat.get("dive"):
		for v_2 in bT:
			v_2[0] *= (1 - cat.get("dive"))
			v_2[1] *= (1 - cat.get("dive"))
	bTail(TAIL_EASY, cl)
	var down = min(1, ((rd * (1 - cl)) + k))
	var wake = (1 - n)
	var flick = ((pow(max(sin((t * 2.7)), 0), 2) * smooth01((((sin((t * 0.31)) + (0.5 * sin(((t * 0.13) + 2)))) + 0.1) / 0.6))) * wake)
	var curlT = (sin((t * 0.62)) * wake)
	var twitch = ((k * sin((cat.t * 7.3))) * (0.5 + (0.5 * sin((cat.t * 1.9)))))
	var T1 = ((P[4] + ((((0.016 - ((0.056 * s) * (1 - cl))) - (0.038 * l)) - (0.004 * k)) * (1 - (n * cu)))) - ((0.036 * n) * cu))
	var tail = [[((P[3] - (0.056 * (1 - (n * cu)))) - ((0.029 * n) * cu)), T1, (P[5] + ((0.048 * n) * cu))]]
	var i_14 = 0
	while (i_14 < 7):
		var u_3 = ((i_14 + 0.5) / 7)
		var u3 = ((u_3 * u_3) * u_3)
		var v_3 = bT[i_14]
		var x_5 = ((-cos(v_3[0])) * cos(v_3[1]))
		var y_5 = sin(v_3[1])
		var z_4 = (sin(v_3[0]) * cos(v_3[1]))
		z_4 += ((((1 - down) * (1 - bw)) * (1 - (0.85 * (cat.get("dive") if cat.get("dive") else 0)))) * (((((0.30 * u_3) * u_3) * sin(((t * 1.9) - (u_3 * 2.6)))) * (0.45 + (0.55 * gait))) + (((0.16 * u_3) * sin((cat.phase - (u_3 * 2.2)))) * gait)))
		if (hang > 0):
			x_5 += (((hang * 0.30) * u_3) * sin(((t * 1.3) - u_3)))
			z_4 += (((hang * 0.10) * u_3) * (1 + sin((((t * 1.3) + 1.2) - u_3))))
			y_5 += (((hang * flick) * 0.5) * u3)
		else:
			if (down > 0):
				y_5 += ((down * (((0.95 * flick) * u3) + (((0.10 * twitch) * u3) * 6))) + (((cat.petAmount if cat.petAmount else 0) * u3) * (0.9 + (0.3 * sin((t * 3.1))))))
				z_4 += ((down * (((0.42 * curlT) * u3) + ((0.55 * twitch) * u3))) + ((((cat.petAmount if cat.petAmount else 0) * u3) * 0.35) * sin((t * 2.3))))
		var d = (sqrt(_sq(x_5) + _sq(y_5) + _sq(z_4)) if sqrt(_sq(x_5) + _sq(y_5) + _sq(z_4)) else 1)
		var q_2 = tail[i_14]
		var ny = (q_2[1] + ((1.0 * y_5 / d) * CAT_TAIL))
		if ((hang < 0.02) and (not ((cat.y > 0.3) and (down < 0.5)))):
			ny = max(0.0175, ny)
		tail.append([(q_2[0] + ((1.0 * x_5 / d) * CAT_TAIL)), ny, (q_2[2] + ((1.0 * z_4 / d) * CAT_TAIL))])
		i_14 += 1
	var O = bO
	var lo = [9, 9, 9]
	var hi = [(-9), (-9), (-9)]
	var f_3 = func(i_15 = null, x_6 = null, y_6 = null, z_5 = null, w_5 = null):
		var j_5 = (i_15 * 4)
		O[j_5] = x_6
		O[(j_5 + 1)] = y_6
		O[(j_5 + 2)] = z_5
		O[(j_5 + 3)] = w_5
	var put = f_3
	var f_4 = func(x_7 = null, y_7 = null, z_6 = null, r = null):
		lo[0] = min(lo[0], (x_7 - r))
		lo[1] = min(lo[1], (y_7 - r))
		lo[2] = min(lo[2], (z_6 - r))
		hi[0] = max(hi[0], (x_7 + r))
		hi[1] = max(hi[1], (y_7 + r))
		hi[2] = max(hi[2], (z_6 + r))
	var grow = f_4
	var ln = ((0.008 * (1 - min(1, (s + n)))) * (1 - l))
	var rC = ((0.070 - ln) + rib)
	var rB = ((0.072 - ln) + bel)
	var rH = ((0.064 + (0.012 * s)) - (0.5 * ln))
	var W = 1.14
	put.call(0, P[0], P[1], (P[2] * W), rC)
	put.call(1, P[9], P[10], (P[11] * W), rB)
	put.call(2, P[3], P[4], (P[5] * W), rH)
	put.call(3, (P[0] + (0.006 * s)), (P[1] - (0.022 * s)), (P[2] * W), ((0.054 + (0.004 * s)) + (0.6 * rib)))
	grow.call(P[0], P[1], P[2], rC)
	grow.call(P[9], P[10], P[11], rB)
	grow.call(P[3], P[4], P[5], rH)
	var nc = (n * cu)
	put.call(4, ((P[0] + (0.030 * (1 - nc))) + (0.026 * nc)), (P[1] + ((0.026 * (1 - (0.6 * n))) * (1 - (0.8 * (cat.get("dive") if cat.get("dive") else 0))))), (P[2] + (0.026 * nc)), (0.058 - (0.006 * n)))
	put.call(5, ((P[6] + ((((-0.030) * cn) + (0.022 * sn)) * (1 - nc))) + (((-0.030) * X[0]) * nc)), ((P[7] + ((((-0.030) * sn) - (0.022 * cn)) * (1 - nc))) - (0.010 * nc)), (P[8] - ((0.030 * X[2]) * nc)), 0.036)
	put.call(6, P[6], P[7], P[8], 0)
	put.call(7, X[0], X[1], X[2], (0.30 + (cat.earR if cat.earR else 0)))
	put.call(8, Y[0], Y[1], Y[2], (0.30 + (cat.earL if cat.earL else 0)))
	put.call(9, Z[0], Z[1], Z[2], (free_ + ((1 - min(1, ((s + l) + n))) * (1 - free_))))
	grow.call(P[6], P[7], P[8], 0.108)
	var i_16 = 0
	while (i_16 < 2):
		var o_7 = (12 + (21 * i_16))
		var b_3 = (10 + (9 * i_16))
		var tz = (((-0.25) * wUp) if (i_16 == 0) else 0)
		var q_3 = (func(j_6 = null): return [P[(o_7 + j_6)], P[((o_7 + j_6) + 1)], P[((o_7 + j_6) + 2)]])
		var S = q_3.call(0)
		var E = q_3.call(3)
		var F = q_3.call(6)
		var HH = q_3.call(9)
		var K = q_3.call(12)
		var OK = q_3.call(15)
		var PH = q_3.call(18)
		var f2 = [(F[0] + (0.020 * toe[(4 * i_16)])), ((F[1] - 0.001) + (0.020 * toe[((4 * i_16) + 1)])), (F[2] + (0.020 * tz))]
		var h2 = [(PH[0] + (0.024 * toe[((4 * i_16) + 2)])), ((PH[1] - 0.001) + (0.024 * toe[((4 * i_16) + 3)])), PH[2]]
		put.call(b_3, S[0], S[1], S[2], (0.028 - (0.014 * s)))
		put.call((b_3 + 1), E[0], E[1], E[2], 0)
		put.call((b_3 + 2), F[0], F[1], F[2], 0)
		put.call((b_3 + 3), f2[0], f2[1], f2[2], 0)
		put.call((b_3 + 4), HH[0], HH[1], HH[2], (0.058 + (0.006 * s)))
		put.call((b_3 + 5), K[0], K[1], K[2], (0.036 + (0.006 * s)))
		put.call((b_3 + 6), OK[0], OK[1], OK[2], 0)
		put.call((b_3 + 7), PH[0], PH[1], PH[2], 0)
		put.call((b_3 + 8), h2[0], h2[1], h2[2], 0)
		grow.call(S[0], S[1], S[2], 0.032)
		grow.call(E[0], E[1], E[2], 0.022)
		grow.call(F[0], F[1], F[2], 0.017)
		grow.call(f2[0], f2[1], f2[2], 0.014)
		grow.call(HH[0], HH[1], HH[2], 0.046)
		grow.call(K[0], K[1], K[2], 0.034)
		grow.call(OK[0], OK[1], OK[2], 0.017)
		grow.call(PH[0], PH[1], PH[2], 0.017)
		grow.call(h2[0], h2[1], h2[2], 0.015)
		var f_5 = func(j_7 = null, pts = null, rs = null):
			var x_8 = 0
			var y_8 = 0
			var z_7 = 0
			for p in pts:
				x_8 += p[0]
				y_8 += p[1]
				z_7 += p[2]
			x_8 = 1.0 * x_8 / pts.size()
			y_8 = 1.0 * y_8 / pts.size()
			z_7 = 1.0 * z_7 / pts.size()
			var r_2 = 0
			var m_2 = 0
			while (m_2 < pts.size()):
				r_2 = max(r_2, (sqrt(_sq((pts[m_2][0] - x_8)) + _sq((pts[m_2][1] - y_8)) + _sq((pts[m_2][2] - z_7))) + rs[m_2]))
				m_2 += 1
			put.call(j_7, x_8, y_8, z_7, r_2)
		var ball = f_5
		ball.call((37 + i_16), [S, E, F, f2], [0.032, 0.022, 0.018, 0.015])
		ball.call((39 + i_16), [HH, K, OK, PH, h2], [0.054, 0.042, 0.018, 0.018, 0.015])
		i_16 += 1
	if cat.get("hat"):
		var e_2 = hatSwing(cat, X, Y, Z, P, t)
		O[27] = 1
		O[47] = e_2[0]
		O[51] = e_2[1]
		O[55] = e_2[2]
		grow.call((((P[6] + (X[0] * e_2[0])) + (Y[0] * e_2[1])) + (Z[0] * e_2[2])), (((P[7] + (X[1] * e_2[0])) + (Y[1] * e_2[1])) + (Z[1] * e_2[2])), (((P[8] + (X[2] * e_2[0])) + (Y[2] * e_2[1])) + (Z[2] * e_2[2])), 0.014)
	var bx = 0
	var by = 0
	var bz = 0
	var br2 = 0
	var i_17 = 0
	while (i_17 < 8):
		var p_2 = tail[i_17]
		put.call((28 + i_17), p_2[0], p_2[1], p_2[2], ((0.0190 - ((0.0030 * i_17) / 7)) - (0.0070 * pow((1.0 * i_17 / 7), 4))))
		grow.call(p_2[0], p_2[1], p_2[2], 0.022)
		bx += (1.0 * p_2[0] / 8)
		by += (1.0 * p_2[1] / 8)
		bz += (1.0 * p_2[2] / 8)
		i_17 += 1
	var i_18 = 0
	while (i_18 < 8):
		br2 = max(br2, sqrt(_sq((tail[i_18][0] - bx)) + _sq((tail[i_18][1] - by)) + _sq((tail[i_18][2] - bz))))
		i_18 += 1
	put.call(36, bx, by, bz, (br2 + 0.022))
	var G = 0.010
	put.call(41, (lo[0] - G), (lo[1] - G), (lo[2] - G), (cat.happy if cat.happy else 0))
	put.call(42, (hi[0] + G), (hi[1] + G), (hi[2] + G), (0.4 if (cat.wide == null) else cat.wide))
	put.call(43, cos(cat.a), sin(cat.a), cos(cat.pitch), sin(cat.pitch))
	var ca = O[172]
	var sa = O[173]
	var cp = O[174]
	var sp = O[175]
	var f_6 = func(x_9 = null, y_9 = null, z_8 = null):
		var u_4 = ((cp * x_9) - (sp * (y_9 - 0.17)))
		var v_4 = (((sp * x_9) + (cp * (y_9 - 0.17))) + 0.17)
		return [((cat.x + (ca * u_4)) - (sa * z_8)), (cat.y + v_4), ((cat.z + (sa * u_4)) + (ca * z_8))]
	var world = f_6
	var mid = world.call((1.0 * (lo[0] + hi[0]) / 2), (1.0 * (lo[1] + hi[1]) / 2), (1.0 * (lo[2] + hi[2]) / 2))
	var rad = ((0.5 * sqrt(_sq((hi[0] - lo[0])) + _sq((hi[1] - lo[1])) + _sq((hi[2] - lo[2])))) + G)
	put.call(44, mid[0], mid[1], mid[2], (rad * rad))
	var h3 = world.call(P[3], P[4], P[5])
	var c3 = world.call(P[0], P[1], P[2])
	var d3 = world.call(P[6], P[7], P[8])
	put.call(45, h3[0], h3[1], h3[2], cat.blink)
	put.call(46, c3[0], c3[1], c3[2], cat.mouth)
	put.call(47, d3[0], d3[1], d3[2], (cat.petAmount if cat.petAmount else 0))
	cat.headAt = [d3[0], d3[1], d3[2]]
	cat.headTop = world.call(((P[6] + (Y[0] * 0.040)) - (X[0] * 0.012)), (P[7] + (Y[1] * 0.040)), (P[8] + (Y[2] * 0.040)))
	cat.noseAt = world.call((P[6] + (X[0] * 0.055)), ((P[7] + (X[1] * 0.055)) - 0.02), (P[8] + (X[2] * 0.055)))
	return O
func catPut(cat = null, place = null, pose = null, wait = 30) -> Variant:
	var p = CAT_PLACES[place]
	if cat.get("dunks"):
		cat.dunks = null
		cat.paws = null
		cat.leapSpin = 0
		cat.dive = 0
	cat.x = p.get("at")[0]
	cat.y = p.get("at")[1]
	cat.z = p.get("at")[2]
	cat.place = place
	cat.mode = "rest"
	cat.path = []
	cat.leg = null
	cat.air = 0
	cat.pitch = 0
	cat.gait = 0
	cat.speed = 0
	cat.purr = 0
	cat.hurry = false
	cat.talk = 0
	cat.nod = 0
	cat.head = cat.nod
	cat.feed = cat.head
	cat.crouch = cat.feed
	cat.restT = cat.crouch
	cat.slept = cat.restT
	cat.caught = cat.slept
	cat.hold = cat.caught
	cat.wash = cat.hold
	cat.hook = cat.wash
	cat.lean = cat.hook
	cat.land = cat.lean
	cat.peek = cat.land
	cat.clawT = cat.peek
	cat.claw = cat.clawT
	cat.bowT = cat.claw
	cat.bow = cat.bowT
	cat.nap = cat.bow
	cat.eat = cat.nap
	cat.stalk = cat.eat
	cat.rubbed = false
	cat.asleep = cat.rubbed
	cat.rub = null
	cat.headAt = null
	cat.act = ""
	cat.mark = null
	cat.game = null
	cat.paws = null
	cat.gallop = 0
	cat.wag = 0
	cat.bout = null
	cat.clawed = false
	cat.leaves = false
	cat.round = (0 if ((pose == "stand") or ((not pose) and p.get("dish"))) else 1)
	cat.pose = (pose if pose else (p.get("rest")[0] if p.get("rest") else "sit"))
	cat.sit = (1 if (cat.pose == "sit") else 0)
	cat.lie = (1 if (cat.pose == "lie") else 0)
	cat.wait = wait
	if (p.get("face") != null):
		cat.a = p.get("face")
	return null
func catSend(cat = null, place = null, you = null) -> Variant:
	if (cat.heeds and (cat.still < 0.12)):
		return false
	if (cat.mode != "rest"):
		return false
	if (place == "you"):
		if ((cat.place == "you") or (not catVisit(cat, you))):
			return false
	if (cat.place == place):
		return true
	var path = catFinds(cat, place, you)
	cat.barred = (true if _marked(path) else false)
	if ((not path.size()) or _marked(path)):
		return false
	cat.path = path
	cat.mode = "rise"
	cat.greet = false
	cat.talk = 0
	cat.purr = 0
	cat.tries = 0
	return true
var DUNKS = {"spin": {"spot": "dunk", "wait": "dunk0", "way": [["dunkA", "walk"], ["dunk", "jump"], ["door", "fall"]], "turn": true, "slam": true, "pitch": 0.50, "sh": [(-0.052), (-0.016)]}, "chair": {"spot": "dunkC", "wait": "dunkR", "way": [["stoolA", "walk"], ["stool", "jump"], ["dunkC", "jump"], ["dunkB", "walk"], ["door", "walk"]], "dives": true}, "shelf": {"spot": "dunkS", "wait": "top3", "way": [["dunkS", "jump"], ["door", "fall"]], "slam": true, "pitch": (-0.25), "sh": [(-0.082), 0.066]}}
func slamAt(s = null, t = null) -> Variant:
	var phi = ((s.get("phi0") * exp((1.0 * (-t) / s.get("fade")))) * cos((SWING * t)))
	var pitch = (HALF + phi)
	var arm = (s.get("arm0") + ((REACH - s.get("arm0")) * smooth01((t / 0.18))))
	var pa = (phi * s.get("armK"))
	var cp = cos(pitch)
	var sp = sin(pitch)
	var u = ((cp * SHX) - (sp * (SHY - 0.17)))
	var v = (((sp * SHX) + (cp * (SHY - 0.17))) + 0.17)
	var p = ((arm * sin(pa)) - u)
	var h = (((-arm) * cos(pa)) - v)
	return [(s.get("grip")[0] + (s.get("f")[0] * p)), (s.get("grip")[1] + h), (s.get("grip")[2] + (s.get("f")[1] * p)), pitch]
func slamNear(s = null) -> Variant:
	var near = (-9)
	var i = 0
	while (i <= 30):
		var p = slamAt(s, (((1.0 * PI / SWING) * i) / 30))
		near = max(near, ((((p[2] + (s.get("f")[1] * (((-0.303) * cos(p[3])) + (0.066 * sin(p[3]))))) + (abs(s.get("f")[0]) * 0.044)) + 0.02) - RIM.get("wall")))
		i += 1
	return near
func slamPlan(cat = null, g = null) -> Variant:
	var d = (DUNKS[cat.get("dunks")] if DUNKS[cat.get("dunks")] else DUNKS.get("spin"))
	var fl = (sqrt(_sq((RIM.get("x") - g.get("from")[0])) + _sq((RIM.get("z") - g.get("from")[2]))) if sqrt(_sq((RIM.get("x") - g.get("from")[0])) + _sq((RIM.get("z") - g.get("from")[2]))) else 1)
	var fx = (1.0 * (RIM.get("x") - g.get("from")[0]) / fl)
	var fz = (1.0 * (RIM.get("z") - g.get("from")[2]) / fl)
	var grip = [(RIM.get("x") - ((RIM.get("r") * cos(GRIP)) * fx)), (RIM.get("y") + 0.016), (RIM.get("z") - ((RIM.get("r") * cos(GRIP)) * fz))]
	var phi0 = (d.get("pitch") - HALF)
	var s = {"f": [fx, fz], "a": atan2(fz, fx), "grip": grip, "phi0": phi0, "arm0": sqrt(_sq(d.get("sh")[0]) + _sq(d.get("sh")[1])), "armK": (atan2(d.get("sh")[0], (-d.get("sh")[1])) / phi0), "fade": 0.15, "hung": (-1)}
	var lo = 0.15
	var hi = 0.60
	var i = 0
	while (i < 7):
		s.fade = (1.0 * (lo + hi) / 2)
		if (slamNear(s) > (-0.004)):
			hi = s.get("fade")
		else:
			lo = s.get("fade")
		i += 1
	s.fade = lo
	s.hold = (((PI - atan((1.0 * 1 / (SWING * s.get("fade"))))) / SWING) + 0.05)
	s.at = slamAt(s, 0)
	s.far = sqrt(_sq((s.get("at")[0] - g.get("from")[0])) + _sq((s.get("at")[2] - g.get("from")[2])))
	var rise = (s.get("at")[1] - g.get("from")[1])
	var top = ((rise + 0.04) if (rise > 0) else (0.06 + (0.035 * s.get("far"))))
	s.v0 = sqrt(((2 * LEAP_G) * top))
	s.T = ((1.0 * s.get("v0") / LEAP_G) + sqrt((1.0 * (2 * (top - rise)) / LEAP_G)))
	return s
var DIVE = {"crouch": 0.17, "over": 0.62, "net": 0.30, "drag": 22}
var MID = 0.17
func diveStep(cat = null, g = null, dt = null) -> Variant:
	if (not g.get("dive")):
		var c0 = (g.get("from")[1] + MID)
		var v0 = sqrt(((2 * LEAP_G) * ((RIM.get("y") + DIVE.get("over")) - c0)))
		var T = ((1.0 * v0 / LEAP_G) + sqrt((1.0 * (2 * DIVE.get("over")) / LEAP_G)))
		var a = atan2((RIM.get("z") - g.get("from")[2]), (RIM.get("x") - g.get("from")[0]))
		var x = (RIM.get("x") - (0.020 * cos(a)))
		var z = (RIM.get("z") - (0.020 * sin(a)))
		g.dive = {"v0": v0, "T": T, "to": [x, z], "vx": (1.0 * (x - g.get("from")[0]) / T), "vz": (1.0 * (z - g.get("from")[2]) / T), "a": a, "t": 0, "x": g.get("from")[0], "y": c0, "z": g.get("from")[2], "vy": v0, "face": cat.a}
	var s = g.get("dive")
	g.t += dt
	if (_n(g.get("t")) < _n(DIVE.get("crouch"))):
		cat.sit = catEase(cat.sit, 0.5, 14, dt)
		cat.land = ((0.9 * smooth01((g.get("t") / 0.10))) / (1 - min(0.5, (dt * 7))))
		cat.pitch = catEase(cat.pitch, 0.35, 12, dt)
		return null
	var left = min(dt, (g.get("t") - DIVE.get("crouch")))
	while (left > 1e-9):
		var h = min(left, (1.0 * 1 / 480))
		left -= h
		s.t += h
		if (((_n(s.get("vy")) < 0) and (_n(s.get("y")) < (RIM.get("y") + 0.10))) and (_n(s.get("y")) > (RIM.get("y") - DIVE.get("net")))):
			var k = exp(((-h) * DIVE.get("drag")))
			s.vx = ((s.get("vx") * k) + (((s.get("to")[0] - s.get("x")) * (1 - k)) * 4))
			s.vz = ((s.get("vz") * k) + (((s.get("to")[1] - s.get("z")) * (1 - k)) * 4))
		s.x += (s.get("vx") * h)
		s.z += (s.get("vz") * h)
		s.y += ((s.get("vy") * h) - (((0.5 * LEAP_G) * h) * h))
		s.vy -= (LEAP_G * h)
	var down = (0 if (_n(s.get("vy")) >= 0) else max(0, (((RIM.get("y") - DIVE.get("net")) - 0.06) - s.get("y"))))
	var flat = smooth01((down / 0.95))
	var along = atan2(s.get("vy"), sqrt(_sq(s.get("vx")) + _sq(s.get("vz"))))
	var dives = max((-1.52), min(1.15, along))
	cat.pitch = catEase(cat.pitch, (dives + (((-0.22) - dives) * flat)), (14 if (_n(s.get("t")) < 0.2) else 34), dt)
	cat.a = ((s.get("a") - (catWrap((s.get("a") - s.get("face"))) * (1 - smooth01(((s.get("t") - 0.08) / 0.26))))) + (catWrap((PI - s.get("a"))) * smooth01((down / 0.45))))
	cat.air = smooth01((s.get("t") / 0.09))
	cat.sit = catEase(cat.sit, 0, 16, dt)
	cat.nod = catEase((cat.nod if cat.nod else 0), 0, 12, dt)
	cat.head = catEase(cat.head, 0, 12, dt)
	var tuck = (smooth01(((s.get("t") - 0.25) / 0.3)) * (1 - smooth01((down / 0.5))))
	cat.dive = tuck
	cat.paws = ([[(SHX + 0.150), 0.150, 0.026, tuck], [(SHX + 0.150), 0.150, (-0.026), tuck]] if (tuck > 0) else null)
	cat.x = s.get("x")
	cat.z = s.get("z")
	cat.y = (s.get("y") - MID)
	g.u = min(1, (s.get("t") / (s.get("T") - 0.073)))
	if ((_n(g.get("u")) >= 1) and (cat.place != g.get("to"))):
		cat.place = g.get("to")
	if (cat.y <= 0):
		cat.y = 0
		cat.land = 1
		cat.dive = 0
		cat.paws = null
		CAT_PLACES.get("here").at = [cat.x, 0, cat.z]
		cat.place = "here"
		cat.leg = null
		cat.dunks = null
		cat.speed = 0
	return null
func catWrap(a = null) -> Variant:
	return atan2(sin(a), cos(a))
func slamPaws(cat = null, s = null, w = null) -> Variant:
	var cp = cos(cat.pitch)
	var sp = sin(cat.pitch)
	var ca = cos(cat.a)
	var sa = sin(cat.a)
	var wide = (RIM.get("r") * sin(GRIP))
	var most = 0.166
	if (not cat.paws):
		cat.paws = [[0, 0, 0, 0], [0, 0, 0, 0]]
	var i = 0
	while (i < 2):
		var side = (1 if (i == 0) else (-1))
		var dx = ((s.get("grip")[0] - ((side * wide) * s.get("f")[1])) - cat.x)
		var dy = (s.get("grip")[1] - cat.y)
		var dz = ((s.get("grip")[2] + ((side * wide) * s.get("f")[0])) - cat.z)
		var al = ((ca * dx) + (sa * dz))
		var lat = (((-sa) * dx) + (ca * dz))
		var x = ((cp * al) + (sp * (dy - 0.17)))
		var y = ((((-sp) * al) + (cp * (dy - 0.17))) + 0.17)
		var ex = (x - SHX)
		var ey = (y - SHY)
		var e = sqrt(_sq(ex) + _sq(ey))
		var k = ((1.0 * most / e) if (e > most) else 1)
		var p = cat.paws[i]
		p[0] = (SHX + (ex * k))
		p[1] = (SHY + (ey * k))
		p[2] = ((side * 0.034) + ((lat - (side * 0.034)) * k))
		p[3] = w
		i += 1
	return null
var WARM = 1.5
func catWarm(cat = null) -> Variant:
	if (cat.mode != "rest"):
		return false
	cat.mode = "rise"
	cat.path = []
	cat.bowT = WARM
	cat.warm = true
	cat.purr = 0
	cat.talk = cat.purr
	cat.barred = false
	cat.greet = cat.barred
	return true
func catDunk(cat = null, how = null) -> Variant:
	var d = (DUNKS[how] if DUNKS[how] else DUNKS.get("spin"))
	cat.heeds = false
	cat.path = d.get("way").map((func(w = null): return w.duplicate()))
	cat.mode = "rise"
	cat.tour = true
	cat.fast = cat.tour
	cat.barred = false
	cat.greet = cat.barred
	cat.purr = 0
	cat.talk = cat.purr
	cat.leapSpin = (1 if d.get("turn") else 0)
	cat.dunks = (how if DUNKS[how] else "spin")
	return null
func catLeap(cat = null) -> Variant:
	if (cat.mode != "go"):
		return null
	var g = cat.leg
	if CAT_PLACES[cat.place].get("top"):
		return {"u": 1, "hangs": (((not (not g)) and (not (not g.get("slam")))) and (_n(g.get("slam").get("hung")) >= 0))}
	return ({"u": (g.get("u") if g.get("u") else 0), "hangs": false} if ((g and (g.get("how") == "jump")) and CAT_PLACES[g.get("to")].get("top")) else null)
func catNet(cat = null) -> Variant:
	var s = (cat.leg.get("dive") if ((cat.mode == "go") and cat.leg) else null)
	return ((smooth01((((RIM.get("y") + 0.34) - s.get("y")) / 0.14)) * (1 - smooth01(((1.34 - s.get("y")) / 0.28)))) if (s and (_n(s.get("vy")) < 0)) else 0)
func catJaws(cat = null) -> Variant:
	var n = (cat.get("noseAt") if ((cat.get("noseAt") and (sqrt(_sq((cat.get("noseAt")[0] - cat.x)) + _sq((cat.get("noseAt")[2] - cat.z))) < 0.45)) and (abs((cat.get("noseAt")[1] - cat.y)) < 0.6)) else catFace(cat))
	var a = (cat.a + (cat.head if cat.head else 0))
	return [(n[0] + (cos(a) * 0.024)), (n[1] - 0.012), (n[2] + (sin(a) * 0.024))]
func catRedirect(cat = null, place = null, you = null) -> Variant:
	if (cat.mode == "rest"):
		return catSend(cat, place, you)
	if ((((cat.mode == "go") and (cat.y < 0.02)) and cat.leg) and (cat.leg.get("how") == "walk")):
		CAT_PLACES.get("here").at = [cat.x, 0, cat.z]
		var path = catPath("here", place, you)
		if (path.size() and (not _marked(path))):
			cat.place = "here"
			cat.leg = null
			cat.path = path
			cat.greet = false
			cat.barred = false
			return true
	else:
		if (((cat.mode == "rise") or ((cat.mode == "go") and (not cat.leg))) and (cat.place != place)):
			var path_2 = catPath(cat.place, place, you)
			if (path_2.size() and (not _marked(path_2))):
				cat.path = path_2
				cat.greet = false
				cat.barred = false
				return true
	cat.path = []
	return false
func catSpeak(cat = null, secs = null) -> Variant:
	cat.talk = secs
	return null
func catFace(cat = null) -> Variant:
	if ((cat.headAt and (sqrt(_sq((cat.headAt[0] - cat.x)) + _sq((cat.headAt[2] - cat.z))) < 0.45)) and (abs((cat.headAt[1] - cat.y)) < 0.5)):
		return cat.headAt.duplicate()
	var up = ((0.296 + ((0.306 - 0.296) * cat.sit)) + ((0.154 - 0.296) * cat.lie))
	var out = ((0.186 + ((0.082 - 0.186) * cat.sit)) + ((0.168 - 0.186) * cat.lie))
	return [(cat.x + (cos(cat.a) * out)), (cat.y + up), (cat.z + (sin(cat.a) * out))]
func catPet(cat = null) -> Variant:
	if (cat.mode != "rest"):
		return false
	cat.purr = 4
	return true
func woolRun(b = null, dt = null, cat = null) -> Variant:
	if b.get("still"):
		b.due = 0
		return false
	b.due = min(0.1, ((b.get("due") if b.get("due") else 0) + dt))
	while ((_n(b.get("due")) >= WOOL_DT) and (not b.get("still"))):
		ballStep(b, WOOL_DT, cat)
		b.due -= WOOL_DT
	return true
func woolNow(b = null) -> Variant:
	var d = (0 if b.get("still") else (b.get("due") if b.get("due") else 0))
	return [(b.get("x") + (b.get("vx") * d)), max((b.get("r") if b.get("r") else 0.05), (b.get("y") + (b.get("vy") * d))), (b.get("z") + (b.get("vz") * d))]
func woolWay(b = null) -> Variant:
	var c = _with({}, b)
	var way = [[c.get("x"), c.get("y"), c.get("z")]]
	var i = 0
	while ((i < 360) and (not c.get("still"))):
		ballStep(c, WOOL_DT)
		ballStep(c, WOOL_DT)
		way.append([c.get("x"), c.get("y"), c.get("z")])
		i += 1
	return way
func wayAt(way = null, t = null) -> Variant:
	return way[max(0, min((way.size() - 1), floor((t * 60) + 0.5)))]
func woolThrow(b = null, from = null, eye = null, f = null, power = null, cat = null, high = null) -> Variant:
	var h = max(1e-6, sqrt(_sq(f[0]) + _sq(f[2])))
	var ux = (1.0 * f[0] / h)
	var uz = (1.0 * f[2] / h)
	b.x = from[0]
	b.y = from[1]
	b.z = from[2]
	b.still = false
	b.due = 0
	if (power < 0.12):
		var x = null
		var z = null
		var end = 0.05
		if (cat and (cat.y < 0.02)):
			x = cat.x
			z = cat.z
			end = (1.02 if high else 0.52)
		else:
			var d = (max(0.6, (0.48 * sqrt(_sq((cat.x - eye[0])) + _sq((cat.z - eye[2]))))) if cat else (0.48 * min(2.3, max(1.1, ((1.0 * (eye[1] * h) / (-f[1])) if (f[1] < 0) else 9)))))
			var a = (atan2((cat.z - eye[2]), (cat.x - eye[0])) if cat else atan2(uz, ux))
			x = (eye[0] + (cos(a) * d))
			z = (eye[2] + (sin(a) * d))
			if (not cat):
				var ax = ((eye[0] + (ux * 2.3)) - from[0])
				var az = ((eye[2] + (uz * 2.3)) - from[2])
				var k = (1.0 * max(0.3, (((x - from[0]) * ux) + ((z - from[2]) * uz))) / max(0.1, sqrt(_sq(ax) + _sq(az))))
				x = (from[0] + (ax * k))
				z = (from[2] + (az * k))
		var far = sqrt(_sq((x - from[0])) + _sq((z - from[2])))
		var T = (0.80 if high else min(0.75, max(0.42, (0.34 + (0.17 * far)))))
		b.vx = (1.0 * (x - from[0]) / T)
		b.vz = (1.0 * (z - from[2]) / T)
		b.vy = (((((4.9 * T) * T) - from[1]) + end) / T)
	else:
		var speed = (2.3 + (3.4 * power))
		var d_2 = 3
		var to = [((eye[0] + (f[0] * d_2)) - from[0]), ((eye[1] + (f[1] * d_2)) - from[1]), ((eye[2] + (f[2] * d_2)) - from[2])]
		var l = sqrt(_sq(to[0]) + _sq(to[1]) + _sq(to[2]))
		b.vx = ((1.0 * to[0] / l) * speed)
		b.vz = ((1.0 * to[2] / l) * speed)
		b.vy = (((1.0 * to[1] / l) * speed) + 1.25)
	return null
func catPoint(cat = null, x = null, y = null, z = null) -> Variant:
	var cp = cos(cat.pitch)
	var sp = sin(cat.pitch)
	var u = ((cp * x) - (sp * (y - 0.17)))
	var v = (((sp * x) + (cp * (y - 0.17))) + 0.17)
	var ca = cos(cat.a)
	var sa = sin(cat.a)
	return [((cat.x + (ca * u)) - (sa * z)), (cat.y + v), ((cat.z + (sa * u)) + (ca * z))]
func catPaw(P = null, o = null, k = null, t = null, toe = null) -> Variant:
	var w = t[3]
	var i = 0
	while (i < 3):
		P[((o + 6) + i)] += ((t[i] - P[((o + 6) + i)]) * w)
		i += 1
	var el = bJoint(P[o], P[(o + 1)], P[(o + 6)], P[(o + 7)], 0.0573, 0.1146, (-1))
	P[(o + 3)] += ((el[0] - P[(o + 3)]) * w)
	P[(o + 4)] += ((el[1] - P[(o + 4)]) * w)
	P[(o + 5)] += ((((P[(o + 2)] + P[(o + 8)]) * 0.55) - P[(o + 5)]) * w)
	toe[k] += ((0.94 - toe[k]) * w)
	toe[(k + 1)] += (((-0.34) - toe[(k + 1)]) * w)
	return null
var HELD = [0.158, 0.05, 0]
var BRUSH = 0.045
func catSees(cat = null, x = null, z = null) -> Variant:
	return catClear(cat.x, cat.z, x, z, BRUSH)
func catHome(x = null, z = null) -> Variant:
	for n in CAT_PLACES.keys():
		var p = CAT_PLACES[n]
		if ((((not p.get("visit")) and (p.get("at")[1] == 0)) and (n != "party0")) and catClear(x, z, p.get("at")[0], p.get("at")[2])):
			return true
	return false
func gameNew(ball = null) -> Variant:
	return {"ball": ball, "do": "ready", "t": 0, "news": [], "slips": 0, "flies": false, "has": false, "way": null, "wayT": 0, "paw": 0, "crumbs": []}
func gameDo(g = null, what = null) -> Variant:
	g.do = what
	g.t = 0
	return null
func onFloor(cat = null) -> Variant:
	return ((cat.y < 0.02) and (((cat.mode == "rest") or (cat.mode == "play")) or ((cat.mode == "go") and (not (cat.leg and (cat.leg.get("how") == "jump"))))))
func gameOn(cat = null, ball = null) -> Variant:
	if cat.game:
		return cat.game
	cat.game = gameNew(ball)
	cat.mode = "play"
	cat.path = []
	cat.leg = null
	cat.greet = false
	cat.barred = false
	cat.purr = 0
	cat.talk = 0
	cat.asleep = false
	cat.wash = 0
	cat.hold = 0
	cat.crouch = 0
	cat.y = 0
	cat.paws = [[0, 0, 0, 0], [0, 0, 0, 0]]
	return cat.game
func woolReady(cat = null, ball = null) -> Variant:
	if cat.game:
		if (cat.game.get("do") != "ready"):
			cat.game.has = false
			gameDo(cat.game, "ready")
		return true
	if ((not onFloor(cat)) or (not catHome(cat.x, cat.z))):
		return false
	gameDo(gameOn(cat, ball), "ready")
	return true
func woolSeen(cat = null, ball = null, mind = "") -> Variant:
	if (not cat.game):
		if (not onFloor(cat)):
			return false
		var way = woolWay(ball)
		var end = _i(way, (way.size() - 1))
		if ((not catHome(cat.x, cat.z)) or (not (catClear(end[0], end[2], end[0], end[2]) or woolSpot(cat, end[0], end[2])))):
			return false
	var g = gameOn(cat, ball)
	g.ball = ball
	g.way = woolWay(ball)
	g.wayT = 0
	g.has = false
	g.slips = 0
	g.hop = null
	g.aim = null
	g.lost = 0
	g.dug = false
	gameDo(g, ("judge" if (mind == "watch") else "see"))
	if ((mind == "catch") or (mind == "flip")):
		g.hop = (woolHop(cat, g.get("way"), (mind == "flip")) if woolHop(cat, g.get("way"), (mind == "flip")) else (woolHop(cat, g.get("way"), false) if (mind == "flip") else null))
	return true
func woolSpot(cat = null, x = null, z = null) -> Variant:
	var best = null
	var least = 1e9
	for far in [0.21, 0.27, 0.33]:
		var i = 0
		while (i < 16):
			var a = (1.0 * (i * PI) / 8)
			var p = [(x + (cos(a) * far)), (z + (sin(a) * far))]
			if (not catClear(p[0], p[1], p[0], p[1])):
				i += 1
				continue
			var d = (sqrt(_sq((p[0] - cat.x)) + _sq((p[1] - cat.z))) + (0 if catSees(cat, p[0], p[1]) else 1))
			if (d < least):
				least = d
				best = p
			i += 1
		if best:
			return best
	return null
func gameWay(cat = null, to = null) -> Variant:
	if catSees(cat, to[0], to[1]):
		return to
	var here = []
	var there = []
	for n in CAT_PLACES.keys():
		var p = CAT_PLACES[n]
		if (p.get("visit") or (p.get("at")[1] != 0)):
			continue
		if catSees(cat, p.get("at")[0], p.get("at")[2]):
			here.append(p.get("at"))
		if catClear(p.get("at")[0], p.get("at")[2], to[0], to[1]):
			there.append(p.get("at"))
	var best = null
	var least = 1e9
	for a in here:
		for b in there:
			var d = ((sqrt(_sq((a[0] - cat.x)) + _sq((a[2] - cat.z))) + sqrt(_sq((b[0] - a[0])) + _sq((b[2] - a[2])))) + sqrt(_sq((to[0] - b[0])) + _sq((to[1] - b[2]))))
			if ((d < least) and ((a == b) or catClear(a[0], a[2], b[0], b[2]))):
				least = d
				best = (a if (sqrt(_sq((a[0] - cat.x)) + _sq((a[2] - cat.z))) > 0.08) else b)
	return ([best[0], best[2]] if best else best)
var HOP = {"tilt": 0.80, "at": [0.252, 0.176, 0]}
var FLIP = {"tilt": 2.05, "at": [0.205, 0.085, 0]}
func woolHop(cat = null, way = null, flip = null) -> Variant:
	var k = (FLIP if flip else HOP)
	var off = [((cos(k.get("tilt")) * k.get("at")[0]) - (sin(k.get("tilt")) * (k.get("at")[1] - 0.17))), (((sin(k.get("tilt")) * k.get("at")[0]) + (cos(k.get("tilt")) * (k.get("at")[1] - 0.17))) + 0.17)]
	var best = null
	var least = 1e9
	var i = 12
	while (i < min(way.size(), 90)):
		var p = way[i]
		var up = (p[1] - off[1])
		var t = (1.0 * i / 60)
		var dx = (p[0] - cat.x)
		var dz = (p[2] - cat.z)
		var d = sqrt(_sq(dx) + _sq(dz))
		if ((up < (0.42 if flip else 0.10)) or (up > 0.75)):
			i += 1
			continue
		var rise = sqrt(((2 * up) / 9.8))
		var a = atan2((way[0][2] - cat.z), (way[0][0] - cat.x))
		var x = (p[0] - (cos(a) * off[0]))
		var z = (p[2] - (sin(a) * off[0]))
		var go = sqrt(_sq((x - cat.x)) + _sq((z - cat.z)))
		if (((t < (rise + 0.13)) or (go > 0.62)) or (not catClear(cat.x, cat.z, x, z))):
			i += 1
			continue
		var land = [(x + ((x - cat.x) * 0.5)), (z + ((z - cat.z) * 0.5))]
		var end = (land if catClear(x, z, land[0], land[1]) else [x, z])
		var cost = (go + (abs((up - (0.62 if flip else 0.34))) * 0.6))
		if (cost < least):
			least = cost
			best = {"t": t, "rise": rise, "up": up, "at": [x, z], "end": end, "face": a, "flip": flip, "from": null, "k": k}
		i += 1
	return best
func woolPace(cat = null) -> Variant:
	var g = cat.game
	if ((((not g) or (g.get("do") != "hop")) or (not g.get("hop"))) or (not g.get("hop").get("flip"))):
		return 1
	var u = (1.0 * g.get("t") / g.get("hop").get("rise"))
	return (1 - ((0.62 * smooth01(((u - 0.45) / 0.3))) * (1 - smooth01(((u - 1.45) / 0.3)))))
func gameRun(cat = null, g = null, dt = null, x = null, z = null, stopAt = null, you = null, most = 2.7) -> Variant:
	var left = sqrt(_sq((x - cat.x)) + _sq((z - cat.z)))
	var want = atan2((z - cat.z), (x - cat.x))
	var err = abs(catOff(want, cat.a))
	cat.a = catTurn(cat.a, want, (dt * (13 if (left < 0.4) else 9)))
	var pace = ((most * max(0.12, (1 - (err / 1.2)))) * (min(1, (0.22 + (left * 1.9))) if stopAt else 1))
	cat.speed += ((pace - cat.speed) * min(1, (dt * 7)))
	var step_ = min(left, (cat.speed * dt))
	var nx = (cat.x + (cos(cat.a) * step_))
	var nz = (cat.z + (sin(cat.a) * step_))
	if catClear(nx, nz, nx, nz, BRUSH):
		cat.x = nx
		cat.z = nz
	else:
		var i = 0
		while (i < 9):
			var a = (want + (((1 if (i & 1) else (-1)) * ceil((1.0 * i / 2))) * 0.4))
			var px = (cat.x + (cos(a) * step_))
			var pz = (cat.z + (sin(a) * step_))
			if catClear(px, pz, px, pz, BRUSH):
				cat.x = px
				cat.z = pz
				break
			if (i == 8):
				cat.speed = 0
			i += 1
	if (you and (not (_n(you.get("sit")) > 0.1))):
		var ux = (cat.x - you.get("x"))
		var uz = (cat.z - you.get("z"))
		var d = (sqrt(_sq(ux) + _sq(uz)) if sqrt(_sq(ux) + _sq(uz)) else 1e-3)
		if (d < 0.30):
			var out = min(0.30, (d + (2.2 * dt)))
			var px_2 = (you.get("x") + ((1.0 * ux / d) * out))
			var pz_2 = (you.get("z") + ((1.0 * uz / d) * out))
			if catClear(px_2, pz_2, px_2, pz_2, BRUSH):
				cat.x = px_2
				cat.z = pz_2
	var fast = smooth01(((cat.speed - 1.0) / 0.8))
	g.stride = ((g.get("stride") if g.get("stride") else 0) + (((dt * 2) * PI) * (1.9 + (0.55 * cat.speed))))
	var s = sin(g.get("stride"))
	cat.gallop = fast
	cat.bound = g.get("stride")
	cat.y = ((0.030 * fast) * max(0, s))
	catGoes(cat, (step_ * (1 - (0.6 * fast))))
	return left
var AT_FEET = 0.80
var TRIES = ([0, 0.22, (-0.22), 0.45, (-0.45), 0.75, (-0.75), 1.1, (-1.1), 1.5, (-1.5)].map((func(a = null): return [a, 1])) + [[0, 1.3], [0.35, 1.3], [(-0.35), 1.3], [0.8, 1.3], [(-0.8), 1.3], [1.3, 1.3], [(-1.3), 1.3], [0.6, 0.7], [(-0.6), 0.7], [1.2, 0.7], [(-1.2), 0.7], [0.3, 1.2], [(-0.3), 1.2], [0.1, 1.35], [(-0.1), 1.35], [0.3, 1.05], [(-0.3), 1.05], [0.55, 1.45], [(-0.55), 1.45], [0.35, 1.5], [(-0.35), 1.5]])
func gameAim(cat = null, g = null, you = null) -> Variant:
	if not g.get("aim"): g.aim = {"n": 0, "best": null, "least": 1e9}
	var m = g.get("aim")
	if ((_n(m.get("n")) >= TRIES.size()) or (_n(m.get("least")) < 0.30)):
		return true
	var b = g.get("ball")
	var a0 = atan2((you.get("z") - b.get("z")), (you.get("x") - b.get("x")))
	var far = sqrt(_sq((you.get("x") - b.get("x"))) + _sq((you.get("z") - b.get("z"))))
	var was_1 = m.n
	m.n += 1
	var of_0 = TRIES[was_1]
	var side = _i(of_0, 0)
	var hard = _i(of_0, 1)
	var a = (a0 + side)
	if ((g.get("do") == "reach") and (cos((a - atan2((cat.z - b.get("z")), (cat.x - b.get("x"))))) > 0.55)):
		return false
	var v = min(3.9, (hard * sqrt(((2 * (b.get("grip") if b.get("grip") else 1.25)) * max(0.25, (far - AT_FEET))))))
	var c = _with(_with({}, b), {"vx": (cos(a) * v), "vz": (sin(a) * v), "vy": 0, "y": 0.05, "still": false})
	var i = 0
	while ((i < 200) and (not c.get("still"))):
		ballStep(c, (1.0 * 1 / 60))
		i += 1
	var off = abs((sqrt(_sq((c.get("x") - you.get("x"))) + _sq((c.get("z") - you.get("z")))) - AT_FEET))
	if (off < _n(m.get("least"))):
		m.least = off
		m.best = [a, v]
	return ((_n(m.get("n")) >= TRIES.size()) or (_n(m.get("least")) < 0.30))
func gameLeaps(cat = null, g = null, dt = null) -> Variant:
	var l = g.get("leap")
	var u = min(1, (1.0 * g.get("t") / l.get("T")))
	var arc = (0.07 + (0.13 * l.get("far")))
	g.flies = true
	cat.gallop = 0
	cat.a = catTurn(cat.a, l.get("a"), (dt * 12))
	cat.speed = 0
	cat.x = (l.get("from")[0] + ((l.get("to")[0] - l.get("from")[0]) * u))
	cat.z = (l.get("from")[2] + ((l.get("to")[1] - l.get("from")[2]) * u))
	cat.y = ((l.get("from")[1] * (1 - u)) + (((arc * 4) * u) * (1 - u)))
	cat.air = sin((PI * min(1, (u * 1.05))))
	cat.sit = catEase(cat.sit, 0, 12, dt)
	cat.pitch = (0.42 * cos((PI * u)))
	if (u < 1):
		return false
	cat.y = 0
	cat.land = 0.5
	cat.air = 0.25
	return true
func pawSet(cat = null, i = null, x = null, y = null, z = null, w = null) -> Variant:
	var p = cat.paws[i]
	p[0] = x
	p[1] = y
	p[2] = z
	p[3] = w
	return null
func catGame(cat = null, dt = null, you = null, random = null) -> Variant:
	var g = cat.game
	var b = g.get("ball")
	var out = {"look": {"at": [b.get("x"), b.get("y"), b.get("z")]}}
	var f_0 = func(to = null, rate = null):
		var was = cat.a
		cat.a = catTurn(cat.a, to, (dt * rate))
		var n = abs(catOff(cat.a, was))
		if (n > 1e-4):
			cat.phase += (dt * 9)
			out.gait = 0.6
		return abs(catOff(to, cat.a))
	var face = f_0
	b.pull = null
	g.t += dt
	g.wayT += dt
	g.flies = false
	if (g.get("do") != "ready"):
		cat.wag = catEase((cat.wag if cat.wag else 0), 0, 14, dt)
	var toWool = atan2((b.get("z") - cat.z), (b.get("x") - cat.x))
	var apart = sqrt(_sq((b.get("x") - cat.x)) + _sq((b.get("z") - cat.z)))
	var f_1 = func():
		cat.speed = 0
		cat.gallop = catEase((cat.gallop if cat.gallop else 0), 0, 14, dt)
		cat.y = catEase(cat.y, 0, 16, dt)
	var rests = f_1
	for p in cat.paws:
		p[3] = catEase(p[3], 0, 14, dt)
	if catHome(cat.x, cat.z):
		var l = _i(g.get("crumbs"), (g.get("crumbs").size() - 1))
		if ((not l) or (sqrt(_sq((l[0] - cat.x)) + _sq((l[1] - cat.z))) > 0.15)):
			g.crumbs = [[cat.x, cat.z]]
	else:
		if ((not g.get("crumbs").size()) or (sqrt(_sq((_i(g.get("crumbs"), (g.get("crumbs").size() - 1))[0] - cat.x)) + _sq((_i(g.get("crumbs"), (g.get("crumbs").size() - 1))[1] - cat.z))) > 0.10)):
			g.get("crumbs").append([cat.x, cat.z])
	if g.get("prey"):
		return catMouse(cat, g, dt, you, out, face, rests, toWool, apart)
	if (g.get("do") == "ready"):
		rests.call()
		face.call(toWool, 6)
		out.stalk = 1
		cat.wag = (0 if (_n(g.get("t")) < 0.3) else catEase((cat.wag if cat.wag else 0), (1 if g.get("eager") else 0.45), 5, dt))
		cat.crouch = (0.3 if (_n(g.get("t")) > 0.25) else 0.7)
	else:
		if (g.get("do") == "see"):
			rests.call()
			out.stalk = 0.6
			cat.crouch = 0
			if g.get("hop"):
				face.call(g.get("hop").get("face"), 11)
				if (_n(g.get("wayT")) >= (g.get("hop").get("t") - g.get("hop").get("rise"))):
					g.get("hop").from = [cat.x, cat.z]
					gameDo(g, "hop")
			else:
				face.call(toWool, 9)
				if (_n(g.get("t")) > 0.13):
					gameDo(g, "run")
		else:
			if (g.get("do") == "judge"):
				rests.call()
				out.sit = 1
				if (b.get("still") and (_n(g.get("t")) > 1.2)):
					g.said = ((g.get("said") if g.get("said") else 0) + dt)
					out.look = {"at": [you.get("x"), ((EYE + (you.get("y") if you.get("y") else 0)) - (you.get("sit") if you.get("sit") else 0)), you.get("z")]}
					if (_n(g.get("said")) > 0.7):
						g.said = 0
						g.get("news").append("watch")
						gameDo(g, "wait")
			else:
				if (g.get("do") == "run"):
					var w = g.get("way")
					var end = _i(w, (w.size() - 1))
					var now = wayAt(w, g.get("wayT"))
					if (sqrt(_sq((now[0] - b.get("x"))) + _sq((now[2] - b.get("z")))) > 0.05):
						g.way = woolWay(b)
						g.wayT = 0
					var to_2 = null
					var i = floor((g.get("wayT") * 60) + 0.5)
					while (i < g.get("way").size()):
						var p_2 = g.get("way")[i]
						var d = sqrt(_sq((p_2[0] - cat.x)) + _sq((p_2[2] - cat.z)))
						if ((p_2[1] < 0.16) and ((max(0, (d - 0.5)) / 2.3) <= ((1.0 * i / 60) - g.get("wayT")))):
							if catSees(cat, p_2[0], p_2[2]):
								to_2 = [p_2[0], p_2[2]]
							break
						i += 2
					if (not to_2):
						g.askIn = ((g.get("askIn") if g.get("askIn") else 0) - dt)
						if (((not g.get("via")) or (_n(g.get("askIn")) <= 0)) or (sqrt(_sq((g.get("via")[0] - cat.x)) + _sq((g.get("via")[1] - cat.z))) < 0.10)):
							var goal = ([end[0], end[2]] if catClear(end[0], end[2], end[0], end[2]) else woolSpot(cat, end[0], end[2]))
							g.goal = goal
							g.via = (gameWay(cat, goal) if goal else goal)
							g.askIn = 0.3
						to_2 = g.get("via")
					else:
						g.via = null
					var leap = null
					var T = 0.24
					while ((T < 0.46) and (not leap)):
						var p_3 = wayAt(g.get("way"), (g.get("wayT") + T))
						var d_2 = sqrt(_sq((p_3[0] - cat.x)) + _sq((p_3[2] - cat.z)))
						var a = atan2((p_3[2] - cat.z), (p_3[0] - cat.x))
						var far = (d_2 - HELD[0])
						if (((((p_3[1] > 0.12) or (far < 0.12)) or (far > 0.80)) or (abs((((((far - 0.12) / 0.68) * 0.20) + 0.24) - T)) > 0.025)) or (abs(catOff(a, cat.a)) > 0.45)):
							T += 0.02
							continue
						var x = (cat.x + (cos(a) * far))
						var z = (cat.z + (sin(a) * far))
						if (catSees(cat, x, z) and (not catThrough([cat.x, 0, cat.z], [x, 0, z], you))):
							leap = {"T": T, "far": far, "a": a, "from": [cat.x, cat.y, cat.z], "to": [x, z]}
						T += 0.02
					if leap:
						g.leap = leap
						gameDo(g, "leap")
					else:
						if ((b.get("still") and (apart < 0.60)) and (not catSees(cat, (b.get("x") - (cos(toWool) * HELD[0])), (b.get("z") - (sin(toWool) * HELD[0]))))):
							var p_4 = woolSpot(cat, b.get("x"), b.get("z"))
							if (p_4 and catSees(cat, p_4[0], p_4[1])):
								g.spot = p_4
								g.aim = null
								gameDo(g, "reach")
							else:
								if to_2:
									gameRun(cat, g, dt, to_2[0], to_2[1], false, you)
								else:
									g.lost += dt
						else:
							if (b.get("still") and (apart < 0.30)):
								rests.call()
								if (face.call(toWool, 9) < 0.2):
									g.has = true
									g.grab = 0
									g.get("news").append("pin")
									gameDo(g, "pin")
							else:
								if to_2:
									gameRun(cat, g, dt, to_2[0], to_2[1], ((to_2 != g.get("via")) if b.get("still") else b.get("still")), you)
								else:
									g.lost += dt
					out.gait = 1
					if ((_n(g.get("t")) > 7) or (_n(g.get("lost")) > 0.5)):
						gameDo(g, "lost")
				else:
					if (g.get("do") == "leap"):
						var l_2 = g.get("leap")
						if gameLeaps(cat, g, dt):
							if ((_n(g.get("slips")) < 2) and (random.call() < (0.12 if g.get("slips") else 0.30))):
								var a_2 = (l_2.get("a") + (((-1) if (random.call() < 0.5) else 1) * (0.35 + (random.call() * 0.5))))
								var v = (1.5 + (random.call() * 0.7))
								b.vx = (cos(a_2) * v)
								b.vz = (sin(a_2) * v)
								b.vy = (0.7 + (random.call() * 0.5))
								b.still = false
								b.due = 0
								g.slips += 1
								g.way = woolWay(b)
								g.wayT = 0
								g.get("news").append("slip")
								gameDo(g, "skid")
							else:
								g.has = true
								g.grab = 0
								g.get("news").append("pin")
								gameDo(g, "pin")
					else:
						if (g.get("do") == "skid"):
							rests.call()
							out.stalk = 0.7
							if (_n(g.get("t")) > 0.20):
								face.call(toWool, 9)
								if (_n(g.get("t")) > 0.30):
									gameDo(g, "run")
						else:
							if (g.get("do") == "hop"):
								var j = g.get("hop")
								var k = j.get("k")
								var up = (_n(g.get("t")) < _n(j.get("rise")))
								var down = sqrt(((2 * j.get("up")) / 9.8))
								var v_2 = ((1.0 * g.get("t") / j.get("rise")) if up else min(1, (1.0 * (g.get("t") - j.get("rise")) / down)))
								g.flies = true
								cat.a = catTurn(cat.a, j.get("face"), (dt * 12))
								var A = (j.get("from") if up else j.get("at"))
								var B = (j.get("at") if up else j.get("end"))
								cat.x = (A[0] + ((B[0] - A[0]) * v_2))
								cat.z = (A[1] + ((B[1] - A[1]) * v_2))
								cat.y = ((j.get("up") * (1 - ((1 - v_2) * (1 - v_2)))) if up else (j.get("up") * (1 - (v_2 * v_2))))
								cat.pitch = (((k.get("tilt") * smooth01(v_2)) * ((0.5 + (0.5 * v_2)) if j.get("flip") else 1)) if up else ((k.get("tilt") + (((2 * PI) - k.get("tilt")) * sin((1.0 * (v_2 * PI) / 2)))) if j.get("flip") else (k.get("tilt") * (1 - smooth01((v_2 * 1.15))))))
								var open = sin((PI * min(1, ((v_2 * 0.5) if up else (0.5 + (v_2 * 0.5))))))
								cat.air = (0.75 * open)
								cat.sit = catEase(cat.sit, 0, 12, dt)
								var reach = (smooth01((v_2 * 1.6)) if up else (1 - (0.0 * v_2)))
								var wide = (0.049 if g.get("has") else (0.049 + (0.040 * (1 - smooth01(((v_2 - 0.75) / 0.25))))))
								var i_2 = 0
								while (i_2 < 2):
									pawSet(cat, i_2, k.get("at")[0], k.get("at")[1], (((-1) if i_2 else 1) * wide), reach)
									i_2 += 1
								out.look = ({"yaw": 0, "nod": 0.25} if j.get("flip") else {"at": [b.get("x"), b.get("y"), b.get("z")]})
								var hp = catPoint(cat, k.get("at")[0], k.get("at")[1], 0)
								if ((not g.get("has")) and ((not up) or ((v_2 > 0.6) and (sqrt(_sq((b.get("x") - hp[0])) + _sq((b.get("y") - hp[1])) + _sq((b.get("z") - hp[2]))) < 0.075)))):
									g.has = true
									g.grab = 0
									g.get("news").append("catch")
								if ((not up) and (v_2 >= 1)):
									cat.y = 0
									cat.pitch = 0
									cat.air = 0.2
									cat.land = 0.8
									g.proud = 1
									if j.get("flip"):
										g.get("news").append("flip")
									gameDo(g, "pin")
							else:
								if (g.get("do") == "pin"):
									rests.call()
									out.stalk = (0.75 if ((_n(g.get("t")) < 0.22) or (not g.get("proud"))) else 0)
									if (g.get("proud") and (_n(g.get("t")) > 0.22)):
										out.sit = 1
										out.look = {"at": [you.get("x"), ((EYE + (you.get("y") if you.get("y") else 0)) - (you.get("sit") if you.get("sit") else 0)), you.get("z")]}
									if ((not g.get("proud")) or (_n(g.get("t")) < 0.22)):
										var i_3 = 0
										while (i_3 < 2):
											pawSet(cat, i_3, (HELD[0] - 0.012), 0.104, (((-1) if i_3 else 1) * 0.022), min(1, (g.get("t") * 14)))
											i_3 += 1
									var ready = gameAim(cat, g, you)
									if ((_n(g.get("t")) > (1.35 if g.get("proud") else 0.34)) and ready):
										g.proud = 0
										if (((not g.get("keep")) and (not g.get("dug"))) and (random.call() < 0.6)):
											g.dug = true
											g.hook = (0 if (random.call() < 0.5) else 1)
											g.get("news").append("dig")
											gameDo(g, "dig")
										else:
											if g.get("keep"):
												gameDo(g, "keep")
												g.get("news").append("keep")
											else:
												gameDo(g, "turn")
								else:
									if (g.get("do") == "dig"):
										rests.call()
										out.stalk = 0.85
										var s = (sin((g.get("t") * 15)) * (1 - smooth01(((g.get("t") - 0.85) / 0.2))))
										var u = max(0, min(1, ((g.get("t") - 1.0) / 0.75)))
										var up_2 = sin((PI * smooth01(u)))
										g.side = (0.010 * s)
										var i_4 = 0
										while (i_4 < 2):
											if ((i_4 == g.get("hook")) and (_n(g.get("t")) > 0.95)):
												var at = [((HELD[0] + 0.050) + (0.020 * up_2)), (0.045 + (0.095 * up_2)), (((-1) if i_4 else 1) * (0.030 + (0.030 * up_2)))]
												pawSet(cat, i_4, at[0], at[1], at[2], 0.95)
												if (u < 0.80):
													b.pull = catPoint(cat, (at[0] + 0.012), (at[1] - 0.008), at[2])
													if (u > 0.05):
														out.look = {"at": b.get("pull")}
											else:
												pawSet(cat, i_4, ((HELD[0] - 0.012) + ((0.030 * s) * (1 if i_4 else (-1)))), (0.092 + (0.034 * max(0, ((1 if i_4 else (-1)) * s)))), (((-1) if i_4 else 1) * 0.026), 0.95)
											i_4 += 1
										if (_n(g.get("t")) > 1.9):
											gameDo(g, "turn")
									else:
										if (g.get("do") == "turn"):
											rests.call()
											out.stalk = 0.45
											var far_2 = sqrt(_sq((you.get("x") - b.get("x"))) + _sq((you.get("z") - b.get("z"))))
											pawSet(cat, 0, HELD[0], 0.06, 0.055, 0.8)
											pawSet(cat, 1, HELD[0], 0.06, (-0.055), 0.8)
											if (face.call((g.get("aim").get("best")[0] if g.get("aim").get("best") else atan2((you.get("z") - cat.z), (you.get("x") - cat.x))), 6.5) < 0.06):
												if ((far_2 < 0.95) or (not g.get("aim").get("best"))):
													g.has = false
													b.y = 0.05
													g.get("news").append("back")
													gameDo(g, "wait")
												else:
													g.paw = (0 if (random.call() < 0.5) else 1)
													gameDo(g, "bat")
											if (_n(g.get("t")) > 1.6):
												gameDo(g, "bat")
										else:
											if (g.get("do") == "reach"):
												var p_5 = g.get("spot")
												var near = sqrt(_sq((p_5[0] - cat.x)) + _sq((p_5[1] - cat.z)))
												if ((near > 0.02) and (_n(g.get("t")) < 4)):
													gameRun(cat, g, dt, p_5[0], p_5[1], true, you)
													out.gait = 1
												else:
													rests.call()
													out.stalk = 0.5
													if ((face.call(toWool, 7) < 0.06) and gameAim(cat, g, you)):
														if (not g.get("aim").get("best")):
															gameDo(g, "lost")
														else:
															g.paw = (1 if (catOff(g.get("aim").get("best")[0], cat.a) > 0) else 0)
															gameDo(g, "bat")
											else:
												if (g.get("do") == "bat"):
													rests.call()
													out.stalk = 0.35
													var u_2 = (g.get("t") / 0.34)
													var side = ((-1) if g.get("paw") else 1)
													var reach_2 = min(0.215, max(HELD[0], apart))
													var back = smooth01((u_2 / 0.45))
													var hit = smooth01(((u_2 - 0.45) / 0.22))
													var off = (1 - smooth01(((u_2 - 0.80) / 0.20)))
													pawSet(cat, g.get("paw"), (((reach_2 - 0.075) * (1 - hit)) + ((reach_2 + 0.030) * hit)), (0.045 + ((0.075 * back) * (1 - hit))), (side * (0.050 - (0.030 * hit))), (min(1, (u_2 * 6)) * off))
													if ((u_2 > 0.58) and (not g.get("gone"))):
														g.gone = true
														g.has = false
														var a_3 = ((g.get("aim").get("best") if g.get("aim") else g.get("aim")) if (g.get("aim") and g.get("aim").get("best")) else [cat.a, 1.6])
														b.vx = (cos(a_3[0]) * a_3[1])
														b.vz = (sin(a_3[0]) * a_3[1])
														b.vy = 0
														b.y = 0.05
														b.still = false
														b.due = 0
														g.get("news").append("back")
													if (u_2 >= 1):
														g.gone = false
														gameDo(g, "wait")
												else:
													if (g.get("do") == "wait"):
														rests.call()
														face.call(atan2((you.get("z") - cat.z), (you.get("x") - cat.x)), 3)
														if (_n(g.get("t")) > 0.5):
															out.sit = 1
														else:
															out.stalk = 0.3
														if ((b.get("still") and (_n(g.get("t")) > 1.4)) and (fmod(g.get("t"), 3) > 1.1)):
															out.look = {"at": [you.get("x"), (((EYE + (you.get("y") if you.get("y") else 0)) - (you.get("sit") if you.get("sit") else 0)) - (you.get("low") if you.get("low") else 0)), you.get("z")]}
														if (((not g.get("asked")) and b.get("still")) and (_n(g.get("t")) > 6)):
															g.asked = true
															g.get("news").append("ask")
														if (_n(g.get("t")) > 15):
															g.get("news").append("bored")
															gameDo(g, "over")
													else:
														if (g.get("do") == "keep"):
															rests.call()
															out.lie = 1
															var s_2 = (sin((g.get("t") * 7.5)) * (1 - smooth01(((g.get("t") - 1.6) / 0.8))))
															g.side = (0.026 * s_2)
															var i_5 = 0
															while (i_5 < 2):
																pawSet(cat, i_5, 0.186, (0.030 + (0.030 * max(0, ((1 if i_5 else (-1)) * s_2)))), ((((-1) if i_5 else 1) * 0.052) + g.get("side")), ((smooth01((g.get("t") * 3)) * 0.95) * (1 - smooth01(((g.get("t") - 1.9) / 0.6)))))
																i_5 += 1
															if (_n(g.get("t")) > 1.2):
																out.look = {"at": [you.get("x"), ((EYE + (you.get("y") if you.get("y") else 0)) - (you.get("sit") if you.get("sit") else 0)), you.get("z")]}
															if (_n(g.get("t")) > 2.6):
																gameDo(g, "over")
														else:
															if (g.get("do") == "lost"):
																rests.call()
																out.sit = 1
																if (_n(g.get("t")) > 0.6):
																	g.get("news").append("lost")
																	gameDo(g, "over")
															else:
																rests.call()
	if (((not g.get("flies")) and (g.get("do") != "run")) and (g.get("do") != "reach")):
		cat.air = min(cat.air, 0.3)
	if g.get("has"):
		var k_2 = (g.get("hop").get("k").get("at") if (g.get("do") == "hop") else ([(HELD[0] + (0.056 * smooth01((g.get("t") * 2.5)))), 0.05, 0] if (g.get("do") == "keep") else HELD))
		var p_6 = ([b.get("x"), b.get("y"), b.get("z")] if (g.get("do") == "over") else catPoint(cat, k_2[0], k_2[1], ((g.get("side") if g.get("side") else 0) if ((g.get("do") == "keep") or (g.get("do") == "dig")) else 0)))
		g.grab = min(1, ((g.get("grab") if g.get("grab") else 0) + (dt / 0.09)))
		var x_2 = (b.get("x") + ((p_6[0] - b.get("x")) * g.get("grab")))
		var z_2 = (b.get("z") + ((p_6[2] - b.get("z")) * g.get("grab")))
		ballRolls(b, (x_2 - b.get("x")), (z_2 - b.get("z")))
		b.x = x_2
		b.z = z_2
		b.y = max(0.05, (b.get("y") + ((p_6[1] - b.get("y")) * g.get("grab"))))
		b.vz = 0
		b.vy = b.vz
		b.vx = b.vy
		b.still = true
	return out
func mouseSeen(cat = null, m = null, miss = false) -> Variant:
	if (((cat.game or (not onFloor(cat))) or (not catHome(cat.x, cat.z))) or (not gameWay(cat, [m.get("x"), m.get("z")]))):
		return false
	var g = gameOn(cat, m)
	g.prey = true
	g.miss = miss
	g.crumbs = []
	g.via = null
	gameDo(g, "spot")
	return true
var WATCH = [(-2.20), 1.01]
func catMouse(cat = null, g = null, dt = null, you = null, out = null, face = null, rests = null, to = null, apart = null) -> Variant:
	var m = g.get("ball")
	var eyes = [you.get("x"), ((EYE + (you.get("y") if you.get("y") else 0)) - (you.get("sit") if you.get("sit") else 0)), you.get("z")]
	var loose = ((m.get("do") == "eat") or (m.get("do") == "dash"))
	var f_0 = func(x = null, z = null, most = null, stop = null):
		g.askIn = ((g.get("askIn") if g.get("askIn") else 0) - dt)
		if (((not g.get("via")) or (_n(g.get("askIn")) <= 0)) or (sqrt(_sq((g.get("via")[0] - cat.x)) + _sq((g.get("via")[1] - cat.z))) < 0.10)):
			g.via = gameWay(cat, [x, z])
			g.askIn = 0.3
		out.gait = 1
		if g.get("via"):
			g.lost = 0
			return gameRun(cat, g, dt, g.get("via")[0], g.get("via")[1], ((sqrt(_sq((g.get("via")[0] - x)) + _sq((g.get("via")[1] - z))) < 0.02) if stop else stop), you, most)
		g.lost = ((g.get("lost") if g.get("lost") else 0) + dt)
		return 9
	var goes = f_0
	if ((not loose) and (((g.get("do") == "spot") or (g.get("do") == "creep")) or (g.get("do") == "wiggle"))):
		g.via = null
		gameDo(g, "chase")
	if (g.get("do") == "spot"):
		rests.call()
		out.stalk = 0.55
		cat.crouch = 0
		face.call(to, 5)
		if (_n(g.get("t")) > 0.7):
			gameDo(g, "creep")
	else:
		if (g.get("do") == "creep"):
			cat.crouch = 0
			out.stalk = (1 if (apart < 1.5) else 0.6)
			if (((m.get("do") == "eat") and (apart < 0.66)) and catSees(cat, m.get("x"), m.get("z"))):
				rests.call()
				if (face.call(to, 7) < 0.12):
					gameDo(g, "wiggle")
			else:
				if ((m.get("do") == "dash") and (apart < 0.75)):
					rests.call()
					face.call(to, 7)
				else:
					goes.call(m.get("x"), m.get("z"), (1.0 if (apart > 1.5) else 0.62), false)
			if ((_n(g.get("t")) > 14) or (_n(g.get("lost")) > 0.5)):
				gameDo(g, "lost")
		else:
			if (g.get("do") == "wiggle"):
				rests.call()
				face.call(to, 7)
				out.stalk = 1
				cat.crouch = 0.3
				cat.wag = catEase((cat.wag if cat.wag else 0), 1, 5, dt)
				if (_n(g.get("t")) > 0.95):
					var far = max(0.10, (apart - HELD[0]))
					var x_2 = (cat.x + (cos(to) * far))
					var z_2 = (cat.z + (sin(to) * far))
					cat.crouch = 0
					if catThrough([cat.x, 0, cat.z], [x_2, 0, z_2], you):
						m.scared = true
						g.via = null
						gameDo(g, "lost")
					else:
						g.leap = {"T": (0.24 + ((max(0, (far - 0.12)) / 0.68) * 0.20)), "far": far, "a": to, "from": [cat.x, cat.y, cat.z], "to": [x_2, z_2]}
						if g.get("miss"):
							g.get("news").append("bolt")
						gameDo(g, "leap")
			else:
				if (g.get("do") == "leap"):
					if gameLeaps(cat, g, dt):
						if g.get("miss"):
							g.get("news").append("missed")
							g.via = null
							gameDo(g, "chase")
						else:
							g.has = true
							g.grab = 0
							m.do = "held"
							m.t = 0
							g.get("news").append("caught")
							gameDo(g, "hold")
				else:
					if (g.get("do") == "hold"):
						rests.call()
						out.stalk = 0.7
						cat.wag = catEase((cat.wag if cat.wag else 0), 0.35, 5, dt)
						var i = 0
						while (i < 2):
							pawSet(cat, i, (HELD[0] - 0.012), 0.050, (((-1) if i else 1) * 0.020), min(1, (g.get("t") * 14)))
							i += 1
						if ((_n(g.get("t")) > 0.9) and (_n(g.get("t")) < 2.7)):
							out.look = {"at": eyes}
						if (_n(g.get("t")) > 3.4):
							g.has = false
							m.do = "free"
							m.t = 0
							g.get("news").append("let")
							gameDo(g, "let")
					else:
						if (g.get("do") == "let"):
							rests.call()
							out.sit = 1
							if (m.get("do") == "home"):
								out.look = {"at": eyes}
								g.said = ((g.get("said") if g.get("said") else 0) + dt)
							if ((_n(g.get("said")) > 1.2) or (_n(g.get("t")) > 11)):
								gameDo(g, "over")
						else:
							if (g.get("do") == "chase"):
								var left = goes.call(WATCH[0], WATCH[1], 1.5, true)
								if (left < 0.05):
									gameDo(g, "stare")
								else:
									if ((_n(g.get("t")) > 6) or (_n(g.get("lost")) > 0.5)):
										gameDo(g, "over")
							else:
								if (g.get("do") == "stare"):
									rests.call()
									var hole = [(-2.64), 0.03, (-0.20)]
									face.call(atan2((hole[2] - cat.z), (hole[0] - cat.x)), 6)
									out.look = {"at": hole}
									if (_n(g.get("t")) < 2.2):
										out.stalk = 0.8
									else:
										out.sit = 1
									if (_n(g.get("t")) > 4.2):
										out.look = {"at": eyes}
									if (_n(g.get("t")) > 5.6):
										gameDo(g, "over")
								else:
									if (g.get("do") == "lost"):
										rests.call()
										out.sit = 1
										if (_n(g.get("t")) > 0.8):
											gameDo(g, "over")
									else:
										rests.call()
	if (not g.get("flies")):
		cat.air = min(cat.air, 0.3)
	if g.get("has"):
		var p = catPoint(cat, HELD[0], 0, 0)
		g.grab = min(1, ((g.get("grab") if g.get("grab") else 0) + (dt / 0.08)))
		m.x += ((p[0] - m.get("x")) * g.get("grab"))
		m.z += ((p[2] - m.get("z")) * g.get("grab"))
		m.a = catTurn(m.get("a"), cat.a, (dt * 9))
	return out
func woolOver(cat = null) -> Variant:
	var g = cat.game
	if (not g):
		return null
	if g.get("ball"):
		g.get("ball").pull = null
	var lies = ((g.get("do") == "over") and (cat.lie > 0.5))
	var out = g.get("crumbs")
	var b = g.get("ball")
	var hers = ((((not g.get("prey")) and (not (not g.get("has")))) and (not (not b))) and (sqrt(_sq((b.get("x") - cat.x)) + _sq((b.get("z") - cat.z))) < 0.3))
	cat.game = null
	cat.paws = null
	cat.gallop = 0
	cat.wag = 0
	cat.bout = null
	cat.clawed = false
	cat.leaves = false
	cat.crouch = 0
	cat.speed = 0
	cat.y = 0
	cat.pitch = 0
	cat.air = 0
	cat.path = []
	cat.leg = null
	cat.greet = false
	cat.hurry = false
	cat.fast = false
	if ((not catHome(cat.x, cat.z)) and out.size()):
		var dx = (out[0][0] - cat.x)
		var dz = (out[0][1] - cat.z)
		cat.x += dx
		cat.z += dz
		if hers:
			b.x += dx
			b.z += dz
	CAT_PLACES.get("here").at = [cat.x, 0, cat.z]
	cat.place = "here"
	cat.mode = "rest"
	cat.restT = 0
	cat.pose = ("lie" if lies else "sit")
	cat.wait = 10
	return null
