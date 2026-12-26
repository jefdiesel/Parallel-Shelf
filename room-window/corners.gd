extends Control
# The corners of the window, as in Room view (roomName, statusLine and keysHint in Room.qml): the app's name at the top
# left, where you are and whether privacy is on at the bottom left, the keys at the bottom right.
const Slip := preload("res://slip.gd")
const EDGE := 28.0
const GAP := 18.0
# the keys, and shorter lists for a window too narrow for them
const WALK := [["Mouse look", "W A S D walk", "Shift slow", "Space jump", "E use", "G wool", "%s", "Esc free the pointer"],
	["Mouse look", "W A S D walk", "E use", "Esc free the pointer"], ["W A S D walk", "E use", "Esc free the pointer"], ["W A S D walk", "E use"]]
const SEAT := [["Mouse look", "W A S D stand up", "E use", "%s", "Esc free the pointer"],
	["W A S D stand up", "E use", "Esc free the pointer"], ["W A S D stand up", "E use"]]
var serif: Font
var where := "walking":
	set(v): where = _anew(where, v)
var privacy := "":                     # "on", "off", "on  ·  no mixnet"; "" where it is not known
	set(v): privacy = _anew(privacy, v)
var keys := true:                      # (not in a game: its card has its own)
	set(v): keys = _anew(keys, v)
var muted := false:
	set(v): muted = _anew(muted, v)

func _anew(was: Variant, now: Variant) -> Variant:
	if was != now: queue_redraw()
	return now

func _init(letters: Font) -> void:
	serif = letters
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
func _ready() -> void: resized.connect(queue_redraw)

func _wide(words: String) -> float: return Slip.face("FiraCode").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
# "W A S D walk" -> ["W A S D", "HODAJ"]
func _pairs(list: Array) -> Array:
	return list.map(func(k: String):
		if k == "%s": k = "M hear Bagira" if muted else "M mute Bagira"
		var cut := k.find(" ", k.rfind(" D ") + 2) if k.begins_with("W A S D") else k.find(" ")
		return [Slip.Lang.t(k.left(cut)).to_upper(), Slip.Lang.t(k.substr(cut + 1)).to_upper()])
func _long(pairs: Array) -> float:
	var x := -GAP
	for p in pairs: x += _wide(p[0]) + 7.0 + _wide(p[1]) + GAP
	return x

# what stands at the bottom: [words on the left, where they end, the keys, where they begin]
# Where the two would meet, the keys get fewer; the last thing to go is the app's name before the place.
func _left(place: String) -> Array:
	var left := [["λ", Slip.SIGNAL], [Slip.Lang.t(place), Slip.FOG]]
	if privacy != "": left.append([Slip.Lang.t("privacy " + privacy), Color("9aa39f") if privacy == "off" else Slip.SIGNAL])
	var end := EDGE - 14.0
	for l in left: end += _wide(l[0]) + 14.0
	return [left, end]
func _foot() -> Array:
	var left := _left("parallel-shelf / " + where)
	if not keys: return left + [[], size.x]
	var right: Array = []
	for place in [left, _left(where)]:
		for list in SEAT if where == "seated" else WALK:
			right = _pairs(list)
			if size.x - EDGE - _long(right) >= place[1] + 24.0: return place + [right, size.x - EDGE - _long(right)]
	return left + [[], size.x]

func _say(f: Font, at: Vector2, words: String, dots: int, tint: Color) -> void:
	for wide in [6, 3]: draw_string_outline(f, at + Vector2(0, 1), words, HORIZONTAL_ALIGNMENT_LEFT, -1, dots, wide, Color(Slip.NIGHT, 0.34))
	draw_string(f, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, dots, tint)

func _draw() -> void:
	var mono := Slip.face("FiraCode")
	# the room is darker towards the two edges, so that the words stand out on a lit wall too
	_shade(0.0, 76.0)
	_shade(size.y, -76.0)
	_say(serif, Vector2(EDGE, 40), Slip.Lang.t("Parallel Shelf"), 24, Slip.PAPER)
	var foot := _foot()
	var y := size.y - 25.0
	var x := EDGE
	for l in foot[0]:
		_say(mono, Vector2(x, y), l[0], 12, l[1])
		x += _wide(l[0]) + 14.0
	x = foot[3]
	for p in foot[2]:
		_say(mono, Vector2(x, y), p[0], 12, Slip.PAPER)
		x += _wide(p[0]) + 7.0
		_say(mono, Vector2(x, y), p[1], 12, Color(Slip.FOG, 0.86))
		x += _wide(p[1]) + GAP

func _shade(edge: float, deep: float) -> void:
	var dark := Color(Slip.NIGHT, 0.62)
	var none := Color(Slip.NIGHT, 0.0)
	draw_polygon(PackedVector2Array([Vector2(0, edge), Vector2(size.x, edge), Vector2(size.x, edge + deep), Vector2(0, edge + deep)]), PackedColorArray([dark, dark, none, none]))
