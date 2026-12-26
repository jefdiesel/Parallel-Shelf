extends Control
# What Bagira can be asked for, round her as you look at her: one over her head, two to her left and two to her right, each
# with its picture (pics), its key and its name. As a slip looks (slip.gd). The first is lit: a click does that one.
const Slip := preload("res://slip.gd")
const PLACES := [["pet", "E", -1, -1], ["treat", "F", -1, 1], ["wool", "G", 1, -1], ["bell", "M", 1, 1], ["book", "B", 0, 0]]
const BIG := 54.0
var pics := {}
var words := {"pet": "Pet", "treat": "Treat", "wool": "Throw wool", "bell": "Mute", "book": "Ask about a book"}
var muted := false:
	set(v):
		if v != muted:
			muted = v
			queue_redraw()
var shown := 0.0
var at := Rect2()                      # her head in the window
var plates := {}                       # where each stands
var want := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for p in PLACES:
		var i := Image.load_from_file("res://pics/%s.png" % p[0])
		i.generate_mipmaps()
		pics[p[0]] = ImageTexture.create_from_image(i)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false

func word(n: String) -> String: return Slip.Lang.t("Hear her" if n == "bell" and muted else words[n])
func _size_of(p: Array) -> Vector2:
	var mono := Slip.face("FiraCode")
	return Vector2(ceilf(12.0 + BIG + 12.0 + 24.0 + 9.0 + mono.get_string_size(word(p[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0), BIG + 14.0)

# head: her head in the window, which the plates keep clear of
func show_round(head: Rect2, dt: float) -> void:
	at = head if shown <= 0.0 else Rect2(at.position.lerp(head.position, 1.0 - exp(-dt * 9.0)), at.size.lerp(head.size, 1.0 - exp(-dt * 9.0)))
	want = true
func _process(dt: float) -> void:
	shown = move_toward(shown, 1.0 if want else 0.0, dt / (0.14 if want else 0.10))
	visible = shown > 0.0
	if visible:
		_set_out()
		queue_redraw()

func _set_out() -> void:
	var room_ := get_viewport_rect().size
	var mid := at.get_center()
	var gap := 22.0
	var half := clampf(at.size.x / 2.0, 46.0, room_.x * 0.20)
	var sizes := {}
	for p in PLACES: sizes[p[0]] = _size_of(p)
	for p in PLACES:
		var s: Vector2 = sizes[p[0]]
		var o := Vector2(mid.x - s.x / 2.0, minf(at.position.y - gap, mid.y - s.y - 18.0) - s.y) if p[2] == 0 else Vector2(mid.x - half - gap - s.x if p[2] < 0 else mid.x + half + gap, mid.y + (-s.y - 6.0 if p[3] < 0 else 6.0))
		plates[p[0]] = Rect2(o, s)
	# kept inside the window, the five together, so that none lies over another
	var all: Rect2 = plates.pet
	for r in plates.values(): all = all.merge(r)
	var free := Rect2(Vector2(16, 16), room_ - Vector2(32, 104))
	var by := Vector2(clampf(0.0, free.position.x - all.position.x, maxf(free.position.x - all.position.x, free.end.x - all.end.x)) if all.position.x < free.position.x else minf(0.0, free.end.x - all.end.x),
		maxf(0.0, free.position.y - all.position.y) if all.position.y < free.position.y else minf(0.0, free.end.y - all.end.y))
	for n in plates: plates[n] = Rect2((plates[n].position + by).round(), plates[n].size)

func _draw() -> void:
	var mono := Slip.face("FiraCode")
	var see := smoothstep(0.0, 1.0, shown)
	for p in PLACES:
		var r: Rect2 = plates[p[0]]
		var lit: bool = p[0] == "pet"
		draw_set_transform(r.get_center() * (1.0 - (0.94 + 0.06 * see)), 0.0, Vector2.ONE * (0.94 + 0.06 * see))
		var body := StyleBoxFlat.new()
		body.bg_color = Color(Slip.INK, see)
		body.shadow_color = Color(Slip.NIGHT, 0.45 * see)
		body.shadow_size = 14
		body.shadow_offset = Vector2(0, 5)
		draw_style_box(body, r)
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([Color(Slip.LAMP, 0.32 * see), Color(Slip.LAMP, 0.32 * see), Color(Slip.LAMP, 0.0), Color(Slip.LAMP, 0.0)]))
		draw_rect(r.grow(-0.5), Color(Slip.SIGNAL, see) if lit else Color(Slip.OUTLINE, Slip.OUTLINE.a * see), false, 1.0)
		# the light behind the picture, as the one round the wool in the doorway
		var c := r.position + Vector2(12.0 + BIG / 2.0, r.size.y / 2.0)
		for k in 7: draw_circle(c, BIG * (0.56 - 0.05 * k), Color(Slip.SIGNAL, 0.030 * see), true, -1.0, true)
		draw_texture_rect(pics[p[0]], Rect2(c - Vector2(BIG, BIG) / 2.0, Vector2(BIG, BIG)), false, Color(1, 1, 1, see * (0.45 if p[0] == "bell" and muted else 1.0)))
		if p[0] == "bell" and muted: draw_line(c + Vector2(-20, 20), c + Vector2(20, -20), Color(Slip.SIGNAL, see), 2.5, true)
		var x := r.position.x + 12.0 + BIG + 12.0
		var y := r.get_center().y
		var cap := StyleBoxFlat.new()
		cap.set_corner_radius_all(4)
		cap.set_border_width_all(1)
		cap.bg_color = Color(Slip.SIGNAL if lit else Slip.INK, see)
		cap.border_color = Color(Slip.SIGNAL, see) if lit else Color(Slip.OUTLINE, Slip.OUTLINE.a * see)
		draw_style_box(cap, Rect2(x, roundf(y - 12.0), 24, 24))
		draw_rect(Rect2(x + 2.0, roundf(y - 12.0) + 21.0, 20, 2), Color(Slip.INK, 0.34 * see) if lit else Color(Slip.PAPER, 0.2 * see))
		draw_string(mono, Vector2(x + 12.0 - mono.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2.0, y + 4.0), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(Slip.INK if lit else Slip.PAPER, see))
		draw_string(mono, Vector2(x + 33.0, y + 4.0), word(p[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(Slip.PAPER if lit else Slip.FOG, see))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
