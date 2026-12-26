extends Node3D
# What changes in the room: the contributors' names on the oak board, readers' requests on the cork, and what this machine's
# node says of itself on the right-hand computer. Each is set here as the app sets it (boardArt, notesArt and tubes in Room.qml),
# once for every change, and laid on its board in the light that falls there (board.gdshader).
const INK := Color("152521")
const PAPER := Color("f5f5ef")
const YELLOW := Color("ffd328")
var serif: Font
var slanted := FontVariation.new()
var mono := _face(["Fira Code", "Menlo", "DejaVu Sans Mono"], 600)
var sans := _face(["Public Sans", "Inter", "Helvetica Neue", "DejaVu Sans"], 400)
var bold := _face(["Public Sans", "Inter", "Helvetica Neue", "DejaVu Sans"], 700)
var light := ImageTexture.new()
var bold_mono := _face(["Fira Code", "Menlo", "DejaVu Sans Mono"], 700)
var pages := {}
var hung: Array[MeshInstance3D] = []
var pilot := MeshInstance3D.new()

func _face(names: Array, weight: int) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	f.font_weight = weight
	return f

func _init(letters: Font) -> void:
	serif = letters
	slanted.base_font = letters
	slanted.variation_transform = Transform2D(Vector2(1, 0), Vector2(0.21, 1), Vector2.ZERO)
	var i := Image.load_from_file("res://walls.png")
	i.generate_mipmaps()
	light.set_image(i)
	# its sheet (dots, and how many times as fine), and where it hangs: its middle, its size, which way it faces
	_page("names", Vector2i(880, 1240), 2.0, Vector3(-1.85, 1.85, 2.2788), Vector2(0.88, 1.24), PI, 1)
	_page("notes", Vector2i(590, 880), 3.0, Vector3(-2.265, 1.52, -2.2868), Vector2(0.59, 0.88), 0.0, 0)
	_page("plate", Vector2i(680, 100), 1.0, Vector3(1.62, 1.31, 2.2955), Vector2(0.408, 0.06), PI, 0)
	_page("privacy", Vector2i(760, 160), 1.0, Vector3(-0.80, 1.41, 2.2934), Vector2(0.19, 0.04), PI, 0)
	var glass := SphereMesh.new()                     # (the pilot light is recorded lit: with privacy off this lies over it)
	glass.radius = 0.0070
	glass.height = 0.0140
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color(0.11, 0.075, 0.035)
	pilot.mesh = glass
	pilot.material_override = dark
	pilot.position = Vector3(-0.80, 1.320, 2.2925)
	add_child(pilot)
	privacy("")
	# the pictures: in your frame, the most liked by the door, on the easel, and the three newest against the wall
	var lean := Basis(Vector3(0, 0, 1), Vector3(0.241922, 0.970296, 0), Vector3(-0.970296, 0.241922, 0))
	var easel := Basis(Vector3.UP, atan2(-0.965926, 0.258819)) * Basis(Vector3.RIGHT, Vector3(0, 0.992546, -0.121869), Vector3(0, 0.121869, 0.992546))
	var foot := Vector3(1.68, 0, 0.92) + Basis(Vector3.UP, atan2(-0.965926, 0.258819)) * Vector3(0, 0, 0.12)
	for h in [[Vector2(0.86, 0.58), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(2.239, 1.85, -0.85))], [Vector2(0.86, 0.58), Transform3D(Basis(Vector3.UP, PI), Vector3(1.62, 1.85, 2.239))],
			[Vector2(0.89, 0.60), Transform3D(easel, foot + easel * Vector3(0, 1.218, 0.041))], [Vector2(0.50, 0.337), Transform3D(lean, Vector3(2.033, 0, 2.03) + lean * Vector3(0, 0.1685, 0.023))],
			[Vector2(0.60, 0.405), Transform3D(lean, Vector3(2.059, 0, 1.92) + lean * Vector3(0, 0.2025, 0.023))], [Vector2(0.66, 0.445), Transform3D(lean, Vector3(2.085, 0, 1.69) + lean * Vector3(0, 0.2225, 0.023))]]:
		hung.append(_sheet(null, h[0], h[1], 3))
	_page("node", Vector2i(1024, 768), 1.0, Vector3(0.14, 1.028, -1.7430), Vector2(0.340, 0.260), 0.0, 2)

func _page(what: String, dots: Vector2i, fine: float, at: Vector3, size: Vector2, turn: float, kind: int) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(Vector2(dots) * fine)
	v.size_2d_override = dots
	v.size_2d_override_stretch = true
	v.transparent_bg = true
	v.disable_3d = true
	v.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(v)
	pages[what] = [v, _sheet(v.get_texture(), size, Transform3D(Basis(Vector3.UP, turn), at), kind)]

func _sheet(page: Texture2D, size: Vector2, at: Transform3D, kind: int) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	o.mesh = q
	o.transform = at
	var m := ShaderMaterial.new()
	m.shader = load("res://board.gdshader")
	m.set_shader_parameter("page", page)
	m.set_shader_parameter("lightTex", light)
	m.set_shader_parameter("kind", kind)
	o.material_override = m
	o.visible = false
	add_child(o)
	return o

# They come as JPEGs in letters, "" where nothing hangs: there the bare canvas shows, and in the stack white paper.
func pictures(list: Array) -> void:
	for k in mini(list.size(), hung.size()):
		if list[k] == null: continue                  # (as it was)
		var i := Image.new()
		if str(list[k]) == "" or i.load_jpg_from_buffer(Marshalls.base64_to_raw(str(list[k]))) != OK:
			hung[k].visible = k > 2
			if k < 3: continue
			i = Image.create(4, 4, false, Image.FORMAT_RGB8)
			i.fill(Color.WHITE)
		i.generate_mipmaps()
		hung[k].material_override.set_shader_parameter("page", ImageTexture.create_from_image(i))
		hung[k].visible = true

func plate(likes: String) -> void:
	var c := _begin("plate")
	_box(c, 34, 12, 612, 76, Color(0.612, 0.508, 0.318))          # (its own words are recorded on it: fresh brass over them)
	_text(c, "MOST LIKED" + (" · " + likes.to_upper() if likes else ""), bold_mono, 46, Color(0.10, 0.09, 0.075), 50, 0, 580, 100, 20)

# The enamel plate over the privacy switch. The recorded one always says ON: this one hangs over it and says what is so,
# or only what the switch is for where that is not known.
func privacy(state: String) -> void:
	var c := _begin("privacy")
	_box(c, 0, 0, 760, 160, Color(0.81, 0.80, 0.75), 6)
	_box(c, 5, 5, 750, 150, Color(0.10, 0.15, 0.14), 4)
	for x in [26.0, 710.0]: _box(c, x, 68, 24, 24, Color(0.36, 0.29, 0.17), 12)
	var words := "PRIVACY" + (": " + state.to_upper().replace("  ·  ", " · ") if state else "")
	var tint := Color(0.81, 0.80, 0.75) if state == "" else Color(0.86, 0.50, 0.33) if state == "off" else Color(0.94, 0.78, 0.22)
	_text(c, words, bold_mono, 78 if words.length() < 14 else 44, tint, 60, 0, 640, 160, 30)
	pilot.visible = not state.begins_with("on")

func _begin(what: String) -> Control:
	for c in pages[what][0].get_children():
		pages[what][0].remove_child(c)
		c.queue_free()
	var c := Control.new()
	pages[what][0].add_child(c)
	pages[what][0].render_target_update_mode = SubViewport.UPDATE_ONCE
	pages[what][1].visible = true
	return c

func _box(on: Node, x: float, y: float, w: float, h: float, tint: Color, round := 0) -> Control:
	var p := Panel.new()
	var s := StyleBoxFlat.new()
	s.bg_color = tint
	s.set_corner_radius_all(round)
	s.anti_aliasing = round > 0
	p.add_theme_stylebox_override("panel", s)
	p.position = Vector2(x, y)
	p.size = Vector2(w, h)
	on.add_child(p)
	return p

# A line of words in a box, no wider than it: set smaller where they are too long, and cut only then.
func _text(on: Node, words: String, face: Font, dots: int, tint: Color, x: float, y: float, w: float, h: float, least := 0, spread := 0.0) -> Label:
	var l := Label.new()
	var f := face
	if spread != 0.0:                                  # (letters set apart, so that the line is just so wide)
		var v := FontVariation.new()
		v.base_font = face
		v.spacing_glyph = roundi((spread - face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, dots).x) / maxf(1.0, words.length() - 1.0))
		f = v
	while least and dots > least and f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, dots).x > w: dots -= 1
	l.text = words
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", dots)
	l.add_theme_color_override("font_color", tint)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)
	on.add_child(l)
	return l

# The names, in gold leaf: the board's own words and its seven ruled lines are recorded on it. One, two or three beside each other;
# more than twenty-one end in how many more there are.
func names(list: Array) -> void:
	var c := _begin("names")
	var n := mini(list.size(), 21)
	var cols := maxi(1, ceili(n / 7.0))
	for i in n:
		var name_: String = str(list[i]) if i < 20 or list.size() <= 21 else "and %d more" % (list.size() - 20)
		var l := _text(c, name_, serif, [55, 42, 30][cols - 1], Color(1, 0, 0), 130 + (i / 7) * 620.0 / cols, 430 + (i % 7) * 84, 620.0 / cols, 78, 20)
		l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM

func _seed(id: String) -> int:
	var h := 7
	for k in id.length(): h = (h * 31 + id.unicode_at(k)) % 9973
	return h

func notes(list: Array, all: int) -> void:
	var c := _begin("notes")
	_box(c, 150, 20, 290, 62, PAPER)
	_box(c, 290, 25, 9, 9, INK, 5)
	_text(c, "REQUESTS", mono, 21, INK, 150, 32, 290, 30, 0, 145)
	_text(c, "books readers are looking for", mono, 11, Color(INK, 0.75), 150, 58, 290, 18)
	for i in list.size():
		var s := _seed(str(list[i].get("id", "")))
		_note(c, str(list[i].get("text", "")), 33 + (i % 3) * 182 + (s % 13) - 6, 104 + floorf(i / 3.0) * 148 + (s % 11) - 5, ((s % 9) - 4) * 0.6, bool(list[i].get("mine", false)))
	if list.is_empty(): _note(c, "Nothing asked for yet. Leave the first note.", 215, 252, -1.2, false)
	if all > list.size():
		_box(c, 205, 850, 180, 24, PAPER)
		_text(c, "+ %d more" % (all - list.size()), mono, 12, INK, 205, 850, 180, 24)

func _note(on: Node, words: String, x: float, y: float, lean: float, own: bool) -> void:
	var n := Control.new()
	n.position = Vector2(x, y)
	n.size = Vector2(160, 112)
	n.pivot_offset = n.size / 2
	n.rotation_degrees = lean
	on.add_child(n)
	_box(n, 2.6, 3.8, 160, 112, Color(INK, 0.3))
	_box(n, 0, 0, 160, 112, YELLOW)
	_box(n, 0, 0, 160, 19, Color(INK, 0.045))
	_box(n, 0, 101, 160, 11, Color(PAPER, 0.10))
	# as large as the words allow
	var dots := 32
	while dots > 10 and slanted.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_CENTER, 145.6, dots).y > 90.0: dots -= 1
	var l := _text(n, words, slanted, dots, INK, 7.2, 14, 145.6, 90.8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box(n, 76, 4.8, 8.3, 8.3, INK, 4)
	if own: _box(n, 77.3, 6.1, 5.7, 5.7, PAPER, 3)
	else: _box(n, 77.8, 6.4, 2.2, 2.2, Color(PAPER, 0.5), 1)

# {"state": "Online", "height": 12, "peers": 3, "epoch": 4}; nothing in it: the node is not running
func node(chain: Dictionary) -> void:
	var c := _begin("node")
	var here := chain.has("height")
	var up := here and str(chain.get("state", "")) == "Online"
	_box(c, 0, 0, 1024, 768, Color("171717"))
	for k in 3: _box(c, 34 + k * 34, 32, 22, 22, [Color("ff5f57"), Color("febc2e"), Color("28c840")][k], 11)
	for k in 2:
		_box(c, 198 + k * 344, 14, [330, 360][k], 62, [Color("2f2f2f"), Color("1f1f1f")][k], 16)
		_text(c, ["Blockchain", "Parallel Shelf"][k], sans, 31, [Color("ebebeb"), Color("969696")][k], 218 + k * 344, 14, [290, 320][k], 62)
	_box(c, 22, 90, 154, 658, Color("262626"), 34)
	for y in [190, 312, 420, 532]: _box(c, 34, y, 130, 3, Color("434343"))
	_text(c, "λ", serif, 84, Color("ebebeb"), 22, 90, 154, 96)
	_box(c, 22, 324, 8, 86, Color("ed7b58"))
	for y in [213, 337, 446]: _box(c, 69, y, 60, 60, Color("3a3a3a"), 14)
	_box(c, 94, 280, 10, 10, Color("ed7b58"), 5)
	for k in 3: _box(c, 78, 553 + k * 64, 42, 42, Color("3a3a3a"), 21)
	_box(c, 190, 90, 812, 658, Color("1c1c1c"), 34)
	var says := "Online" if up else "Syncing" if here else "Offline"
	_left(_text(c, says, bold, 108, Color.WHITE, 232, 104, 700, 136))
	_box(c, 232 + bold.get_string_size(says, HORIZONTAL_ALIGNMENT_LEFT, -1, 108).x + 26, 172, 34, 34, Color("49f563") if up else Color("febc2e") if here else Color("5c5c5c"), 17)
	_left(_text(c, "Following the chain" if up else "Catching up with the chain" if here else "The node is not running", sans, 34, Color("969696"), 236, 240, 740, 48))
	for t in [["Height", _figure(chain.get("height", -1)), 232, 312, 728, 208, 118], ["Peers", _figure(chain.get("peers", -1)), 232, 540, 356, 178, 78], ["Epoch", _figure(chain.get("epoch", -1)), 604, 540, 356, 178, 78]]:
		_box(c, t[2], t[3], t[4], t[5], Color("262626"), 22)
		_left(_text(c, t[0], sans, 34, Color("969696"), t[2] + 26, t[3] + 14, t[4] - 44, 44))
		_left(_text(c, t[1], bold, t[6], Color.WHITE, t[2] + 24, t[3] + 58, t[4] - 44, t[6] * 1.22, 40))

func _left(l: Label) -> void: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

func _figure(v) -> String:                    # 1 234 567, as the app writes it
	if not (v is float or v is int) or v < 0: return "–"
	var s := str(int(v))
	var o := ""
	for k in s.length(): o += (" " if k and (s.length() - k) % 3 == 0 else "") + s[k]
	return o
