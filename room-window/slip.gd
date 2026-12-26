extends Control
# A slip of words over the view, as Room view draws them (aimPrompt, cat.says, footLine and Key in Room.qml): ink, a fine
# outline, the lamp's light from above, headings in the serif, labels in Fira Code capitals, running text in Public Sans.
# Its text is told what it is by how a line begins:
#   "# "  a kicker, yellow      "= "  a heading      "[K] word"  a key and what it does, several with " · " between
#   anything else  running text.   One line with no mark at all is a notice; "Bagira: ..." is what she says.
const INK := Color("152521")
const PAPER := Color("f5f5ef")
const SIGNAL := Color("ffd328")
const FOG := Color("dbddd7")
const NIGHT := Color("0a1210")
const LAMP := Color("8c6a4f")          # tan with rust in it
const OUTLINE := Color(0.961, 0.961, 0.937, 0.5)
const Lang := preload("res://lang.gd")
static var faces := {}
var serif: Font
var below := 64.0                      # how far its foot stands from the window's
var over: Array = []                   # slips it makes way for: it stands on them
var row := false                       # all on one line, as the prompt for what you look at
var placed: Array = []                 # [what, where, ...] as _draw takes it
var tab := false
var text := "":
	set(v):
		if v == text: return
		text = v
		if is_inside_tree(): _set_out()

static func face(name_: String) -> Font:
	if faces.has(name_): return faces[name_]
	var f := FontFile.new()
	f.load_dynamic_font("res://fonts/%s.ttf" % name_)
	f.multichannel_signed_distance_field = false
	var out: Font = f
	if name_ == "FiraCode":
		var bold := FontVariation.new()
		bold.base_font = f
		bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
		out = bold
	faces[name_] = out
	return out

func _init(letters: Font, foot := 64.0, one_row := false) -> void:
	serif = letters
	below = foot
	row = one_row
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func _ready() -> void:
	get_viewport().size_changed.connect(_set_out)
	_set_out()

func _wide(f: Font, words: String, dots: int) -> float: return f.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, dots).x
# a piece of text as wide as `most` allows
func _cut(f: Font, words: String, dots: int, most: float) -> String:
	if _wide(f, words, dots) <= most: return words
	var low := 0
	var high := words.length()
	while low < high:
		var mid := (low + high + 1) >> 1
		if _wide(f, words.left(mid).strip_edges() + "…", dots) <= most: low = mid
		else: high = mid - 1
	return words.left(low).strip_edges() + "…"

# "[E] Open · [T] Ask her · Marcus Aurelius" -> [["E", "OPEN"], ["T", "ASK HER"], ["", "MARCUS AURELIUS"]]
func _keys(line: String) -> Array:
	return Array(line.split(" · ", false)).map(func(p: String):
		p = p.strip_edges()
		var end := p.find("]")
		return [p.substr(1, end - 1), Lang.t(p.substr(end + 1).strip_edges()).to_upper()] if p.begins_with("[") and end > 0 else ["", Lang.t(p).to_upper()])
func _is_keys(line: String) -> bool: return line.strip_edges().begins_with("[")

# keys from x on, their middle at y; the first one is lit. Returns where they end.
func _lay_keys(list: Array, x: float, y: float, dots: int, lit: bool) -> float:
	var mono := face("FiraCode")
	for i in list.size():
		if i: x += 18.0
		if list[i][0] != "":
			var w := maxf(dots + 11.0, _wide(mono, list[i][0], dots) + dots)
			placed.append(["key", Rect2(x, roundf(y - (dots + 11.0) / 2.0), roundf(w), dots + 11.0), list[i][0], dots, lit and i == 0])
			x += roundf(w) + 8.0
		if list[i][1] != "":
			placed.append(["text", mono, 12, Vector2(x, roundf(y + 4.0)), list[i][1], PAPER if list[i][0] != "" and lit and i == 0 else FOG])
			x += _wide(mono, list[i][1], 12)
	return x

func _set_out() -> void:
	placed.clear()
	visible = text != ""
	tab = false
	if text == "" or not is_inside_tree(): return
	var room_ := get_viewport_rect().size
	var lines := text.split("\n", false)
	var mono := face("FiraCode")
	var sans := face("PublicSans-Regular")
	if row:                                            # [E]  Meditations   MARCUS AURELIUS
		var keys: Array = []
		for l in lines.slice(1): keys.append_array(_keys(l))
		var x := 14.0
		var first: Array = keys.pop_front() if not keys.is_empty() and keys[0][0] != "" else []
		if not first.is_empty(): x = _lay_keys([[first[0], ""]], x, 23.0, 14, true) + 4.0
		var more := 0.0
		for k in keys: more += _wide(mono, k[1], 12) + 40.0
		var name_ := _cut(serif, Lang.t(lines[0]), 24, maxf(160.0, minf(620.0, room_.x - 220.0 - more)))
		placed.append(["text", serif, 24, Vector2(x, 31), name_, PAPER])
		x += _wide(serif, name_, 24)
		if not first.is_empty() and first[1] != "": keys.push_front(["", first[1]])
		if not keys.is_empty(): x = _lay_keys(keys, x + 16.0, 23.0, 12, false)
		size = Vector2(roundf(x + 14.0), 46)
	elif lines.size() == 1 and not text.begins_with("Bagira: ") and not text.begins_with("#"):        # a notice
		var said := Lang.t(text)
		var most := minf(room_.x - 160.0, 760.0)
		var w := minf(most, _wide(sans, said, 15))
		var h := sans.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, w + 1.0, 15).y
		placed.append(["square", Vector2(20, roundf(12.0 + 5.0))])
		placed.append(["lines", sans, 15, Vector2(38, 12.0 + sans.get_ascent(15)), said, PAPER, w + 1.0])
		size = Vector2(ceilf(w) + 58.0, ceilf(h) + 24.0)
	elif text.begins_with("Bagira: "):
		tab = true
		var words := text.trim_prefix("Bagira: ")
		var low := room_.y < 700
		var dots := 20 if low else 25
		var w := minf(minf(room_.x - 160.0, 840.0 if low else 720.0), _wide(serif, words, dots)) + 1.0
		var h := serif.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, w, dots).y
		placed.append(["square", Vector2(28, 22)])
		placed.append(["text", mono, 11, Vector2(43, 30), "BAGIRA", SIGNAL])
		placed.append(["lines", serif, dots, Vector2(28, 40.0 + serif.get_ascent(dots)), words, PAPER, w])
		size = Vector2(ceilf(maxf(w, 60.0)) + 56.0, ceilf(h) + (54.0 if low else 62.0))
	else:                                              # the card of a game
		tab = true
		var most := minf(room_.x - 80.0, 760.0) - 56.0
		var y := 18.0
		var wide := 0.0
		for l in lines:
			if l.begins_with("# ") or l.begins_with("= "): l = l.left(2) + Lang.t(l.substr(2))
			elif not _is_keys(l): l = Lang.t(l)
			if l.begins_with("# "):
				placed.append(["square", Vector2(28, y + 4)])
				placed.append(["text", mono, 11, Vector2(43, y + 12), l.substr(2).to_upper(), SIGNAL])
				wide = maxf(wide, 15.0 + _wide(mono, l.substr(2).to_upper(), 11))
				y += 22.0
			elif l.begins_with("= "):
				var words := _cut(serif, l.substr(2), 26, most)
				placed.append(["text", serif, 26, Vector2(28, y + 25), words, PAPER])
				wide = maxf(wide, _wide(serif, words, 26))
				y += 36.0
			elif _is_keys(l):
				wide = maxf(wide, _lay_keys(_keys(l), 28.0, y + 16.0, 12, false) - 28.0)
				y += 32.0
			else:
				var h := sans.get_multiline_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, most, 14).y
				placed.append(["lines", sans, 14, Vector2(28, y + sans.get_ascent(14)), l, FOG, most])
				wide = maxf(wide, minf(most, _wide(sans, l, 14)))
				y += h + 6.0
		size = Vector2(ceilf(wide) + 56.0, ceilf(y + 12.0))
	_stand()
	queue_redraw()

func _stand() -> void:
	var room_ := get_viewport_rect().size
	var foot := below
	for o in over: if o.visible: foot = maxf(foot, o.below + o.size.y + 12.0)
	position = Vector2(roundf((room_.x - size.x) / 2.0), roundf(room_.y - foot - size.y))
func _process(_dt: float) -> void:
	if visible: _stand()

func _fade(r: Rect2, a: Color, b: Color, down: bool) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([a, a, b, b] if down else [a, b, b, a]))

func _draw() -> void:
	if placed.is_empty(): return
	var body := StyleBoxFlat.new()
	body.bg_color = INK
	body.shadow_color = Color(NIGHT, 0.45)
	body.shadow_size = 18
	body.shadow_offset = Vector2(0, 7)
	var all := Rect2(Vector2.ZERO, size)
	draw_style_box(body, all)
	var lit := minf(size.y - 2.0, 320.0)
	_fade(Rect2(1, 1, size.x - 2.0, lit * 0.35), Color(LAMP, 0.30), Color(LAMP, 0.12), true)
	_fade(Rect2(1, 1.0 + lit * 0.35, size.x - 2.0, lit * 0.65), Color(LAMP, 0.12), Color(LAMP, 0.0), true)
	draw_rect(all.grow(-0.5), OUTLINE, false, 1.0)
	_fade(Rect2(0, 0, size.x / 2.0, 1), PAPER, Color(PAPER, 0.62), false)
	if tab: draw_rect(Rect2(0, 0, 44, 3), SIGNAL)
	for p in placed:
		match p[0]:
			"square": draw_rect(Rect2(p[1], Vector2(7, 7)), SIGNAL)
			"text": draw_string(p[1], p[3], p[4], HORIZONTAL_ALIGNMENT_LEFT, -1, p[2], p[5])
			"lines": draw_multiline_string(p[1], p[3], p[4], HORIZONTAL_ALIGNMENT_LEFT, p[6], p[2], -1, p[5])
			"key":
				var cap := StyleBoxFlat.new()
				cap.set_corner_radius_all(4)
				cap.set_border_width_all(1)
				cap.bg_color = SIGNAL if p[4] else Color(INK, 0.9)
				cap.border_color = SIGNAL if p[4] else OUTLINE
				draw_style_box(cap, p[1])
				draw_rect(Rect2(p[1].position + Vector2(2, p[1].size.y - 3.0), Vector2(p[1].size.x - 4.0, 2)), Color(INK, 0.34) if p[4] else Color(PAPER, 0.20))
				var mono := face("FiraCode")
				draw_string(mono, p[1].position + Vector2((p[1].size.x - _wide(mono, p[2], p[3])) / 2.0, p[1].size.y / 2.0 + p[3] * 0.36 - 1.0), p[2], HORIZONTAL_ALIGNMENT_LEFT, -1, p[3], INK if p[4] else PAPER)
