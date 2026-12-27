extends Node3D
# The room of Parallel Shelf in a window of its own: to walk in, with the books of your shelf, each of which you can take.
# It is started by the Shelf's core, which it talks to over this machine's loopback, one JSON object a line.
var line := StreamPeerTCP.new()
var known := false
var said_word := false
var heard := PackedByteArray()
var waited := 0.0
var alone := false                     # started by hand: sample books, and no Shelf to answer to
var me: Dictionary                     # you: where you stand, and how you walk (logic.gd, the app's own)
var keys := {"fwd": false, "back": false, "left": false, "right": false, "turnL": false, "turnR": false, "slow": false}
var stride := 0.0
var beat := 0
var striding := 0.0
var foot: AudioStreamPlayer
var glance := 0.0                      # your eyes go to Snowflake for so long, by themselves
var glance_from := Vector2.INF
var eye: Camera3D
const Slip := preload("res://slip.gd")
var things
var at_thing := ""                     # what you look at that opens in the Shelf (things.gd)
var hint: Slip
var line_: Slip                       # what happens in the room, and what Bagira says
var aim: ColorRect
var corners: Control
var close: Control                     # the button that closes the window
var hears := false                     # it is told of changes while it is open (an older core does not pass them on)
var around                             # what Bagira can be asked for, round her (around.gd)
var wool                               # ... and two of those: the wool and the treat (wool.gd)
var bar: Slip                          # what the wool in your hand can do
var free_: Slip                      # shown while the pointer is free
var holds := false                     # the room has the pointer whenever its window is in front
var shelf: Node3D                      # the books (books.gd)
var boards: Node3D                     # names, requests, the node (boards.gd)
var bagira: MeshInstance3D            # cat.gd
var sheets := []                       # the materials with the room's recorded colours
var says := []                         # what she says when she is asked (the app's own lines)
var last_said := ""
var silent := 0.0                      # seconds since she last spoke
var at_her := false                    # you look at her
var darts: Node3D                      # darts.gd
var hoop: Node3D                       # hoop.gd
var at_ball := false                   # you look at Bagira's ball, or stand before a game at the hoop that you left
var at_board := false                  # you stand at the line of the dartboard
var seats                              # seats.gd
var office: Node3D                     # the chair at the desk, which rolls out for you
var at_seat := ""                      # you look at one
var looked := -1                       # which of them you look at
var pace_t := 0.0
var pace_n := 0
var takes := 0.0                        # how long a picture takes the graphics, in ms, lately
var fine_n := 0
const FINE := [1.0, 0.85, 0.7, 0.55]
var pace_worst := 0.0

func _ready() -> void:
	_large()
	RenderingServer.set_default_clear_color(Color(0.02, 0.025, 0.023))
	_room()
	_you()
	_words()
	darts = load("res://darts.gd").new()
	add_child(darts)
	darts.setup(self)
	hoop = load("res://hoop.gd").new()
	add_child(hoop)
	hoop.setup(self)
	wool = load("res://wool.gd").new()
	add_child(wool)
	wool.setup(self)
	var port := OS.get_environment("SHELF_ROOM_PORT")
	if port == "":
		alone = true
		var some := []
		for k in 200: some.append({"cid": "s%d" % k, "title": ["Meditations", "Walden", "The Time Machine", "Frankenstein", "Dracula", "Emma", "The Picture of Dorian Gray", "Around the World in Eighty Days"][k % 8] + (" %d" % (k / 8 + 1) if k > 7 else ""), "author": "Sample", "at": "parallel" if k < 140 else "yours" if k < 180 else "reading" if k < 190 else "liked"})
		shelf.stand(some)
		_boards({"names": ["Reader One", "Reader Two", "Reader Three"], "notes": [{"id": "a1", "text": "Anything by Epictetus?"}, {"id": "b7", "text": "The Machine Stops, in any language, please", "mine": true}], "asked": 2, "node": {"state": "Online", "height": 1284002, "peers": 9, "epoch": 41}, "plate": "7 likes", "says": ["“{book}”? It holds up.", "Read something."], "pictures": _tried()})
	else:
		line.connect_to_host("127.0.0.1", int(port))
	if OS.get_environment("SHELF_ROOM_PICTURES") != "": _pictures(OS.get_environment("SHELF_ROOM_PICTURES"))
	else: _hold()

func _lamp(at: Vector3, tint: Color, energy: float, reach: float, shadow := true) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = shadow
	l.light_size = 0.08
	add_child(l)

# Metres; x right, y up, z towards the door.
# what is not on the sheets: the hoop's net, and the flowers (petals, stems, florets)
const PLAIN := {1002: Color(0.60, 0.58, 0.53), 1003: Color(0.13, 0.25, 0.60), 1004: Color(0.16, 0.22, 0.10), 1005: Color(0.12, 0.10, 0.42)}
const X0 := -3.0
const X1 := 2.3
const Z0 := -2.3
const Z1 := 2.3
const RH := 3.1
# The room of Parallel Shelf: every part of it with its own size and place (baked.mesh), wearing the colours and the light
# of the app's own room, which are stored for each of its surfaces (sheet-<n>.res). Nothing is left to work out while you
# walk. Both are made from the app's room beforehand. A mesh for each sheet; number 1000 is the glass.
func _parts() -> int:
	var f := FileAccess.open("res://baked.mesh", FileAccess.READ)
	if f == null: return 0
	var n := f.get_32()
	office = Node3D.new()
	add_child(office)
	for g in n:
		var m := f.get_32()
		var points := f.get_32()
		var corners := f.get_32()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		var v := f.get_buffer(points * 12).to_float32_array()
		var q := f.get_buffer(points * 12).to_float32_array()
		var u := f.get_buffer(points * 8).to_float32_array()
		var i := f.get_buffer(corners * 4).to_int32_array()
		var vs := PackedVector3Array()
		var ns := PackedVector3Array()
		var us := PackedVector2Array()
		vs.resize(points)
		ns.resize(points)
		us.resize(points)
		for k in points:
			vs[k] = Vector3(v[k * 3], v[k * 3 + 1], v[k * 3 + 2])
			ns[k] = Vector3(q[k * 3], q[k * 3 + 1], q[k * 3 + 2])
			us[k] = Vector2(u[k * 2], u[k * 2 + 1])
		for k in range(0, corners, 3):                     # (its front is the other way round here)
			var t := i[k + 1]
			i[k + 1] = i[k + 2]
			i[k + 2] = t
		a[Mesh.ARRAY_VERTEX] = vs
		a[Mesh.ARRAY_NORMAL] = ns
		a[Mesh.ARRAY_TEX_UV] = us
		a[Mesh.ARRAY_INDEX] = i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		var o := MeshInstance3D.new()
		o.mesh = mesh
		var l := StandardMaterial3D.new()
		if m == 1000:
			l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			l.albedo_color = Color(0.75, 0.85, 0.80, 0.10)
			l.roughness = 0.06
			o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif m == 1001:
			o.material_override = _city()
			add_child(o)
			continue
		elif PLAIN.has(m):
			l.albedo_color = PLAIN[m]
			l.roughness = 0.85
			l.cull_mode = BaseMaterial3D.CULL_DISABLED
		else:
			var w := ShaderMaterial.new()
			w.shader = load("res://room.gdshader")
			w.set_shader_parameter("sheet", load("res://sheet-%d.res" % (m % 1000)))
			sheets.append(w)
			o.material_override = w
			(office if m >= 2000 else self).add_child(o)
			var still := StaticBody3D.new()                  # (what keeps a lamp's light off her: on a layer of its own)
			still.collision_layer = 4
			still.collision_mask = 0
			var form := CollisionShape3D.new()
			form.shape = mesh.create_trimesh_shape()
			still.add_child(form)
			add_child(still)
			continue
		o.material_override = l
		add_child(o)
	return n

# The city, as it is seen from the middle of the room, laid round it as far off as its houses stand: walk along the window
# and it moves behind the bars.
func _city() -> ShaderMaterial:
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded;
uniform sampler2D city : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 at;
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	const float FAR = 26.0;
	vec3 o = CAMERA_POSITION_WORLD - vec3(-0.68, 1.62, 0.0), d = normalize(at - CAMERA_POSITION_WORLD);
	float b = dot(o, d); vec3 q = normalize(o + d * (sqrt(b * b - dot(o, o) + FAR * FAR) - b));
	vec2 way = vec2(atan(q.x, -q.z) / radians(170.0) + 0.5, 0.5 - asin(q.y) / radians(120.0));
	vec3 c = texture(city, clamp(way, 0.001, 0.999)).rgb;
	vec2 cell = vec2(2.30, 1.50) / vec2(6.0, 3.0), f = fract(vec2(at.x + 1.825, 2.80 - at.y) / cell);
	float e = min(min(f.x, 1.0 - f.x) * cell.x, min(f.y, 1.0 - f.y) * cell.y);
	ALBEDO = mix(c, vec3(0.018, 0.026, 0.032), clamp(smoothstep(0.06, 0.0, e) * 0.24 + smoothstep(0.70, 1.0, f.y) * 0.15, 0.0, 0.6));
}"""
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("city", load("res://sheet-8.res"))
	return m

func _room() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.01, 0.012, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.44, 0.32)
	e.ambient_light_energy = 0.28
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR      # (the sheets hold the colours as they are to be seen)
	env.environment = e
	add_child(env)
	print("the room: ", _parts(), " sheets")
	shelf = preload("res://books.gd").new()
	add_child(shelf)
	boards = load("res://boards.gd").new(shelf.letters if shelf.letters else ThemeDB.fallback_font)
	add_child(boards)
	# the lamps, for what is not on the sheets: books, and whoever walks in
	_lamp(Vector3(0.0, 2.72, 0.45), Color(1.0, 0.70, 0.45), 1.7, 5.5)
	_lamp(Vector3(-2.40, 1.86, -0.20), Color(1.0, 0.55, 0.20), 0.9, 3.2)
	_lamp(Vector3(1.95, 1.36, -1.95), Color(1.0, 0.62, 0.30), 1.7, 4.2)
	_lamp(Vector3(-0.52, 1.05, -1.35), Color(0.40, 0.85, 1.0), 0.22, 1.8, false)
	_lamp(Vector3(-0.675, 2.05, -1.95), Color(0.35, 0.55, 1.0), 0.5, 3.4, false)
	_lamp(Vector3(1.22, 2.22, -2.02), Color(1.0, 0.80, 0.52), 0.35, 1.3, false)
	_lamp(Vector3(-2.265, 2.02, -2.05), Color(1.0, 0.80, 0.52), 0.30, 1.2, false)
	_lamp(Vector3(-1.85, 2.48, 2.06), Color(1.0, 0.80, 0.52), 0.35, 1.4, false)

func _you() -> void:
	eye = Camera3D.new()
	eye.fov = 68
	eye.near = 0.03
	add_child(eye)
	AudioServer.set_bus_volume_db(0, linear_to_db(0.7))           # all of it as loud as in the room drawn by the Shelf
	foot = AudioStreamPlayer.new()
	add_child(foot)
	bagira = load("res://cat.gd").new(sheets)
	add_child(bagira)
	me = bagira.logic.newPlayer()
	seats = load("res://seats.gd").new(bagira.logic)
	things = load("res://things.gd").new(bagira.logic)
	bagira.glance.connect(func(secs: float):
		if glance <= 0.0: glance_from = Vector2.INF
		glance = maxf(glance, secs))
	bagira.news.connect(func(what: String):
		if what == "caught": tell("Bagira has caught Snowflake. She looks round to see whether you saw.")
		elif what == "missed": tell("Snowflake was quicker. Bagira inspects the hole for faults.")
		elif what == "let": tell(["Still shaking? I have had you under this paw a hundred times, Snowflake. If I were hungry, you would know.", "I took you for wool again. In my defence, Snowflake, you are the right size, and you roll.", "Off you go, Snowflake. And turn left at the bowl for once. You always go right, it is embarrassing for both of us."].pick_random(), true))

func _words() -> void:
	var c := CanvasLayer.new()
	add_child(c)
	corners = load("res://corners.gd").new(shelf.letters)
	c.add_child(corners)
	aim = ColorRect.new()
	aim.color = Slip.SIGNAL
	aim.size = Vector2(5, 5)
	aim.mouse_filter = Control.MOUSE_FILTER_IGNORE   # (the held pointer lies exactly here: without this the point takes every move and click)
	aim.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	c.add_child(aim)
	hint = Slip.new(shelf.letters, 64.0, true)       # what you look at
	c.add_child(hint)
	free_ = Slip.new(shelf.letters, 64.0, true)
	free_.text = "The room\n[CLICK] Look around · [ESC] Close the 3D view"
	c.add_child(free_)
	line_ = Slip.new(shelf.letters, 122.0)
	bar = Slip.new(shelf.letters, 64.0, true)
	c.add_child(bar)
	around = load("res://around.gd").new()
	c.add_child(around)
	line_.over = [hint, free_, bar]
	c.add_child(line_)
	close = load("res://close.gd").new()
	close.chosen.connect(func(): get_tree().quit())
	c.add_child(close)

# As large as the screen has room for, and its words as large as everywhere else on it: a window is counted in the
# screen's own dots, and there are two of them to a point on most Macs.
func _large() -> void:
	var w := get_window()
	var fine := maxf(1.0, DisplayServer.screen_get_scale(w.current_screen))
	_words_large(fine)
	w.size_changed.connect(_words_large.bind(fine))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var free: Rect2i = DisplayServer.screen_get_usable_rect(w.current_screen)
	if free.size.x < 200: return                     # (no screen: the tests)
	w.min_size = Vector2i(Vector2(720, 450) * fine)
	w.size = Vector2i(Vector2(free.size) * 0.94)
	if OS.get_environment("SHELF_ROOM_PICTURES") == "": w.position = free.position + (free.size - w.size) / 2

# In a large window the words are up to a quarter larger; a small one has no room for that.
func _words_large(fine: float) -> void:
	var w := get_window()
	var points := Vector2(w.size) / fine
	var by := fine * clampf(minf(points.x / 1180.0, points.y / 700.0), 1.0, 1.25)
	if not is_equal_approx(w.content_scale_factor, by): w.content_scale_factor = by

func _unhandled_input(ev: InputEvent) -> void:
	if wool.play == 3 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT or ev is InputEventKey and not ev.echo and ev.physical_keycode == KEY_G):
		if ev.pressed: wool.press()
		else: wool.release()
		return
	if hoop.takes and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and hoop.input(ev):
		looked = -2
		return
	if darts.on and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and darts.input(ev):
		looked = -2
		return
	if ev is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		bagira.logic.look(me, ev.screen_relative.x, ev.screen_relative.y)      # (in the screen's dots, however large the words are)
		if ev.screen_relative.length() > 1.5:
			glance = 0.0
			glance_from = Vector2.INF
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: _hold()
		else: _take()
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _let()
			else: get_tree().quit()
		elif ev.physical_keycode == KEY_E: _take()
		elif at_her and (ev.physical_keycode == KEY_B or ev.physical_keycode == KEY_T): _talk()
		elif at_her and ev.physical_keycode == KEY_F: wool.treat()
		elif ev.physical_keycode == KEY_G and (at_her or wool.play and wool.yours): wool.want()
		elif ev.physical_keycode == KEY_L and looked >= 0: _open(things.LISTS.get(shelf.all[looked].at, "shelves"))
		elif ev.physical_keycode == KEY_SPACE:
			if seats.busy(): seats.rise(me)
			else: bagira.logic.jump(me)
		elif ev.physical_keycode == KEY_M:
			_mute(not bagira.muted)
			say({"did": "mute", "on": bagira.muted})
			tell("All sound is off. Press M to turn it on again." if bagira.muted else "Sound is on again.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if corners and not hears: _privacy("")       # (it can be changed in the app now, and this window would not be told)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and holds: _hold()

# The room takes the pointer: at the start, when its window comes back to the front, and when you click. Started by another
# program the window is not in front at once, and a pointer taken too early is not held: so it is let go and taken again.
func _hold() -> void:
	holds = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().process_frame
	if holds and get_window().has_focus(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _let() -> void:
	holds = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _take() -> void:
	if at_her:
		bagira.stroke()
		return
	if at_ball or at_board: wool.end()
	if at_ball:
		hoop.enter()
		hint.text = ""
		return
	if at_board:
		darts.enter()
		hint.text = ""
		return
	if at_seat:
		seats.sit(at_seat, me, bagira.her)
		return
	if at_thing != "":
		_open(at_thing)
		return
	if looked < 0: return
	say({"did": "take", "cid": shelf.all[looked].cid})
	_let()

# One of the room's menus: it opens in the Shelf, which comes to the front with it, as a book does.
func _open(what: String) -> void:
	if not things.NAMES.has(what): return
	say({"did": "open", "what": what})
	_let()

func _live(dt: float) -> void:
	if hoop.on:                                      # on your way to a mark, on it, or at a game: your feet are still
		hoop.live(dt)
		aim.visible = false
		eye.position = Vector3(me.x, 1.45 + me.y, me.z)
		eye.rotation = Vector3(me.pitch, me.yaw, 0)
		hoop.in_fist()
		bagira.live(dt * hoop.slow, me, false)       # (the room goes slowly for the last of her leap)
		hoop.in_teeth()
		return
	if darts.on:                                     # at the line: your feet are still
		darts.live(dt)
		aim.visible = false
		eye.position = Vector3(me.x, 1.45 + me.y, me.z)
		eye.rotation = Vector3(me.pitch, me.yaw, 0)
		bagira.live(dt, me, false)
		return
	darts.live(dt)
	hoop.live(dt)
	wool.live(dt)
	if wool.on:                                      # you are walked to the wool
		aim.visible = false
		around.want = false
		hint.text = ""
		looked = -2
		eye.position = Vector3(me.x, 1.45 + me.y, me.z)
		eye.rotation = Vector3(me.pitch, me.yaw, 0)
		bagira.live(dt, me, false)
		return
	for k in KEYS: keys[k] = KEYS[k].any(func(c): return Input.is_physical_key_pressed(c))
	me.cat = bagira.her
	if not seats.live(dt, me, keys.fwd or keys.back or keys.left or keys.right):
		bagira.logic.walk(me, keys, dt)
		bagira.logic.fall(me, dt)
	bagira.taken = seats.taken()
	office.position.z = 0.30 * seats.out(dt)
	var pace := Vector2(me.vx, me.vz).length()
	var going: bool = keys.fwd or keys.back or keys.left or keys.right
	_glance(dt, going)
	# your steps, at a walker's rate (as in Room.qml)
	var swing := minf(1.0, pace / 2.3) if me.y < 0.001 else 0.0
	striding += (swing - striding) * minf(1.0, dt * (12.0 if swing < striding else 7.0))
	if pace > 0.03: stride += dt * 7.6 * pow(minf(1.0, pace / 2.3), 0.55)
	var now := floori((stride - PI / 2) / PI)
	if now != beat:
		beat = now
		if striding > 0.22 and me.y < 0.001: _step()
	eye.position = Vector3(me.x, 1.45 + me.y - me.get("sit", 0.0) + 0.006 * striding * cos(stride * 2.0), me.z)
	eye.rotation = Vector3(me.pitch, me.yaw, 0)
	hoop.in_fist()
	wool.in_fist()
	bagira.live(dt * wool.pace(), me, not hoop.busy() and not wool.busy())
	_way(dt)
	var her: bool = not wool.play and bagira.met(eye.global_position, -eye.global_basis.z, 1.9) >= 0.0
	var at: int = -1 if her else shelf.met(eye.global_position, -eye.global_basis.z, 2.6)
	var board: bool = not her and at < 0 and not seats.busy() and darts.at_line(me)
	var ball_: bool = not her and at < 0 and not board and not seats.busy() and hoop.at_line(me)
	var chair := ""
	var thing := ""
	if not (her or at >= 0 or board or ball_ or not seats.going.is_empty()):
		var on: Array = things.met(eye.global_position, -eye.global_basis.z)
		thing = on[0]
		if not seats.busy(): chair = seats.met(eye.global_position, -eye.global_basis.z)
		if chair != "" and seats.BOXES[chair].get_volume() <= on[1] + 0.001: thing = ""
		else: chair = ""
		if thing == "chair" or seats.busy() and things.ELSEWHERE.has(thing): thing = ""
	if at != looked or her != at_her or board != at_board or chair != at_seat or ball_ != at_ball or thing != at_thing:
		at_seat = chair
		looked = at
		at_board = board
		at_ball = ball_
		at_her = her
		at_thing = thing
		shelf.show_out(at)
		hint.text = "" if hoop.takes else "" if her else "Darts\n[E] Play" if board else hoop.hint() if ball_ else "%s\n[E] Sit down" % seats.NAMES[chair] if chair else things.words(thing) if thing else "" if at < 0 else "%s\n%s" % [String(shelf.all[at].title).replace("\n", " "), " · ".join(["[E] Open", String(shelf.all[at].author).replace("[", "(").replace("]", ")").replace(" · ", ", ").left(40), "[L] List"].filter(func(w): return w != ""))]
	aim.visible = not her
	if her: around.show_round(_her_head(), dt)
	else: around.want = false
	bar.text = "" if hint.text != "" else "The wool\n[G] Let go to throw" if wool.play == 3 and wool.held >= 0.0 else "The wool\n[G] Throw · Hold it to throw farther" if wool.play == 3 else "The wool\n[G] Your throw" if wool.play == 4 and wool.yours else ""

# her head in the window: the plates round it keep clear of it
func _her_head() -> Rect2:
	var h: Array = bagira.her.headAt
	var mid := Vector3(h[0], h[1], h[2])
	var at := eye.unproject_position(mid)
	var r := maxf(24.0, at.distance_to(eye.unproject_position(mid + eye.basis.y * 0.10)))
	return Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0)

const KEYS := {"fwd": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "slow": [KEY_SHIFT]}

func _step() -> void:
	foot.stream = load_sound("step%d" % (1 + posmod(beat, 2) + 2 * randi_range(0, 2)))
	foot.pitch_scale = randf_range(0.97, 1.04)
	foot.volume_db = linear_to_db(randf_range(0.031, 0.041))
	if not bagira.muted: foot.play()

func load_sound(what: String) -> AudioStreamWAV:
	if not bagira.SOUNDS.has(what): bagira.SOUNDS[what] = AudioStreamWAV.load_from_file("res://sound/%s.wav" % what)
	return bagira.SOUNDS[what]

# He is small and quick: your eyes go to him by themselves, closer, and then back to where they were. Move, and they are yours at once.
func _glance(dt: float, going: bool) -> void:
	var to := 68.0
	if glance > 0.0 and going:
		glance = 0.0
		glance_from = Vector2.INF
	elif glance > 0.0:
		if glance_from == Vector2.INF: glance_from = Vector2(me.yaw, me.pitch)
		glance -= dt
		var him := Vector3(maxf(bagira.mus.x, -2.98), 0.05, bagira.mus.z) - eye.position
		if bagira.mus.do == "home" or bagira.mus.do == "flee": glance = 0.0
		_eyes(atan2(-him.x, -him.z), atan2(him.y, Vector2(him.x, him.z).length()), dt * 5.0)
		to = 2.0 * rad_to_deg(atan(clampf(0.50 / maxf(0.3, Vector2(him.x, him.z).length()), 0.13, 0.6745)))
	elif glance_from != Vector2.INF:
		_eyes(glance_from.x, glance_from.y, dt * 4.0)
		if absf(angle_difference(me.yaw, glance_from.x)) + absf(me.pitch - glance_from.y) < 0.008 or going: glance_from = Vector2.INF
	eye.fov = lerpf(eye.fov, to, 1.0 - exp(-dt * 5.0))

func _eyes(yaw: float, pitch: float, k: float) -> void:
	me.yaw += angle_difference(me.yaw, yaw) * (1.0 - exp(-k))
	me.pitch += (pitch - me.pitch) * (1.0 - exp(-k))

var told := 0.0
func tell(text: String, hers := false) -> void:      # a line that shows for a few seconds
	var own: Array = Slip.Lang.her(text) if hers else []
	if own: text = own[0]
	line_.text = ("Bagira: " if hers else "") + text
	told = 7.0
	if not hers: return                              # (as long as her voice takes: lineSecs in Room.qml)
	told = 1.6 + text.length() * 0.047 + (text.count(".") + text.count(":") + text.count("!") + text.count("?")) * 0.52 + text.count(",") * 0.19
	if own: told = own[1] + 1.6
	bagira.logic.catSpeak(bagira.her, told)
	if not bagira.muted: say({"did": "speak", "line": text})

# You are in her way: she goes round you, or asks you to move and waits for as long as that takes to say (asksWay in Room.qml).
const WAY := {"round": ["Mrr. You are standing in my way.", "Mrr. That is my road you are on.", "Mrr. Could you move? No? I will, then."],
	"barred": ["Mrr. You are standing in my way.", "Mrr. I go round nobody. Move.", "Mrr. Move a little. I have somewhere to be."]}
var way_rest := 0.0                             # for so many seconds she goes round you without a word
func _way(dt: float) -> void:
	way_rest = maxf(0.0, way_rest - dt)
	var how: String = bagira.her.inWay
	if how == "": return
	bagira.her.inWay = ""
	if hoop.busy() or wool.busy() or told > 0.0 or how == "round" and way_rest > 0.0: return
	way_rest = 20.0
	tell(Slip.Lang.of_these(WAY[how]).pick_random(), true)
	if how == "barred": bagira.her.asked = told

# She says something of her own: when you ask her, and now and then without. The lines are the app's; the books in them stand on these shelves.
func _talk() -> void:
	if says.is_empty() or told > 0.0 and line_.text.begins_with("Bagira: "): return
	var mine: Array = Slip.Lang.of_these(says)
	var line: String = mine.pick_random()
	if mine.size() > 1:
		while line == last_said: line = mine.pick_random()
	last_said = line
	silent = 0.0
	if Slip.Lang.her(line).is_empty(): line = line.replace("{book}", shelf.all.pick_random().title if not shelf.all.is_empty() else "Meditations")      # (her Serbian ones name no title)
	tell(line, true)

func _process(dt: float) -> void:
	silent += dt
	if silent > (1200.0 if last_said else 210.0) and bagira.her.mode == "rest" and not bagira.her.asleep and not bagira.hunt and not darts.on and not hoop.busy(): _talk()
	_live(minf(dt, 0.05))
	free_.visible = Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and OS.get_environment("SHELF_ROOM_PICTURES") == ""
	corners.where = "seated" if seats.busy() else "walking"
	corners.muted = bagira.muted
	corners.keys = not (darts.on or hoop.takes or free_.visible)
	close.ready_ = free_.visible
	close.visible = free_.visible or corners.keys      # (in a game Esc leaves the game: its card says so)
	told -= dt
	if told <= 0.0 and line_.text != "": line_.text = ""
	pace_t += dt
	pace_n += 1
	pace_worst = maxf(pace_worst, dt)
	takes = lerpf(takes, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()), 0.03)
	if pace_t >= 5.0:
		if get_window().has_focus(): _fine(pace_n / pace_t)      # (behind other windows it is shown fewer)
		say({"did": "pace", "fps": roundi(pace_n / pace_t), "worst": roundi(pace_worst * 1000)})
		if alone: print("pace ", roundi(pace_n / pace_t), " worst ms ", roundi(pace_worst * 1000))
		pace_t = 0.0
		pace_n = 0
		pace_worst = 0.0
	if not alone: _hear(dt)

# Where the graphics cannot keep up with a window this large, the room is drawn a step less fine, and brought up to size
# again (never the words): better than a picture that stutters.
# (Told by the pictures it gets shown, with the graphics at work all the while: a chip with time to spare runs slower, and
# its time for one picture says nothing.)
func _fine(shown: float) -> void:
	if shown > 50.0 or takes < 14.0 or fine_n >= FINE.size() - 1 or OS.get_environment("SHELF_ROOM_PICTURES") != "": return
	fine_n += 1
	takes = 0.0
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = FINE[fine_n]
	print("drawn at ", FINE[fine_n], " of the window's size")

func say(what: Dictionary) -> void:
	if known: line.put_data((JSON.stringify(what) + "\n").to_utf8_buffer())
	elif alone and what.did != "pace": print(JSON.stringify(what))

func _hear(dt: float) -> void:
	line.poll()
	var now := line.get_status()
	if now == StreamPeerTCP.STATUS_CONNECTED:
		if not said_word:
			said_word = true
			known = true
			line.set_no_delay(true)
			line.put_data((JSON.stringify({"word": OS.get_environment("SHELF_ROOM_WORD")}) + "\n").to_utf8_buffer())
		var n := line.get_available_bytes()
		if n > 0: heard.append_array(line.get_data(n)[1])
		var end := heard.find(10)
		while end >= 0:
			var o = JSON.parse_string(heard.slice(0, end).get_string_from_utf8())
			heard = heard.slice(end + 1)
			if o is Dictionary: _told(o)
			end = heard.find(10)
	elif said_word or now == StreamPeerTCP.STATUS_ERROR:
		get_tree().quit()                                   # the Shelf is gone, and so is its room
	else:
		waited += dt
		if waited > 10.0: get_tree().quit()

func _told(o: Dictionary) -> void:
	if o.get("do") == "books" and o.get("books") is Array:       # the last of the list: what hangs on the walls
		var list: Array = o.books
		if not list.is_empty() and list[-1] is Dictionary and list[-1].get("walls") is Dictionary:
			var on_: Dictionary = list.pop_back().walls
			_boards(on_)
			if on_.has("only"): hears = true
			if on_.get("only") == true: return           # (news while it is open: the books stand as they stood)
		looked = -1
		shelf.stand(list)
		if OS.get_environment("SHELF_ROOM_TRY") != "" and not list.is_empty():      # the test of the link: takes the first by itself
			say({"did": "take", "cid": str(list[0].cid)})
	elif o.get("do") == "front":
		get_window().grab_focus()
		_hold()

# A test: three looks at the room, as pictures in this folder; the pointer is left alone.
func _pictures(to: String) -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var n := 0
	for v in [[Vector3(0.0, 0.01, 1.7), 0.0, -0.06], [Vector3(-1.1, 0.01, 0.5), PI / 2, -0.10], [Vector3(-1.2, 0.01, -0.3), 1.05, 0.0], [Vector3(-0.8, 0.01, -0.35), 0.25, -0.35], [Vector3(0.7, 0.01, -0.3), -0.55, -0.35],
			[Vector3(0.9, 0.01, 0.9), -1.35, -0.45], [Vector3(-0.3, 0.01, 0.3), PI, 0.0], [Vector3(-2.2, 0.01, -1.15), 0.0, 0.06], [Vector3(-1.85, 0.01, 1.1), PI, 0.3], [Vector3(1.5, 0.01, 1.0), PI, 0.05], [Vector3(0.14, 0.01, -1.05), 0.0, -0.5]]:
		me.x = v[0].x
		me.z = v[0].z
		me.yaw = v[1]
		me.pitch = v[2]
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/room-%d.png" % [to, n])
		n += 1
	# Bagira and Snowflake: [her place, her pose, where you stand, his place]
	for v in [["mid", "sit", Vector2(-0.2, 1.15), null], ["rug", "lie", Vector2(0.55, 0.95), null], ["mid", "stand", Vector2(0.45, 0.6), null], ["desk", "sit", Vector2(-1.3, -0.75), null], ["seat", "lie", Vector2(0.95, -0.45), null], ["rug", "sit", Vector2(-0.35, 1.3), Vector3(-1.75, 0.75, 0.6)]]:
		bagira.logic.catPut(bagira.her, v[0], v[1], 99)
		if v[3] != null:
			bagira.mus.merge({"do": "eat", "x": v[3].x, "z": v[3].y, "a": v[3].z, "crumb": 99.0, "stay": 99.0, "t": 0.0, "up": 1.0}, true)
		me.merge({"x": v[2].x, "z": v[2].y, "vx": 0.0, "vz": 0.0}, true)
		await get_tree().create_timer(0.3).timeout
		var to3: Vector3 = (Vector3(v[3].x, 0.03, v[3].y) if v[3] != null else Vector3(bagira.her.headAt[0], bagira.her.headAt[1] - 0.05, bagira.her.headAt[2])) - eye.position
		me.yaw = atan2(-to3.x, -to3.z)
		me.pitch = atan2(to3.y, Vector2(to3.x, to3.z).length())
		pace_t = 0.0
		pace_n = 0
		pace_worst = 0.0
		eye.fov = 68
		await get_tree().create_timer(1.0).timeout
		var v_ := get_viewport().get_viewport_rid()
		print("view ", n, ": ", roundi(pace_n / pace_t), " pictures a second, longest ", roundi(pace_worst * 1000), " ms; each takes the graphics ", snappedf(RenderingServer.viewport_get_measured_render_time_gpu(v_), 0.1), " ms, the processor ", snappedf(RenderingServer.viewport_get_measured_render_time_cpu(v_) + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), " ms")
		var zoom := 24.0 if v[3] == null else 9.0
		var end := Time.get_ticks_msec() + 500
		while Time.get_ticks_msec() < end:
			eye.fov = zoom
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/room-%d.png" % [to, n])
		n += 1
	# the dartboard: as you come to it, a turn in it, her turn, and her bowls below
	darts.scores({"best": {"301": 20.0}, "leaders": [{"n": 30.0, "name": "Reader O"}, {"n": 33.0, "name": "Reader T"}]})
	me.merge({"x": -0.9, "z": 1.3, "yaw": PI / 2 - 0.1, "pitch": 0.05}, true)
	for k in 5:
		if k == 1:
			darts.enter()
			await get_tree().create_timer(1.2).timeout
			for u in [Vector2(0.004, 0.104), Vector2(-0.052, 0.090)]: darts._fly(u, darts._hand(), 0.05); await get_tree().create_timer(0.3).timeout
			darts.press()
		elif k == 2:
			darts.fresh(501, true)
			darts.game.merge({"lines": [[441, 381, 296], [456, 356]], "left": [296, 356], "who": 1, "begun": 356}, true)
			for u in [Vector2(-0.002, 0.101), Vector2(0.06, -0.09)]: darts._fly(u, Vector3(-0.96, 0.3, 1.57), 0.05); await get_tree().create_timer(0.3).timeout
			darts._chalk()
			darts._fly(Vector2(0, 0.1), Vector3(-0.96, 0.3, 1.57), 1.6)
		elif k == 3:
			darts.leave()
			me.merge({"x": -2.1, "z": 1.35, "yaw": PI / 2, "pitch": -0.95}, true)
		elif k == 4: me.merge({"x": -2.35, "z": 1.6, "yaw": PI / 2, "pitch": 0.22}, true)
		await get_tree().create_timer(1.1).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/room-%d.png" % [to, n])
		n += 1
	for v in ["chair", "desk", "easel"]:                 # from the three seats
		seats.seat = ""
		seats.going = {}
		me.merge({"x": 0.0, "z": 0.2, "sit": 0.0}, true)
		seats.sit(v, me, bagira.her)
		await get_tree().create_timer(4.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/room-%d.png" % [to, n])
		n += 1
	bagira.logic.catPut(bagira.her, "lap", "lie", 99)     # Bagira on your lap, at the desk
	seats.rise(me)
	await get_tree().create_timer(0.7).timeout
	seats.sit("desk", me, bagira.her)
	await get_tree().create_timer(3.4).timeout
	bagira.logic.catPut(bagira.her, "office", "sit", 99)
	await get_tree().create_timer(3.0).timeout
	me.pitch = -0.85
	await get_tree().create_timer(0.6).timeout
	await _keep(to, n)
	seats.seat = ""
	me.sit = 0.0
	# the hoop: its ball by the door, the marks, her dunk in the air and over the ring, and a game
	me.merge({"x": 0.5, "z": 1.35, "yaw": 3.6, "pitch": -0.95}, true)
	await get_tree().create_timer(1.0).timeout
	await _keep(to, n + 1)
	hoop.enter()
	await get_tree().create_timer(3.0).timeout
	await _keep(to, n + 2)
	hoop._dunk_at("spin")
	var shot := 0
	var began := Time.get_ticks_msec()
	while shot < 3 and Time.get_ticks_msec() - began < 45000:
		await get_tree().process_frame
		var l = bagira.logic.catLeap(bagira.her) if hoop.dunk == 5 else null
		if shot == 0 and hoop.warm == 1 and hoop.said_t > 1.4 or shot == 1 and l and l.u > 0.55 or shot == 2 and hoop.dunk == 6 and hoop.dunk_t > 0.1:
			await _keep(to, n + 3 + shot)
			shot += 1
	await get_tree().create_timer(6.0).timeout
	hoop.sighted = true
	await _keep(to, n + 6)
	hoop.leave()
	# the plates round Bagira, the wool on the floor and in your hand, a computer, and what a book says
	seats.seat = ""
	seats.going = {}
	bagira.logic.catPut(bagira.her, "mid", "sit", 99)
	n += 7
	for v in [[Vector2(-0.2, 1.15), Vector3(bagira.her.x, 0.20, bagira.her.z)], [Vector2(-0.9, 0.9), Vector3(wool.ball.x, 0.05, wool.ball.z)], [Vector2(-0.4, -0.55), Vector3(-0.52, 1.02, -2.0)], [Vector2(-1.7, -0.6), Vector3(-2.7, 1.1, -0.65)]]:
		me.merge({"x": v[0].x, "z": v[0].y, "vx": 0.0, "vz": 0.0, "sit": 0.0}, true)
		var to4: Vector3 = v[1] - Vector3(me.x, 1.45, me.z)
		me.yaw = atan2(-to4.x, -to4.z)
		me.pitch = atan2(to4.y, Vector2(to4.x, to4.z).length())
		await get_tree().create_timer(1.0).timeout
		await _keep(to, n)
		n += 1
	Slip.Lang.start()
	me.merge({"x": -0.2, "z": 1.15, "yaw": atan2(-0.2 - bagira.her.x, 1.15 - bagira.her.z), "pitch": -0.9}, true)
	await get_tree().create_timer(1.0).timeout
	await _keep(to, n)
	wool.want()
	await get_tree().create_timer(3.4).timeout
	await _keep(to, n + 1)
	get_tree().quit()

func _keep(to: String, n: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/room-%d.png" % [to, n])

# All sound, here and in the app: the choice is one, whichever of the two it was made in.
func _mute(on: bool) -> void:
	if on == bagira.muted: return
	bagira.muted = on
	around.muted = on
	AudioServer.set_bus_mute(0, on)                     # what is sounding already stops too
	if on: say({"did": "speak", "line": ""})

func _privacy(state: String) -> void:
	if state == corners.privacy: return
	corners.privacy = state
	boards.privacy(state)

func _boards(o: Dictionary) -> void:
	if o.get("lang") == "sr": Slip.Lang.start()
	elif o.has("lang"): Slip.Lang.on = false
	if o.has("lang"): for s in [hint, free_, bar, line_, darts.card, hoop.card]: s._set_out()
	if o.get("names") is Array: boards.names(o.names)
	if o.get("notes") is Array: boards.notes(o.notes, int(o.get("asked", 0)))
	if o.get("node") is Dictionary: boards.node(o.node)
	if o.get("pictures") is Array: boards.pictures(o.pictures)
	if o.get("darts") is Dictionary:
		darts.scores(o.darts)
		if darts.best.get("hoop", 0.0) > 0.0: hoop.hers = clampf(darts.best.hoop, hoop.rules.HERS_BEST, hoop.rules.HERS_LOOSE)
	if o.get("says") is Array: says = o.says.map(func(l): return str(l))
	if o.has("plate"): boards.plate(str(o.plate))
	if o.has("muted"): _mute(o.muted == true)
	if o.has("privacy"): _privacy(str(o.privacy).left(40))
	corners.queue_redraw()
	close._set_out()

func _tried() -> Array:                    # six pictures to look at while there is no app to send any
	var out := []
	for k in 6:
		var i := Image.create(371, 250, false, Image.FORMAT_RGB8)
		i.fill(Color("efe9d8"))
		i.fill_rect(Rect2i(30 + k * 40, 40, 90, 120), Color.from_hsv(k / 6.0, 0.7, 0.7))
		i.fill_rect(Rect2i(30, 200, 300, 8), Color("152521"))
		out.append(Marshalls.raw_to_base64(i.save_jpg_to_buffer(0.8)))
	return out
