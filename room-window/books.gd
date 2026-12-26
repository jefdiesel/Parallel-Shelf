extends Node3D
# The books, each where the app's own room has it (Room.qml, readingArt; room.body.glsl, bookcase and readingBooks): a book's
# size, its leather and the leather of its label come from its title and nothing else, so it is the same book in both rooms.
# Of the three bookcases on the left wall the left-hand one is Your Shelf and the other two are the Parallel Shelf: five
# boards of 24 places, filled from the left, the board at the height of your eyes first. In the small bookcase by the chair
# the upper board is your Reading Shelf and the lower one has the books you like.
const SPINES := [0.0015, 0.0455, 0.0510, 0.0775, 0.0830, 0.1200, 0.1250, 0.1730, 0.1780, 0.2205, 0.2255, 0.2665, 0.2710, 0.2960, 0.3010, 0.3460, 0.3510, 0.3935, 0.3985, 0.4355, 0.4405, 0.4760, 0.4810, 0.5185,
	0.5235, 0.5610, 0.5660, 0.5895, 0.5945, 0.6355, 0.6400, 0.6645, 0.6695, 0.7060, 0.7110, 0.7500, 0.7555, 0.7910, 0.7960, 0.8315, 0.8365, 0.8735, 0.8785, 0.9030, 0.9085, 0.9500, 0.9550, 0.9985]
# for each of the 256 looks: which of the spines in spines.jpg, how light, and whether it is turned round
const SEEDS := [18, 0.890, 0, 19, 0.938, 0, 10, 0.918, 1, 15, 0.903, 1, 22, 0.885, 0, 16, 0.914, 0, 5, 0.782, 1, 21, 0.962, 0, 8, 0.901, 1, 5, 1.039, 1, 4, 0.934, 1, 16, 0.837, 0, 19, 0.873, 0, 6, 0.948, 0, 11, 0.912, 0, 20, 1.063, 1,
	15, 0.783, 1, 12, 0.875, 0, 5, 1.059, 0, 4, 0.975, 0, 4, 0.830, 1, 19, 1.056, 1, 11, 0.990, 0, 9, 0.809, 0, 1, 0.931, 0, 22, 0.826, 1, 23, 0.945, 1, 8, 0.799, 0, 3, 1.021, 0, 15, 1.020, 0, 12, 0.853, 0, 18, 0.881, 0,
	2, 1.033, 0, 17, 0.973, 0, 20, 0.953, 1, 11, 0.991, 0, 18, 0.901, 1, 0, 0.924, 1, 19, 0.875, 1, 6, 1.064, 0, 22, 0.863, 0, 11, 0.884, 1, 3, 0.856, 0, 4, 0.909, 1, 9, 0.849, 0, 6, 1.037, 0, 15, 0.832, 0, 17, 0.967, 1,
	21, 0.796, 0, 12, 0.985, 1, 2, 1.036, 0, 15, 0.788, 0, 5, 0.940, 0, 2, 0.965, 0, 6, 0.804, 0, 18, 0.905, 0, 4, 0.917, 0, 16, 0.905, 1, 22, 0.971, 0, 20, 0.954, 0, 13, 0.960, 1, 3, 1.042, 0, 22, 0.875, 0, 15, 0.865, 0,
	2, 1.006, 0, 5, 1.011, 1, 0, 1.048, 0, 23, 0.878, 1, 16, 0.993, 0, 17, 1.049, 0, 0, 0.836, 0, 13, 0.920, 1, 14, 0.819, 1, 10, 0.784, 1, 14, 0.909, 0, 6, 0.935, 0, 22, 0.785, 1, 1, 1.059, 1, 13, 1.046, 1, 19, 0.850, 0,
	13, 0.788, 0, 11, 0.905, 0, 18, 0.892, 1, 1, 0.909, 1, 5, 1.056, 1, 10, 0.856, 1, 22, 0.976, 0, 16, 1.041, 0, 19, 0.934, 0, 17, 0.852, 0, 20, 0.927, 0, 13, 0.882, 0, 0, 0.947, 1, 3, 0.827, 1, 7, 0.989, 1, 10, 0.972, 0,
	16, 1.038, 1, 5, 0.868, 1, 2, 0.789, 1, 8, 1.012, 0, 13, 0.838, 0, 20, 0.952, 0, 23, 0.869, 0, 16, 0.986, 0, 9, 0.878, 1, 20, 0.807, 1, 18, 0.860, 1, 8, 1.011, 1, 1, 0.801, 1, 2, 0.979, 1, 5, 0.995, 0, 2, 1.008, 0,
	6, 0.838, 0, 8, 0.796, 1, 3, 0.916, 1, 18, 0.924, 1, 19, 0.923, 1, 9, 0.788, 0, 7, 0.854, 0, 3, 0.986, 0, 12, 0.997, 1, 23, 0.900, 1, 11, 1.045, 1, 22, 0.826, 0, 19, 1.004, 0, 22, 1.060, 0, 10, 1.002, 1, 23, 0.986, 1,
	9, 0.798, 0, 0, 0.900, 1, 18, 0.990, 1, 1, 0.798, 1, 11, 0.976, 1, 0, 0.960, 0, 12, 1.041, 0, 22, 0.796, 0, 19, 0.873, 1, 17, 0.880, 1, 8, 1.067, 1, 9, 0.913, 1, 2, 1.017, 0, 21, 0.885, 0, 2, 1.014, 1, 5, 0.789, 0,
	6, 1.050, 0, 8, 0.916, 1, 13, 0.816, 0, 6, 0.962, 1, 0, 0.914, 0, 21, 0.912, 0, 12, 1.016, 1, 18, 0.952, 1, 3, 0.825, 1, 20, 0.797, 1, 18, 0.932, 0, 8, 1.047, 1, 9, 1.029, 1, 4, 0.797, 1, 0, 0.807, 0, 9, 0.936, 0,
	14, 0.866, 0, 23, 0.869, 0, 3, 0.883, 1, 19, 0.863, 0, 13, 0.858, 0, 21, 0.923, 1, 20, 0.783, 0, 5, 1.040, 1, 23, 0.949, 1, 18, 0.905, 1, 23, 1.048, 1, 11, 0.812, 0, 17, 1.073, 0, 8, 1.060, 1, 6, 1.019, 0, 8, 1.023, 0,
	13, 0.870, 0, 11, 1.002, 1, 13, 0.923, 1, 15, 0.989, 1, 14, 0.995, 0, 20, 0.976, 1, 14, 0.801, 0, 1, 0.955, 1, 23, 1.007, 0, 7, 0.917, 1, 18, 1.017, 0, 12, 0.862, 1, 19, 0.799, 1, 15, 1.067, 1, 4, 0.955, 0, 16, 0.932, 1,
	19, 0.880, 0, 14, 1.048, 1, 15, 0.863, 1, 9, 0.808, 0, 17, 0.897, 0, 0, 0.802, 1, 1, 0.983, 0, 10, 1.028, 0, 11, 0.794, 0, 15, 0.869, 1, 1, 0.931, 0, 13, 0.921, 1, 17, 0.786, 1, 5, 0.877, 1, 11, 0.951, 0, 17, 0.998, 1,
	6, 0.818, 1, 5, 0.959, 1, 2, 0.979, 0, 3, 1.033, 1, 22, 0.832, 1, 9, 0.889, 0, 18, 0.955, 0, 23, 0.831, 0, 11, 1.048, 0, 20, 0.850, 1, 3, 0.801, 1, 0, 0.938, 0, 16, 0.809, 0, 10, 0.787, 1, 2, 1.061, 0, 1, 0.989, 0,
	9, 0.955, 1, 22, 0.946, 1, 10, 1.074, 1, 22, 0.928, 0, 6, 0.813, 1, 1, 0.939, 1, 21, 1.066, 0, 7, 0.969, 1, 5, 0.924, 1, 15, 1.012, 1, 4, 0.806, 1, 0, 1.058, 1, 4, 0.920, 0, 11, 0.807, 1, 15, 0.851, 1, 21, 0.836, 0,
	9, 0.865, 1, 7, 0.844, 0, 12, 0.966, 0, 15, 0.824, 1, 21, 0.847, 0, 22, 1.067, 1, 14, 0.799, 0, 2, 0.965, 1, 13, 0.813, 1, 3, 0.810, 1, 18, 0.893, 0, 1, 0.899, 1, 3, 1.008, 0, 18, 0.913, 1, 16, 0.862, 0, 6, 0.851, 0]
const TONES := [Color("152521"), Color("48373f"), Color("152521"), Color("6d3d30"), Color("152521"), Color("475651")]
const PAPER := Color("f5f5ef")
const TURNED := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(1.20, 0.08, -2.14))      # the small bookcase stands against the back wall
var all := []                          # {cid, title, author, frame, lo, hi, look}
var out: MeshInstance3D                # the one you look at, a little way out of its row
var leather: ShaderMaterial
var light: Image                       # how much light falls on a spine, all over the shelves
var spines: Image
var letters: Font

func _ready() -> void:
	light = Image.load_from_file("res://light.png")
	spines = Image.load_from_file("res://spines.jpg")
	letters = load_letters()
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D spines : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat float part; varying vec3 lit;
void vertex() { part = UV2.x; lit = COLOR.rgb * UV2.y; }
void fragment() {
	vec3 c = vec3(0.26, 0.22, 0.15);
	if (part < 0.5) { c = texture(spines, UV).rgb; c = mix(vec3(dot(c, vec3(0.3, 0.5, 0.2))), c, 0.82) * 0.78; }
	c *= lit * 1.35;
	ALBEDO = clamp((c * (2.51 * c + 0.03)) / (c * (2.43 * c + 0.59) + 0.14), 0.0, 1.0);
}"""
	leather = ShaderMaterial.new()
	leather.shader = s
	var t := spines.duplicate() as Image
	t.generate_mipmaps()
	leather.set_shader_parameter("spines", ImageTexture.create_from_image(t))
	out = MeshInstance3D.new()
	add_child(out)

func load_letters() -> Font:                  # as the app: Rhymes where it is installed, else Times
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Rhymes Display", "RhymesDisplay", "Times New Roman", "Times", "Liberation Serif", "serif"])
	return f

static func look_of(title: String) -> Dictionary:
	var h := 2166136261
	var u := title.to_utf16_buffer()
	for i in range(0, u.size(), 2): h = ((h ^ (u[i] | u[i + 1] << 8)) * 16777619) & 0xffffffff
	h ^= h >> 16
	h = (h * 0x85ebca6b) & 0xffffffff
	h ^= h >> 13
	h = (h * 0xc2b2ae35) & 0xffffffff
	h ^= h >> 16
	return {"seed": h & 255, "thick": 130 + roundi(((h >> 8) & 255) * 100 / 255.0), "tall": 75 + roundi(((h >> 16) & 255) * 140 / 255.0), "back": roundi((h >> 24) * 88 / 255.0), "tone": (h >> 5) % 6}

# The light there, as light and not as it looks: written as its logarithm, as the room's own is.
func lit(p: Vector3, small: bool) -> Color:
	if light == null: return Color(0.5, 0.4, 0.3)
	var u := (p.x - 0.6) / 1.2 if small else (p.z + 2.25) / 3.1
	var v := 0.5 + 0.5 * (1.0 - p.y / 0.9) if small else 0.5 * (1.0 - p.y / 2.2)
	var c := light.get_pixel(clampi(int(u * light.get_width()), 0, light.get_width() - 1), clampi(int(v * light.get_height()), 0, light.get_height() - 1))
	return Color(maxf(pow(2.0, c.r * 10.0 - 6.64) - 0.01, 0.0), maxf(pow(2.0, c.g * 10.0 - 6.64) - 0.01, 0.0), maxf(pow(2.0, c.b * 10.0 - 6.64) - 0.01, 0.0))

static func seen(c: Color) -> Color:          # from light to what the eye is shown, as in the room (shown)
	var f := func(x: float) -> float: x *= 1.35; return clampf((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0)
	return Color(f.call(c.r), f.call(c.g), f.call(c.b)).linear_to_srgb()

func stand(list: Array) -> void:
	all.clear()
	for c in get_children():
		if c != out: c.queue_free()
	out.mesh = null
	var on := {"yours": [], "parallel": [], "reading": [], "liked": []}
	for b in list:
		var at := str(b.get("at", "yours"))
		if on.has(at): on[at].append(b)
	for k in mini(on.parallel.size(), 240): _cased(on.parallel[k], 0 if k < 120 else 1, k % 120)
	for k in mini(on.yours.size(), 120): _cased(on.yours[k], 2, k)
	if on.liked.is_empty(): _boarded(_boarded(on.reading, 0), 1)
	else:
		_boarded(on.reading, 0)
		_boarded(on.liked, 1)
	if all.is_empty(): return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in all: _put(st, b, Vector3.ZERO)
	var o := MeshInstance3D.new()
	o.mesh = st.commit()
	o.material_override = leather
	add_child(o)
	for b in all: add_child(_label(b))

func _add(b: Dictionary, frame: Transform3D, lo: Vector3, hi: Vector3, look: Dictionary, small: bool) -> void:
	all.append({"cid": str(b.get("cid", "")), "title": str(b.get("title", "")), "author": str(b.get("author", "")), "frame": frame, "lo": lo, "hi": hi, "look": look, "small": small})

func _cased(b: Dictionary, which: int, place: int) -> void:
	var z: float = [-1.25, -2.25, -0.15][which]      # the case's right-hand side as you face it; the Parallel Shelf begins in the left one of its two
	var look := look_of(str(b.get("title", "")))
	var row := place / 24
	var j: int = [3, 2, 4, 1, 0][row]
	var wide := 0.95 / 24.0
	var mid := z + 0.025 + (23 - place % 24 + 0.5) * wide
	var thick := (150 + roundi((look.thick - 130) * 0.35)) * 0.0002
	var front: float = -2.626 - look.back * 0.00025
	var y := 0.08 + j * 0.413
	_add(b, Transform3D.IDENTITY, Vector3(maxf(front - 0.17 - look.tall * 0.0003, -2.978), y, mid - thick / 2), Vector3(front, y + 0.185 + look.tall * 0.0007, mid + thick / 2), look, false)

func _boarded(list: Array, board: int) -> Array:      # gives back what did not fit
	var at := 100
	var y := 0.36 if board == 0 else 0.06
	for n in list.size():
		var look := look_of(str(list[n].get("title", "")))
		if at + look.thick * 10 > 44200 or n >= 28: return list.slice(n)
		var z: float = 0.443 - at * 0.00002
		_add(list[n], TURNED, Vector3(-0.115, y, z - look.thick * 0.0002), Vector3(0.132 - look.back * 0.00025, y + 0.150 + look.tall * 0.0004, z), look, true)
		at += look.thick * 10 + 100
	return []

func _put(st: SurfaceTool, b: Dictionary, off: Vector3) -> void:
	var lo: Vector3 = b.lo + off
	var hi: Vector3 = b.hi + off
	var s: int = b.look.seed * 3
	var tint: float = SEEDS[s + 1]
	var u0: float = SPINES[SEEDS[s] * 2]
	var u1: float = SPINES[SEEDS[s] * 2 + 1]
	var cover := Color(0, 0, 0)
	for k in 9: cover += spines.get_pixel(int(lerpf(u0, u1, 0.2 + 0.07 * k) * spines.get_width()), int((0.1 + 0.1 * k) * spines.get_height())).srgb_to_linear() / 9.0
	if SEEDS[s + 2]:
		var t := u0
		u0 = u1
		u1 = t
	var up := lit(b.frame * Vector3(hi.x, hi.y, (lo.z + hi.z) / 2), b.small)
	var down := lit(b.frame * Vector3(hi.x, lo.y + 0.01, (lo.z + hi.z) / 2), b.small)
	var face := func(q: Array, uv: Array, part: float, c: Array) -> void:
		for i in [0, 1, 2, 0, 2, 3]:
			var l: Color = c[i]
			var most := maxf(maxf(l.r, l.g), maxf(l.b, 1e-4))
			st.set_color(Color(l.r / most, l.g / most, l.b / most))
			st.set_uv(uv[i])
			st.set_uv2(Vector2(part, most))
			st.add_vertex(b.frame * q[i])
	var spine := [up * tint, up * tint, down * tint, down * tint]
	face.call([Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z)], [Vector2(u1, 0.01), Vector2(u0, 0.01), Vector2(u0, 0.99), Vector2(u1, 0.99)], 0.0, spine)
	var no := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	var c2 := Color(cover.r / 0.26, cover.g / 0.22, cover.b / 0.15) * (tint * 0.45)       # the boards, in the leather's colour; less light in between
	var a := up * c2 * 0.55
	var d := down * c2 * 0.45
	for z in [lo.z, hi.z]: face.call([Vector3(hi.x, hi.y, z), Vector3(lo.x, hi.y, z), Vector3(lo.x, lo.y, z), Vector3(hi.x, lo.y, z)], no, 1.0, [a, a * 0.25, d * 0.25, d])
	face.call([Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z)], no, 1.0, [up * 0.8, up * 0.8, up * 0.2, up * 0.2])

# The label down its spine: the title on a leather of its own, read from the head down.
func _label(b: Dictionary) -> Node3D:
	var tall: float = b.hi.y - b.lo.y
	var size := Vector2(minf(0.160, tall - 0.050), b.hi.z - b.lo.z - 0.006)
	var l := lit(b.frame * Vector3(b.hi.x, (b.lo.y + b.hi.y) / 2, (b.lo.z + b.hi.z) / 2), b.small)
	var o := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	o.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = seen(TONES[b.look.tone].srgb_to_linear() * l)
	o.material_override = m
	o.transform = b.frame * Transform3D(Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)), Vector3(b.hi.x + 0.0006, (b.lo.y + b.hi.y) / 2, (b.lo.z + b.hi.z) / 2))
	var t := Label3D.new()
	t.font = letters
	t.text = b.title
	t.font_size = 48
	t.pixel_size = size.y * 0.58 / 48.0
	t.outline_size = 0
	t.modulate = seen(PAPER.srgb_to_linear() * l)
	t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	t.position.z = 0.0006
	var wide := letters.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * t.pixel_size
	var most := size.x * 0.917
	if wide > most:                                        # set smaller, down to two thirds; longer still, it is cut short
		var least := maxf(most / wide, 0.655)
		t.pixel_size *= least
		if wide * least > most:
			var n := t.text.length()
			while n > 1 and letters.get_string_size(t.text.left(n) + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, 48).x * t.pixel_size > most: n -= 1
			t.text = t.text.left(n).strip_edges() + "…"
	o.add_child(t)
	return o

# Which book a look meets first, no farther off than `far`. (A few hundred boxes: no need of the physics.)
func met(from: Vector3, way: Vector3, far: float) -> int:
	var best := -1
	for k in all.size():
		var b: Dictionary = all[k]
		var o: Vector3 = b.frame.affine_inverse() * from if b.small else from
		var d: Vector3 = b.frame.basis.inverse() * way if b.small else way
		var near := 0.0
		var end := far
		for i in 3:
			if absf(d[i]) < 1e-7:
				if o[i] < b.lo[i] or o[i] > b.hi[i]: near = 1e9
				continue
			var t0: float = (b.lo[i] - o[i]) / d[i]
			var t1: float = (b.hi[i] - o[i]) / d[i]
			near = maxf(near, minf(t0, t1))
			end = minf(end, maxf(t0, t1))
		if near < end:
			best = k
			far = near
	return best

func show_out(k: int) -> void:
	for c in out.get_children(): c.queue_free()
	out.mesh = null
	if k < 0: return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_put(st, all[k], Vector3.ZERO)
	out.mesh = st.commit()
	out.material_override = leather
	out.add_child(_label(all[k]))
	out.position = Vector3.ZERO
	out.set_meta("way", all[k].frame.basis * Vector3(0.05, 0, 0))

func _process(dt: float) -> void:
	if out.mesh != null: out.position = out.position.lerp(out.get_meta("way"), 1.0 - exp(-dt * 14.0))
