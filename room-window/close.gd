extends Control
# The button at the top right that closes the 3D view, level with the app's name across from it. While you walk the room
# holds the pointer, so it says how the keyboard does it: Esc once lets go of the pointer, Esc again closes.
const Slip := preload("res://slip.gd")
const HIGH := 34.0
var ready_ := false:                    # the pointer is free: it can be clicked, and one Esc is enough
	set(v):
		if v == ready_: return
		ready_ = v
		mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE
		_set_out()
var over := false
var down := false
signal chosen

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): over = true; queue_redraw())
	mouse_exited.connect(func(): over = false; down = false; queue_redraw())
func _ready() -> void:
	get_viewport().size_changed.connect(_set_out)
	_set_out()

func _wide(words: String) -> float: return Slip.face("FiraCode").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
func _key() -> String: return "ESC" if ready_ else "ESC ×2"
func _word() -> String: return Slip.Lang.t("Close").to_upper()
func _set_out() -> void:
	if not is_inside_tree(): return
	size = Vector2(ceilf(10.0 + _wide(_key()) + 12.0 + 8.0 + _wide(_word()) + 14.0), HIGH)
	position = Vector2(roundf(get_viewport_rect().size.x - 28.0 - size.x), 15.0)
	queue_redraw()

func _gui_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	var was := down
	down = ev.pressed
	queue_redraw()
	if was and not ev.pressed and Rect2(Vector2.ZERO, size).has_point(ev.position): chosen.emit()

func _draw() -> void:
	var mono := Slip.face("FiraCode")
	draw_rect(Rect2(Vector2.ZERO, size), Color(Slip.INK, 0.96 if ready_ else 0.72))
	if over: draw_rect(Rect2(Vector2.ZERO, size), Color(Slip.LAMP, 0.45 if down else 0.28))
	draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), Slip.PAPER if over else Slip.OUTLINE, false, 1.0)
	var cap := StyleBoxFlat.new()
	cap.set_corner_radius_all(4)
	cap.set_border_width_all(1)
	cap.bg_color = Slip.SIGNAL if ready_ else Color(Slip.INK, 0.9)
	cap.border_color = Slip.SIGNAL if ready_ else Slip.OUTLINE
	var w := _wide(_key()) + 12.0
	draw_style_box(cap, Rect2(8, 6, w, 22))
	draw_string(mono, Vector2(14, 21), _key(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Slip.INK if ready_ else Slip.PAPER)
	draw_string(mono, Vector2(8 + w + 8.0, 21), _word(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Slip.PAPER)
