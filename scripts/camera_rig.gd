class_name CameraRig
extends Camera3D
## Follows a rider. Every view keeps the rider readable and never passes through a wall.
const MODES := ["Chase", "Close", "Low", "Helmet", "Filmer", "Trick"]
var mode := 0
var unit: RiderUnit
var yaw := 0.0
var pitch := 0.0
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _dist := 3.6
var _fov := 64.0
var _shake := 0.0
var _look_in := Vector2.ZERO
var _ready_ := false
var orbit := 0.0
var free := false
var free_v := Vector2.ZERO
var _head := Basis()
var replay_shot := -1
var _shot_pos := Vector3.ZERO

func _init() -> void:
	near = 0.06
	far = 1100.0

func snap() -> void:
	_ready_ = false

func shake(k: float) -> void:
	_shake = maxf(_shake, k)

func label() -> String:
	return MODES[mode]

func follow(dt: float, look: Vector2) -> void:
	var b := unit.bmx
	var crash := unit.crash_time > 0.0
	var centre := unit.rig.global_transform * unit.rig.pos[RiderRig.HIPS] if crash else b.global_position + Vector3.UP * 0.75
	if crash and unit.rig.bodies.size():
		centre = unit.rig.bodies[0].global_position + Vector3.UP * 0.2
	var v := b.linear_velocity if not crash else (unit.rig.bodies[0].linear_velocity if unit.rig.bodies.size() else Vector3.ZERO)
	var fl := Vector3(v.x, 0, v.z)
	var want := yaw
	if fl.length() > 1.4 and not crash:
		want = atan2(-fl.x, -fl.z)
	elif not crash and fl.length() < 0.6:
		var f := -b.global_basis.z
		want = atan2(-f.x, -f.z)
	var rate := clampf(fl.length() * 0.55, 1.2, 4.6)
	if b.mode == Bmx.Mode.AIR:
		rate *= 0.45
	if not _ready_:
		yaw = want
	yaw = lerp_angle(yaw, want, 1.0 - exp(-rate * dt))
	_look_in = _look_in.lerp(look, 1.0 - exp(-9.0 * dt))
	orbit = lerp_angle(orbit, _look_in.x * 1.9, 1.0 - exp(-6.0 * dt))
	var sp := clampf(v.length() / 14.0, 0.0, 1.0)
	var air := b.mode == Bmx.Mode.AIR
	var d := 3.35 + sp * 0.9
	var h := 1.35
	var lk := 0.42
	var fov_ := 62.0 + sp * 13.0
	match mode:
		1: d = 2.35 + sp * 0.45; h = 0.95; lk = 0.40; fov_ = 58.0 + sp * 12.0
		2: d = 2.7 + sp * 0.5; h = 0.22; lk = 0.55; fov_ = 72.0 + sp * 10.0
		4: d = 1.75 + sp * 0.35; h = 0.18; lk = 0.42; fov_ = 104.0
		5: d = 4.2; h = 0.9; lk = 0.4; fov_ = 50.0
	near = 0.34 if mode == 3 and not crash else 0.06      # cuts the collar out of the helmet view
	if mode == 3 and not crash:
		_helmet(dt, sp)
		return
	unit.rig.visible = true
	_hide_head(false)
	var yy := yaw + orbit
	if mode == 5:
		yy += 0.9 if not air else 1.35
	elif mode == 4:
		yy += 0.45
	if air:
		d += clampf(b.air_time, 0.0, 0.6) * 0.8
	var ground := centre.y - 0.75
	var back := Vector3(sin(yy), 0, cos(yy))
	var goal := centre + back * d + Vector3.UP * (h - _look_in.y * 0.9)
	var target := centre + Vector3.UP * (lk - 0.25) - back * 0.6
	if not _ready_:
		_pos = goal
		_look = target
		_ready_ = true
	var k := 1.0 - exp(-(11.0 if mode != 5 else 6.0) * dt)
	# follow in the plane quickly, follow height softly, so hops are visible as height
	_pos.x = lerpf(_pos.x, goal.x, k)
	_pos.z = lerpf(_pos.z, goal.z, k)
	_pos.y = lerpf(_pos.y, goal.y, 1.0 - exp(-(4.2 if air else 7.0) * dt))
	_look.x = lerpf(_look.x, target.x, 1.0 - exp(-20.0 * dt))
	_look.z = lerpf(_look.z, target.z, 1.0 - exp(-20.0 * dt))
	_look.y = lerpf(_look.y, target.y, 1.0 - exp(-9.0 * dt))
	var q := PhysicsRayQueryParameters3D.create(centre + Vector3.UP * 0.25, _pos, 1 | 4)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var p := _pos
	if hit:
		p = hit.position + (centre - hit.position).normalized() * 0.22 + hit.normal * 0.06
	p.y = maxf(p.y, ground - 6.0)
	_shake = move_toward(_shake, 0.0, dt * 1.6)
	var t := Time.get_ticks_msec() * 0.001
	p += Vector3(sin(t * 61.0), sin(t * 53.0 + 1.0), 0) * _shake * 0.045
	global_position = p
	if p.distance_to(_look) > 0.05:
		look_at(_look)
	rotate_object_local(Vector3.BACK, -clampf(b.lean_angle, -0.5, 0.5) * 0.10)
	_fov = lerpf(_fov, fov_, 1.0 - exp(-4.0 * dt))
	fov = _fov

func _hide_head(on: bool) -> void:
	for k: String in ["head", "helmet", "cap", "beanie", "hair", "hair_under", "skin"]:
		if unit.rig.meshes.has(k):
			(unit.rig.meshes[k] as MeshInstance3D).transparency = 0.0
			(unit.rig.meshes[k] as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if on else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

func _helmet(dt: float, sp: float) -> void:
	_hide_head(true)
	var r := unit.rig
	var h := r.global_transform * (r.pos[RiderRig.HEAD] + r.rot[RiderRig.HEAD] * Vector3(0, 0.15, -0.17))
	var want := r.global_basis * r.rot[RiderRig.HEAD] * Basis.from_euler(Vector3(-0.06 + _look_in.y * 0.6, -_look_in.x * 1.2, 0))
	if not _ready_:
		_head = want
		_ready_ = true
	_head = _head.orthonormalized().slerp(want.orthonormalized(), 1.0 - exp(-14.0 * dt))
	global_transform = Transform3D(_head, h)
	_fov = lerpf(_fov, 84.0 + sp * 8.0, 1.0 - exp(-4.0 * dt))
	fov = _fov

## Cuts between fixed and moving shots while a replay runs.
func film(t: float, total: float, centre: Vector3, v: Vector3) -> void:
	var shot := int(t / maxf(total / 4.0, 1.6))
	near = 0.06
	if shot != replay_shot or _shot_pos.distance_to(centre) > 11.0:
		replay_shot = shot
		var s := v.normalized() if v.length() > 0.5 else Vector3.FORWARD
		var side := s.cross(Vector3.UP).normalized() * (1.0 if shot % 2 == 0 else -1.0)
		_shot_pos = centre + v * 0.7 + side * [2.6, 4.2, 1.9, 5.5][shot % 4] + Vector3.UP * [-0.35, 0.8, -0.45, 2.2][shot % 4]
		var q := PhysicsRayQueryParameters3D.create(centre + Vector3.UP * 0.4, _shot_pos, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if hit:
			_shot_pos = hit.position + (centre - hit.position).normalized() * 0.4
		_look = centre
	_look = _look.lerp(centre, 0.25)
	global_position = _shot_pos
	if _shot_pos.distance_to(_look) > 0.1:
		look_at(_look)
	fov = [62.0, 40.0, 82.0, 34.0][shot % 4]
	_ready_ = false

func fly(dt: float, move: Vector2, look: Vector2, up: float, fast: bool) -> void:
	var r := rotation
	r.y -= look.x * dt * 2.0
	r.x = clampf(r.x + look.y * dt * 1.6, -1.45, 1.45)
	r.z = 0
	rotation = r
	var d := (global_basis * Vector3(move.x, 0, -move.y)) + Vector3.UP * up
	global_position += d * dt * (14.0 if fast else 4.0)
