extends MeshInstance3D
# Snowflake, as the app draws him (mouse.gdshader): a small box that is where he is.
var clock := 0.0
func _init() -> void:
	mesh = BoxMesh.new()
	custom_aabb = AABB(Vector3(-4, 0, -3), Vector3(7, 4, 6))
	visible = false
	material_override = ShaderMaterial.new()
	material_override.shader = load("res://mouse.gdshader")
	var i := Image.load_from_file("res://walls.png")
	i.generate_mipmaps()
	material_override.set_shader_parameter("lightTex", ImageTexture.create_from_image(i))

func show_him(dt: float, m: Dictionary, out: bool, clear: Vector3) -> void:
	clock += dt
	visible = out
	for k in [["mus", Vector4(m.x, 0.0, m.z, m.a)], ["musDo", Vector4(m.phase, m.up, m.flat, 1.0 if out else 0.0)], ["clear", clear], ["clock", clock]]: material_override.set_shader_parameter(k[0], k[1])
