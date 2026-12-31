class_name World
extends Node3D
## Loads the district built in Blender: geometry, collision, grind edges, props, lamps and occluders.

const T := "res://assets/tex/"
# name: [texture, size in metres, tint, saturation, normal strength, roughness, puddles]
const TEXTURED := {
	"asphalt": ["asphalt_02", 3.4, Color(0.62, 0.62, 0.64), 0.5, 1.0, 1.0, 1.0],
	"paving": ["plastered_wall_04", 2.2, Color(0.60, 0.585, 0.56), 0.6, 0.9, 1.0, 0.8, Vector2(0.9, 0.6), 0.005],
	"cobble": ["cobblestone_floor_08", 2.2, Color(0.75, 0.74, 0.74), 0.6, 1.2, 1.0, 0.6],
	"concrete": ["concrete_layers_02", 3.0, Color(1.12, 1.10, 1.05), 0.6, 0.7, 1.0, 0.4],
	"smooth": ["plastered_wall_04", 3.6, Color(0.86, 0.85, 0.83), 0.5, 1.0, 0.72, 0.25, Vector2(3.4, 3.4), 0.004],
	"board": ["wood_textured_concrete", 3.2, Color(0.84, 0.83, 0.80), 0.6, 1.2, 1.0, 0.0],
	"stone": ["plastered_wall_04", 2.7, Color(1.08, 1.03, 0.93), 0.5, 0.9, 1.0, 0.3, Vector2(0.95, 0.42), 0.004],
	"stone_g": ["plastered_wall_04", 2.7, Color(0.96, 0.78, 0.52), 0.6, 1.0, 1.0, 0.0, Vector2(0.8, 0.4), 0.005],
	"brick_y": ["yellow_brick", 1.9, Color(0.84, 0.76, 0.66), 0.62, 1.0, 1.0, 0.0],
	"brick_b": ["yellow_brick", 1.9, Color(0.56, 0.46, 0.40), 0.55, 1.0, 1.0, 0.0],
	"brick_r": ["red_brick_03", 1.05, Color(0.98, 0.86, 0.80), 0.85, 0.9, 1.0, 0.0],
	"brick_d": ["dark_brick_wall", 0.92, Color(0.95, 0.90, 0.86), 0.7, 0.8, 1.0, 0.0],
	"stucco": ["plastered_wall_04", 3.0, Color(1.22, 1.20, 1.14), 0.35, 0.5, 0.9, 0.0],
	"slate": ["grey_roof_01", 2.4, Color(0.75, 0.78, 0.84), 0.6, 1.0, 0.9, 0.0],
	"lead": ["grey_roof_01", 3.4, Color(0.55, 0.60, 0.62), 0.4, 0.8, 0.8, 0.0],
	"kerb": ["plastered_wall_04", 2.0, Color(0.82, 0.81, 0.80), 0.4, 1.2, 0.9, 0.1, Vector2(0.92, 0.6), 0.005],
	"steps": ["concrete_layers_02", 2.6, Color(0.98, 0.96, 0.93), 0.5, 0.8, 1.0, 0.25],
	"corr": ["corrugated_iron_02", 2.4, Color(0.9, 0.95, 1.0), 0.6, 1.0, 0.8, 0.0],
	"wood": ["plywood", 2.4, Color(0.82, 0.76, 0.66), 0.9, 1.0, 0.9, 0.2],
	"ply": ["plywood", 2.4, Color(0.20, 0.34, 0.52), 1.0, 1.0, 0.8, 0.0],
	"grass": ["sparse_grass", 2.4, Color(0.8, 0.95, 0.7), 1.0, 1.0, 1.0, 0.0],
	"soil": ["sparse_grass", 1.6, Color(0.55, 0.62, 0.40), 1.0, 1.3, 1.0, 0.0],
	"grate": ["metal_plate_02", 0.8, Color(0.45, 0.43, 0.42), 0.6, 1.2, 0.9, 0.0],
	"bark": ["bark_platanus", 1.4, Color(0.95, 0.95, 0.9), 0.9, 1.2, 1.0, 0.0],
}
# name: [tint, roughness, metal, grime, emission, night emission, stripes]
const FLAT := {
	"metal": [Color(0.60, 0.61, 0.62), 0.32, 0.9, 0.3, 0.0, 0.0, 0.0],
	"steel": [Color(0.52, 0.53, 0.54), 0.38, 0.9, 0.45, 0.0, 0.0, 0.0],
	"iron": [Color(0.045, 0.047, 0.05), 0.45, 0.3, 0.2, 0.0, 0.0, 0.0],
	"iron_g": [Color(0.17, 0.30, 0.22), 0.5, 0.1, 0.3, 0.0, 0.0, 0.0],
	"white": [Color(0.86, 0.87, 0.88), 0.35, 0.0, 0.12, 0.0, 0.0, 0.0],
	"paint": [Color(1, 1, 1), 0.42, 0.0, 0.18, 0.0, 0.0, 0.0],
	"door": [Color(1, 1, 1), 0.22, 0.0, 0.10, 0.0, 0.0, 0.0],
	"canvas": [Color(1, 1, 1), 0.85, 0.0, 0.2, 0.0, 0.0, 1.0],
	"dark": [Color(0.02, 0.02, 0.022), 0.6, 0.0, 0.1, 0.0, 0.0, 0.0],
	"tile": [Color(0.72, 0.74, 0.70), 0.15, 0.0, 0.15, 0.05, 0.25, 0.0],
	"lamp_w": [Color(1.0, 0.90, 0.74), 0.5, 0.0, 0.0, 1.6, 2.6, 0.0],
	"pot": [Color(0.42, 0.20, 0.12), 0.8, 0.0, 0.3, 0.0, 0.0, 0.0],
	"gold": [Color(0.86, 0.60, 0.20), 0.35, 0.9, 0.2, 0.0, 0.25, 0.0],
	"red": [Color(0.55, 0.02, 0.015), 0.22, 0.0, 0.1, 0.0, 0.0, 0.0],
	"tactile": [Color(0.62, 0.45, 0.30), 0.8, 0.0, 0.3, 0.0, 0.0, 0.0],
	"nosing": [Color(0.72, 0.62, 0.30), 0.7, 0.0, 0.35, 0.0, 0.0, 0.0],
	"timber": [Color(0.24, 0.13, 0.065), 0.6, 0.0, 0.35, 0.0, 0.0, 0.0],
	"beacon": [Color(1.0, 0.42, 0.04), 0.35, 0.0, 0.0, 0.5, 2.6, 0.0],
	"glass": [Color(0.10, 0.14, 0.16), 0.05, 0.4, 0.05, 0.0, 0.0, 0.0],
}
const SPEED_CELL := 8.0
const BLOCK := 64.0
# props that stand still: name: [shape, sizes]
const SOLID := {"lamp_street": ["c", 0.11, 5.0], "lamp_thames": ["c", 0.2, 3.0], "lamp_modern": ["c", 0.09, 5.0], "lamp_bridge": ["c", 0.16, 4.0], "belisha": ["c", 0.07, 3.0], "bollard": ["c", 0.09, 1.0],
	"tree": ["c", 0.27, 4.0], "phonebox": ["b", Vector3(0.94, 2.5, 0.94)], "postbox": ["c", 0.24, 1.6], "bench": ["b", Vector3(1.9, 0.46, 0.55)], "busstop": ["b", Vector3(4.2, 2.6, 0.12)],
	"kiosk": ["b", Vector3(3.2, 2.8, 2.4)], "tube": ["b", Vector3(5.2, 1.1, 0.3)], "stall": ["b", Vector3(2.4, 0.95, 1.2)], "planter": ["b", Vector3(1.0, 0.6, 1.0)], "bigbin": ["b", Vector3(1.3, 1.3, 1.0)],
	"utility": ["b", Vector3(0.8, 1.2, 0.4)], "rack": ["b", Vector3(0.05, 0.76, 0.7)], "signal": ["c", 0.07, 3.2]}
const LOOSE := {"cone": 1.8, "barrier": 14.0, "bin": 18.0, "trash": 3.0, "cafe_set": 9.0, "box": 1.5, "crate": 2.0, "trolley": 14.0}

var data := {}
var rails: Array = []
var materials := {}
var spots := {}
var lamps: Array = []          # [position, kind]
var signals: Array = []
var bodies: Array[RigidBody3D] = []
var _home := {}
var _cells := {}
var _surf := {}
var library := {}              # prop name -> Array of [Mesh, visibility end]
var _noise_n: Texture2D
var _shadow_of := {}
var _shadow_mat := StandardMaterial3D.new()
var wheel: Node3D
var pods: MultiMeshInstance3D

static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _enter_tree() -> void:
	data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/world/london.json"))
	spots = data.spots
	_materials()
	_geometry()
	_collision()
	_rails()
	_occluders()
	_water()
	_props()
	for l: Array in data.lights:
		lamps.append([Vector3(l[0], l[1], l[2]), int(l[3])])

# ---------------------------------------------------------------- materials

func _tex(n: String) -> Texture2D:
	return load(n)

func _materials() -> void:
	var st := load("res://shaders/street.gdshader")
	for k: String in TEXTURED:
		var d: Array = TEXTURED[k]
		var m := ShaderMaterial.new()
		m.shader = st
		m.set_shader_parameter("tex_d", _tex(T + d[0] + "_d.jpg"))
		m.set_shader_parameter("tex_n", _tex(T + d[0] + "_n.jpg"))
		m.set_shader_parameter("tex_arm", _tex(T + d[0] + "_arm.jpg"))
		m.set_shader_parameter("size", d[1])
		m.set_shader_parameter("tint", d[2])
		m.set_shader_parameter("saturation", d[3])
		m.set_shader_parameter("normal_k", d[4])
		m.set_shader_parameter("rough_mul", d[5])
		m.set_shader_parameter("puddles", d[6])
		if d.size() > 7:
			m.set_shader_parameter("joint", d[7])
			m.set_shader_parameter("joint_w", d[8])
		materials[k] = m
	var fl := load("res://shaders/flat.gdshader")
	for k: String in FLAT:
		var d: Array = FLAT[k]
		var m := ShaderMaterial.new()
		m.shader = fl
		for i in 7:
			m.set_shader_parameter(["tint", "rough", "metal", "grime", "emit", "emit_night", "stripes"][i], d[i])
		materials[k] = m
	for e: Array in [["window", 0], ["window_g", 1], ["shopglass", 2]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/window.gdshader")
		m.set_shader_parameter("kind", e[1])
		materials[e[0]] = m
	for e: Array in [["signs", "signs.jpg", 0, 0.9], ["clock", "clock.jpg", 0, 1.5], ["roadtext", "roadtext.png", 1, 0.0], ["graffiti", "graffiti.png", 2, 0.0], ["ads", "ads.jpg", 0, 1.1], ["boxsign", "boxsign.png", 0, 1.0], ["stopsign", "stopsign.png", 0, 0.8]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/decal.gdshader")
		m.set_shader_parameter("tex", _tex("res://assets/world/" + e[1]))
		m.set_shader_parameter("kind", e[2])
		m.set_shader_parameter("emit_night", e[3])
		materials[e[0]] = m
	for e: Array in [["far_a", Color(0.55, 0.50, 0.44)], ["far_b", Color(0.40, 0.33, 0.28)], ["far_c", Color(0.36, 0.42, 0.47)]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/far.gdshader")
		m.set_shader_parameter("wall", e[1])
		materials[e[0]] = m
	for e: Array in [["boxglass", Color(0.55, 0.62, 0.62, 0.16)], ["podglass", Color(0.42, 0.52, 0.58, 0.42)]]:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = e[1]
		m.roughness = 0.04
		m.metallic_specular = 0.9
		materials[e[0]] = m
	var lm := ShaderMaterial.new()
	lm.shader = load("res://shaders/leaf.gdshader")
	lm.set_shader_parameter("tex", _tex("res://assets/world/leaves.png"))
	materials["leaf"] = lm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/signal.gdshader")
	materials["signal"] = sm
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.as_normal_map = true
	nt.bump_strength = 6.0
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	nt.noise = fn
	_noise_n = nt
	for e: Array in [["water", Color(0.11, 0.105, 0.07), 1.0], ["pool", Color(0.03, 0.10, 0.11), 0.45]]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/water.gdshader")
		m.set_shader_parameter("nrm", nt)
		m.set_shader_parameter("deep", e[1])
		m.set_shader_parameter("chop", e[2])
		materials[e[0]] = m

## Gives every surface of a mesh the material with the same name.
func dress(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var s := mesh.surface_get_material(i)
		var n := s.resource_name if s else ""
		if materials.has(n):
			mesh.surface_set_material(i, materials[n])

func _geometry() -> void:
	var sc: Node3D = (load("res://assets/world/london.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		m.get_parent().remove_child(m)
		m.owner = null
		dress(m.mesh)
		m.gi_mode = GeometryInstance3D.GI_MODE_STATIC
		m.add_to_group("chunk")
		var c := m.mesh.get_aabb().get_center()
		if absf(c.x) > 260.0 or c.z < -185.0 or c.z > 200.0:
			pass
		else:
			var sh := MeshInstance3D.new()
			sh.mesh = shadow_mesh(m.mesh, 0.06)
			sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			add_child(sh)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	sc.free()

## One surface with positions only: the shadow pass then needs one draw call instead of one for each material.
func shadow_mesh(src: Mesh, min_area := 0.0) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var f := src.get_faces()
	if min_area > 0.0:
		var o := PackedVector3Array()
		o.resize(f.size())
		var n := 0
		for i in range(0, f.size(), 3):
			if (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).length_squared() > min_area:
				o[n] = f[i]
				o[n + 1] = f[i + 1]
				o[n + 2] = f[i + 2]
				n += 3
		o.resize(n)
		f = o
	a[Mesh.ARRAY_VERTEX] = f
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, _shadow_mat)
	return m

func _collision() -> void:
	var blob := FileAccess.get_file_as_bytes("res://assets/world/collision.bin").to_float32_array()
	var by := {}
	for c: Dictionary in data.collision:
		if not by.has(c.surface):
			var b := StaticBody3D.new()
			b.name = "Ground_" + c.surface
			b.collision_layer = 1
			b.collision_mask = 0
			var pm := PhysicsMaterial.new()
			pm.friction = 0.7
			b.physics_material_override = pm
			b.set_meta("surface", c.surface)
			add_child(b)
			by[c.surface] = b
		var n := int(c.n) / 3
		var o := int(c.ofs)
		var f := PackedVector3Array()
		f.resize(n)
		for i in n:
			f[i] = Vector3(blob[o + i * 3], blob[o + i * 3 + 1], blob[o + i * 3 + 2])
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(f)
		var cs := CollisionShape3D.new()
		cs.shape = sh
		(by[c.surface] as Node).add_child(cs)

func surface_at(c: Object, _p: Vector3, _n: Vector3) -> String:
	return c.get_meta("surface", "asphalt") if c else "asphalt"

# ---------------------------------------------------------------- grind edges

func add_rail(a: Vector3, b: Vector3, kind := "rail", rad := 0.025, out := Vector3.ZERO) -> void:
	var id := rails.size()
	var d := b - a
	rails.append({"a": a, "b": b, "kind": kind, "rad": rad, "out": out, "dir": d.normalized(), "len": d.length()})
	var n := int(ceil(d.length() / 3.0))
	var seen := {}
	for i in n + 1:
		var p := a + d * (float(i) / n)
		for x in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				var c := Vector2i(int(floor(p.x / SPEED_CELL)) + x, int(floor(p.z / SPEED_CELL)) + z)
				if not seen.has(c):
					seen[c] = true
					if not _cells.has(c):
						_cells[c] = []
					_cells[c].append(id)

func _rails() -> void:
	for r: Dictionary in data.rails:
		add_rail(v3(r.a), v3(r.b), r.kind, r.rad, v3(r.out))
	for i in rails.size():
		var r: Dictionary = rails[i]
		for j: int in rails_near(r.b):
			var q: Dictionary = rails[j]
			if j != i and q.kind == r.kind and r.dir.dot(q.dir) > 0.75 and r.b.distance_to(q.a) < 0.14:
				r["next"] = j
				q["prev"] = i

func rails_near(p: Vector3) -> Array:
	return _cells.get(Vector2i(int(floor(p.x / SPEED_CELL)), int(floor(p.z / SPEED_CELL))), [])

func _occluders() -> void:
	for o: Array in data.occluders:
		if o[3] < 2.0 or o[5] < 2.0:
			continue
		var i := OccluderInstance3D.new()
		var b := BoxOccluder3D.new()
		b.size = Vector3(o[3], o[4], o[5])
		i.occluder = b
		i.position = Vector3(o[0], o[1] - 0.2, o[2])
		add_child(i)

func _water() -> void:
	var m := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(1500, 131)
	m.mesh = p
	m.material_override = materials.water
	m.position = Vector3(0, -3.6, -85.4)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	# land beyond the district, so the horizon has no gap
	for r: Array in [[Rect2(-900, 178, 1800, 700), 2.8], [Rect2(-900, -900, 1800, 480), 4.2], [Rect2(-900, -420, 480, 270), 4.2], [Rect2(300, -420, 600, 270), 4.2], [Rect2(-900, -20, 657, 198), 0.0], [Rect2(243, -20, 657, 198), 0.0]]:
		var g := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = r[0].size
		g.mesh = q
		g.material_override = materials.far_b
		var c: Vector2 = r[0].get_center()
		g.position = Vector3(c.x, r[1], c.y)
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)

# ---------------------------------------------------------------- props

func load_library(path: String) -> void:
	if not ResourceLoader.exists(path):
		return
	var sc: Node3D = (load(path) as PackedScene).instantiate()
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		dress(m.mesh)
		library[String(m.name)] = m.mesh
	sc.free()

## Joins a downloaded model into one mesh and keeps its own materials.
func merged(path: String, only := "") -> ArrayMesh:
	var sc: Node3D = (load(path) as PackedScene).instantiate()
	var im := ImporterMesh.new()
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		if only != "" and not String(m.name).contains(only):
			continue
		var x := m.transform
		var p := m.get_parent()
		while p and p != sc:
			x = (p as Node3D).transform * x
			p = p.get_parent()
		if only != "":
			x.origin = Vector3.ZERO
		for i in m.mesh.get_surface_count():
			var st := SurfaceTool.new()
			st.append_from(m.mesh, i, x)
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], {}, m.mesh.surface_get_material(i))
	im.generate_lods(60.0, 25.0, [])
	sc.free()
	return im.get_mesh()

func _props() -> void:
	load_library("res://assets/world/props.glb")
	const PH := "res://assets/props/%s/%s.gltf"
	for e: Array in [["cafe_set", "outdoor_table_chair_set_01"], ["trash", "trashbag"], ["box", "cardboard_box_01"], ["crate", "plastic_crate_01"], ["shrub", "shrub_01"], ["boombox", "boombox"], ["kerbstone", "concrete_road_barrier"]]:
		library[e[0]] = merged(PH % [e[1], e[1]])
	var inst: Dictionary = data.instances
	signals = data.signals
	for k: String in inst:
		if LOOSE.has(k):
			for a: Array in inst[k]:
				_loose(k, _ixf(a))
			continue
		_static(k, inst[k])
	_wheel()

func _wheel() -> void:
	wheel = Node3D.new()
	wheel.position = Vector3(-135, 41, -31)
	add_child(wheel)
	var rim := MeshInstance3D.new()
	rim.mesh = library.eye_rim
	wheel.add_child(rim)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = library.eye_pod
	mm.instance_count = 32
	mm.custom_aabb = AABB(Vector3(-41, -41, -5), Vector3(82, 82, 10))
	pods = MultiMeshInstance3D.new()
	pods.multimesh = mm
	pods.position = wheel.position
	add_child(pods)
	_turn_wheel(0.0)

func _turn_wheel(dt: float) -> void:
	wheel.rotation.z += dt * 0.012
	for i in 32:
		var a := wheel.rotation.z + TAU * i / 32.0
		pods.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a), sin(a), 0) * 38.4))

func _process(dt: float) -> void:
	_turn_wheel(dt)

func _ixf(a: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, a[3]).scaled(Vector3.ONE * float(a[4])), Vector3(a[0], a[1], a[2]))

func _static(k: String, list: Array) -> void:
	var groups := {}
	for a: Array in list:
		var x := _ixf(a)
		var c := Vector2i(int(floor(x.origin.x / BLOCK)), int(floor(x.origin.z / BLOCK)))
		if not groups.has(c):
			groups[c] = []
		groups[c].append(x)
		if k.begins_with("lamp"):
			lamps.append([x.origin, {"lamp_street": 3, "lamp_thames": 4, "lamp_modern": 5, "lamp_bridge": 6}[k]])
	for c: Vector2i in groups:
		var o := Vector3((c.x + 0.5) * BLOCK, 0, (c.y + 0.5) * BLOCK)
		for part: Array in [["", 0.0, 190.0], ["_leaf", 0.0, 75.0], ["_leaf_far", 75.0, 420.0]]:
			if not library.has(k + part[0]):
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = library[k + part[0]]
			mm.instance_count = groups[c].size()
			for i in groups[c].size():
				mm.set_instance_transform(i, (groups[c][i] as Transform3D).translated(-o))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = o
			mi.visibility_range_begin = part[1]
			mi.visibility_range_end = 420.0 if k == "tree" and part[0] == "" else float(part[2])
			if part[0] == "_leaf_far":
				mi.add_to_group("far_leaf")
			add_child(mi)
			if part[0] == "" and k != "hanging_basket":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if not _shadow_of.has(k):
					_shadow_of[k] = shadow_mesh(library[k])
				var sm := MultiMesh.new()
				sm.transform_format = MultiMesh.TRANSFORM_3D
				sm.mesh = _shadow_of[k]
				sm.instance_count = mm.instance_count
				for i in mm.instance_count:
					sm.set_instance_transform(i, mm.get_instance_transform(i))
				var si := MultiMeshInstance3D.new()
				si.multimesh = sm
				si.position = o
				si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				si.visibility_range_end = 140.0 if k == "tree" or k.begins_with("lamp") else 75.0
				add_child(si)
			elif k == "hanging_basket":
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if SOLID.has(k):
		var s: Array = SOLID[k]
		var b := StaticBody3D.new()
		b.collision_mask = 0
		b.set_meta("surface", "metal" if k != "tree" else "wood")
		var shape: Shape3D
		var h := 0.0
		if s[0] == "c":
			var cy := CylinderShape3D.new()
			cy.radius = s[1]
			cy.height = s[2]
			h = s[2]
			shape = cy
		else:
			var bx := BoxShape3D.new()
			bx.size = s[1]
			h = s[1].y
			shape = bx
		for a: Array in list:
			var cs := CollisionShape3D.new()
			cs.shape = shape
			cs.transform = Transform3D(Basis(Vector3.UP, a[3]), Vector3(a[0], a[1] + h / 2, a[2]))
			b.add_child(cs)
		add_child(b)

func _loose(k: String, xf: Transform3D) -> RigidBody3D:
	if not library.has(k):
		return null
	var mesh: Mesh = library[k]
	var b := RigidBody3D.new()
	b.collision_layer = 2
	b.collision_mask = 1 | 2 | 4 | 8 | 16
	b.mass = LOOSE[k]
	b.set_meta("surface", "plastic" if k in ["cone", "trash", "barrier"] else "metal")
	b.set_meta("prop", k)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 90.0
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = mesh.create_convex_shape(true, true)
	b.add_child(cs)
	add_child(b)
	b.global_transform = xf.translated(Vector3.UP * 0.02)
	b.sleeping = true
	bodies.append(b)
	_home[b] = b.global_transform
	return b

## Puts knocked over props back when nobody can see them.
func tidy(from: Vector3) -> void:
	for b in bodies:
		if not b.sleeping:
			continue
		var h: Transform3D = _home[b]
		if b.global_position.distance_to(h.origin) > 0.3 or b.global_basis.y.y < 0.9:
			if from.distance_to(b.global_position) > 60.0 and from.distance_to(h.origin) > 60.0:
				b.linear_velocity = Vector3.ZERO
				b.angular_velocity = Vector3.ZERO
				b.global_transform = h
				b.sleeping = true
