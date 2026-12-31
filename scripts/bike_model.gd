class_name BikeModel
extends Node3D
## The visible bicycle. Moving parts: steering set, frame set, wheels, cranks, pedals and chain.

static var geo: Dictionary = {}
var steer := Node3D.new()      # fork, bars, front wheel. Turns around the head axis.
var frame := Node3D.new()      # everything behind the head tube
var tilt := Node3D.new()       # tabletop lean
var crank := Node3D.new()
var wf: Node3D
var wr: Node3D
var pl: Node3D
var pr: Node3D
var parts := {}
var mats := {}
var head: Vector3
var hdir: Vector3
var _grip := [Transform3D(), Transform3D()]
var _bar := 0.0
var _whip := 0.0
var _chain_mat: ShaderMaterial
var body: RigidBody3D

static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _init() -> void:
	if geo.is_empty():
		geo = JSON.parse_string(FileAccess.get_file_as_string("res://assets/bike/bmx.json"))
	head = _v(geo.head)
	hdir = _v(geo.hdir)
	var sc: Node3D = (load("res://assets/bike/bmx.glb") as PackedScene).instantiate()
	add_child(tilt)
	tilt.add_child(steer)
	tilt.add_child(frame)
	for m: MeshInstance3D in sc.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name)
		m.get_parent().remove_child(m)
		m.owner = null
		parts[n] = m
		match n:
			"fork", "bars", "wheel_f", "pegs_f": steer.add_child(m)
			"cranks", "pedal_l", "pedal_r": crank.add_child(m)
			_: frame.add_child(m)
		for i in m.mesh.get_surface_count():
			var src: Material = m.mesh.surface_get_material(i)
			var key := src.resource_name
			if not mats.has(key):
				var c: StandardMaterial3D = src.duplicate()
				if key == "frame":
					c.clearcoat_enabled = true
					c.clearcoat = 0.8
					c.clearcoat_roughness = 0.12
				mats[key] = c
			m.set_surface_override_material(i, mats[key])
	sc.free()
	frame.add_child(crank)
	crank.position = _v(geo.bb)
	wf = parts.wheel_f; wr = parts.wheel_r; pl = parts.pedal_l; pr = parts.pedal_r
	wf.position = _v(geo.front)
	wr.position = _v(geo.rear)
	pr.position = Vector3(0.066, 0, -geo.crank)
	pl.position = Vector3(-0.066, 0, geo.crank)
	var g := _v(geo.grip)
	var d := _v(geo.grip_dir)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var x := Vector3(d.x * s, d.y, d.z).normalized()
		var z := x.cross(Vector3.UP).normalized() * 1.0
		_grip[i] = Transform3D(Basis(x, z.cross(x).normalized(), z), Vector3(g.x * s, g.y, g.z))
	for k: String in ["chain", "pegs_f", "pegs_r", "pedal_l", "pedal_r", "cranks"]:
		(parts[k] as MeshInstance3D).visibility_range_end = 45.0

func paint(slot: String, col: Color, metal := -1.0, rough := -1.0) -> void:
	if mats.has(slot):
		mats[slot].albedo_color = col
		if metal >= 0.0: mats[slot].metallic = metal
		if rough >= 0.0: mats[slot].roughness = rough

func pose(b: Bmx) -> void:
	_bar = b.bar_angle
	_whip = b.whip_angle
	var t: float = b.pose.table
	var s: float = b.table_side
	tilt.transform = Transform3D(Basis.from_euler(Vector3(0.10 * t, s * 0.35 * t, -s * 1.12 * t)), Vector3.ZERO)
	tilt.position = Vector3(0, 0.78, 0) - tilt.basis * Vector3(0, 0.78, 0) + Vector3(s * -0.10, 0.02, 0.02) * t
	set_parts(-b.steer_angle + _bar - s * 0.5 * t, _whip, b.crank, b.w_angle[0], b.w_angle[1])

func set_parts(steer_a: float, whip: float, cr: float, w0: float, w1: float) -> void:
	steer.transform = _about(steer_a)
	frame.transform = _about(whip)
	crank.rotation.x = -cr
	pr.rotation.x = cr
	pl.rotation.x = cr
	wf.rotation.x = -w0
	wr.rotation.x = -w1

func _about(a: float) -> Transform3D:
	var b := Basis(hdir, a)
	return Transform3D(b, head - b * head)

func grip(left: bool) -> Transform3D:
	# during a barspin the hands wait where the grips come back to
	var g: Transform3D = _grip[0 if left else 1]
	return steer.global_transform * g if hand_release(left) < 0.5 else tilt.global_transform * g

func hand_release(_left: bool) -> float:
	var off := absf(wrapf(_bar, -PI, PI))
	return smoothstep(0.35, 0.8, off)

func foot_release() -> float:
	return smoothstep(0.25, 0.7, absf(wrapf(_whip, -PI, PI)))

func pedal(left: bool) -> Transform3D:
	var p := pl if left else pr
	var base := tilt.global_transform if foot_release() > 0.5 else frame.global_transform
	return base * Transform3D(Basis(), crank.position + crank.basis * p.position + Vector3((-0.062 if left else 0.062), 0, 0))

func table_basis() -> Basis:
	return Basis()

# ---- the loose bicycle after a crash

func make_body(parent: Node3D, v: Vector3, w: Vector3) -> void:
	body = RigidBody3D.new()
	body.mass = 11.0
	body.collision_layer = 16
	body.collision_mask = 1 | 2 | 4
	body.continuous_cd = true
	body.angular_damp = 0.4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.5
	pm.bounce = 0.22
	body.physics_material_override = pm
	for z: float in [geo.front[2], geo.rear[2]]:
		var c := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = 0.25
		cy.height = 0.05
		c.shape = cy
		c.transform = Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0.254, z))
		body.add_child(c)
	for e: Array in [[Vector3(0, 0.88, -0.27), Vector3(0.7, 0.05, 0.06)], [Vector3(0, 0.29, 0.1), Vector3(0.36, 0.08, 0.3)], [Vector3(0, 0.66, 0.22), Vector3(0.11, 0.05, 0.24)], [Vector3(0, 0.5, -0.1), Vector3(0.05, 0.1, 0.55)]]:
		var c := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = e[1]
		c.shape = bx
		c.position = e[0]
		body.add_child(c)
	parent.add_child(body)
	body.global_transform = global_transform
	body.linear_velocity = v
	body.angular_velocity = w

func follow_body() -> void:
	global_transform = body.global_transform

func drop_body() -> void:
	if body:
		body.queue_free()
		body = null
