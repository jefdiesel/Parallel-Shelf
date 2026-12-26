extends RefCounted
# The rules of the dartboard, as in the app's darts.mjs.
const BEDS := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
const BOARD := Vector3(-2.945, 1.73, 1.575)
const FACE := 0.018
const MISS := {"n": 0, "m": 0, "value": 0, "name": "Miss"}
const HERS := 0.0085
const IDLY := 0.026
const HERS_FIRST := 0.016
const HERS_LOOSE := 0.020
static var ones := range(20, 0, -1).map(func(n): return named(n, 1))
static var twos := [20, 16, 18, 12, 10, 8, 14, 6, 4, 2, 19, 17, 15, 13, 11, 9, 7, 5, 3, 1].map(func(n): return named(n, 2))
static var threes := range(20, 0, -1).map(func(n): return named(n, 3))

static func named(n: int, m: int) -> Dictionary:
	return {"n": n, "m": m, "value": n * m, "name": ("Bull" if m == 2 else "25") if n == 25 else ("T" if m == 3 else "D" if m == 2 else "") + str(n)}

static func hit(u: float, v: float) -> Dictionary:
	var r := sqrt(u * u + v * v)
	if r <= 0.00635: return named(25, 2)
	if r <= 0.0159: return named(25, 1)
	if r > 0.170: return MISS
	return named(BEDS[posmod(floori(atan2(u, v) / (PI / 10) + 0.5), 20)], 2 if r >= 0.162 else 3 if r >= 0.099 and r <= 0.107 else 1)

static func middle(h: Dictionary) -> Vector2:
	if h.n == 25: return Vector2(0, 0.0 if h.m == 2 else 0.011)
	var a := BEDS.find(h.n) * PI / 10
	var r := 0.103 if h.m == 3 else 0.166 if h.m == 2 else 0.134
	return Vector2(sin(a) * r, cos(a) * r)

static func new_game(from: int, with_her: bool) -> Dictionary:
	return {"from": from, "double": from == 501, "her": with_her, "left": [from, from], "who": 0, "turn": [], "begun": from, "count": [0, 0], "lines": [[], []], "over": false, "bust": false, "winner": -1}

static func threw(g: Dictionary, h: Dictionary) -> Dictionary:
	if g.over or g.winner >= 0: return g
	var w: int = g.who
	var left: int = g.left[w] - h.value
	var n := g.duplicate(true)
	n.turn.append(h)
	n.count[w] += 1
	if left == 0 and (not g.double or h.m == 2):
		n.left[w] = 0
		n.winner = w
		n.over = true
	elif left < (2 if g.double else 1):
		n.left[w] = g.begun
		n.bust = true
		n.over = true
	else:
		n.left[w] = left
		n.over = n.turn.size() == 3
	if n.over: n.lines[w].append(n.left[w])
	return n

static func next_turn(g: Dictionary) -> Dictionary:
	if not g.over or g.winner >= 0: return g
	var n := g.duplicate(true)
	n.who = 1 - g.who if g.her else g.who
	n.merge({"turn": [], "begun": g.left[n.who], "over": false, "bust": false}, true)
	return n

static func total(g: Dictionary) -> int: return g.turn.reduce(func(s, h): return s + h.value, 0)

# the way to nothing with the darts that are left of the turn, or nothing
static func finish(left: int, darts: int, double: bool) -> Array:
	var bull := [named(25, 2)]
	var last: Array = twos + bull if double else ones + [named(25, 1)] + twos + threes + bull
	var first: Array = ones + threes + [named(25, 1)] + bull + twos
	var by := {}
	for h in last: if not by.has(h.value): by[h.value] = h
	if left < 1 or darts < 1: return []
	if by.has(left): return [by[left]]
	if darts > 1:
		for a in first: if by.has(left - a.value): return [a, by[left - a.value]]
	if darts > 2:
		for a in threes + first:
			for b in first: if by.has(left - a.value - b.value): return [a, b, by[left - a.value - b.value]]
	return []

static func shake(held: float) -> float: return 0.030 if held < 0 else 0.030 - 0.024 * smoothstep(0.0, 0.9, held) + 0.018 * smoothstep(2.4, 6.0, held)
static func sway(t: float, held: float) -> Vector2:
	var a := shake(held) / 1.5
	return Vector2(a * (sin(1.9 * t) + 0.5 * sin(3.1 * t + 1)), a * (cos(1.6 * t + 0.4) + 0.4 * sin(4.3 * t)))
static func scatter(size: float, random := randf) -> Vector2:
	var r: float = size * sqrt(-2 * log(1 - random.call() * 0.999))
	var a: float = 2 * PI * random.call()
	return Vector2(r * cos(a), r * sin(a))
static func her_next(hers: float, you_won: bool) -> float: return clampf((hers if hers > 0 else HERS_FIRST) * (0.92 if you_won else 1.08), HERS, HERS_LOOSE)
static func her_dart(g: Dictionary, random := randf, hers := HERS) -> Vector2:
	var way := finish(g.left[1], 3 - g.turn.size(), g.double)
	var at := middle(named(20, 3) if way.is_empty() else way[0])
	return at + scatter(IDLY if random.call() < 1.0 / 15 else hers, random)
static func in_board(u: float, v: float) -> Vector3: return Vector3(BOARD.x - FACE, BOARD.y + v, BOARD.z - u)
static func flight(from: Vector3, to: Vector3, k: float, rise := 0.30) -> Vector3: return from.lerp(to, k) + Vector3(0, rise * k * (1 - k), 0)
