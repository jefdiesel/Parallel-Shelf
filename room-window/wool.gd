extends Node3D
# The wool you throw for Bagira, and the treat (playStep and mealStep in Room.qml). What she does with them is logic.gd's.
# While `on` your feet are not yours: you are walked to the wool.
const HAND := Vector3(0.20, -0.22, -0.52)          # your fist, from your eye
const KEEPS := ["Bagira has caught the wool. She keeps a paw on it, to be sure.", "Bagira has had enough. The wool is hers now, and so is the floor.", "Bagira lies down with the wool, and that is the end of that."]
var main
var logic
var her: Dictionary
var on := false
var play := 0                          # 0 no game; 3 the wool is in your hand; 1 it has left it; 2 she comes down to it; 4 it is between the two of you
var play_t := 0.0
var ball: Dictionary
var backs := 0
var most := 4
var yours := false                     # it has come back to you: your throw
var held := -1.0                       # your arm is back, for so long; -1 it is not
var done := {}
var glide = null
var look_back = null
var soon := false                      # you are getting up for it
var body := MeshInstance3D.new()
var thread := MeshInstance3D.new()
var under := MeshInstance3D.new()
var meal := 0                          # 0 no; 1 in your hand; 2 on its way; 3 she comes for it; 4 she eats
var meal_t := 0.0
var told := false
var fed := -99.0
var clock := 0.0
var bit := {"x": 0.0, "y": -9.0, "z": 0.0, "vx": 0.0, "vy": 0.0, "vz": 0.0, "spin": 0.0, "still": true, "r": 0.013, "grip": 4.5, "bounce": 0.25}
var crumb := MeshInstance3D.new()

func setup(m) -> void:
	main = m
	logic = m.bagira.logic
	her = m.bagira.her
	ball = logic.newBall()
	var round := SphereMesh.new()
	round.radius = 0.05
	round.height = 0.10
	round.radial_segments = 48
	round.rings = 24
	body.mesh = round
	body.material_override = ShaderMaterial.new()
	body.material_override.shader = load("res://wool.gdshader")
	add_child(body)
	var yarn := StandardMaterial3D.new()
	yarn.albedo_color = Color(0.80, 0.52, 0.06)
	yarn.roughness = 0.95
	thread.material_override = yarn
	add_child(thread)
	var bake := SphereMesh.new()
	bake.radius = 0.016
	bake.height = 0.018
	bake.radial_segments = 20
	bake.rings = 10
	crumb.mesh = bake
	var brown := StandardMaterial3D.new()
	brown.albedo_color = Color(0.62, 0.44, 0.27)
	brown.roughness = 0.9
	crumb.material_override = brown
	crumb.visible = false
	add_child(crumb)
	# the shade it lies in
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.gradient.colors = PackedColorArray([Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0)])
	var q := QuadMesh.new()
	q.size = Vector2(0.20, 0.20)
	q.orientation = PlaneMesh.FACE_Y
	under.mesh = q
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.albedo_texture = g
	under.material_override = dark
	add_child(under)
	_show()

func busy() -> bool: return play > 0 or meal > 0
func _hand() -> Vector3: return main.eye.transform * HAND
func _facing(p: Vector3) -> bool: return (p - main.eye.position).normalized().dot(-main.eye.basis.z) > 0.965
func pace() -> float: return logic.woolPace(her) if play else 1.0

# G: you go and get it from where she left it, and then it flies the way you look: hold the key, or the click, and it flies farther.
func want() -> void:
	if play == 3 or on: return
	if play and not yours:
		main.tell("Bagira has the wool at the moment.")
		return
	if meal or main.hoop.busy() or main.darts.on:
		main.tell("Your hand is full.")
		return
	if main.bagira.hunt: main.bagira._over()
	var me: Dictionary = main.me
	var stand = [me.x, me.z] if Vector2(me.x - ball.x, me.z - ball.z).length() <= 0.88 else _stand()
	if stand == null:
		main.tell("The wool lies where your arm does not reach. Bagira's does.")
		return
	if main.seats.busy():                            # out of your seat first
		main.seats.rise(me)
		soon = true
		return
	look_back = [me.yaw, me.pitch]
	var turn: float = angle_difference(me.yaw, atan2(-(ball.x - stand[0]), -(ball.z - stand[1])))
	var way: Dictionary = logic.glideWay(me, stand[0], stand[1], null)
	glide = {"way": way, "t0": clock * 1000.0, "dur": clampf(500.0 + float(way.len) * 420.0, 500.0, 2600.0), "from": {"x": me.x, "z": me.z, "yaw": me.yaw, "pitch": me.pitch}, "to": {"x": stand[0], "z": stand[1], "yaw": me.yaw + turn, "pitch": -0.95}}
	on = true
func _stand() -> Variant:
	var me: Dictionary = main.me
	var a := atan2(me.z - ball.z, me.x - ball.x)
	for o in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.0, -2.0, 2.6, -2.6, 3.14]:
		for r in [0.42, 0.56, 0.70, 0.84]:
			var x: float = ball.x + cos(a + o) * r
			var z: float = ball.z + sin(a + o) * r
			if logic.wayFound(me.x, me.z, x, z): return [x, z]
	return null
func _picked() -> void:
	if not play:
		backs = 0
		most = 4 + randi_range(0, 3)
		done = {}
		main.tell("You pick up the ball of wool. Bagira's ears come round.")
	play = 3
	play_t = 0.0
	held = -1.0
	yours = false
	her.tour = true
	logic.woolReady(her, ball)
func press() -> void: if play == 3 and held < 0.0: held = 0.0
func release() -> void: if play == 3 and held >= 0.0: _throw()
func _throw() -> void:
	var power := clampf((held - 0.30) / 0.9, 0.0, 1.0)              # (a click is a throw to her: the arm goes back only when you hold it)
	held = -1.0
	var me: Dictionary = main.me
	var at_her: bool = power < 0.12 and _facing(Vector3(her.x, her.y + 0.2, her.z))
	var up := minf(0.5, me.pitch + 0.30 * power)
	var r := randf()
	var mind := ("flip" if backs >= 3 and not done.has("flip") and r < 0.6 else "catch") if at_her and her.y < 0.02 else "watch" if backs >= 2 and not done.has("watch") and r < 0.16 else ""
	var from := _hand()
	logic.woolThrow(ball, [from.x, from.y, from.z], [me.x, 1.45 + me.y, me.z], [-sin(me.yaw) * cos(up), sin(up), -cos(me.yaw) * cos(up)], power, her if at_her else null, mind == "flip")
	play_t = 0.0
	play = 4 if logic.woolSeen(her, ball, mind) else 1
	if her.game: her.game.keep = backs >= most
	if mind == "watch": done.watch = true
func end(text := "") -> void:
	on = false
	glide = null
	look_back = null
	if play:
		if play == 3:
			ball.merge({"vx": 0.0, "vy": 0.0, "vz": 0.0, "still": false}, true)      # (it was in your hand: it drops)
		logic.woolOver(her)
		her.merge({"tour": false, "hurry": false, "fast": false, "crouch": 0.0, "wait": maxf(her.wait, 6.0)}, true)
	play = 0
	held = -1.0
	yours = false
	if text: main.tell(text)
func _news(what: String) -> void:
	match what:
		"back": backs += 1
		"slip": if randf() < 0.25: her.voice = "chirrup"
		"flip":
			done.flip = true
			main.tell("Bagira has never done that before, and will not discuss it.")
		"watch": main.tell("Bagira watches it roll. Somebody should get that.")
		"ask": her.voice = "meow" if randf() < 0.5 else "trill"
		"keep":
			her.purr = 5.0
			main.tell(KEEPS.pick_random())
		"bored": main.tell("You took too long. Bagira has ended the game.")
		"lost": main.tell("The wool has rolled where Bagira cannot get at it.")

# F: a treat out of your pocket
func treat() -> void:
	if meal:
		main.tell("One at a time.")
		return
	if play or on or main.hoop.busy():
		main.tell("Your hand is full.")
		return
	if clock - fed < 25.0:
		main.tell("Bagira has just had one. She looks at your pocket, then at you, and waits.")
		return
	if main.bagira.hunt: main.bagira._over()
	meal = 1
	meal_t = 0.0
	told = false
	her.tour = true
	main.tell("You take a treat from your pocket. Bagira is suddenly very attentive.")
func _meal_over(ate: bool) -> void:
	meal = 0
	bit.y = -9.0
	bit.still = true
	her.merge({"fast": false, "crouch": 0.0, "feed": 0.0, "hurry": false, "tour": false, "washIn": 3.0}, true)
	if ate:
		fed = clock
		logic.catPet(her)
		main.bagira.sound("purr", main.bagira.mouth)
		main.tell("Bagira eats it in two bites, and looks at your pocket for the next.")
func _meal(dt: float) -> void:
	meal_t += dt
	if meal == 1:
		var h := _hand()
		bit.merge({"x": h.x, "y": h.y, "z": h.z, "still": true}, true)
		if meal_t > 0.7:
			var f: Vector3 = -main.eye.basis.z
			logic.tossTreat(bit, [h.x, h.y, h.z], [main.me.x, 1.45 + main.me.y, main.me.z], [f.x, f.y, f.z], her)
			meal = 2
			meal_t = 0.0
	elif meal == 2:
		if not bit.still: logic.ballStep(bit, dt)
		if her.mode != "rest":
			her.fast = true
			if her.path: her.path = []
			meal_t = 0.0
		elif bit.still and logic.catPlay(her, bit.x, bit.z, 0.25):
			her.fast = true
			meal = 3
			meal_t = 0.0
		elif meal_t > 9.0:
			_meal_over(false)
			main.tell("The treat has rolled where Bagira will not go. She looks at you as if that were your doing.")
	elif meal == 3:
		if her.mode == "rest" and her.place in ["toyA", "toyB"]:
			her.feed = 1.0
			meal = 4
			meal_t = 0.0
			return
		if her.barred:
			if not told:
				told = true
				main.tell("You are standing between Bagira and her treat.")
			meal_t -= dt * 0.7
		if meal_t > 14.0 or her.mode == "rest" and meal_t > 3.0:
			_meal_over(false)
			main.tell("Bagira gives up on the treat, and pretends she never wanted it.")
	else:
		if meal_t > 1.0: bit.y = -9.0
		if meal_t > 2.5: _meal_over(true)

func live(dt: float) -> void:
	clock += dt
	if meal: _meal(dt)
	if soon and not main.seats.busy():
		soon = false
		want()
	if on:
		if glide and logic.glideStep(main.me, glide, clock * 1000.0):
			on = false
			glide = null
			_picked()
	elif play:
		play_t += dt
		if play == 3:
			if look_back:                                # up again, and round to where you were looking, or to her
				var me: Dictionary = main.me
				var to := atan2(me.x - her.x, me.z - her.z) if backs else float(look_back[0])
				var turn := angle_difference(me.yaw, to)
				me.yaw += turn * (1.0 - exp(-dt * 7.0))
				me.pitch += (float(atan2(her.y + 0.2 - 1.45, maxf(0.3, Vector2(her.x - me.x, her.z - me.z).length())) if backs else look_back[1]) - me.pitch) * (1.0 - exp(-dt * 7.0))
				if absf(turn) < 0.03 or play_t > 1.4: look_back = null
			if not her.game and play_t > 0.2: logic.woolReady(her, ball)
			if held >= 0.0: held = minf(held + dt, 1.2)
			if her.game: her.game.eager = held > 0.1
			if play_t > 60.0: end("You put the wool down again.")
		elif play < 3:                                   # she is up on something, or on her way
			if play_t > 0.25 and logic.woolSeen(her, ball):
				play = 4
				play_t = 0.0
			elif play == 1 and play_t > 0.35:
				if her.mode != "rest":
					her.fast = true
					if her.path: her.path = []
					if play_t > 9.0: end()
				else:
					var to: Array = logic.ballRest(ball)
					if logic.catPlay(her, to[0], to[1]):
						her.fast = true
						play = 2
						play_t = 0.0
					elif play_t > 6.0: end("Bagira watches the wool roll, and stays where she is.")
			elif play == 2:
				if her.mode == "rest" and play_t > 1.0:
					play = 1
					play_t = 1.0
				elif play_t > 14.0: end()
		else:
			var g = her.game
			if not g: end()
			else:
				while g.news.size(): _news(g.news.pop_front())
				yours = g.do == "wait" or g.do == "bat" and g.get("gone", false)
				if g.do == "over": end()
	if play != 3 or on: logic.woolRun(ball, dt * pace(), her if play == 1 and play_t < 3.0 else null)
	_show()

func in_fist() -> void:                              # after your eye has its place for this picture
	if play == 3 and not on:
		var h: Vector3 = _hand() + main.eye.basis * Vector3(0.0, 0.10, 0.16) * smoothstep(0.0, 0.5, held)
		ball.merge({"x": h.x, "y": h.y, "z": h.z, "still": true}, true)
		_show()
var drawn := Vector3.INF
func _show() -> void:
	var p: Array = logic.woolNow(ball)
	var at := Vector3(p[0], p[1], p[2])
	crumb.visible = bit.y > 0.0
	crumb.position = Vector3(bit.x, bit.y, bit.z)
	under.position = Vector3(at.x, 0.004, at.z)
	under.visible = at.y < 0.6
	under.transparency = clampf((at.y - 0.05) / 0.5, 0.0, 1.0)
	body.position = at
	body.quaternion = Quaternion(ball.q[0], ball.q[1], ball.q[2], ball.q[3]).normalized()
	thread.visible = play != 3
	if at.distance_to(drawn) < 0.002: return
	if drawn == Vector3.INF or play == 3: tail = _laid(at)
	drawn = at
	_draw_thread(at)
# its loose end trails behind it over the floor: each piece no farther from the one before than its length
var tail: Array = []
func _laid(at: Vector3) -> Array: return range(4).map(func(i): return Vector3(at.x + 0.054 + 0.052 * (cos(-1.2 + i * 0.42) - cos(-1.2)), 0.0022, at.z - 0.020 + 0.052 * (sin(-1.2 + i * 0.42) - sin(-1.2))))
func _draw_thread(at: Vector3) -> void:
	var from := Vector3(at.x, maxf(0.0022, at.y - 0.030), at.z)
	for i in 4:
		var to: Vector3 = from if i == 0 else tail[i - 1]
		var far := 0.062 if i == 0 else 0.028
		if tail[i].distance_to(to) > far: tail[i] = to + (tail[i] - to).normalized() * far
		tail[i].y = maxf(0.0022, minf(tail[i].y, to.y))
	var way := [from] + tail
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var l := (b - a).normalized()
		var s := l.cross(Vector3.UP).normalized() if absf(l.y) < 0.99 else Vector3.RIGHT
		var u := s.cross(l)
		for k in 6:
			var n0 := s * cos(k * TAU / 6.0) + u * sin(k * TAU / 6.0)
			var n1 := s * cos((k + 1) * TAU / 6.0) + u * sin((k + 1) * TAU / 6.0)
			for v in [[a, n0], [b, n1], [b, n0], [a, n0], [a, n1], [b, n1]]:
				m.surface_set_normal(v[1])
				m.surface_add_vertex(v[0] + v[1] * 0.0021)
	m.surface_end()
	thread.mesh = m
