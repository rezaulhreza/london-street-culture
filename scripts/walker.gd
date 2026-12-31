class_name Walker
extends CharacterBody3D
## The rider on foot. The bicycle stays where it was left until the rider picks it up.
var unit: RiderUnit
var phase := 0.0
var yaw := 0.0
var _mix := [1.0, 0.0, 0.0]      # idle, walk, jog

func _init() -> void:
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	floor_snap_length = 0.35
	floor_max_angle = 0.9
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.24
	c.shape.height = 1.55
	c.position.y = 0.9
	add_child(c)

func begin(u: RiderUnit) -> void:
	unit = u
	var b := u.bmx.global_transform
	var side := -b.basis.x
	global_position = b.origin + Vector3(side.x, 0, side.z).normalized() * 0.62 + Vector3.UP * 0.05
	var f := -b.basis.z
	yaw = atan2(-f.x, -f.z)
	velocity = Vector3.ZERO

func tick(dt: float, move: Vector2, run: bool, cam_yaw: float) -> void:
	var d := Vector3(move.x, 0, -move.y).rotated(Vector3.UP, cam_yaw)
	var top := 4.3 if run else 1.55
	var goal := d.limit_length(1.0) * top
	velocity.x = move_toward(velocity.x, goal.x, dt * 9.0)
	velocity.z = move_toward(velocity.z, goal.z, dt * 9.0)
	velocity.y = velocity.y - 9.81 * dt if not is_on_floor() else -0.5
	var before := global_position
	move_and_slide()
	if is_on_wall() and d.length() > 0.2 and is_on_floor():     # climb a kerb or a stair
		var up := global_transform.translated(Vector3.UP * 0.24)
		if not test_move(up, d.normalized() * 0.12):
			global_position += Vector3.UP * 0.2 + d.normalized() * 0.06
	var v := Vector2(global_position.x - before.x, global_position.z - before.z).length() / dt
	if v > 0.25:
		yaw = lerp_angle(yaw, atan2(-velocity.x, -velocity.z), 1.0 - exp(-10.0 * dt))
	var j := clampf((v - 1.9) / 1.0, 0.0, 1.0)
	var w := clampf(v / 0.8, 0.0, 1.0)
	var want := [1.0 - w, w * (1.0 - j), w * j]
	for i in 3:
		_mix[i] = lerpf(_mix[i], want[i], 1.0 - exp(-9.0 * dt))
	phase = fposmod(phase + v * dt / lerpf(1.42, 2.3, j), 1.0)
	var r := unit.rig
	r.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
	_pose(r)

func _pose(r: RiderRig) -> void:
	PersonAnim.pose(r, "idle", fposmod(Time.get_ticks_msec() * 0.00016, 1.0))
	if _mix[0] < 0.98:
		var a := r.snapshot()
		var walk: float = _mix[1] + _mix[2]
		PersonAnim.pose(r, "walk", phase)
		if _mix[2] > 0.02:
			var b := r.snapshot()
			PersonAnim.pose(r, "jog", phase)
			_blend(r, b, 1.0 - _mix[2] / walk)
		_blend(r, a, _mix[0])
	r._push()

static func _blend(r: RiderRig, other: PackedFloat32Array, k: float) -> void:
	for i in RiderRig.BONES.size():
		var o := i * 7
		r.pos[i] = r.pos[i].lerp(Vector3(other[o], other[o + 1], other[o + 2]), k)
		r.rot[i] = Basis(r.rot[i].get_rotation_quaternion().slerp(Quaternion(other[o + 3], other[o + 4], other[o + 5], other[o + 6]).normalized(), k))
