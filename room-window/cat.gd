extends MeshInstance3D
# Bagira, and Snowflake with her. How she moves and what she wants is the app's own logic (logic.gd, made from logic.mjs), her looks are the app's own
# drawing of her (cat.gdshader, made from the room's shader): a box round her, in which each point of the picture finds her fur.
var logic = load("res://logic.gd").new()
var her: Dictionary
var on := []                       # the room's materials: she throws her shadow on them
var t := 0.0
var pet := 9.0                     # seconds since you began to stroke her
var her_clear := [Vector3.ONE]     # how much of each of the three lamps reaches her, and him
var his_clear := [Vector3.ONE]
var his = load("res://mouse.gd").new()
var mus: Dictionary                # Snowflake
var body = load("res://mouse_body.gd").new()
var hunt := 0                      # 6 she comes down to him, 7 she is after him
var mouth: AudioStreamPlayer3D
var mouse_mouth: AudioStreamPlayer3D
var muted := false
var taken := ""                    # the seat that is yours
static var SOUNDS := {}
signal glance(seconds: float)      # something to see: your eyes may go there
signal news(what: String)
const LAMPS := [Vector3(0.0, 2.78, 0.45), Vector3(-2.50, 1.90, -0.20), Vector3(1.95, 1.45, -1.95)]
const PET := 3.2

func _init(room: Array) -> void:
	on = room
	mesh = BoxMesh.new()
	custom_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 4, 6))
	var m := ShaderMaterial.new()
	m.shader = load("res://cat.gdshader")
	for k in [["catTex", "res://cat.jpg"], ["lightTex", "res://walls.png"]]:
		var i := Image.load_from_file(k[1])
		i.generate_mipmaps()
		m.set_shader_parameter(k[0], ImageTexture.create_from_image(i))
	material_override = m
	on.append(m)
	her = logic.newCat("rug")
	her.hat = _hat_day()
	mus = his.newMouse()
	add_child(body)
	mouth = _voice()
	mouse_mouth = _voice()

# Her Christmas hat, by this machine's own clock: until the day logic.gd has it off (as hatDay in logic.mjs).
func _hat_day() -> bool:
	return Time.get_date_string_from_system() < "%04d-%02d-%02d" % [logic.HAT_OFF[0], logic.HAT_OFF[1] + 1, logic.HAT_OFF[2]]

# One moment of theirs. free: you have nothing else going on. (As musStep, musHunt and the room's clock in Room.qml.)
func live(dt: float, you: Dictionary, free: bool) -> void:
	if her.hat and int((t + dt) / 60.0) > int(t / 60.0): her.hat = _hat_day()
	t += dt
	pet += dt
	her.petted = pet / PET if pet < PET else 0.0
	if pet < PET: her.purr = maxf(her.purr, 1.2)
	var may: bool = free and not hunt and pet >= PET and her.mode == "rest"
	var out: bool = his.mouseStep(mus, dt, may, hunt > 5, logic.catClear, her, you)
	while mus.news.size():
		var w: String = mus.news.pop_front()
		if w.begins_with("squeak"): sound(w, mouse_mouth)
		if w == "squeak1": glance.emit(4.5)
		if w == "trill": her.voice = w
	if his.mouseLoose(mus) and may:
		hunt = 6
		her.tour = true
		her.asleep = false
		if randf() < 0.5: her.voice = "chirrup"
	if hunt: _hunt()
	logic.catStep(her, dt, you, taken)
	if her.voice != "":
		sound(her.voice, mouth)
		her.voice = ""
	var b: Array = logic.catBones(her, t)
	var bones := PackedVector4Array()
	bones.resize(48)
	for k in 48: bones[k] = Vector4(b[k * 4], b[k * 4 + 1], b[k * 4 + 2], b[k * 4 + 3])
	var at := Vector4(her.x, her.y, her.z, her.a)
	for m in on:
		m.set_shader_parameter("bones", bones)
		m.set_shader_parameter("cat", at)
		m.set_shader_parameter("mus", Vector4(mus.x, 0.0, mus.z, mus.a))
		m.set_shader_parameter("musDo", Vector4(mus.phase, mus.up, mus.flat, 1.0 if out else 0.0))
	mouth.position = Vector3(her.x, her.y + 0.25, her.z)
	mouse_mouth.position = Vector3(maxf(mus.x, -2.95), 0.05, mus.z)
	_lamps(her_clear, Vector3(her.x, her.y + 0.24, her.z), dt)
	material_override.set_shader_parameter("clear", her_clear[0])
	if out: _lamps(his_clear, Vector3(maxf(mus.x, -2.98), 0.05, mus.z), dt)
	body.show_him(dt, mus, out, his_clear[0])

# she is after him: she comes down to him first, then hunts (kitty.game in the app)
func _hunt() -> void:
	if hunt == 6:
		if not his.mouseLoose(mus): _over()
		elif logic.mouseSeen(her, mus, randf() < 0.10): hunt = 7
		elif her.mode == "rest":
			her.fast = true
			her.hurry = true
			logic.catPlay(her, mus.x, mus.z, 0.9)
		return
	var g = her.game
	if not g:
		_over()
		return
	while g.news.size():
		var w: String = g.news.pop_front()
		if w == "bolt":
			sound("squeak2", mouse_mouth)
			his.mouseFlees(mus)
		elif w == "caught":
			glance.emit(9.0)
			sound("squeak2", mouse_mouth)
		news.emit(w)
	if g.do == "over": _over()

func _over() -> void:
	if hunt == 7: logic.woolOver(her)
	his.mouseFlees(mus)
	hunt = 0
	her.fast = false
	her.crouch = 0
	her.hurry = false
	her.tour = false
	her.wait = maxf(her.wait, 4.0)

# what stands between a place and the lamps
func _lamps(clear: Array, from: Vector3, dt: float) -> void:
	var space := get_world_3d().direct_space_state
	for k in 3:
		var q := PhysicsRayQueryParameters3D.create(from, LAMPS[k] + (from - LAMPS[k]).normalized() * 0.25, 4)
		clear[0][k] = move_toward(clear[0][k], 1.0 if space.intersect_ray(q).is_empty() else 0.0, dt * 5.0)

func sound(what: String, from: AudioStreamPlayer3D) -> void:
	if muted: return
	if not SOUNDS.has(what): SOUNDS[what] = AudioStreamWAV.load_from_file("res://sound/%s.wav" % what)
	from.stream = SOUNDS[what]
	from.pitch_scale = randf_range(0.97, 1.04) if from == mouse_mouth else 1.0
	from.play()

func _voice() -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.volume_db = linear_to_db(0.75)
	v.unit_size = 2.2
	v.max_db = 0.0
	add_child(v)
	return v

# is she what you look at? How far off, or -1
func met(from: Vector3, way: Vector3, far: float) -> float:
	var hit = AABB(Vector3(her.x - 0.18, her.y, her.z - 0.18), Vector3(0.36, 0.36, 0.36)).intersects_ray(from, way)
	return from.distance_to(hit) if hit != null and from.distance_to(hit) < far else -1.0

func stroke() -> void:
	if pet >= PET and logic.catPet(her):
		pet = 0.0
		sound("purr", mouth)
