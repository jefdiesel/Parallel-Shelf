extends Node3D
# The dartboard: its sisal, the darts, the chalk on its two slates, and the game from the line in the floor, alone or against
# Bagira. The rules are in darts_rules.gd; hand, turns and words go as in the app's Darts.qml. Her two bowls below it are here too:
# they are round, and round things are not on the recorded sheets.
const Game := preload("res://darts_rules.gd")
const SPOT := {"x": -0.46, "z": 1.575, "yaw": PI / 2, "pitch": 0.080}
const VIEW := 0.262                                     # half the height you see, a metre off
const CHALK := Color(1, 1, 1)
var main: Node3D
var on := false                                         # you stand at the line and play
var there := 0.0                                        # 0 .. 1: how far you have come to it
var from: Vector4
var game := Game.new_game(301, false)
var best := {}                                          # your fewest darts for each game, and how well she throws ("hers")
var leaders := []                                       # the leaderboard of 501
var stage := []                                         # the three darts
var spots := [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO] # each: the place of its point, and how its tail stands (and 10 more: hers)
var clock := 0.0
var held := -1.0                                        # for how long your dart has been drawn back; -1: not
var draw := 0.0
var aim_at := Vector2.ZERO
var flying := {}
var wait := 0.0
var said := ""
var idle := 0.0
var words := ""                                         # what she has to say about it
var words_t := 0.0
var next_words := []
var used := {}
var once := {}
var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://comebacks.json"))
var her_there := false
var her_t := 0.0
var her_ask := 0.0
var board: MeshInstance3D
var slates := []
var sight: Control
var card: Control
var worth := {"text": "", "t": 9.0, "u": 0.0, "v": 0.0}
var thud: AudioStreamPlayer3D
var light: Texture2D

func setup(room: Node3D) -> void:
	main = room
	light = main.boards.light
	board = _thing(_disc(), 0)
	board.material_override.set_shader_parameter("page", _numbers())
	for k in 3:
		stage.append(_thing(_dart(), 2))
		stage[k].visible = false
	for k in 2: slates.append(_slate(Game.BOARD.z + (0.4215 if k == 0 else -0.4215)))
	for food in [false, true]:
		var at := Vector3(-2.845, 0.034, 1.495 if food else 1.285)
		var b := _thing(_bowl(0.009 + 0.027 * 0.4 if food else 0.037), 3)
		b.position = at
		b.material_override.set_shader_parameter("mid", at)
		b.material_override.set_shader_parameter("food", food)
	thud = AudioStreamPlayer3D.new()
	thud.position = Game.BOARD
	thud.unit_size = 2.2
	add_child(thud)
	sight = Control.new()
	sight.set_anchors_preset(Control.PRESET_FULL_RECT)
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sight.draw.connect(_sight)
	sight.visible = false
	main.hint.get_parent().add_child(sight)
	card = main.Slip.new(main.shelf.letters, 26.0)
	main.hint.get_parent().add_child(card)
	main.line_.over.append(card)
	_chalk()

# --- what they are made of. UV.x: how far along; UV.y: which part it is (thing.gdshader)
func _thing(mesh: Mesh, what: int, shader := "res://thing.gdshader") -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = load(shader)
	m.set_shader_parameter("lightTex", light)
	m.set_shader_parameter("what", what)
	o.material_override = m
	add_child(o)
	return o

# a ring between two circles round the axis `a`, each {at along it, radius}; the normal leans as the wall does
func _ring(s: SurfaceTool, a: Basis, p0: Vector2, p1: Vector2, part: float, n: int, flat := Vector2.INF) -> void:
	var d := p1 - p0
	var lean := Vector2(-d.y, d.x).normalized() if flat == Vector2.INF else flat      # x along the axis, y outwards
	for k in n:
		for c in [[p0, k], [p1, k], [p1, k + 1], [p0, k], [p1, k + 1], [p0, k + 1]]:
			var w: float = c[1] * TAU / n
			var out := a.y * cos(w) + a.z * sin(w)
			s.set_normal((a.x * lean.x + out * lean.y).normalized())
			s.set_uv(Vector2(c[0].x, part))
			s.add_vertex(a.x * c[0].x + out * c[0].y)

func _disc() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ring(s, Basis(), Vector2(0, 0), Vector2(0, 0.2255), 0, 96, Vector2(1, 0))
	_ring(s, Basis(), Vector2(-0.035, 0.2255), Vector2(0, 0.2255), 1, 96)
	var m := s.commit()
	return _moved(m, Game.BOARD)

func _moved(m: ArrayMesh, by: Vector3) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.append_from(m, 0, Transform3D(Basis(), by))
	return s.commit()

func _dart() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in [[0.0, 0.0006, 0.032, 0.0013, 0], [0.032, 0.0020, 0.040, 0.0036, 1], [0.040, 0.0036, 0.084, 0.0034, 1], [0.084, 0.0022, 0.126, 0.0022, 2]]:
		_ring(s, Basis(), Vector2(p[0], p[1]), Vector2(p[2], p[3]), p[4], 16)
	_ring(s, Basis(), Vector2(0.032, 0.0), Vector2(0.032, 0.0020), 1, 16, Vector2(-1, 0))
	_ring(s, Basis(), Vector2(0.084, 0.0034), Vector2(0.084, 0.0), 1, 16, Vector2(1, 0))
	_ring(s, Basis(), Vector2(0.126, 0.0022), Vector2(0.126, 0.0), 2, 16, Vector2(1, 0))
	for side in [[Vector3.UP, Vector3.BACK], [Vector3.BACK, Vector3.UP]]:                        # the flights, crossed
		var wide := func(u: float) -> float: return 0.019 * smoothstep(0.0, 0.45, u) * (1.0 - 0.30 * smoothstep(0.82, 1.0, u))
		for k in 16:
			for c in [[k, -1], [k + 1, -1], [k + 1, 1], [k, -1], [k + 1, 1], [k, 1]]:
				var u: float = c[0] / 16.0
				s.set_normal(side[1])
				s.set_uv(Vector2(0.112 + 0.045 * u, 3))
				s.add_vertex(Vector3(0.112 + 0.045 * u, 0, 0) + side[0] * wide.call(u) * c[1])
	return s.commit()

func _bowl(level: float) -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Basis(Vector3.UP, Vector3.RIGHT, Vector3.BACK)
	var k := (0.073 - 0.050) / 0.048
	_ring(s, up, Vector2(0, 0.050), Vector2(0.048, 0.073), 0, 64)
	for i in 6:                                         # the rim, rolled
		var a := i * PI / 6
		var b := (i + 1) * PI / 6
		_ring(s, up, Vector2(0.048 + 0.0025 * sin(a), 0.069 + 0.004 * cos(a)), Vector2(0.048 + 0.0025 * sin(b), 0.069 + 0.004 * cos(b)), 3, 64)
	_ring(s, up, Vector2(0.048, 0.065), Vector2(level, 0.050 + k * level - 0.008), 2, 64)
	_ring(s, up, Vector2(level, 0.050 + k * level - 0.008), Vector2(level, 0.0), 1, 64, Vector2(1, 0))
	return s.commit()

# the ring of numbers, bent out of wire
func _page(dots: Vector2i, fine: float) -> SubViewport:
	var v := SubViewport.new()
	v.size = Vector2i(Vector2(dots) * fine)
	v.size_2d_override = dots
	v.size_2d_override_stretch = true
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(v)
	return v

func _numbers() -> Texture2D:
	var v := _page(Vector2i(400, 400), 3.0)
	for k in 20:
		var a := k * PI / 10
		var l: Label = main.boards._text(v, str(Game.BEDS[k]), main.boards._face(["Public Sans", "Inter", "Helvetica Neue", "DejaVu Sans"], 600), 31, CHALK, 200 + 175 * sin(a) - 30, 200 - 175 * cos(a) - 20, 60, 40)
		l.pivot_offset = Vector2(30, 20)
		l.rotation = a + (PI if cos(a) < -0.1 else 0.0)
	return v.get_texture()

func _slate(z: float) -> SubViewport:
	var v := _page(Vector2i(160, 400), 3.0)
	var q := QuadMesh.new()
	q.size = Vector2(0.231, 0.576)
	var o := _thing(q, 1, "res://chalk.gdshader")
	o.transform = Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-2.9828, Game.BOARD.y, z))
	o.material_override.set_shader_parameter("page", v.get_texture())
	return v

func _past(w: int) -> Array:                            # (what is left stands large at the foot: it is not in the list too)
	var l: Array = [game.from] + game.lines[w]
	return l.slice(0, -1) if game.over and game.who == w or l[-1] == game.left[w] else l

func _chalk() -> void:
	var key := str(game.from)
	var mine: int = int(best.get(key, 0))
	var two := [{"name": "YOU", "lines": _past(0), "now": str(game.left[0]), "under": "FINISHED" if game.winner == 0 else key + (" DOUBLE OUT" if game.double else ""), "turn": game.her and game.who == 0}]
	if game.her: two.append({"name": "BAGIRA", "lines": _past(1), "now": str(game.left[1]), "under": "FINISHED" if game.winner == 1 else "", "turn": game.who == 1})
	elif game.from == 501 and not leaders.is_empty(): two.append({"name": "LEADERS", "lines": leaders.slice(0, 7).map(func(e): return str(int(e.n)).lpad(3) + " " + str(e.name).left(8)), "now": "", "under": "501", "turn": false, "plain": true})
	else: two.append({"name": "BEST", "lines": [], "now": str(mine) if mine else "—", "under": "DARTS FOR " + key if mine else "NONE YET", "turn": false})
	for k in 2:
		var v: SubViewport = slates[k]
		var s: Dictionary = two[k]
		for c in v.get_children():
			v.remove_child(c)
			c.queue_free()
		var write := func(text: String, dots: int, y: float, spread := 0.0) -> Label:
			var l: Label = main.boards._text(v, text, main.boards.mono, dots, CHALK, 0, y, 160, dots * 1.3, 8, spread)
			return l
		write.call(s.name, 21, 14)
		main.boards._box(v, 18, 48, 124, 4 if s.turn else 1.6, CHALK)
		var shown: Array = s.lines.slice(0, 7) if s.has("plain") else s.lines.slice(-6)
		for i in shown.size():
			var dots := 19 if s.has("plain") else 25
			var l: Label = write.call(str(shown[i]), dots, 62 + i * 34)
			if s.has("plain"):
				main.boards._left(l)
				l.position.x = 14
				continue
			var wide: float = main.boards.mono.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, dots).x + 12
			var struck: Control = main.boards._box(v, 80 - wide / 2, 62 + i * 34 + dots * 0.65, wide, 2.4, CHALK)
			struck.pivot_offset = Vector2(wide / 2, 1.2)
			struck.rotation_degrees = -6
		write.call(s.now, 40 if s.now.length() > 3 else 58, 274)
		write.call(s.under, 15, 352)
		v.render_target_update_mode = SubViewport.UPDATE_ONCE

# --- where the darts are
func _put(i: int, d: Vector4) -> void:
	if i < 0 or i > 2: return
	spots[i] = d
	stage[i].visible = d.y > 0.0
	if d.y > 0.0:
		var hers := d.w > 5.0
		var w := d.w - 10.0 * floorf(d.w * 0.1 + 0.5)
		var off := smoothstep(Game.BOARD.x + 0.25, Game.BOARD.x + 1.6, d.x)                 # (in the hand it points where you look; in the board its tail hangs)
		var climb := smoothstep(Game.BOARD.x + 0.02, Game.BOARD.x + 0.40, d.x) if hers else 0.0       # (one thrown from the floor comes up nose first)
		var ax := Vector3(1.0, lerpf(lerpf(0.16 + 0.10 * w, -0.05, off), -0.50, climb), lerpf(0.16 * w, -0.05, off)).normalized()
		var s0 := ax.cross(Vector3.UP).normalized()
		var u0 := s0.cross(ax)
		var c := cos(0.785 + w)
		var s := sin(0.785 + w)
		stage[i].transform = Transform3D(Basis(ax, u0 * c + s0 * s, s0 * c - u0 * s), Vector3(d.x, d.y, d.z))
		stage[i].material_override.set_shader_parameter("theirs", hers)
	board.material_override.set_shader_parameter("dart%d" % i, d)

func _clear() -> void: for i in 3: _put(i, Vector4.ZERO)
func _wide() -> float: return main.get_viewport().get_visible_rect().size.aspect()
func _hand() -> Vector3: return Vector3(-1.08, 1.472, 1.583 - 0.465 * minf(0.34, 0.86 * VIEW * _wide()))
func yours() -> bool: return game.who == 0 and game.winner < 0
func can_throw() -> bool: return on and there >= 1.0 and yours() and not game.over and flying.is_empty()
func _at() -> Vector2: return aim_at + Game.sway(clock, held)
func _offer() -> void:                                  # the next one is in your hand
	if yours() and not game.over and flying.is_empty():
		var h := _hand()
		_put(game.turn.size(), Vector4(h.x + 0.05 * draw, h.y - 0.004 * draw, h.z, 0) if on else Vector4.ZERO)

# --- the game
func fresh(from_: int, with_her: bool) -> void:
	game = Game.new_game(from_, with_her)
	said = ""
	wait = 0.0
	held = -1.0
	flying = {}
	_clear()
	_offer()
	idle = 0.0
	_hush()
	once = {}
	_comeback(["start", 1.0], 1.2)
	_her_changed()
	_chalk()

func press() -> void: if can_throw() and held < 0.0: held = 0.0
func release() -> void:
	if held < 0.0: return
	var at := _at() + Game.scatter(0.0025)
	held = -1.0
	if can_throw(): _fly(at, _hand(), 0.30)

func _fly(at: Vector2, out: Vector3, secs: float) -> void:
	var hers: bool = game.who == 1
	var w := sin(game.count[0] * 12.9898 + game.count[1] * 78.233 + at.x * 900) * 0.8
	flying = {"i": game.turn.size(), "from": out, "to": Game.in_board(at.x, at.y), "at": at, "w": w + (10.0 if hers else 0.0), "k": 0.0, "secs": secs, "rise": 0.80 if hers else 0.30}

func _land() -> void:
	var f := flying
	var h := Game.hit(f.at.x, f.at.y)
	var who: int = game.who
	flying = {}
	_put(f.i, Vector4(f.to.x, f.to.y, f.to.z, f.w))
	if not main.bagira.muted:
		thud.stream = main.load_sound("dart")
		thud.play()
	if who == 0 and h.value > 0: worth = {"text": h.name, "t": 0.0, "u": f.at.x, "v": f.at.y}
	game = Game.threw(game, h)
	if game.winner >= 0: _won()
	elif game.over:
		said = _summed(who)
		wait = 1.5 if who == 0 else 2.0
	else:
		said = "" if h.value else "Off the board: that one counts for nothing." if who == 0 else "Bagira studies the wall, as if somebody had moved the board."
		wait = 0.8 if who == 1 else 0.0
		draw = 0.0
		_offer()
	idle = 0.0
	_comeback(_on_dart(), 0.45)
	_chalk()

func _summed(who: int) -> String:
	var t := Game.total(game)
	if game.bust: return "Bust. Back to %d." % game.left[0] if who == 0 else "Bagira goes bust, and washes a paw."
	if who == 0: return "One hundred and eighty!" if t == 180 else "%d. A fine turn." % t if t >= 100 else "Nothing. It happens to everybody once." if t == 0 else "%d scored." % t
	return "Bagira: %d%s" % [t, ". She does not look at you." if t >= 100 else ". She blames the light." if t < 20 else "."]

func _her_aim() -> float: return clampf(best.hers, Game.HERS, Game.HERS_LOOSE) if best.get("hers", 0.0) > 0 else Game.HERS_FIRST
func _won() -> void:
	if game.her: best.hers = Game.her_next(_her_aim(), game.winner == 0)
	if game.winner == 1: said = "Bagira wins, in %d darts. She expected no less." % game.count[1]
	else:
		var n: int = game.count[0]
		var had := int(best.get(str(game.from), 0))
		var record := had <= 0 or n < had
		if record: best[str(game.from)] = n
		said = "Finished in %d darts.%s" % [n, " Your best so far." if record and had > 0 else "" if record else " Your best is %d." % had]
	main.say({"did": "darts", "best": best})
	_her_changed()

# --- what Bagira has to say about it (comebacks.mjs, Banter.qml)
func _on_dart() -> Array:
	var you: bool = game.who == 0
	var t := Game.total(game)
	if game.winner >= 0: return ["youWon" if you else "herWon", 1.0]
	if game.bust: return ["youBust" if you else "herBust", 1.0]
	if not game.turn[-1].value: return ["youMiss" if you else "herMiss", 0.6]
	if not game.over: return []
	if not you: return ["herGreat", 0.7] if t >= 100 else ["herLow", 0.6] if t < 26 else []
	return ["youMost", 1.0] if t == 180 else ["youGreat", 1.0] if t >= 100 else ["youGood", 0.5] if t >= 60 else ["youFair", 0.3] if t >= 26 else ["youLow", 0.6]
func _on_turn() -> Array:
	if game.who != 0 or game.winner >= 0: return []
	if not Game.finish(game.left[0], 3, game.double).is_empty(): return ["youNear", 1.0]
	if not Game.finish(game.left[1], 3, game.double).is_empty(): return ["herNear", 1.0]
	var ahead: int = game.left[1] - game.left[0]
	return ["youLead", 1.0] if ahead > 110 else ["herLead", 1.0] if ahead < -110 else []
func _comeback(about: Array, secs: float) -> void:
	if about.is_empty() or not game.her: return
	var busy := words != "" or not next_words.is_empty()
	if about[1] < 1.0 and (busy or randf() >= about[1]): return
	if lines.once.has(about[0]):
		if once.has(about[0]) or busy: return
		once[about[0]] = true
	next_words = [about[0], secs]
func _speaks(dt: float) -> void:
	if words != "":
		words_t -= dt
		if words_t <= 0.0: words = ""
	if next_words.is_empty(): return
	next_words[1] -= dt
	if next_words[1] > 0.0: return
	var kind: String = next_words[0]
	next_words = []
	var all: Array = lines.said[kind]
	var gone: Array = used.get(kind, [])
	var free: Array = range(all.size()).filter(func(i): return not gone.has(i))
	if free.is_empty():                                 # she repeats herself only when she has been through them all, and never twice running
		free = range(all.size()).filter(func(i): return i != gone[-1])
		gone = []
	var those: Array = free.filter(func(k): return not main.Slip.Lang.her(all[k]).is_empty())      # (first those she has in the language of the app)
	var i: int = (those if those else free).pick_random()
	used[kind] = gone + [i]
	words = all[i]
	main.tell(words, true)
	words_t = main.told + 0.8
func _hush() -> void:
	next_words = []
	if words == "": return
	words = ""
	main.told = 0.0
	main.say({"did": "speak", "line": ""})

# --- she comes and sits at your feet, under your view, and throws from there
func _her_plays() -> bool: return on and game.her and game.winner < 0
func _her_changed() -> void:
	her_there = false
	her_t = 0.0
	her_ask = 0.0
	if _her_plays():
		if main.bagira.hunt: main.bagira._over()
	else:
		main.bagira.her.tour = false
		main.bagira.her.hurry = false
		main.bagira.her.wait = maxf(main.bagira.her.wait, 4.0)
func _her_step(dt: float) -> void:
	var her: Dictionary = main.bagira.her
	var logic = main.bagira.logic
	her_t += dt
	her_ask -= dt
	her.tour = true
	var at: Array = logic.CAT_PLACES.you.at
	if her.mode == "rest" and her.place == "you" and Vector2(at[0] - main.me.x, at[2] - main.me.z).length() < 0.7:
		if her.sit > 0.6: her_there = true
		return
	her_there = false
	if her.mode != "rest" or her_ask > 0.0: return
	her_ask = 0.6
	her.hurry = true
	logic.catSend(her, "mid" if her.place == "you" else "you", main.me)

# --- at the line
func at_line(me: Dictionary) -> bool: return not on and Vector2(me.x - SPOT.x, me.z - SPOT.z).length() < 0.60 and absf(angle_difference(me.yaw, SPOT.yaw)) < 0.45
func enter() -> void:
	on = true
	main.hint.text = ""
	there = 0.0
	from = Vector4(main.me.x, main.me.z, main.me.yaw, main.me.pitch)
	aim_at = Vector2.ZERO
	held = -1.0
	draw = 0.0
	_offer()
	_her_changed()
	if game.her and not Game.total(game) and game.count[0] == 0: _comeback(["start", 1.0], 1.2)
func leave() -> void:
	if not flying.is_empty(): _land()
	held = -1.0
	on = false
	_offer_none()
	_hush()
	_her_changed()
	sight.visible = false
	card.text = ""
func _offer_none() -> void: if yours() and not game.over: _put(game.turn.size(), Vector4.ZERO)

func input(ev: InputEvent) -> bool:
	if ev is InputEventMouseMotion:
		var dots: float = main.get_viewport().get_visible_rect().size.y / 2.0 / VIEW / 2.51            # to a metre on the board
		_aim_by(Vector2(ev.relative.x, -ev.relative.y) / dots)
		return true
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed: press()
		else: release()
		return true
	if ev is InputEventKey:
		if ev.physical_keycode == KEY_SPACE:
			if ev.pressed and not ev.echo: press()
			elif not ev.pressed: release()
			return true
		if not ev.pressed: return false
		var by := 0.002 if ev.shift_pressed else 0.006
		match ev.physical_keycode:
			KEY_LEFT: _aim_by(Vector2(-by, 0))
			KEY_RIGHT: _aim_by(Vector2(by, 0))
			KEY_UP: _aim_by(Vector2(0, by))
			KEY_DOWN: _aim_by(Vector2(0, -by))
			KEY_3: if not ev.echo: fresh(301, game.her)
			KEY_5: if not ev.echo: fresh(501, game.her)
			KEY_B: if not ev.echo: fresh(game.from, not game.her)
			KEY_N: if not ev.echo: fresh(game.from, game.her)
			KEY_ESCAPE, KEY_E, KEY_S: leave()
			KEY_M: return false
		return true
	return false
func _aim_by(d: Vector2) -> void: aim_at = (aim_at + d).clamp(Vector2(-0.3, -0.3), Vector2(0.3, 0.3))

func live(dt: float) -> void:
	worth.t += dt
	if not on: return
	var me: Dictionary = main.me
	if there < 1.0:
		there = minf(1.0, there + dt / 0.7)
		var k := smoothstep(0.0, 1.0, there)
		me.x = lerpf(from.x, SPOT.x, k)
		me.z = lerpf(from.y, SPOT.z, k)
		me.yaw = from.z + angle_difference(from.z, SPOT.yaw) * k
		me.pitch = lerpf(from.w, SPOT.pitch, k)
		me.vx = 0.0
		me.vz = 0.0
	main.eye.fov = lerpf(main.eye.fov, rad_to_deg(2.0 * atan(VIEW)), 1.0 - exp(-dt * 7.0))
	if _her_plays(): _her_step(dt)
	_speaks(dt)
	if can_throw() and held < 0.0 and game.count[0] + game.count[1] > 0:
		idle += dt
		if idle > 14.0: _comeback(["slow", 1.0], 0.0)
	if there >= 1.0 and yours(): clock += dt
	if held >= 0.0: held += dt
	var to := 1.0 if held >= 0.0 else 0.0
	if draw != to and flying.is_empty():
		draw = minf(1.0, draw + dt * 7.0) if to > draw else maxf(0.0, draw - dt * 9.0)
		if can_throw(): _offer()
	_turn(dt)
	sight.visible = there >= 1.0
	sight.queue_redraw()
	card.text = _card()

func _turn(dt: float) -> void:
	if not flying.is_empty():
		var f := flying
		f.k += dt / f.secs
		if f.k >= 1.0: _land()
		else:
			var p := Game.flight(f.from, f.to, f.k, f.rise)
			_put(f.i, Vector4(p.x, p.y, p.z, f.w))
		return
	if there < 1.0 or game.winner >= 0: return
	if wait > 0.0:
		wait -= dt
		if wait > 0.0: return
	if game.over:
		_clear()
		game = Game.next_turn(game)
		if yours():
			said = ""
			_offer()
			if game.her: _comeback(_on_turn(), 0.3)
		else:
			said = "Bagira's turn."
			wait = 0.9
		_chalk()
	elif game.who == 1 and not (her_there or her_t > 20.0): said = "Bagira is on her way."
	elif game.who == 1:
		said = ""
		_fly(Game.her_dart(game, randf, _her_aim()), Vector3(SPOT.x - 0.50, 0.30, SPOT.z + 0.10 * (randf() - 0.5)), 0.66)

func _card() -> String:
	var way := Game.finish(game.left[0], 3 - game.turn.size(), game.double) if yours() and not game.over else []
	var names := ", then ".join(way.map(func(h): return h.name))
	var what: String = said if said != "" else names + (", and you are done." if way.size() == 1 and way[0].m == 1 else " finishes it.") if not way.is_empty() else "Press and hold until the ring is small, then let go."
	return "# Darts  ·  %s\n= You %d%s      %s\n%s\n[3] 301 · [5] 501 · [B] %s · [N] New game · [E] Leave" % [str(game.from), game.left[0], "   ·   Bagira %d" % game.left[1] if game.her else "",
		"  ".join(range(3).map(func(k): return game.turn[k].name if k < game.turn.size() else "–")), what, "play alone" if game.her else "play Bagira"]

func _sight() -> void:                                  # the ring that shakes and steadies, and what your last dart was worth
	var place := func(at: Vector2) -> Vector2: return main.eye.unproject_position(Vector3(Game.BOARD.x, Game.BOARD.y + at.y, Game.BOARD.z - at.x))
	var yellow := Color("ffd328")
	if can_throw():
		var p: Vector2 = place.call(_at())
		var metre: float = place.call(Vector2(0.1, 0)).distance_to(place.call(Vector2.ZERO)) * 10.0
		var r := maxf(5.0, (0.004 + Game.shake(held) * 0.55) * metre)
		sight.draw_arc(p, r, 0, TAU, 64, Color(0, 0, 0, 0.45), 4.0, true)
		sight.draw_arc(p, r, 0, TAU, 64, Color(yellow, 1.0 if held >= 0 else 0.8), 2.0, true)
		sight.draw_circle(p, 3.0, Color(0, 0, 0, 0.5))
		sight.draw_circle(p, 2.0, yellow)
	if worth.t < 0.7:
		var at: Vector2 = place.call(Vector2(worth.u, worth.v)) - Vector2(100, 40 + 12 * worth.t / 0.7)
		var see := 1.0 - smoothstep(0.4, 0.7, worth.t)
		sight.draw_string_outline(main.boards.bold_mono, at, worth.text, HORIZONTAL_ALIGNMENT_CENTER, 200, 26, 6, Color(0.04, 0.07, 0.063, see))
		sight.draw_string(main.boards.bold_mono, at, worth.text, HORIZONTAL_ALIGNMENT_CENTER, 200, 26, Color(yellow, see))

func scores(o: Dictionary) -> void:                     # {"best": {"301": 21}, "leaders": [{"n": 30, "name": "..."}]}
	if o.get("best") is Dictionary: best = o.best
	if o.get("leaders") is Array: leaders = o.leaders.filter(func(e): return e is Dictionary and e.has("n") and e.has("name"))
	_chalk()
