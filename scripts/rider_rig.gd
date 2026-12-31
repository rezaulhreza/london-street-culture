class_name RiderRig
extends Node3D
## A procedurally animated rider. Hands and feet use two-bone IK on the bike,
## the body follows the physics. Also owns the ragdoll.

const BONES := ["hips", "spine", "chest", "neck", "head", "clavL", "armL", "foreL", "handL", "clavR", "armR", "foreR", "handR", "thighL", "shinL", "footL", "toeL", "thighR", "shinR", "footR", "toeR"]
const PARENT := [-1, 0, 1, 2, 3, 2, 5, 6, 7, 2, 9, 10, 11, 0, 13, 14, 15, 0, 17, 18, 19]
enum {HIPS, SPINE, CHEST, NECK, HEAD, CLAV_L, ARM_L, FORE_L, HAND_L, CLAV_R, ARM_R, FORE_R, HAND_R, THIGH_L, SHIN_L, FOOT_L, TOE_L, THIGH_R, SHIN_R, FOOT_R, TOE_R}

var skel: Skeleton3D
var rest: PackedVector3Array        # joint positions in model space
var rest_b: Array[Basis] = []       # bone rest basis in model space
var idx := PackedInt32Array()
var rot: Array[Basis] = []          # current model-space rotation relative to rest
var pos := PackedVector3Array()
var meshes := {}
var outfit := {"top": "hoodie", "legs": "cargo", "head": "helmet", "gloves": true}

var _hips := Vector3.ZERO
var _init_pose := false
var _s := {"pitch": 0.0, "roll": 0.0, "yaw": 0.0, "crouch": 0.0, "back": 0.0, "sit": 0.0, "side": 0.0, "head": 0.0, "headp": 0.0}
var _vy := 0.0
var _breath := 0.0
var look_target := Vector3.ZERO

func load_model(path: String) -> void:
	var scene: Node3D = (load(path) as PackedScene).instantiate()
	add_child(scene)
	skel = scene.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		meshes[String(m.name)] = m
		m.extra_cull_margin = 1.0
	rest.resize(BONES.size())
	pos.resize(BONES.size())
	for i in BONES.size():
		var b := skel.find_bone(BONES[i])
		idx.append(b)
		var g := skel.get_bone_global_rest(b)
		rest[i] = g.origin
		rest_b.append(g.basis.orthonormalized())
		rot.append(Basis())
	apply_outfit()

func apply_outfit() -> void:
	var on := {outfit.top: true, outfit.legs: true, outfit.head: true, "skin": true, "shoes": true}
	if outfit.gloves: on["gloves"] = true
	on["hair" if outfit.head in ["", "none"] else "hair_under"] = true
	for k: String in meshes:
		meshes[k].visible = on.has(k)

static func _aim(from_dir: Vector3, to_dir: Vector3) -> Basis:
	return Basis(Quaternion(from_dir.normalized(), to_dir.normalized()))

## Turns a rest frame (bone direction plus pole) into a wanted frame.
static func _frame(dir: Vector3, pole: Vector3) -> Basis:
	var y := dir.normalized()
	var x := pole.cross(y)
	if x.length() < 0.001:
		x = Vector3.RIGHT.cross(y)
	x = x.normalized()
	return Basis(x, y, x.cross(y))

func _fk(b: int, r: Basis) -> void:
	rot[b] = r
	var p: int = PARENT[b]
	if p >= 0:
		pos[b] = pos[p] + rot[p] * (rest[b] - rest[p])

func _limb(a: int, b: int, c: int, target: Vector3, pole: Vector3, rest_pole: Vector3) -> void:
	var l1 := rest[a].distance_to(rest[b])
	var l2 := rest[b].distance_to(rest[c])
	var root := pos[a]
	var d := target - root
	var dl := clampf(d.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.997)
	var dir := d.normalized()
	var ca := clampf((l1 * l1 + dl * dl - l2 * l2) / (2.0 * l1 * dl), -1.0, 1.0)
	var pp := (pole - dir * pole.dot(dir)).normalized()
	var mid := root + dir * (ca * l1) + pp * (sqrt(1.0 - ca * ca) * l1)
	var end := root + dir * dl
	rot[a] = _frame(mid - root, pp) * _frame(rest[b] - rest[a], rest_pole).inverse()
	pos[b] = mid
	rot[b] = _frame(end - mid, pp) * _frame(rest[c] - rest[b], rest_pole).inverse()
	pos[c] = end

func _push() -> void:
	for i in BONES.size():
		skel.set_bone_global_pose(idx[i], Transform3D(rot[i] * rest_b[i], pos[i]))

func _ease(k: String, v: float, rate: float, dt: float) -> float:
	_s[k] = lerpf(_s[k], v, 1.0 - exp(-rate * dt))
	return _s[k]

## Poses the rider on the bike. This node must sit at the bike frame transform.
func ride(b: Bmx, bike: BikeModel, body_xf: Transform3D, dt: float) -> void:
	var inv := global_transform.affine_inverse()
	var air := b.mode == Bmx.Mode.AIR
	var grinding := b.mode == Bmx.Mode.GRIND
	var comp: float = (b.w_comp[0] + b.w_comp[1]) * 0.5
	var pedalling := b.input.pedal and b.mode == Bmx.Mode.GROUND and not b.sliding
	_breath += dt * lerpf(1.6, 3.4, clampf(b.speed / 10.0, 0, 1))
	var up_l := inv.basis * Vector3.UP
	var sup: float = b.pose.superman
	var nohand: float = b.pose.nohand
	var nofoot: float = b.pose.nofoot

	# ---- body targets in bike space
	var cr := _ease("crouch", clampf(b.crouch * 0.24 + maxf(comp - 0.045, 0.0) * 1.3 + (0.17 * b.tuck if air else 0.0) + (0.10 if grinding else 0.0) + (0.07 if b.manual != 0 else 0.0) + absf(b.lean_angle) * 0.06, 0.0, 0.34), 16.0, dt)
	var back := _ease("back", (0.17 * clampf(-b.input.trick.y, 0, 1) if not air else 0.0) + (0.16 if b.manual == 1 else 0.0) - (0.15 if b.manual == -1 else 0.0) - (0.07 if pedalling else 0.0) + b.input.brake_front * 0.09 + (0.05 if air else 0.0) + clampf(-b.linear_velocity.y * 0.03, 0.0, 0.12) * float(not air), 11.0, dt)
	var sit := _ease("sit", 1.0 if b.mode == Bmx.Mode.GROUND and not pedalling and b.speed < 0.7 and b.manual == 0 and b.crouch < 0.05 else 0.0, 5.0, dt)
	var side := _ease("side", -b.lean_angle * 0.10 + (sin(b.crank) * 0.026 if pedalling else 0.0), 12.0, dt)
	var hip := Vector3(side, 1.03 - cr, 0.14 + back)
	hip = hip.lerp(Vector3(0.0, 0.775, 0.215), sit)
	hip += Vector3(0, sin(_breath) * 0.002, 0)
	var pitch := deg_to_rad(38.0) + cr * 1.15 + (0.13 if pedalling else 0.0) - back * 0.35
	pitch = lerpf(pitch, deg_to_rad(26.0), sit)
	if b.manual == 1:
		pitch -= 0.06
	hip = hip.lerp(Vector3(0, 1.06, 0.62), sup)
	pitch = lerpf(pitch, deg_to_rad(84.0), sup)
	pitch = lerpf(pitch, deg_to_rad(8.0), nohand * 0.9)
	hip += Vector3(0, 0.03, 0.06) * nohand
	# tabletop: the bike lies over, the rider stays upright
	pitch = _ease("pitch", pitch, 15.0, dt)
	var roll := _ease("roll", b.lean_angle * 0.30 + (sin(b.crank) * 0.055 if pedalling else 0.0) - (b.grind.get("bal", 0.0) * 0.5 if grinding else 0.0), 10.0, dt)
	var spin_look := clampf(-b.angular_velocity.dot(b.global_basis.y) * 0.14, -0.7, 0.7) if air else -b.steer_angle * 0.5
	var yaw := _ease("yaw", -spin_look * 0.35 - b.steer_angle * 0.22, 9.0, dt)
	var tab := bike.table_basis()
	var bike_fix := tab.inverse()         # the rig follows the unleaned frame

	_hips = hip
	var hb := bike_fix * Basis.from_euler(Vector3(-pitch * 0.52, yaw * 0.4, roll))
	pos[HIPS] = bike_fix * (hip - Vector3(0, 0.55, 0)) + Vector3(0, 0.55, 0)
	rot[HIPS] = hb
	_fk(SPINE, bike_fix * Basis.from_euler(Vector3(-pitch * 0.80, yaw * 0.7, roll * 0.9)))
	_fk(CHEST, bike_fix * Basis.from_euler(Vector3(-pitch * 1.06, yaw, roll * 0.7)))
	# head: looks along the path and stays near level
	var level := up_l
	var look := Vector3(sin(spin_look), -0.10 - 0.25 * float(air) * clampf(b.air_time * 2.0, 0, 1), -cos(spin_look))
	if b.fakie and not air:
		look = Vector3(0.95, -0.12, -0.35)
	var hy := _ease("head", atan2(-look.x, -look.z), 8.0, dt)
	var hp := _ease("headp", look.y * 0.7, 8.0, dt)
	var up_mix := (Vector3.UP * 0.55 + level * 0.45).normalized()
	if up_mix.dot(Vector3.UP) < 0.4:
		up_mix = Vector3.UP
	var hbx := Basis(Quaternion(Vector3.UP, up_mix)) * Basis.from_euler(Vector3(hp, hy, 0))
	var neck_r := rot[CHEST].slerp(hbx, 0.55)
	_fk(NECK, neck_r)
	_fk(HEAD, hbx)
	_fk(CLAV_L, rot[CHEST].rotated(rot[CHEST].y, 0.12))
	_fk(CLAV_R, rot[CHEST].rotated(rot[CHEST].y, -0.12))
	_fk(ARM_L, rot[CLAV_L])
	_fk(ARM_R, rot[CLAV_R])
	_fk(THIGH_L, rot[HIPS])
	_fk(THIGH_R, rot[HIPS])

	# ---- hands on the grips
	for sd in 2:
		var left := sd == 0
		var sgn := -1.0 if left else 1.0
		var g := inv * bike.grip(left)      # origin at the grip centre, x along the grip outwards
		var hand := HAND_L if left else HAND_R
		var rel := bike.hand_release(left)  # 1 while the bars spin
		var free := maxf(nohand, 0.0)
		# the palm sits on top of the grip, knuckles forward
		var out := g.basis.x
		var fwd_h := (Vector3(0, -0.42, -1.0) - out * Vector3(0, -0.42, -1.0).dot(out)).normalized()
		var hr := _hand_basis(left, out, fwd_h)
		var wrist := g.origin - hr * (_grip_local(left))
		if rel > 0.0:
			wrist = wrist.lerp(pos[CHEST] + rot[CHEST] * Vector3(sgn * 0.20, 0.06, -0.36), rel)
		if free > 0.0:
			var t := pos[CHEST] + rot[CHEST] * Vector3(sgn * 0.52, 0.42, 0.06)
			wrist = wrist.lerp(t, smoothstep(0.0, 1.0, free))
		var pole := (Vector3(sgn * 0.95, -0.28, 0.30)).normalized()
		pole = rot[CHEST] * pole
		_limb(ARM_L if left else ARM_R, FORE_L if left else FORE_R, hand, wrist, pole, Vector3(0, -0.15, 1.0).normalized())
		rot[hand] = hr.slerp(rot[FORE_L if left else FORE_R], maxf(rel, free) * 0.8)

	# ---- feet on the pedals
	for sd in 2:
		var left := sd == 0
		var sgn := -1.0 if left else 1.0
		var p := inv * bike.pedal(left)
		var foot := FOOT_L if left else FOOT_R
		var toe := TOE_L if left else TOE_R
		var tilt := -0.10 + (sin(b.crank + (PI if left else 0.0)) * 0.16 if pedalling else 0.0) + (0.18 * b.tuck if air else 0.0)
		var fb := Basis.from_euler(Vector3(tilt, -sgn * 0.10, 0.0))
		# the ball of the foot sits on the pedal axle
		var ball := rest[toe] - rest[foot]
		ball.y = -rest[foot].y + 0.0
		var ankle := p.origin + Vector3(0, 0.012, 0) - fb * (ball + Vector3(0, 0.0, 0.015))
		var whip := bike.foot_release()
		if whip > 0.0:
			ankle = ankle.lerp(Vector3(sgn * 0.17, 0.60, 0.24), whip)
		if nofoot > 0.0:
			ankle = ankle.lerp(Vector3(sgn * 0.52, 0.56, 0.10), smoothstep(0, 1, nofoot))
			fb = fb.slerp(Basis.from_euler(Vector3(-0.5, -sgn * 0.5, sgn * 0.3)), nofoot)
		if sup > 0.0:
			ankle = ankle.lerp(pos[HIPS] + Vector3(sgn * 0.12, -0.02, 0.84), smoothstep(0, 1, sup))
			fb = fb.slerp(Basis.from_euler(Vector3(-1.35, 0, 0)), sup)
		if sit > 0.0 and left:
			var gy := (inv * (body_xf * Vector3(-0.25, 0.0, 0.0)))
			ankle = ankle.lerp(Vector3(-0.24, gy.y + rest[foot].y, 0.02), sit)
			fb = fb.slerp(Basis.from_euler(Vector3(0, 0.25, 0)), sit)
		var kp := Vector3(sgn * (0.30 + 0.25 * cr), 0.05, -1.0).normalized()
		_limb(THIGH_L if left else THIGH_R, SHIN_L if left else SHIN_R, foot, ankle, kp, Vector3(0, 0, -1))
		rot[foot] = fb
		_fk(toe, fb)
	_push()

func _grip_local(left: bool) -> Vector3:
	# centre of the closed hand, relative to the wrist, in the rest pose
	return (rest[HAND_L if left else HAND_R] - rest[FORE_L if left else FORE_R]).normalized() * 0.082 + _palm(left) * 0.030

func _palm(left: bool) -> Vector3:
	var d := (rest[HAND_L if left else HAND_R] - rest[FORE_L if left else FORE_R]).normalized()
	var out := Vector3(0, 0, -1)      # thumbs point forward in the rest pose
	var p := d.cross(out) * (1.0 if left else -1.0)
	return p.normalized()

func _hand_basis(left: bool, out: Vector3, fwd: Vector3) -> Basis:
	# rest frame: finger direction, thumb direction. Wanted: fingers forward over the bar, thumb inwards.
	var d := (rest[HAND_L if left else HAND_R] - rest[FORE_L if left else FORE_R]).normalized()
	var th := Vector3(0, 0, -1)
	th = (th - d * th.dot(d)).normalized()
	var a := Basis(d, th, d.cross(th))
	var ti := -out
	ti = (ti - fwd * ti.dot(fwd)).normalized()
	var b := Basis(fwd, ti, fwd.cross(ti))
	return b * a.inverse()

# ---------------------------------------------------------------- ragdoll

const PARTS := [
	# bone, end bone, radius, mass, parent part, joint limits (swing, twist)
	[HIPS, SPINE, 0.13, 12.0, -1, 0.0, 0.0], [CHEST, NECK, 0.14, 18.0, 0, 0.55, 0.4], [HEAD, -1, 0.115, 5.0, 1, 0.7, 0.6],
	[ARM_L, FORE_L, 0.05, 2.4, 1, 1.35, 0.8], [FORE_L, HAND_L, 0.042, 2.0, 3, 0.0, 0.0], [ARM_R, FORE_R, 0.05, 2.4, 1, 1.35, 0.8], [FORE_R, HAND_R, 0.042, 2.0, 5, 0.0, 0.0],
	[THIGH_L, SHIN_L, 0.075, 8.0, 0, 1.0, 0.4], [SHIN_L, FOOT_L, 0.055, 4.5, 7, 0.0, 0.0], [THIGH_R, SHIN_R, 0.075, 8.0, 0, 1.0, 0.4], [SHIN_R, FOOT_R, 0.055, 4.5, 9, 0.0, 0.0]]
var bodies: Array[RigidBody3D] = []
var body_off: Array[Transform3D] = []
var ragging := false
var _rag_time := 0.0
var _part_of := {}

func ragdoll_start(parent: Node3D, v: Vector3, w: Vector3, centre: Vector3) -> void:
	ragging = true
	_rag_time = 0.0
	var g := global_transform
	for k in PARTS.size():
		var p: Array = PARTS[k]
		var a := pos[p[0]]
		var e := pos[p[1]] if p[1] >= 0 else a + rot[p[0]] * Vector3(0, 0.17, 0)
		if p[0] == CHEST: a = pos[SPINE].lerp(pos[CHEST], 0.7)
		var rb := RigidBody3D.new()
		rb.mass = p[3]
		rb.collision_layer = 16
		rb.collision_mask = 1 | 2 | 4 | 16
		rb.angular_damp = 1.6
		rb.linear_damp = 0.05
		rb.continuous_cd = true
		var pm := PhysicsMaterial.new()
		pm.friction = 0.72
		pm.bounce = 0.05
		rb.physics_material_override = pm
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = p[2]
		cap.height = maxf(a.distance_to(e) + p[2] * (0.6 if k > 2 else 1.0), p[2] * 2.05)
		cs.shape = cap
		if k <= 1:   # hips and chest are wide
			var bx := BoxShape3D.new()
			bx.size = Vector3(0.32 if k == 0 else 0.36, cap.height * 0.8, 0.2)
			cs.shape = bx
		rb.add_child(cs)
		var y := (e - a).normalized()
		var x := (rot[p[0]] * Vector3.RIGHT)
		x = (x - y * x.dot(y)).normalized()
		var bas := Basis(x, y, x.cross(y))
		parent.add_child(rb)
		rb.global_transform = g * Transform3D(bas, (a + e) * 0.5)
		rb.linear_velocity = v + w.cross(rb.global_position - centre)
		rb.angular_velocity = w
		bodies.append(rb)
		body_off.append(Transform3D(bas, (a + e) * 0.5).affine_inverse() * Transform3D(rot[p[0]], pos[p[0]]))
		_part_of[p[0]] = k
	for k in range(1, PARTS.size()):
		var p: Array = PARTS[k]
		var at := g * pos[p[0]]
		if p[0] == CHEST: at = g * pos[SPINE].lerp(pos[CHEST], 0.7)
		var j: Joint3D
		if p[5] == 0.0:
			# elbows and knees only bend one way
			var h := HingeJoint3D.new()
			h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
			var upd := (pos[p[0]] - pos[PARTS[p[4]][0]]).normalized()
			var lod := (pos[p[1]] - pos[p[0]]).normalized()
			var ax := (g.basis * rot[PARTS[p[4]][0]] * Vector3.RIGHT).normalized()
			var cross_ := upd.cross(lod)
			if cross_.length() > 0.12:
				ax = (g.basis * cross_).normalized()
			var ang := upd.angle_to(lod)
			h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, ang - 2.35)
			h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, ang - 0.03)
			parent.add_child(h)
			var z := ax
			var x2 := Vector3.UP.cross(z)
			if x2.length() < 0.1: x2 = Vector3.RIGHT.cross(z)
			x2 = x2.normalized()
			h.global_transform = Transform3D(Basis(x2, z.cross(x2), z), at)
			j = h
		else:
			var c := ConeTwistJoint3D.new()
			c.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, p[5])
			c.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, p[6])
			parent.add_child(c)
			var d := (g.basis * ((pos[p[1]] if p[1] >= 0 else pos[p[0]] + rot[p[0]] * Vector3(0, 0.17, 0)) - pos[p[0]])).normalized()
			var q := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
			c.global_transform = Transform3D(Basis(d, q, d.cross(q)), at)
			j = c
		j.node_a = j.get_path_to(bodies[p[4]])
		j.node_b = j.get_path_to(bodies[k])
		j.exclude_nodes_from_collision = true
		bodies[k].set_meta("joint", j)
	# Parts that already touch must not push each other apart: that would throw the body into the air.
	for a in PARTS.size():
		for b in range(a + 1, PARTS.size()):
			if _near(a, b) or _gap(a, b) < 0.03:
				bodies[a].add_collision_exception_with(bodies[b])

func _near(a: int, b: int) -> bool:
	var pa: int = PARTS[a][4]
	var pb: int = PARTS[b][4]
	return pa == b or pb == a or (pa == pb and pa >= 0) or (pa >= 0 and PARTS[pa][4] == b) or (pb >= 0 and PARTS[pb][4] == a)

func _gap(a: int, b: int) -> float:
	var pa := _segment(a)
	var pb := _segment(b)
	var q := Geometry3D.get_closest_points_between_segments(pa[0], pa[1], pb[0], pb[1])
	return q[0].distance_to(q[1]) - maxf(PARTS[a][2], 0.17 if a <= 1 else 0.0) - maxf(PARTS[b][2], 0.17 if b <= 1 else 0.0)

func _segment(k: int) -> Array:
	var p: Array = PARTS[k]
	return [pos[p[0]], pos[p[1]] if p[1] >= 0 else pos[p[0]] + rot[p[0]] * Vector3(0, 0.17, 0)]

func ragdoll_step(dt: float) -> void:
	_rag_time += dt
	# an active reaction: arms reach towards the fall, the body curls, then relaxes
	var act := clampf(1.0 - _rag_time / 0.9, 0.0, 1.0)
	if act > 0.0:
		var v := bodies[1].linear_velocity
		for k in [4, 6]:
			bodies[k].apply_central_force((v.normalized() * 60.0 + Vector3.DOWN * 25.0) * act)
			bodies[1].apply_central_force(-(v.normalized() * 60.0 + Vector3.DOWN * 25.0) * act)
		var side := bodies[0].global_basis.x
		for k in [7, 9]:
			bodies[k].apply_torque(side * 22.0 * act)
		bodies[0].apply_torque(-side * 30.0 * act)
	for b in bodies:
		b.angular_velocity = b.angular_velocity.limit_length(18.0)
	var inv := global_transform.affine_inverse()
	for k in PARTS.size():
		var t := inv * bodies[k].global_transform * body_off[k]
		var b: int = PARTS[k][0]
		rot[b] = t.basis.orthonormalized()
		pos[b] = t.origin
	rot[SPINE] = rot[HIPS].slerp(rot[CHEST], 0.5)
	pos[SPINE] = pos[HIPS] + rot[HIPS] * (rest[SPINE] - rest[HIPS])
	pos[CHEST] = pos[SPINE] + rot[SPINE] * (rest[CHEST] - rest[SPINE])
	_fk(NECK, rot[CHEST].slerp(rot[HEAD], 0.5))
	pos[HEAD] = pos[NECK] + rot[NECK] * (rest[HEAD] - rest[NECK])
	for sd in 2:
		var o := 0 if sd == 0 else 4
		_fk(CLAV_L + o, rot[CHEST])
		pos[ARM_L + o] = pos[CLAV_L + o] + rot[CLAV_L + o] * (rest[ARM_L + o] - rest[CLAV_L + o])
		pos[FORE_L + o] = pos[ARM_L + o] + rot[ARM_L + o] * (rest[FORE_L + o] - rest[ARM_L + o])
		_fk(HAND_L + o, rot[FORE_L + o])
		pos[THIGH_L + o] = pos[HIPS] + rot[HIPS] * (rest[THIGH_L + o] - rest[HIPS])
		pos[SHIN_L + o] = pos[THIGH_L + o] + rot[THIGH_L + o] * (rest[SHIN_L + o] - rest[THIGH_L + o])
		_fk(FOOT_L + o, rot[SHIN_L + o])
		_fk(TOE_L + o, rot[FOOT_L + o])
	_push()

func ragdoll_stop() -> void:
	for b in bodies:
		if b.has_meta("joint"): b.get_meta("joint").queue_free()
		b.queue_free()
	bodies.clear()
	body_off.clear()
	_part_of.clear()
	ragging = false

## Stores and restores a pose for the replay.
func snapshot() -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(BONES.size() * 7)
	for i in BONES.size():
		var q := rot[i].get_rotation_quaternion()
		var o := i * 7
		a[o] = pos[i].x; a[o + 1] = pos[i].y; a[o + 2] = pos[i].z
		a[o + 3] = q.x; a[o + 4] = q.y; a[o + 5] = q.z; a[o + 6] = q.w
	return a

func restore(a: PackedFloat32Array) -> void:
	for i in BONES.size():
		var o := i * 7
		pos[i] = Vector3(a[o], a[o + 1], a[o + 2])
		rot[i] = Basis(Quaternion(a[o + 3], a[o + 4], a[o + 5], a[o + 6]).normalized())
	_push()
