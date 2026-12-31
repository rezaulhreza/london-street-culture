class_name Wardrobe
extends RefCounted
## Rider clothes and bicycle finishes. All brands are invented for this game.
static var _cache := {}

const TOPS := [["Tideline hoodie", "hoodie", Color(0.055, 0.075, 0.10), Color(0.75, 0.72, 0.62), 0], ["Undercroft hoodie", "hoodie", Color(0.42, 0.10, 0.045), Color(0.9, 0.85, 0.75), 0], ["Fogbank hoodie", "hoodie", Color(0.50, 0.50, 0.48), Color(0.1, 0.1, 0.1), 0], ["Signal hoodie", "hoodie", Color(0.70, 0.42, 0.03), Color(0.05, 0.05, 0.05), 0],
	["Kerb Works tee", "tee", Color(0.72, 0.71, 0.67), Color(0.55, 0.07, 0.04), 1], ["Night Bus tee", "tee", Color(0.035, 0.035, 0.04), Color(0.60, 0.03, 0.03), 1], ["Estuary tee", "tee", Color(0.10, 0.25, 0.24), Color(0.75, 0.72, 0.6), 0]]
const LEGS := [["Dockside cargos", "cargo", Color(0.105, 0.10, 0.085)], ["Sandbank cargos", "cargo", Color(0.34, 0.27, 0.18)], ["Olive cargos", "cargo", Color(0.12, 0.13, 0.065)], ["Indigo jeans", "jeans", Color(0.045, 0.075, 0.15)], ["Washed jeans", "jeans", Color(0.19, 0.26, 0.36)], ["Black jeans", "jeans", Color(0.03, 0.03, 0.033)]]
const HEADS := [["Slab helmet", "helmet", Color(0.03, 0.03, 0.033)], ["Slab helmet, bone", "helmet", Color(0.66, 0.63, 0.55)], ["Slab helmet, brick", "helmet", Color(0.42, 0.06, 0.035)], ["Lowtide cap", "cap", Color(0.05, 0.08, 0.14)], ["Mudlark beanie", "beanie", Color(0.40, 0.16, 0.03)], ["No hat", "none", Color.WHITE]]
const FRAMES := [["Wet slate", Color(0.05, 0.065, 0.08), 0.6], ["Bus red", Color(0.45, 0.012, 0.012), 0.2], ["Raw steel", Color(0.42, 0.43, 0.44), 0.95], ["Verdigris", Color(0.06, 0.26, 0.21), 0.4], ["Brass", Color(0.55, 0.36, 0.10), 0.9], ["Chalk", Color(0.72, 0.70, 0.65), 0.0], ["Ultraviolet", Color(0.16, 0.05, 0.36), 0.6]]
const RUBBER := [["Black tyres", Color(0.02, 0.02, 0.021)], ["Gum tyres", Color(0.33, 0.17, 0.07)], ["Oxblood tyres", Color(0.16, 0.025, 0.02)], ["Grey tyres", Color(0.16, 0.165, 0.17)]]
const LOOKS := [[0, 0, 0, 0, 1], [4, 3, 3, 4, 0], [1, 5, 4, 2, 0], [5, 1, 1, 1, 0], [6, 2, 5, 5, 2]]

static func srgb(c: Color) -> Color:
	return c.linear_to_srgb()

static func _cloth(c: Color, acc := Color.WHITE, pr := 0, rough := 0.86, slim := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cloth.gdshader")
	m.set_shader_parameter("tint", srgb(c))
	m.set_shader_parameter("accent", srgb(acc))
	m.set_shader_parameter("print_kind", pr)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("slim", slim)
	return m

static func _flat(c: Color, rough: float, coat := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = srgb(c)
	m.roughness = rough
	if coat > 0.0:
		m.clearcoat_enabled = true
		m.clearcoat = coat
	return m

static func dress(u: RiderUnit, look: int, model := "rider") -> void:
	var l: Array = LOOKS[look % LOOKS.size()]
	wear(u, l[0], l[1], l[2], model)
	bike(u, l[3], l[4])

static func wear(u: RiderUnit, top: int, legs: int, head: int, model := "rider") -> void:
	var t: Array = TOPS[top]
	var g: Array = LEGS[legs]
	var h: Array = HEADS[head]
	u.rig.outfit.top = t[1]
	u.rig.outfit.legs = g[1]
	u.rig.outfit.head = h[1]
	u.rig.apply_outfit()
	var skin := StandardMaterial3D.new()
	skin.albedo_texture = load("res://assets/people/%s_d.png" % model)
	skin.normal_enabled = true
	skin.normal_texture = load("res://assets/people/%s_n.jpg" % model)
	skin.roughness = 0.62
	skin.albedo_color = Color(0.80, 0.74, 0.70)
	skin.metallic_specular = 0.35
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	skin.alpha_scissor_threshold = 0.4
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var by := {"cloth_top": _cloth(t[2], t[3], t[4]), "cloth_bottom": _cloth(g[2], g[2], 0, 0.9, 0.018 if g[1] == "cargo" else 0.006), "helmet": _flat(h[2], 0.45, 0.35), "helmet_in": _flat(Color(0.02, 0.02, 0.02), 0.9), "strap": _flat(Color(0.02, 0.02, 0.02), 0.8), "cap": _cloth(h[2]), "beanie": _cloth(h[2], h[2], 0, 0.95), "glove": _cloth(Color(0.03, 0.03, 0.033))}
	for k: String in u.rig.meshes:
		var m: MeshInstance3D = u.rig.meshes[k]
		for i in m.mesh.get_surface_count():
			var s := m.mesh.surface_get_material(i)
			var n := s.resource_name if s else ""
			m.set_surface_override_material(i, by.get(n, skin))

static func bike(u: RiderUnit, frame: int, tyre: int) -> void:
	var f: Array = FRAMES[frame]
	for s: String in ["frame", "fork"]:
		u.bike.paint(s, srgb(f[1]), f[2] * 0.7, 0.28)
	u.bike.paint("rubber", srgb(RUBBER[tyre][1]))
