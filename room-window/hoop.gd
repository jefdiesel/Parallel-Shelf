extends Node3D
# The small hoop on the door, played against Bagira: Hoop.qml and the dunk of Room.qml (dunkStep), by hand. The rules are the
# app's own: hoop_rules.gd is made from hoop.mjs, and how she warms up, leaps and carries the ball is logic.gd, from logic.mjs.
# The ball is hers, and so is the first word: she asks for a game. You take the ball from the floor by the door; three marks show
# where it can be thrown from, and the mark you stand on decides how she dunks it: with a run-up and one turn in the air, from
# the top of the bookcases, or off the painter's chair. She says that she is warming up, and stretches; you throw her the ball;
# she puts it through the ring; and with that a game to seven is open, a ball each by turns, hers counted as the first.
# The ring, its plate and the net stand in the room already. Here are the ball, the marks, your hand, the turns and the score.
#
# For main.gd, as with darts.gd: setup(main); at_line(me) and hint(); enter(); leave(); live(dt) every frame; input(ev) while
# `takes`. While `on` your feet are not yours (main does not walk you); `slow` is how fast the room goes for Bagira (give her
# dt * slow: it is 1 now, her leap is no longer slowed); `net` is how far the ball has the net down (0..1), should the net ever move.
const SPOT := {"x": 0.0, "z": 0.05, "yaw": PI, "pitch": 0.045}        # where a game is played from (logic.mjs SPOTS.hoop)
const VIEW := 0.44                                                      # half the height you see there, a metre off
const EYE := 1.45
const FOOT := 0.14                                                      # how much of that the words at the foot take
const WIDE := 0.6745                                                    # ... and in the room, walking
const MARKS := [{"how": "spin", "cap": "1", "name": "With a turn"}, {"how": "shelf", "cap": "2", "name": "From the bookcases"}, {"how": "chair", "cap": "3", "name": "Off the chair"}]
const SAYS := {"spin": "With a turn: a run-up, and once round in the air.", "chair": "Off the chair: a run, up off the painter's chair, and through the ring with the ball.", "shelf": "From the bookcases: she goes up to the top of them first."}
const ASKS := ["You see that ball? It is mine. The hoop also. But I need somebody to beat. Shall we?", "First to seven, and I begin, since it is my ball. Throw it to me, and mind your fingers.", "I am bored, and you are tall. It will not help you. A game at the hoop?"]
const YELLOW := Color("ffd328")
const REST := Quaternion(0.18, 0.10, 0.31, 0.93)

var main: Node3D
var rules = load("res://hoop_rules.gd").new()
var on := false                    # your feet are still: on your way to a mark, on it, and at a game
var takes := false                 # ... or the ball is in your hand: what you press may be meant for this
var slow := 1.0
var net := 0.0
var hers := 0.075                  # how far her throws stray (hoop.mjs HERS_FIRST; better or worse by how the last game went)
var since := 0.0
var due := 360.0
var sent := 0.0

# --- the dunk that opens a game. 0 no; 1 the ball is in your hand: to a mark with it; 2 she warms up, and goes to where she
# starts from; 3 your arm; 4 the ball on its way to her; 5 she has it; 6 it is through (she hangs from the rim, lets go, lands)
var dunk := 0
var how := ""
var dunk_t := 0.0
var ask := 0.0
var far := 1.0
var warm := 0                      # 0 still to come; 1 she stretches; 2 done
var seen := 0.0
var said_t := 0.0
var from_hand := Vector3.ZERO
var watch := false                 # your eyes go to her by themselves, until you move them
var glide = null                   # logic.gd's: you are walked to a spot
var test_ms := -1.0                # a test's own clock for those walks; -1: the real one

# --- the game
var game: Dictionary
var open := false                  # there is one, and it is not over
var playing := false               # you stand before the hoop
var said := ""
var idle := 0.0
var ball = null                    # hoop_rules.gd keeps it while it flies and bounces
var counted := false
var coming := {}                   # {from, k}: back to whoever throws next
var carried = null                 # where the ball is carried while she dunks, a Vector3
var loose = null                   # ... and then the ball itself, coming down through the net
var ball_at := Vector3.ZERO
var ball_turn := REST
var clock := 0.0
var held := -1.0                   # for how long you have been holding; -1: not
var draw := 0.0
var aim_at := Vector2.ZERO         # where you point: on the ring's own plane, or over it on the board
var sighted := false
var keyed := false
var wait := 0.0
var quiet_for := 0.0
var her_there := false
var her_t := 0.0
var her_ask := 0.0
var words := ""                    # what she has to say about it
var words_t := 0.0
var next_words := []
var used := {}
var once := {}
var lines: Dictionary
var worth := {"text": "", "t": 9.0}
var body: MeshInstance3D
var signs := []
var sight: Control
var card: Control
var thud: AudioStreamPlayer3D

func setup(room: Node3D) -> void:
	main = room
	lines = JSON.parse_string(FileAccess.get_file_as_string("res://comebacks.json"))
	game = rules.newGame()
	aim_at = Vector2(rules.RING.x, rules.RING.y)
	body = MeshInstance3D.new()
	var round := SphereMesh.new()
	round.radius = rules.BALL_R
	round.height = 2.0 * rules.BALL_R
	round.radial_segments = 48
	round.rings = 24
	body.mesh = round
	var skin := ShaderMaterial.new()
	skin.shader = load("res://ball.gdshader")
	body.material_override = skin
	add_child(body)
	ball_at = _v3(rules.HOME)
	thud = AudioStreamPlayer3D.new()
	thud.unit_size = 2.2
	add_child(thud)
	for m in MARKS: signs.append(_sign(m))
	sight = Control.new()
	sight.set_anchors_preset(Control.PRESET_FULL_RECT)
	sight.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sight.draw.connect(_sight)
	sight.visible = false
	main.hint.get_parent().add_child(sight)
	card = main.Slip.new(main.shelf.letters, 26.0)
	main.hint.get_parent().add_child(card)
	main.line_.over.append(card)
	_show()

# A mark: a ring on the floor where you stand for it, a thin post, and its number and name where you can read them.
func _sign(m: Dictionary) -> Node3D:
	var logic = main.bagira.logic
	var at: Dictionary = logic.SPOTS[logic.DUNKS[m.how].spot]
	var s := Node3D.new()
	s.position = Vector3(at.x, 0.0, at.z)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(YELLOW, 0.85)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.285
	torus.outer_radius = 0.30
	torus.rings = 96
	torus.ring_segments = 6
	ring.mesh = torus
	ring.scale = Vector3(1.0, 0.12, 1.0)
	ring.position.y = 0.004
	ring.material_override = paint
	s.add_child(ring)
	var post := MeshInstance3D.new()
	var stick := CylinderMesh.new()
	stick.top_radius = 0.0025
	stick.bottom_radius = 0.0025
	stick.height = 0.86
	stick.radial_segments = 8
	post.mesh = stick
	post.position.y = 0.43
	post.material_override = paint
	s.add_child(post)
	var plate := Label3D.new()
	plate.text = "%s   %s" % [m.cap, String(m.name).to_upper()]
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = true
	plate.fixed_size = true
	plate.pixel_size = 0.0009
	plate.font_size = 48
	plate.outline_size = 14
	plate.modulate = YELLOW
	plate.outline_modulate = Color(0.04, 0.07, 0.06, 0.95)
	if main.get("shelf") != null and main.shelf.get("letters") != null: plate.font = main.shelf.letters
	plate.position.y = 0.95
	s.add_child(plate)
	s.set_meta("plate", plate)
	s.set_meta("ring", ring)
	s.visible = false
	add_child(s)
	return s

func _now() -> float: return test_ms if test_ms >= 0.0 else float(Time.get_ticks_msec())
func _v3(a) -> Vector3: return Vector3(a[0], a[1], a[2])
func _arr(v: Vector3) -> Array: return [v.x, v.y, v.z]
func _wide() -> float: return main.get_viewport().get_visible_rect().size.aspect()
func yours() -> bool: return game.who == 0 and game.winner < 0
func can_throw() -> bool: return playing and glide == null and open and yours() and ball == null and coming.is_empty()
func busy() -> bool: return dunk > 0 or playing

# --- your hand, at a game: what lies under a place of the window, so far off (Hoop.qml along(), from SPOT)
func _along(a: float, b: float, off: float) -> Vector3:
	var c := cos(SPOT.pitch)
	var s := sin(SPOT.pitch)
	return Vector3(SPOT.x - a * off, EYE + (s + b * c) * off, SPOT.z + (c - b * s) * off)
func _hand() -> Vector3: return _along(0.06 * 2.0 * VIEW * _wide(), -VIEW + FOOT + 0.052 / 0.62 - 0.03 * draw, 0.62 - 0.05 * draw)
func _paws() -> Vector3: return Vector3(SPOT.x + 0.06, 0.24, SPOT.z + 0.36)          # (where you cannot look while you stand there)
# ... and in the room: the ball in your right hand, low before you
const FIST := Vector3(0.20, -0.22, -0.52)
func _fist() -> Vector3:                         # (from where you stand and look this moment, not from where the eye was drawn last)
	var me: Dictionary = main.me
	return Transform3D(Basis.from_euler(Vector3(me.pitch, me.yaw, 0.0)), Vector3(me.x, EYE + me.y, me.z)) * FIST

# The mark you look at: its name, its post, or its ring on the floor. "" if none.
func _mark_seen() -> String:
	var me: Dictionary = main.me
	var view := Transform3D(Basis.from_euler(Vector3(me.pitch, me.yaw, 0.0)), Vector3(me.x, EYE + me.y, me.z)).affine_inverse()
	var best := ""
	var least := 1.0
	for i in MARKS.size():
		var foot: Vector3 = signs[i].position
		for h in [0.0, 0.2, 0.4, 0.6, 0.8, 0.95]:
			var p: Vector3 = view * (foot + Vector3(0.0, h, 0.0))
			if p.z > -0.15: continue
			var reach := Vector2(0.24, 0.06) if h > 0.9 else Vector2(0.30, 0.30) / -p.z if h == 0.0 else Vector2(0.05, 0.11)
			var off := maxf(absf(p.x / -p.z) / reach.x, absf(p.y / -p.z) / reach.y)
			if off < least:
				least = off
				best = MARKS[i].how
	return best

# --- she asks for a game (hoopStep in Room.qml): from the door, when she has nothing else to do
func _asking(dt: float) -> void:
	var cat: Dictionary = main.bagira.her
	since += dt
	if since < due or open or busy() or cat.mode != "rest" or main.bagira.hunt: return
	if cat.place != "door" and since < due + 25.0:
		if since - sent > 8.0:
			sent = since
			main.bagira.logic.catSend(cat, "door", main.me)
		return
	since = 0.0
	sent = 0.0
	due = 1500.0
	main.tell(main.Slip.Lang.of_these(ASKS).pick_random(), true)

# --- at the ball, or back at a game you left
func _at_ball(me: Dictionary) -> bool:
	var home := _v3(rules.HOME)
	if Vector2(me.x - home.x, me.z - home.z).length() > 1.5: return false
	var from := Vector3(me.x, EYE + me.y, me.z)
	var way := Vector3(-sin(me.yaw) * cos(me.pitch), sin(me.pitch), -cos(me.yaw) * cos(me.pitch))
	var along := (home - from).dot(way)
	return along > 0.0 and (from + way * along).distance_to(home) < 0.14
func at_line(me: Dictionary) -> bool:
	if on or dunk > 0 or playing: return false
	if open: return Vector2(me.x - SPOT.x, me.z - SPOT.z).length() < 0.60 and absf(angle_difference(me.yaw, SPOT.yaw)) < 0.6 or _at_ball(me)
	return _at_ball(me)
func hint() -> String: return "The hoop\n[E] Play on" if open else "Bagira's ball\n[E] Take it"
func enter() -> void:
	if open: _to_game()
	else:
		since = 0.0                                  # (she does not offer the game you are at)
		due = 1500.0
		_to_dunk()
func leave() -> void:
	if dunk > 0:
		var early := dunk < 5
		_end_dunk()
		if early: main.tell("You lay the ball back.")
	if playing:                                      # (a ball on its way when you leave gets there)
		if ball != null and not counted:
			for i in 400:
				if rules.settled(ball): break
				rules.ballStep(ball, 1.0 / 60)
			ball.news.clear()
			_count()
		playing = false
		_hush()
		ball = null
		coming = {}
		counted = false
		wait = 0.4
		held = -1.0
		draw = 0.0
		keyed = false
		_her_changed()
	glide = null
	_show()

# --- the dunk
func _to_dunk() -> void:
	if main.bagira.hunt: main.bagira._over()
	playing = false
	dunk = 1
	how = ""
	dunk_t = 0.0
	ask = 0.0
	warm = 0
	watch = false
	loose = null
	carried = _fist()
	glide = main.bagira.logic.glideTo(main.me, "dunkPick", _now(), null)
	main.tell("Three marks: where you throw the ball from decides how she dunks it.")
	_show()
func _dunk_at(way: String) -> void:                  # you stand on a mark, or have asked to be taken to it
	var logic = main.bagira.logic
	if dunk != 1 or not logic.DUNKS.has(way) or (glide != null and glide.name != "dunkPick"): return
	how = way
	dunk = 2
	dunk_t = 0.0
	ask = 0.0
	seen = 0.0
	said_t = 0.0
	warm = 0
	watch = true
	glide = logic.glideTo(main.me, logic.DUNKS[way].spot, _now(), null)
	main.tell(SAYS[way])
	_flags()
func _end_dunk() -> void:
	var cat: Dictionary = main.bagira.her
	dunk = 0
	how = ""
	warm = 0
	carried = null
	loose = null
	net = 0.0
	slow = 1.0
	cat.fast = false
	cat.heeds = false
	cat.leapSpin = 0
	cat.tour = false
	cat.hurry = false
	cat.wait = maxf(cat.wait, 4.0)
	main.set("looked", -2)                           # (main reads anew what you look at)
	_flags()
# Her leap is as fast as a leap is (logic.gd: thrown, held by the rim, dropped): the room is not slowed for it any more.
func _slow() -> float: return 1.0
# (your eyes: on her until she is well on her way, then on the ring)
func _leap() -> bool:
	if dunk > 5: return how != "chair" or dunk_t < 0.12       # (through the ring and down to the floor: your eyes go with her)
	if dunk != 5: return false
	var l = main.bagira.logic.catLeap(main.bagira.her)
	return l != null and (how == "spin" or l.u > (0.5 if how == "chair" else 0.8))
func _watch(dt: float) -> void:
	var me: Dictionary = main.me
	var to: Vector3 = Vector3(0.0, 1.45, 2.05) if _leap() else _v3(main.bagira.logic.catFace(main.bagira.her))
	var d := to - Vector3(me.x, EYE + me.y, me.z)
	var k := 1.0 - exp(-dt * (9.0 if dunk == 5 or dunk == 6 and how == "chair" else 3.2))                # (her leap is quick: your eyes keep up)
	var turn := angle_difference(me.yaw, atan2(-d.x, -d.z))
	var tilt: float = atan2(d.y, Vector2(d.x, d.z).length()) - me.pitch
	if absf(turn) > 0.004: me.yaw += turn * k
	if absf(tilt) > 0.004: me.pitch += tilt * k
func _dunked(slam: bool) -> void:
	carried = null
	loose = rules.newBall([rules.RING.x, rules.RING.y + 0.06, rules.RING.z], rules.SLAM if slam else rules.DROP)
	_bump(Vector3(rules.RING.x, rules.RING.y, rules.RING.z))
func _dunk_step(dt: float) -> void:
	var cat: Dictionary = main.bagira.her
	var logic = main.bagira.logic
	var me: Dictionary = main.me
	dunk_t += dt
	if dunk == 1:                                    # the ball is in your hand. On a mark you stop, and turn to where she will start from.
		carried = _fist()
		if glide == null:
			for m in MARKS:
				var at: Dictionary = logic.SPOTS[logic.DUNKS[m.how].spot]
				if Vector2(me.x - at.x, me.z - at.z).length() < 0.30:
					_dunk_at(m.how)
					break
		if dunk == 1 and dunk_t > 90.0:
			_end_dunk()
			main.tell("You lay the ball back.")
		return
	var d: Dictionary = logic.DUNKS[how]
	if glide == null and watch: _watch(dt)
	if dunk == 2:
		carried = _fist()                            # (you hold the ball for as long as she takes)
		# She goes to where there is room to stretch, says so, and stretches; then to where she takes the ball, and sits.
		cat.tour = true
		cat.heeds = true                             # (wherever she sits she turns to you, and so has the ball coming towards her)
		ask -= dt
		var resting: bool = cat.mode == "rest"
		var to: String = d.wait if warm == 2 or not d.has("warm") else d.warm
		seen = seen + dt if warm == 0 and resting and cat.place == to and glide == null else 0.0
		if warm > 0: said_t += dt
		if warm == 0 and seen > 0.45:                # (not before you are on your mark and have turned to her)
			main.tell(_pick("hoopWarm"), true)       # (said first: the stretch then begins under it, and is not broken off by it)
			if logic.catWarm(cat):
				warm = 1
				said_t = 0.0
		elif warm == 1 and resting: warm = 2
		elif warm == 2 and resting and cat.place == to and cat.sit > 0.6 and glide == null and (main.told <= 0.0 or said_t > 5.5):
			dunk = 3                                 # (the ball not before she has said it: at most a few seconds)
			dunk_t = 0.0
		elif warm != 1 and resting and cat.place != to and ask <= 0.0:
			ask = 0.6
			cat.hurry = true
			cat.fast = true
			logic.catSend(cat, to, me)
		if dunk == 2 and dunk_t > 40.0:
			_end_dunk()
			main.tell("Bagira does not come. You put the ball back.")
	elif dunk == 3:                                  # your arm: back a little, and the ball leaves the hand
		carried = _fist() + Vector3(0.0, 0.05 * sin(PI * minf(1.0, dunk_t / 0.28)), 0.0)
		if dunk_t >= 0.28:
			from_hand = _fist()
			far = from_hand.distance_to(_v3(logic.catJaws(cat)))
			dunk = 4
			dunk_t = 0.0
	elif dunk == 4:
		var k := minf(1.0, dunk_t / (0.42 + 0.12 * far))
		if k > 0.5 and cat.meow <= 0: cat.meow = 0.5                    # (her mouth opens for it)
		carried = from_hand.lerp(_v3(logic.catJaws(cat)), k) + Vector3(0.0, (0.16 + 0.10 * far) * sin(PI * k), 0.0)
		if k >= 1.0:
			cat.meow = 0
			dunk = 5
			dunk_t = 0.0
			logic.catDunk(cat, how)
	elif dunk == 5:
		carried = _v3(logic.catJaws(cat))
		if logic.CAT_PLACES[cat.place].get("top"):
			dunk = 6
			dunk_t = 0.0
			if d.get("dives"): _bump(Vector3(rules.RING.x, rules.RING.y, rules.RING.z))
			else: _dunked(d.slam)
		elif dunk_t > 9.0: _end_dunk()               # (somebody stood in her way)
	else:
		if d.get("dives") and loose == null:       # through the ring with it in her teeth; on her feet again she lets go of it
			if not cat.get("dunks"):
				var at := _v3(logic.catJaws(cat))
				carried = null
				net = 0.0
				loose = rules.newBall([at.x, at.y, at.z], [-0.7, 0.5, -0.5])
		else: _falls(loose, dt)
		if dunk_t > (2.2 if d.get("slam") else 1.7):
			var was := how
			_end_dunk()
			_fresh(was)
			_to_game()

# --- the game
func _fresh(way: String) -> void:
	game = rules.threw(rules.newGame(), 1)           # (her dunk is her first ball, and worth a point)
	carried = null
	loose = null
	open = true
	said = ""
	idle = 0.0
	wait = 0.6
	held = -1.0
	ball = null
	coming = {}
	counted = false
	_hush()
	once = {}
	_comeback(["hoopChair" if way == "chair" else "hoopShelf" if way == "shelf" else "hoopSpin" if way == "spin" else "hoopStart", 1.0], 1.2)
func _to_game() -> void:
	playing = true
	held = -1.0
	draw = 0.0
	sighted = false
	aim_at = Vector2(rules.RING.x, rules.RING.y)
	glide = main.bagira.logic.glideTo(main.me, "hoop", _now(), null)
	_her_changed()
	_show()
func press() -> void: if can_throw() and held < 0.0: held = 0.0
func release() -> void:
	if held < 0.0: return
	var s: float = rules.strength(held)
	held = -1.0
	if not can_throw(): return
	var sw: Array = rules.sway(clock)
	var tipsy := 1.0
	_fly(_hand(), rules.pushed(rules.throwTo(_arr(_hand()), rules.aimed(aim_at.x + sw[0] * tipsy, aim_at.y + sw[1] * tipsy), rules.STEEP), s))
func _fly(from: Vector3, v: Array) -> void:
	ball = rules.newBall(_arr(from), v)
	counted = false
	said = ""
	idle = 0.0
func _falls(b: Dictionary, dt: float) -> void:        # a step of its way, with what is heard of it
	quiet_for += dt
	rules.ballStep(b, dt)
	for n in b.news:
		if n[0] != "net" and n[1] > 0.22 and quiet_for > 0.09:
			quiet_for = 0.0
			_bump(Vector3(b.x, b.y, b.z))
	b.news.clear()
	ball_at = Vector3(b.x, b.y, b.z)
	ball_turn = Quaternion(b.q[0], b.q[1], b.q[2], b.q[3])
	net = b.net
func _bump(at: Vector3) -> void:
	if main.bagira.muted or not FileAccess.file_exists("res://sound/dart.wav"): return
	thud.position = at
	thud.stream = main.load_sound("dart")
	thud.play()
func _count() -> void:
	var you: bool = game.who == 0
	var v: int = rules.worth(ball)
	var hit: String = ball.hit
	counted = true
	game = rules.threw(game, v)
	if you: said = "Clean: two points." if v == 2 else "In: one point." if v else "Not in." if hit != "" else "Nothing but air."
	else: said = "Bagira: clean, two points." if v == 2 else "Bagira: one point." if v else "Bagira misses."
	if you and v: worth = {"text": "+%d" % v, "t": 0.0}
	if game.winner >= 0:
		said = "%s%d to %d." % ["Bagira wins, " if game.winner else "You win, ", int(max(game.points[0], game.points[1])), int(min(game.points[0], game.points[1]))]
		open = false
		hers = rules.herNext(hers, game.winner == 0)
		main.darts.best.hoop = hers                      # (kept with your best games, as in the app)
		main.say({"did": "darts", "best": main.darts.best})
	elif rules.lastBall(game): said += " Your last ball: you need %d to stay in." % int(game.points[1] - game.points[0])
	wait = 0.75
	_comeback(_on_ball(hit), 0.4)
func _game_step(dt: float) -> void:
	dt = minf(dt, 0.1)
	var awake := glide == null
	if _her_plays(): _her_step(dt)
	if awake:
		_speaks(dt)
		clock += dt
	if held >= 0.0: held += dt
	var to := 1.0 if held >= 0.0 else 0.0
	if draw != to: draw = minf(1.0, draw + dt * 6.0) if to > draw else maxf(0.0, draw - dt * 9.0)
	if can_throw() and held < 0.0:
		idle += dt
		if idle > 14.0: _comeback(["hoopSlow", 1.0], 0.0)
	if ball != null:
		_falls(ball, dt)
		if not counted:
			if rules.settled(ball): _count()
			return
		if game.winner >= 0: return                  # (it rolls until it lies)
		wait -= dt
		if wait <= 0.0:
			coming = {"from": ball_at, "k": 0.0}
			ball = null
	elif not coming.is_empty():
		var k := minf(1.0, coming.k + dt / 0.45)
		var e := k * k * (3.0 - 2.0 * k)
		var b: Vector3 = _hand() if yours() else _paws()
		ball_at = coming.from.lerp(b, e) + Vector3(0.0, 0.30 * sin(PI * k), 0.0)
		net = 0.0
		if k < 1.0: coming.k = k
		else:
			coming = {}
			wait = 0.5
			if yours() and not rules.lastBall(game): said = ""
	elif awake and open and game.who == 1:
		if not (her_there or her_t > 20.0):
			said = "Bagira is on her way."
			return
		wait -= dt
		if wait <= 0.0: _fly(_paws(), rules.herThrow(_arr(_paws()), hers))

# --- what Bagira has to say about it (comebacks.mjs onBall and pick, Banter.qml)
func _on_ball(hit: String) -> Array:
	var you: bool = game.winner >= 0 or game.who == 1        # (you have the last ball of a game)
	var v: int = game.last
	if game.winner >= 0: return ["hoopHerWon" if game.winner else "hoopWon", 1.0]
	if rules.lastBall(game): return ["hoopLast", 1.0]
	if not you: return ["hoopHerClean" if v == 2 else "hoopHerIn" if v else "hoopHerMiss", 0.7 if v == 2 else 0.4]
	if v and game.row[0] == 3: return ["hoopRow", 1.0]
	if v: return ["hoopClean" if v == 2 else "hoopIn", 0.7 if v == 2 else 0.4]
	return ["hoopMiss" if hit != "" else "hoopAir", 0.4 if hit != "" else 0.9]
func _pick(kind: String) -> String:                  # she repeats herself only when she has been through them all, and never twice running
	var all: Array = lines.said[kind]
	var gone: Array = used.get(kind, [])
	var free: Array = range(all.size()).filter(func(i): return not gone.has(i))
	if free.is_empty():
		free = range(all.size()).filter(func(i): return i != gone[-1])
		gone = []
	var those: Array = free.filter(func(k): return not main.Slip.Lang.her(all[k]).is_empty())      # (first those she has in the language of the app)
	var i: int = (those if those else free).pick_random()
	used[kind] = gone + [i]
	return all[i]
func _comeback(about: Array, secs: float) -> void:
	if about.is_empty(): return
	var talking := words != "" or not next_words.is_empty()
	if about[1] < 1.0 and (talking or randf() >= about[1]): return
	if lines.once.has(about[0]):
		if once.has(about[0]) or talking: return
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
	words = _pick(kind)
	main.tell(words, true)
	words_t = main.told + 0.8
func _hush() -> void:
	next_words = []
	if words == "": return
	words = ""
	main.told = 0.0
	main.say({"did": "speak", "line": ""})

# --- she comes and sits at your feet, under your view, and throws from there (as at the darts)
func _her_plays() -> bool: return playing and open
func _her_changed() -> void:
	var cat: Dictionary = main.bagira.her
	her_there = false
	her_t = 0.0
	her_ask = 0.0
	if _her_plays():
		if main.bagira.hunt: main.bagira._over()
	else:
		cat.tour = false
		cat.hurry = false
		cat.wait = maxf(cat.wait, 4.0)
func _her_step(dt: float) -> void:
	var cat: Dictionary = main.bagira.her
	var logic = main.bagira.logic
	her_t += dt
	her_ask -= dt
	cat.tour = true
	var at: Array = logic.CAT_PLACES.you.at
	if cat.mode == "rest" and cat.place == "you" and Vector2(at[0] - main.me.x, at[2] - main.me.z).length() < 0.7:
		if cat.sit > 0.6: her_there = true
		return
	her_there = false
	if cat.mode != "rest" or her_ask > 0.0: return
	her_ask = 0.6
	cat.hurry = true
	logic.catSend(cat, "mid" if cat.place == "you" else "you", main.me)

# --- every frame
func live(dt: float) -> void:
	worth.t += dt
	if test_ms >= 0.0: test_ms += dt * 1000.0
	if glide != null and main.bagira.logic.glideStep(main.me, glide, _now()): glide = null
	if dunk > 0: _dunk_step(dt)
	elif playing: _game_step(dt)
	else: _asking(dt)
	_flags()
	if on:
		var to := VIEW if playing else (0.47 if how == "shelf" else 0.58) if dunk >= 5 else WIDE
		main.eye.fov = lerpf(main.eye.fov, rad_to_deg(2.0 * atan(to)), 1.0 - exp(-dt * 5.0))
	_show()

func _flags() -> void:
	slow = _slow()
	on = glide != null or dunk >= 2 or playing
	takes = on or dunk == 1

# The ball in your fist hangs on your view: it is put there again once your eyes are where this frame draws them. Put there
# before your step, it trailed behind by a frame, further in a long one than in a short one, and shook.
func in_fist() -> void:
	if dunk != 1 and dunk != 2 or carried == null: return
	carried = main.eye.transform * FIST
	ball_at = carried
	body.position = ball_at

# ... and the ball she carries is in her teeth where this frame draws them, not where they were in the last one.
func in_teeth() -> void:
	var cat: Dictionary = main.bagira.her
	var logic = main.bagira.logic
	if dunk < 5 or carried == null or not cat.get("dunks"): return
	net = 2.4 * logic.catNet(cat)
	carried = _v3(logic.catJaws(cat))
	ball_at = carried
	body.position = ball_at

func _show() -> void:
	_flags()
	if carried != null:
		ball_at = carried
		if dunk < 6: net = 0.0
	elif loose == null and ball == null and coming.is_empty():
		ball_at = (_hand() if yours() else _paws()) if playing and open else ball_at if playing else _v3(rules.HOME)
		if not playing: ball_turn = REST
	body.position = ball_at
	body.quaternion = ball_turn
	var lit := _mark_seen() if dunk == 1 and glide == null else ""
	for i in signs.size():
		var s: Node3D = signs[i]
		s.visible = dunk == 1
		if not s.visible: continue
		var mine: bool = MARKS[i].how == lit
		s.get_meta("plate").text = "%s   %s" % [MARKS[i].cap, main.Slip.Lang.t(MARKS[i].name).to_upper()]
		s.get_meta("plate").modulate = Color.WHITE if mine else YELLOW
		s.get_meta("ring").scale = Vector3(1.0, 0.12, 1.0) * (1.08 if mine else 1.0)
	if sight != null:
		sight.visible = playing and glide == null
		sight.queue_redraw()
	if card != null: card.text = _card()

func _card() -> String:
	if dunk == 1: return "# Bagira's dunk  ·  choose where she starts\nClick a mark in the room, or walk onto it.\n[1] With a turn · [2] From the bookcases · [3] Off the chair · [E] Lay it back"
	if not playing: return ""
	var what: String = said if said != "" else "Bagira's ball." if not yours() else "Arrows aim. Hold Space, and let go when the bar meets the mark." if keyed else "Point at the ring and hold. Let go when the bar meets the mark."
	return "# Hoop  ·  first to seven  ·  a clean one counts two\n= You %d   ·   Bagira %d\n%s\n%s[E] Leave" % [int(game.points[0]), int(game.points[1]), what, "" if open else "[N] Play again · "]

func _sight() -> void:                               # the sight, beside it how hard you throw, and what your ball was worth
	var font: Font = main.Slip.face("FiraCode")
	if worth.t < 0.9 and worth.text != "":
		var ring: Vector2 = main.eye.unproject_position(Vector3(rules.RING.x - 0.07, rules.RING.y, rules.RING.z))
		var up := 16.0 * (1.0 - pow(1.0 - worth.t / 0.9, 3.0))
		var a := clampf(minf(worth.t / 0.07, (0.9 - worth.t) / 0.35), 0.0, 1.0)
		sight.draw_string_outline(font, ring + Vector2(0, -up), worth.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, 6, Color(0.04, 0.07, 0.06, a))
		sight.draw_string(font, ring + Vector2(0, -up), worth.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(YELLOW, a))
	if not can_throw() or not sighted: return
	var sw: Array = rules.sway(clock)
	var p: Vector2 = main.eye.unproject_position(_v3(rules.aimed(aim_at.x + sw[0], aim_at.y + sw[1])))
	sight.draw_arc(p, 12.0, 0, TAU, 48, Color(0, 0, 0, 0.45), 4.0, true)
	sight.draw_arc(p, 11.0, 0, TAU, 48, YELLOW, 2.0, true)
	sight.draw_circle(p, 2.0, YELLOW)
	if held < 0.0: return
	var full: float = rules.strength(held)
	var bar := Rect2(p + Vector2(34, -60), Vector2(14, 120))
	sight.draw_rect(bar, Color(0.04, 0.07, 0.06, 0.82))
	sight.draw_rect(bar, Color(0.96, 0.96, 0.94, 0.55), false, 1.0)
	var h := (bar.size.y - 6.0) * full
	sight.draw_rect(Rect2(bar.position + Vector2(3, bar.size.y - 3.0 - h), Vector2(8, h)), Color("8ce0b0") if absf(full - rules.MARK) < 0.045 else YELLOW)
	sight.draw_rect(Rect2(bar.position + Vector2(-5, 3.0 + (bar.size.y - 6.0) * (1.0 - rules.MARK) - 1.5), Vector2(bar.size.x + 10.0, 3)), Color("f5f5ef"))

# --- what you press. true: taken
func _aim_by(d: Vector2) -> void:
	sighted = true
	aim_at = (aim_at + d).clamp(Vector2(-0.9, 1.2), Vector2(0.9, 2.2))
func input(ev: InputEvent) -> bool:
	if dunk == 1:                                    # the ball is in your hand: you walk and look as ever
		if ev is InputEventKey and ev.pressed and not ev.echo:
			match ev.physical_keycode:
				KEY_1: _dunk_at("spin")
				KEY_2: _dunk_at("shelf")
				KEY_3: _dunk_at("chair")
				KEY_E, KEY_ESCAPE: leave()
				_: return glide != null and ev.physical_keycode != KEY_M
			return true
		if ev is InputEventMouseButton:                  # a click is for a mark, and for nothing else in the room while you hold the ball
			if ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and glide == null:
				var m := _mark_seen()
				if m != "": _dunk_at(m)
			return true
		return glide != null and not ev is InputEventMouseMotion
	if dunk > 1:                                     # she is at it: your eyes are yours when you move them, your feet are not
		if ev is InputEventMouseMotion:
			if ev.relative.length() > 1.5 and glide == null: watch = false
			return glide != null
		if ev is InputEventKey and ev.pressed and not ev.echo and (ev.physical_keycode == KEY_E or ev.physical_keycode == KEY_ESCAPE):
			leave()
			return true
		return not (ev is InputEventKey and ev.physical_keycode == KEY_M)
	if not playing: return false
	if ev is InputEventMouseMotion:
		var dots: float = main.get_viewport().get_visible_rect().size.y / 2.0 / VIEW / (rules.RING.z - SPOT.z)        # to a metre at the ring
		keyed = false
		_aim_by(Vector2(-ev.relative.x, -ev.relative.y) / dots)
		return true
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		keyed = false
		sighted = true
		if ev.pressed: press()
		else: release()
		return true
	if ev is InputEventKey:
		if ev.physical_keycode == KEY_SPACE:
			sighted = true
			if ev.pressed and not ev.echo: press()
			elif not ev.pressed: release()
			return true
		if not ev.pressed: return false
		var by := 0.003 if ev.shift_pressed else 0.010
		match ev.physical_keycode:
			KEY_LEFT:
				keyed = true
				_aim_by(Vector2(by, 0))
			KEY_RIGHT:
				keyed = true
				_aim_by(Vector2(-by, 0))
			KEY_UP:
				keyed = true
				_aim_by(Vector2(0, by))
			KEY_DOWN:
				keyed = true
				_aim_by(Vector2(0, -by))
			KEY_N:
				if not ev.echo and not open:
					leave()
					_to_dunk()
			KEY_ESCAPE, KEY_E, KEY_S: leave()
			KEY_M: return false
		return true
	return false
