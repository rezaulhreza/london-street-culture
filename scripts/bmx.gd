class_name Bmx
extends RigidBody3D
## Custom BMX physics. The body origin is on the ground between the wheels, -Z is forward.
## Wheels are thin cylinder casts. Their spring travel represents the rider's arms and legs,
## because a BMX has no suspension. All forces are integrated here, about the centre of mass.

signal popped(power: float)
signal took_off
signal landed(info: Dictionary)
signal grind_started(kind: String)
signal grind_ended
signal bailed(reason: String, vel: Vector3, spin_vel: Vector3)
signal impact(strength: float, surface: String)

enum Mode { GROUND, AIR, GRIND, BAIL, OFF }

const R := 0.254
const WHEEL_Z := [-0.50, 0.46]
const BASE := 0.96
const COM := Vector3(0, 0.86, 0.0)
const MASS := 82.0
const INERTIA := Vector3(12.0, 5.5, 10.0)
const LIFT := 0.26          # how far the wheel can move up into the rider's legs
const G := 9.81
const PEG_X := 0.10

# Riding assistance, 0 = raw, 1 = forgiving. Set from the pause menu.
var assist := {"balance": 0.7, "landing": 0.65, "grind": 0.6, "steer": 0.7}
# Workshop geometry. These change handling.
var setup := {"gear": 1.0, "tyre_grip": 1.0, "pop": 1.0, "brake": 1.0, "peg_mu": 1.0, "stability": 1.0}

var input := RideInput.new()
var mode := Mode.AIR
var world: Node            # provides rails and surface data
var wet := 0.0

# wheel state: 0 front, 1 rear
var w_on := [false, false]
var w_comp := [0.0, 0.0]
var w_comp_v := [0.0, 0.0]
var w_load := [0.0, 0.0]
var w_normal := [Vector3.UP, Vector3.UP]
var w_point := [Vector3.ZERO, Vector3.ZERO]
var w_spin := [0.0, 0.0]     # rad/s
var w_angle := [0.0, 0.0]
var w_slip := [0.0, 0.0]
var w_locked := [false, false]
var surface := "asphalt"

var steer_angle := 0.0
var lean_angle := 0.0
var bar_angle := 0.0         # trick rotation of the bars, radians, total
var bar_vel := 0.0
var whip_angle := 0.0
var whip_vel := 0.0
var crank := 0.0
var crank_vel := 0.0
var crouch := 0.0           # crouch 0..1
var charge := 0.0
var tuck := 0.0
var pose := {"table": 0.0, "superman": 0.0, "nohand": 0.0, "nofoot": 0.0, "wallride": 0.0}
var pose_target := {"table": 0.0, "superman": 0.0, "nohand": 0.0, "nofoot": 0.0}
var table_side := 1.0

var speed := 0.0
var fwd_speed := 0.0
var fakie := false
var manual := 0              # 1 manual, -1 nose manual
var manual_pitch := 0.0
var manual_time := 0.0
var air_time := 0.0
var ground_time := 0.0
var air_height := 0.0
var spin_total := 0.0
var flip_total := 0.0
var sliding := false
var pivoting := false
var wallriding := false
var wall_time := 0.0
var takeoff_pos := Vector3.ZERO
var launch_speed := 0.0

var grind := {}              # seg, s, v, side, kind, balance...
var grind_cool := 0.0
var _down_t := 0.0
var last_rail := -1

var predicted := {}          # pos, normal, time
var com_world := Vector3.ZERO

var _vel_expected := Vector3.ZERO
var _have_expected := false
var _prev_trick := Vector2.ZERO
var _flick_ready := 0.0
var _slide_recover := 0.0
var _vert_n := Vector3.ZERO
var _tick := 0
var _noise_t := 0.0
var _bar_armed := true
var _coyote := 0.0
var _low_air := 0.0
var _teleport: Variant = null
var _wheel_shape := CylinderShape3D.new()
var _q := PhysicsShapeQueryParameters3D.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _frame_shape: CollisionShape3D
var _torso_shape: CollisionShape3D
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	mass = MASS
	custom_integrator = true
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = COM
	inertia = INERTIA
	can_sleep = false
	continuous_cd = true
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	contact_monitor = true
	max_contacts_reported = 4
	var pm := PhysicsMaterial.new()
	pm.friction = 0.15
	pm.bounce = 0.05
	physics_material_override = pm
	_frame_shape = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.09
	c.height = 1.3
	_frame_shape.shape = c
	_frame_shape.rotation.x = PI / 2
	_frame_shape.position = Vector3(0, 0.46, -0.02)
	add_child(_frame_shape)
	_torso_shape = CollisionShape3D.new()
	var t := CapsuleShape3D.new()
	t.radius = 0.2
	t.height = 0.85
	_torso_shape.shape = t
	_torso_shape.position = Vector3(0, 1.12, 0.05)
	add_child(_torso_shape)
	_wheel_shape.radius = R
	_wheel_shape.height = 0.05
	_wheel_shape.margin = 0.01
	_q.shape = _wheel_shape
	_q.collision_mask = 1 | 2 | 4
	_ray.collision_mask = 1

func _ready() -> void:
	_q.exclude = [get_rid()]
	_ray.exclude = [get_rid()]
	_rng.seed = hash(name)

# ---------------------------------------------------------------- public

func teleport(xf: Transform3D, v := Vector3.ZERO) -> void:
	_teleport = [xf.orthonormalized(), v]
	mode = Mode.AIR
	bar_angle = 0.0; bar_vel = 0.0; whip_angle = 0.0; whip_vel = 0.0
	crouch = 0.0; charge = 0.0; manual = 0; manual_time = 0.0; air_time = 0.0
	grind = {}; wallriding = false; sliding = false; pivoting = false; _down_t = 0.0
	spin_total = 0.0; flip_total = 0.0; _vert_n = Vector3.ZERO; launch_speed = 0.0
	takeoff_pos = xf.origin
	for k: String in pose: pose[k] = 0.0
	for k: String in pose_target: pose_target[k] = 0.0
	_have_expected = false
	_frame_shape.disabled = false
	_torso_shape.disabled = false
	freeze = false

func set_off(on: bool) -> void:
	mode = Mode.OFF if on else Mode.AIR
	freeze = on
	_frame_shape.disabled = on
	_torso_shape.disabled = on

func is_grounded() -> bool:
	return mode == Mode.GROUND

## Visual bike transform: the wheels touch the ground, the legs take the travel.
func bike_transform() -> Transform3D:
	var xf := global_transform
	var f := xf * Vector3(0, w_comp[0], WHEEL_Z[0])
	var r := xf * Vector3(0, w_comp[1], WHEEL_Z[1])
	var z := (r - f).normalized()
	var x := xf.basis.x
	var y := z.cross(x).normalized()
	var o := (f + r) * 0.5 + z * -((WHEEL_Z[0] + WHEEL_Z[1]) * 0.5)
	return Transform3D(Basis(x, y, z).orthonormalized(), o)

# ---------------------------------------------------------------- integration

func _integrate_forces(st: PhysicsDirectBodyState3D) -> void:
	if mode == Mode.BAIL or mode == Mode.OFF:
		return
	var dt := st.step
	if _teleport != null:
		st.transform = _teleport[0]
		st.linear_velocity = _teleport[1]
		st.angular_velocity = Vector3.ZERO
		_teleport = null
		w_comp = [0.0, 0.0]
		return
	_tick += 1
	_noise_t += dt
	var xf := st.transform
	var b := xf.basis
	var v := st.linear_velocity
	var w := st.angular_velocity
	com_world = xf * COM

	# A solver velocity change that we did not cause is a collision of the frame or the body.
	if _have_expected and st.get_contact_count() > 0:
		var dv := (v - _vel_expected).length()
		if dv > 1.2:
			impact.emit(dv, "body")
		var limit: float = 3.6 + 1.6 * assist.landing
		if dv > limit and mode != Mode.GRIND:
			_bail("Collision", _vel_expected, w)
			return
	if v.length() > 45.0:
		v = v.limit_length(45.0)

	_gestures(dt)
	_pop_lock = maxf(_pop_lock - dt, 0.0)
	if _pop_now:
		_pop_now = false
		v = _pop_v
		w = _pop_w
	var up := b.y
	var fwd := -b.z
	var acc := Vector3(0, -G, 0)
	var tau := Vector3.ZERO

	if mode == Mode.GRIND:
		_grind_step(st, dt)
		return

	# ---- lying on its side or upside down: nobody can ride that away
	_down_t = _down_t + dt if up.y < 0.42 and not wallriding and st.get_contact_count() > 0 else maxf(_down_t - dt * 2.0, 0.0)
	if _down_t > 0.22:
		_down_t = 0.0
		_bail("Fell over", v, w)
		return

	# ---- wheels
	var space := st.get_space_state()
	var was_ground := mode == Mode.GROUND
	var n_sum := Vector3.ZERO
	var hits := 0
	for i in 2:
		var on := _pop_lock <= 0.0 and _cast_wheel(space, xf, i, dt)
		if on:
			n_sum += w_normal[i]
			hits += 1
	var vn_impact := 0.0
	if hits > 0:
		n_sum = n_sum.normalized()
		vn_impact = -v.dot(n_sum)
	var grounded := hits > 0
	if grounded and not was_ground:
		if air_time > 0.12 and not _check_landing(n_sum, v, w, vn_impact, b):
			return
		mode = Mode.GROUND
		ground_time = 0.0
		wallriding = absf(n_sum.y) < 0.35
		if not wallriding:
			wall_time = 0.0
	elif not grounded and was_ground:
		_coyote += dt
		if _coyote > 0.05:
			_enter_air(v)
	if grounded:
		_coyote = 0.0
	if _pop_lock > 0.0:
		for i in 2: w_comp[i] = move_toward(w_comp[i], 0.0, dt * 1.6)

	speed = v.length()
	fwd_speed = v.dot(fwd)
	if mode == Mode.GROUND:
		ground_time += dt
		air_time = 0.0
		if absf(fwd_speed) > 0.5:
			fakie = fwd_speed < 0.0
		var r := _ground_forces(dt, xf, v, w, n_sum if hits > 0 else Vector3.UP, hits)
		acc += r[0]
		tau += r[1]
	else:
		air_time += dt
		var r := _air_forces(dt, xf, v, w, space)
		acc += r[0]
		tau += r[1]
		if _try_grind(xf, v, w):
			_have_expected = false
			return

	# ---- drag and integrate
	acc -= v * v.length() * (0.30 / MASS)
	v += acc * dt
	var it := b * (b.transposed() * tau / INERTIA)
	w += it * dt
	w = w.limit_length(16.0)
	st.linear_velocity = v
	st.angular_velocity = w
	_vel_expected = v
	_have_expected = true
	_spin_parts(dt)

func _cast_wheel(space: PhysicsDirectSpaceState3D, xf: Transform3D, i: int, dt: float) -> bool:
	var up := xf.basis.y
	var hub := xf * Vector3(0, R, WHEEL_Z[i])
	var wb := xf.basis
	if i == 0:
		wb = wb.rotated(up, -steer_angle)
	# the cylinder axis is Y, so turn it to the wheel axle
	_q.transform = Transform3D(Basis(wb.y, -wb.x, wb.z), hub + up * LIFT)
	var travel := LIFT + 0.05
	_q.motion = -up * travel
	var res := space.cast_motion(_q)
	var prev: float = w_comp[i]
	if res.is_empty() or res[1] >= 1.0:
		w_on[i] = false
		w_comp[i] = move_toward(prev, 0.0, dt * 1.6)
		w_comp_v[i] = 0.0
		w_load[i] = 0.0
		return false
	var d: float = res[1] * travel
	_q.transform.origin = hub + up * (LIFT - d - 0.004)
	var info := space.get_rest_info(_q)
	if info.is_empty():
		w_on[i] = false
		w_load[i] = 0.0
		return false
	var n: Vector3 = info.normal
	# reject side contacts such as a wall that touches the tyre side
	if absf(n.dot(wb.x)) > 0.75:
		w_on[i] = false
		w_load[i] = 0.0
		return false
	w_on[i] = true
	w_normal[i] = n
	w_point[i] = info.point
	w_comp[i] = LIFT - d
	w_comp_v[i] = clampf((w_comp[i] - prev) / dt, -8.0, 14.0)
	var col: Object = instance_from_id(info.collider_id)
	if col and world and i == 1:
		surface = world.surface_at(col, info.point, n) if world.has_method("surface_at") else "asphalt"
	return true

func _mu() -> float:
	var m: float = {"asphalt": 0.95, "paving": 0.85, "concrete": 0.9, "cobble": 0.72, "metal": 0.5, "wood": 0.8, "grass": 0.5, "brick": 0.8, "paint": 0.7}.get(surface, 0.85)
	return m * setup.tyre_grip * (1.0 - 0.38 * wet * (1.0 if surface != "metal" else 1.4))

func _ground_forces(dt: float, xf: Transform3D, v: Vector3, w: Vector3, n: Vector3, hits: int) -> Array:
	var b := xf.basis
	var up := b.y
	var right := b.x
	var fwd := -b.z
	var com := xf * COM
	var acc := Vector3.ZERO
	var tau := Vector3.ZERO
	var mu := _mu()

	# ---- steering: input chooses a path curvature, grip limits it
	var sp := absf(fwd_speed)
	var a_max := mu * G * lerpf(0.95, 0.72, assist.steer)
	var k_max := minf(1.0 / 1.35, a_max / maxf(sp * sp, 0.3))
	var kappa := input.steer * k_max
	if manual != 0:
		kappa *= 0.45
	var target_steer := atan(BASE * kappa) if sp > 0.4 else input.steer * 0.7
	steer_angle = lerpf(steer_angle, target_steer, 1.0 - exp(-dt * (11.0 / setup.stability)))

	# ---- springs
	var c_support := 2.0 * sqrt(9500.0 * MASS * 0.5) * 0.92
	for i in 2:
		if not w_on[i]:
			continue
		var ni: Vector3 = w_normal[i]
		var x: float = w_comp[i]
		var pt: Vector3 = w_point[i]
		var vp := v + w.cross(pt - com)
		var vn := vp.dot(ni)
		var f := 9500.0 * x - c_support * vn
		if x > 0.2:
			f += 60000.0 * (x - 0.2)
		if crouch > 0.0:   # absorb and push with the legs
			f *= 1.0 - 0.12 * crouch
		f = clampf(f, 0.0, 9000.0)
		w_load[i] = f
		acc += ni * (f / MASS)
		tau += (pt - com).cross(ni * f)

	# ---- drive
	var drive := 0.0
	if input.pedal and manual <= 0 and not sliding:
		var pw := (900.0 if input.sprint else 480.0)
		var top: float = (13.0 if input.sprint else 9.6) * setup.gear
		var fade := clampf((top - fwd_speed) / 2.5, 0.0, 1.0)
		drive = minf((330.0 if input.sprint else 235.0) / setup.gear, pw / maxf(fwd_speed, 0.5)) * fade
		drive *= 0.72 + 0.42 * absf(sin(crank))

	# ---- tyres
	var slide_grip := 1.0
	if sliding:
		slide_grip = 0.22
	elif _slide_recover > 0.0:
		_slide_recover -= dt
		slide_grip = lerpf(1.0, 0.25, clampf(_slide_recover / 0.45, 0.0, 1.0))
	for i in 2:
		w_slip[i] = 0.0
		w_locked[i] = false
		if not w_on[i]:
			continue
		var ni: Vector3 = w_normal[i]
		var head := fwd
		if i == 0:
			head = fwd.rotated(up, -steer_angle)
		head = (head - ni * head.dot(ni)).normalized()
		var side := head.cross(ni)
		var pt: Vector3 = w_point[i]
		var r := pt - com
		var vp := v + w.cross(r)
		var v_long := vp.dot(head)
		var v_lat := vp.dot(side)
		var load: float = minf(w_load[i], 2600.0)
		var cap := mu * load
		var brake: float = input.brake_front * 520.0 if i == 0 else input.brake_rear * 420.0
		brake *= setup.brake * (1.0 - 0.35 * wet)
		if i == 0 and assist.balance > 0.05 and input.trick.y < 0.4:
			# do not throw the rider over the bars unless the rider leans forward
			brake = minf(brake, lerpf(520.0, 330.0, assist.balance))
			if w_load[1] < 60.0:
				brake *= 0.45
		var fx := 0.0
		if brake > 1.0:
			if brake > cap * 0.97 and absf(v_long) > 0.6:
				w_locked[i] = true
			fx = -signf(v_long) * minf(brake, absf(v_long) * MASS * 0.5 / dt * 0.5)
		if i == 1:
			fx += drive
		var fy := -v_lat * _eff_mass(r, side, b) / dt * 0.45
		if i == 1:
			cap *= slide_grip
		if w_locked[i]:
			var slip := head * v_long + side * v_lat
			var fk := -slip.normalized() * cap * 0.82
			fx = fk.dot(head)
			fy = fk.dot(side)
			w_slip[i] = slip.length()
			w_spin[i] = move_toward(w_spin[i], 0.0, dt * 200.0)
		else:
			var mag := sqrt(fx * fx + fy * fy)
			if mag > cap and mag > 0.0:
				w_slip[i] = absf(v_lat)
				fx *= cap / mag
				fy *= cap / mag
			w_spin[i] = v_long / R
		fx -= signf(v_long) * minf(load * (0.007 + 0.006 * wet), absf(v_long) * 40.0)
		var ff := head * fx + side * fy
		acc += ff / MASS
		tau += r.cross(ff)
	if manual != 0 and not w_on[0]:
		w_spin[0] *= 1.0 - dt * 0.15

	# ---- lean. The rider moves the hips to hold the balance point.
	var tilt := smoothstep(0.80, 0.45, n.y)
	var vertical := smoothstep(0.55, 0.9, absf(fwd.y))
	var ref := (Vector3.UP.lerp(n, maxf(tilt, vertical))).normalized()
	ref = (ref - fwd * ref.dot(fwd)).normalized()
	var roll := atan2(-up.dot(ref.cross(fwd)) * -1.0, up.dot(ref))
	# positive roll = leaning right
	roll = -up.signed_angle_to(ref, fwd) * -1.0
	roll = ref.signed_angle_to(up, fwd)
	var lean_t := clampf(atan(sp * sp * kappa / G), -0.85, 0.85)
	if sp < 1.5:
		lean_t += input.steer * 0.12
	lean_angle = roll
	var wr := w.dot(fwd)
	var troll := 1500.0 * (lean_t - roll) - 240.0 * wr
	# a sideways slide pushes at the tyres and tips the bike: the rider throws the hips against it
	var push: float = tau.dot(fwd) * 0.9 * assist.balance
	var strong: float = lerpf(520.0, 1050.0, assist.balance)
	tau += fwd * clampf(troll - push, -strong, strong)

	# ---- pitch: manual, nose manual, endo
	var pitch := asin(clampf(fwd.dot(n), -1.0, 1.0)) if hits > 0 else 0.0
	manual_pitch = pitch
	var ty := input.trick.y
	var wp := w.dot(right)
	var want := 0
	if ty < -0.22 and ground_time > 0.05:
		want = 1
	elif ty > 0.3 and _flick_ready <= 0.0 and ground_time > 0.12 and speed > 1.0:
		want = -1
	if want == 0 or wallriding or sliding:
		if manual != 0:
			manual = 0
			manual_time = 0.0
	else:
		if manual != want:
			manual_time = 0.0
		manual = want
		var up_now: bool = (want == 1 and not w_on[0]) or (want == -1 and not w_on[1])
		if up_now:
			manual_time += dt
		var mag := clampf((absf(ty) - 0.2) / 0.8, 0.0, 1.0)
		var wob: float = (sin(_noise_t * 1.7) + 0.6 * sin(_noise_t * 3.1 + 1.0)) * 0.045 * (1.0 - assist.balance * 0.7)
		wob *= 1.0 + minf(manual_time * 0.35, 2.5)
		var target: float = (lerpf(0.16, 0.46, mag) + wob) * float(want)
		if want == -1:
			target *= 0.8
		# gravity torque about the wheel that stays down
		var pv: Vector3 = w_point[1] if want == 1 else w_point[0]
		var lever := (com - pv).dot((fwd - Vector3.UP * fwd.dot(Vector3.UP)).normalized())
		var ff := MASS * G * lever
		var kp: float = 3200.0 * lerpf(0.55, 1.0, assist.balance)
		var pd: float = kp * (target - pitch) - 950.0 * wp
		var brake_trim: float = input.brake_rear * -260.0 if want == 1 else 0.0
		var limit: float = 640.0 if not up_now else 900.0
		tau += right * clampf(ff + pd + brake_trim, -limit, limit)
		if pitch > 1.0 and want == 1 and speed > 1.0:
			_bail("Looped out", v, w)
			return [Vector3.ZERO, Vector3.ZERO]

	# ---- yaw: slides, pivots and self alignment
	var vflat := v - n * v.dot(n)
	var wy := w.dot(n)
	var psi := 0.0
	if vflat.length() > 0.8:
		var hf := (fwd - n * fwd.dot(n)).normalized()
		psi = vflat.normalized().signed_angle_to(hf, n)
	var spin_in := input.spin if crouch < 0.2 else 0.0
	if spin_in != 0.0 and not wallriding and ground_time > 0.1:
		var fast := speed > 3.2
		sliding = fast
		pivoting = not fast
		_slide_recover = 0.45
		if fast:
			var t := -spin_in * 1.25
			tau += n * clampf((t - psi) * 260.0 - wy * 46.0, -240.0, 240.0)
			acc -= vflat.normalized() * mu * G * 0.42 * absf(sin(psi))
		else:
			tau += n * clampf((-spin_in * 4.6 - wy) * 60.0, -260.0, 260.0)
	else:
		if (sliding or _slide_recover > 0.0) and speed > 1.5:
			var tpsi := 0.0 if absf(psi) < PI / 2 else signf(psi) * PI
			tau += n * clampf((tpsi - psi) * 300.0 - wy * 60.0, -300.0, 300.0)
		sliding = false
		pivoting = false
		if speed < 0.6 and absf(input.steer) > 0.2 and input.pedal == false:
			tau += n * (-input.steer * 1.6 - wy) * 16.0

	# ---- wall ride: tyre pressure keeps the bike on the wall for a short time
	if wallriding:
		wall_time += dt * (1.0 if v.y > -0.6 else 3.0)      # sliding down ends it sooner
		pose.wallride = 1.0
		if n.y > 0.4:
			wallriding = false
		elif wall_time < 0.3 + speed * 0.09 and speed > 2.0:
			acc -= n * 7.0
			acc += Vector3.UP * 5.5 * clampf(1.0 - wall_time, 0.0, 1.0)
		else:      # out of speed: push off the wall and turn the wheels back to the ground
			wallriding = false
			_pop_lock = 0.22
			acc += (n * (2.4 - v.dot(n)) + Vector3.UP * maxf(1.6 - v.y, 0.0)) / dt
			var turn := up.cross(Vector3.UP).normalized() * 3.4 - w * 0.8
			tau += b * ((b.transposed() * turn) * INERTIA) / dt
	else:
		pose.wallride = move_toward(pose.wallride, 0.0, dt * 4.0)

	# keep the front down on steep transitions
	if hits == 1 and manual == 0 and not wallriding:
		tau += right * clampf(-pitch * 500.0 - wp * 60.0, -260.0, 260.0)
	return [acc, tau]

func _eff_mass(r: Vector3, d: Vector3, b: Basis) -> float:
	var rl := b.transposed() * r.cross(d)
	return 1.0 / (1.0 / MASS + rl.x * rl.x / INERTIA.x + rl.y * rl.y / INERTIA.y + rl.z * rl.z / INERTIA.z)

# ---------------------------------------------------------------- air

func _enter_air(v: Vector3) -> void:
	mode = Mode.AIR
	manual = 0
	manual_time = 0.0
	air_time = 0.0
	air_height = 0.0
	spin_total = 0.0
	flip_total = 0.0
	bar_angle = wrapf(bar_angle, -PI, PI)
	whip_angle = wrapf(whip_angle, -PI, PI)
	takeoff_pos = global_position
	launch_speed = v.length()
	sliding = false
	predicted = {}
	var n: Vector3 = w_normal[1]
	_vert_n = Vector3.ZERO
	if wallriding:
		wallriding = false
	elif n.y < 0.5 and n.y > -0.2 and v.y > 2.0:
		_vert_n = Vector3(n.x, 0, n.z).normalized()
	took_off.emit()

func _air_forces(dt: float, xf: Transform3D, v: Vector3, w: Vector3, space: PhysicsDirectSpaceState3D) -> Array:
	var b := xf.basis
	var up := b.y
	var acc := Vector3.ZERO
	var tau := Vector3.ZERO
	air_height = maxf(air_height, xf.origin.y - takeoff_pos.y)
	if _tick % 4 == 0:
		_predict(space, xf.origin + up * 0.1, v)

	# yaw about the bike's up axis. The wind-up at the pop gives most of the spin.
	var wy := w.dot(up)
	var spin := input.spin
	var rate := -spin * 6.6 - input.steer * 1.7 * (0.0 if input.both_spin else 1.0)
	if absf(rate) > 0.2:
		if absf(rate) > absf(wy) or signf(rate) != signf(wy):
			tau += up * clampf((rate - wy) * 5.0, -1.0, 1.0) * INERTIA.y * (11.0 if spin != 0.0 else 6.0)
	else:
		tau -= up * wy * INERTIA.y * lerpf(0.6, 3.2, assist.landing)
	spin_total += wy * dt

	# flips: both shoulder buttons, left stick chooses the direction
	var right := b.x
	var wp := w.dot(right)
	var flipping := input.both_spin and absf(input.lean) > 0.35
	flip_total += wp * dt
	if flipping:
		var t := -signf(input.lean) * 7.8
		tau += right * clampf((t - wp) * 4.0, -1.0, 1.0) * INERTIA.x * clampf(launch_speed * 2.6, 9.0, 22.0)
		tau -= b.z * w.dot(b.z) * INERTIA.z * 4.0
	else:
		# the rider moves arms and legs to match the landing
		var des := Vector3.UP
		var strength := assist.landing as float
		if not predicted.is_empty() and predicted.time < 1.4:
			var pn: Vector3 = predicted.normal
			if pn.y > 0.05 or _vert_n != Vector3.ZERO:
				des = Vector3.UP.lerp(pn, smoothstep(1.2, 0.35, predicted.time) if _vert_n == Vector3.ZERO else 1.0).normalized()
		if input.lean != 0.0 and not input.both_spin:
			des = des.rotated(right, -input.lean * 0.5)
		if absf(input.steer) > 0.3 and spin == 0.0:
			des = des.rotated(-b.z, input.steer * 0.18)
		var axis := up.cross(des)
		var ang := up.angle_to(des)
		if axis.length() < 0.001:
			axis = right
		axis = axis.normalized()
		# finish a flip in the direction it already turns
		if absf(wp) > 3.0 and absf(flip_total) > 2.4 and up.y < 0.2:
			axis = right * signf(wp)
		var perp := w - up * wy
		var k := lerpf(9.0, 34.0, strength)
		var a := axis * clampf(ang, 0.0, 1.2) * k - perp * lerpf(3.0, 9.0, strength)
		a = a.limit_length(26.0)
		tau += b * ((b.transposed() * a) * INERTIA)

	# vertical transitions: come back to the ramp, not onto the deck
	if _vert_n != Vector3.ZERO and input.lean < 0.5:
		var vo := v.dot(_vert_n)
		acc += _vert_n * clampf((0.42 - vo) * 5.0, -8.0, 8.0) * lerpf(0.4, 1.0, assist.landing)

	# wall ride approach
	pose.wallride = move_toward(pose.wallride, 0.0, dt * 4.0)
	if absf(input.steer) > 0.45 and speed > 3.0 and air_time > 0.05:
		var dir := right * signf(input.steer)
		dir.y = 0.0
		_ray.collision_mask = 1
		_ray.from = com_world - dir.normalized() * 0.4
		_ray.to = _ray.from + dir.normalized() * 2.1 + v * 0.08
		var h := space.intersect_ray(_ray)
		if not h.is_empty() and absf(h.normal.y) < 0.3:
			var wn: Vector3 = h.normal
			var along := v - wn * v.dot(wn)
			if along.length() > 2.5 and absf(v.normalized().dot(wn)) < 0.75:
				var axis := up.cross(wn)
				tau += b * ((b.transposed() * (axis * 150.0 - (w - up * wy) * 19.0)) * INERTIA)
				acc -= wn * 5.0
				pose.wallride = move_toward(pose.wallride, 1.0, dt * 9.0)
	return [acc, tau]

func _predict(space: PhysicsDirectSpaceState3D, p: Vector3, v: Vector3) -> void:
	var t := 0.0
	var a := p
	var h := 0.05
	predicted = {}
	_ray.collision_mask = 1
	while t < 2.4:
		var nv := v + Vector3(0, -G * h, 0)
		var c := a + (v + nv) * 0.5 * h
		_ray.from = a
		_ray.to = c
		var hit := space.intersect_ray(_ray)
		t += h
		if not hit.is_empty():
			predicted = {"pos": hit.position, "normal": hit.normal, "time": t}
			return
		a = c
		v = nv
		h = minf(h * 1.12, 0.12)

func _check_landing(n: Vector3, v: Vector3, w: Vector3, vn: float, b: Basis) -> bool:
	var up := b.y
	var fwd := -b.z
	var a := assist.landing as float
	var tilt := rad_to_deg(up.angle_to(n))
	var vf := v - n * v.dot(n)
	var hf := fwd - n * fwd.dot(n)
	var mis := 0.0
	if vf.length() > 2.0 and hf.length() > 0.2:
		mis = rad_to_deg(vf.angle_to(hf))
		mis = minf(mis, 180.0 - mis)
	var bars := absf(rad_to_deg(wrapf(bar_angle, -PI, PI)))
	var whip := absf(rad_to_deg(wrapf(whip_angle, -PI, PI)))
	impact.emit(vn, surface)
	var why := ""
	if tilt > 50.0 + 22.0 * a:
		why = "Bad angle"
	elif mis > 42.0 + 26.0 * a and absf(n.y) > 0.4:
		why = "Landed sideways"
	elif bars > 40.0 + 25.0 * a:
		why = "Bars not caught"
	elif whip > 30.0 + 25.0 * a:
		why = "Whip not caught"
	elif pose.nohand > 0.75:
		why = "No hands"
	elif pose.nofoot > 0.8 or pose.superman > 0.6:
		why = "No feet"
	elif vn > 11.0 + 2.5 * a:
		why = "Too high"
	if why != "":
		_bail(why, v, w)
		return false
	var q := 1.0 - clampf(tilt / 60.0, 0, 1) * 0.4 - clampf(mis / 60.0, 0, 1) * 0.4 - clampf((vn - 5.0) / 8.0, 0, 1) * 0.3
	bar_angle = wrapf(bar_angle, -PI, PI)
	whip_angle = wrapf(whip_angle, -PI, PI)
	for k: String in pose_target: pose_target[k] = 0.0
	landed.emit({"quality": clampf(q, 0, 1), "spin": spin_total, "flip": flip_total, "air": air_time, "height": air_height,
		"distance": Vector2(global_position.x - takeoff_pos.x, global_position.z - takeoff_pos.z).length(),
		"drop": takeoff_pos.y - global_position.y, "vn": vn, "wall": absf(n.y) < 0.35})
	return true

# ---------------------------------------------------------------- gestures

func _gestures(dt: float) -> void:
	var t := input.trick
	_flick_ready = maxf(_flick_ready - dt, 0.0)
	var can_pop := mode == Mode.GROUND or mode == Mode.GRIND or (mode == Mode.AIR and air_time < 0.09 and launch_speed > 0.0)
	if can_pop:
		if t.y < -0.55 and absf(t.x) < 0.75:
			charge = minf(charge + dt / 0.34, 1.0)
			_flick_ready = 0.2
		elif _flick_ready <= 0.0:
			charge = 0.0
		crouch = move_toward(crouch, (0.35 + 0.65 * charge) if charge > 0.0 else 0.0, dt * 7.0)
		if charge > 0.12 and _flick_ready > 0.0 and t.y > 0.25:
			_pop(charge)
	else:
		crouch = move_toward(crouch, 0.0, dt * 6.0)
		charge = 0.0
	tuck = move_toward(tuck, 1.0 if mode == Mode.AIR and air_time > 0.03 and linear_velocity.y > -1.5 else 0.0, dt * (6.0 if mode == Mode.AIR else 5.0))

	if mode == Mode.AIR:
		_air_tricks(dt, t)
	else:
		_bar_armed = t.length() < 0.3
		for k: String in pose_target: pose_target[k] = 0.0
	for k: String in pose_target:
		pose[k] = move_toward(pose[k], pose_target[k], dt * (6.5 if pose_target[k] > pose[k] else 7.5))
	_prev_trick = t

func _air_tricks(dt: float, t: Vector2) -> void:
	for k: String in pose_target: pose_target[k] = 0.0
	if t.length() < 0.35:
		_bar_armed = true
	var side := signf(t.x)
	var horiz := absf(t.x) > 0.6 and absf(t.x) > absf(t.y)
	if input.mod_l:
		if horiz and _bar_armed:
			whip_vel = -side * 12.5       # kick the frame around the head tube
			_bar_armed = false
		if t.y > 0.55 and not horiz:
			pose_target.nohand = 1.0
	elif input.mod_r:
		if horiz:
			pose_target.table = absf(t.x)
			table_side = side
		elif t.y > 0.55:
			pose_target.superman = 1.0
		elif t.y < -0.55:
			pose_target.nofoot = 1.0
	elif horiz and _bar_armed and pose.nohand < 0.3:
		bar_vel = -side * 17.0            # throw the bars
		_bar_armed = false
	var hold := horiz and not _bar_armed
	bar_vel = _free_spin(dt, bar_angle, bar_vel, hold and not input.mod_l, 17.0)
	bar_angle += bar_vel * dt
	whip_vel = _free_spin(dt, whip_angle, whip_vel, hold and input.mod_l, 12.5)
	whip_angle += whip_vel * dt

## A thrown part turns freely and loses a little speed. The rider catches it near a full turn.
func _free_spin(dt: float, a: float, vel: float, hold: bool, full: float) -> float:
	if vel == 0.0:
		var off := wrapf(a, -PI, PI)
		if absf(off) > 0.001:
			return clampf(-off / dt, -10.0, 10.0)
		return 0.0
	if hold:
		return lerpf(vel, signf(vel) * full, dt * 6.0)
	var rem := fposmod(-a * signf(vel), TAU)   # angle left to the next full turn
	if rem > PI * 1.9 and absf(a) > 1.0:
		return 0.0
	if rem < 0.9:
		# hands or feet meet the part and slow it
		return signf(vel) * maxf(rem * 14.0, 2.0) if rem > 0.05 else 0.0
	return vel * (1.0 - dt * 0.25)

func _pop(power: float) -> void:
	var v := linear_velocity
	var n := Vector3.UP
	if mode == Mode.GROUND:
		n = (w_normal[1] if w_on[1] else w_normal[0]) as Vector3
	var dir := (n + Vector3.UP * 0.8).normalized()
	var lift: float = lerpf(2.5, 4.35, clampf(power, 0, 1)) * setup.pop * (1.0 - 0.08 * wet)
	if wallriding:
		dir = (n * 0.8 + Vector3.UP).normalized()
		lift = 3.6
	if mode == Mode.GRIND:
		v = world.rails[grind.id].dir * grind.dir * grind.v
		_end_grind()
		v += global_basis.x * input.steer * 1.4
		lift *= 0.82
	var vn := v.dot(dir)
	v += dir * (maxf(vn, 0.0) * 0.0 + lift - minf(vn, 0.0))
	var w := angular_velocity
	w += global_basis.x * 1.5 * (1.0 if not fakie else -0.6)
	w += global_basis.y * (-input.spin * 3.9 - input.steer * 0.8) * (0.45 + 0.55 * power)
	if input.both_spin:
		w += global_basis.x * -input.lean * 3.4
	_pop_lock = 0.12
	_pop_v = v
	_pop_w = w
	_pop_now = true
	charge = 0.0
	_flick_ready = 0.0
	w_on = [false, false]
	_enter_air(v)
	popped.emit(power)

var _pop_now := false
var _pop_lock := 0.0
var _pop_v := Vector3.ZERO
var _pop_w := Vector3.ZERO

func _spin_parts(dt: float) -> void:
	for i in 2:
		w_angle[i] = fposmod(w_angle[i] + w_spin[i] * dt, TAU)
	if input.pedal and mode == Mode.GROUND and not sliding:
		crank_vel = lerpf(crank_vel, maxf(fwd_speed, 1.2) / R / (2.8 * setup.gear), dt * 14.0)
		crank += crank_vel * dt
	else:
		# coast with level pedals
		crank_vel = 0.0
		var goal := roundf(crank / PI) * PI
		crank = lerpf(crank, goal, 1.0 - exp(-dt * 9.0))

# ---------------------------------------------------------------- grinds

func _try_grind(xf: Transform3D, v: Vector3, w: Vector3) -> bool:
	grind_cool = maxf(grind_cool - 1.0 / 120.0, 0.0)
	if world == null or v.y > 1.2 or air_time < 0.06:
		return false
	var o := xf.origin
	var b := xf.basis
	if b.y.y < 0.5:
		return false
	var a := assist.grind as float
	var best := {}
	var best_d := 1e9
	for id: int in world.rails_near(o):
		if grind_cool > 0.0 and id == last_rail:
			continue
		var r: Dictionary = world.rails[id]
		var d: Vector3 = r.dir
		var s := clampf((o - r.a).dot(d), 0.0, r.len)
		var p: Vector3 = r.a + d * s
		var along := v.dot(d)
		if absf(along) < 1.3:
			continue
		var vh := Vector3(v.x, 0, v.z)
		var dh := Vector3(d.x, 0, d.z).normalized()
		if absf(vh.normalized().dot(dh)) < lerpf(0.86, 0.68, a):
			continue
		var side := Vector3.UP.cross(dh)
		var off := (o - p).dot(side)
		if absf(off) > lerpf(0.16, 0.34, a):
			continue
		var peg_y := o.y + R - 0.02
		var dy: float = peg_y - (p.y + r.rad)
		var high := lerpf(0.05, 0.15, a)
		if r.kind == "rail" and v.y < 0.0 and absf(off) < 0.13:
			high = R + 0.06      # straight down onto the tube: the tyres meet it before the pegs do
		if dy > high or dy < -lerpf(0.16, 0.30, a):
			continue
		if r.kind == "ledge" and (o - p).dot(r.out) < -0.22:
			continue
		var sc := absf(off) + absf(dy)
		if sc < best_d:
			best_d = sc
			best = {"id": id, "s": s, "off": off, "dir": 1.0 if along > 0 else -1.0, "v": along}
	if best.is_empty():
		return false
	var rl: Dictionary = world.rails[best.id]
	var d: Vector3 = rl.dir * best.dir
	var dh := Vector3(d.x, 0, d.z).normalized()
	var side := Vector3.UP.cross(dh)      # left of travel
	var fh := Vector3(-b.z.x, 0, -b.z.z).normalized()
	var backwards := fh.dot(dh) < 0.0
	var hd := dh if not backwards else -dh
	var yaw := hd.signed_angle_to(fh, Vector3.UP)
	if absf(yaw) > deg_to_rad(46.0 + 18.0 * a):
		return false
	if absf(wrapf(bar_angle, -PI, PI)) > 1.2 or absf(wrapf(whip_angle, -PI, PI)) > 1.0:
		_bail("Grind missed", v, w)
		return true
	var out_side := signf((o - (rl.a + rl.dir * best.s)).dot(side))
	if rl.kind == "ledge":
		out_side = signf(rl.out.dot(side))
	if out_side == 0.0:
		out_side = 1.0
	grind = {"id": best.id, "s": best.s, "v": absf(best.v), "dir": best.dir, "side": out_side, "back": backwards,
		"yaw": yaw, "yaw0": yaw, "pitch": 0.0, "bal": clampf(best.off * 0.4, -0.25, 0.25) + _rng.randf_range(-0.08, 0.08), "balv": 0.0, "time": 0.0, "kind": "", "len": 0.0, "blend": 0.0}
	grind.kind = _grind_kind(yaw, out_side)
	last_rail = best.id
	mode = Mode.GRIND
	_frame_shape.set_deferred("disabled", true)
	impact.emit(clampf(-v.y, 1.0, 6.0), "metal")
	grind_started.emit(grind.kind)
	for k: String in pose_target: pose_target[k] = 0.0
	return true

func _grind_kind(yaw: float, side: float) -> String:
	var ty := input.trick.y
	if input.mod_l:
		return "Pedal grind"
	if input.mod_r:
		return "Rail ride"
	if ty < -0.45:
		return "Ice pick"
	if ty > 0.5:
		return "Toothpick"
	var cross := yaw * side     # negative: nose turns across the rail
	if cross < -0.17:
		return "Smith grind" if ty > 0.15 else "Feeble grind"
	if cross > 0.24:
		return "Crooked grind"
	return "Double peg"

func _grind_step(st: PhysicsDirectBodyState3D, dt: float) -> void:
	var rl: Dictionary = world.rails[grind.id]
	var d: Vector3 = rl.dir * grind.dir
	grind.time += dt
	grind.blend = minf(grind.blend + dt / 0.09, 1.0)
	var mu: float = {"rail": 0.075, "ledge": 0.15}.get(rl.kind, 0.12) * setup.peg_mu * (1.0 - 0.4 * wet)
	grind.v += (-G * d.y - mu * G * absf(Vector2(d.x, d.z).length())) * dt
	grind.s += grind.v * grind.dir * dt
	grind.len += grind.v * dt
	speed = grind.v
	fwd_speed = grind.v * (-1.0 if grind.back else 1.0)

	# the rider can change the grind with the right stick
	if grind.time > 0.15:
		var k := _grind_kind(grind.yaw0, grind.side)
		if input.trick.y > 0.25 and charge > 0.0:
			k = grind.kind
		if crouch > 0.5 and grind.kind != "Ice pick" and input.trick.y > -0.95:
			k = grind.kind
		if k != grind.kind:
			grind.kind = k
			grind_started.emit(k)
	var ty := {"Double peg": [0.0, 0.0, PEG_X], "Feeble grind": [-0.24, -0.05, 0.02], "Smith grind": [-0.22, 0.10, 0.03], "Ice pick": [0.0, 0.42, PEG_X],
		"Toothpick": [0.0, -0.40, PEG_X], "Crooked grind": [0.42, -0.12, 0.04], "Pedal grind": [0.0, 0.05, 0.13], "Rail ride": [0.0, 0.0, 0.0]}[grind.kind] as Array
	var yaw_t: float = ty[0] * grind.side
	grind.yaw = lerpf(grind.yaw, yaw_t, 1.0 - exp(-dt * 9.0))
	grind.pitch = lerpf(grind.pitch, ty[1] * (-1.0 if grind.back else 1.0) if grind.kind != "Double peg" else 0.0, 1.0 - exp(-dt * 8.0))

	# balance: an inverted pendulum that the rider corrects
	var a := assist.grind as float
	var ctrl: float = input.trick.x + input.steer * 0.8
	if grind.back:
		ctrl = -ctrl
	grind.balv += (grind.bal * lerpf(7.0, 3.0, a) + ctrl * 5.5 + sin(_noise_t * 2.3) * lerpf(1.1, 0.35, a)) * dt
	grind.balv *= 1.0 - dt * lerpf(0.4, 2.2, a)
	grind.bal += grind.balv * dt

	var dh := Vector3(d.x, 0, d.z).normalized()
	var left := Vector3.UP.cross(dh)
	var slope_up := left.cross(d).normalized() * -1.0
	if slope_up.y < 0.0:
		slope_up = -slope_up
	var fw := d if not grind.back else -d
	var basis := Basis.looking_at(fw, slope_up)
	basis = basis.rotated(slope_up, grind.yaw)
	basis = basis.rotated(basis.x, grind.pitch)
	basis = basis.rotated(d, grind.bal * 0.55)
	var h := rl.rad + 0.02 - R as float
	if grind.kind == "Rail ride":
		h = rl.rad
	elif grind.kind == "Pedal grind":
		h = rl.rad - 0.30
	var lift: float = absf(sin(grind.pitch)) * 0.46
	if grind.kind in ["Ice pick", "Toothpick", "Smith grind"]:
		h += lift * (1.0 if grind.kind != "Smith grind" else 0.4)
	var p: Vector3 = rl.a + rl.dir * grind.s + left * grind.side * ty[2] + slope_up * h
	var cur := st.transform
	var pos_err := p - cur.origin
	var kpos := lerpf(10.0, 30.0, grind.blend)
	var target_v: Vector3 = d * grind.v + (pos_err * kpos).limit_length(4.0)
	var dq := (basis.get_rotation_quaternion() * cur.basis.get_rotation_quaternion().inverse()).normalized()
	if dq.w < 0.0:
		dq = -dq
	var ang := dq.get_angle()
	var ax := dq.get_axis() if ang > 0.0005 else Vector3.UP
	var w := ax * minf(ang * lerpf(8.0, 22.0, grind.blend), 10.0)
	# linear velocity is measured at the centre of mass
	st.linear_velocity = target_v + w.cross(cur.basis * COM)
	st.angular_velocity = w
	_have_expected = false
	_spin_parts(dt)
	w_comp[0] = move_toward(w_comp[0], 0.03, dt)
	w_comp[1] = move_toward(w_comp[1], 0.03, dt)

	if grind.s < 0.0 or grind.s > rl.len:
		var nx: int = rl.get("next", -1) if grind.dir > 0 else rl.get("prev", -1)
		if nx >= 0:
			var nr: Dictionary = world.rails[nx]
			grind.id = nx
			last_rail = nx
			grind.s = 0.01 if grind.dir > 0 else nr.len - 0.01
		else:
			var gv: Vector3 = d * grind.v
			_end_grind()
			gv += Vector3.UP * 0.5
			st.linear_velocity = gv
			st.angular_velocity = Vector3.ZERO
			_enter_air(gv)
	elif grind.v < 0.35:
		_fall_off(st, d, left)
	elif absf(grind.bal) > 1.0:
		if a < 0.35 or absf(grind.balv) > 3.2:
			_end_grind()
			_bail("Lost balance", d * grind.v, d * grind.balv)
		else:
			_fall_off(st, d, left * -signf(grind.bal) * -1.0)

func _fall_off(st: PhysicsDirectBodyState3D, d: Vector3, side: Vector3) -> void:
	var s := side * signf(grind.side if grind.v < 0.35 else 1.0)
	var gv: Vector3 = d * grind.v + s * 1.1 + Vector3.UP * 0.6
	_end_grind()
	grind_cool = 0.8
	st.linear_velocity = gv
	st.angular_velocity = Vector3.ZERO
	_enter_air(gv)

func _end_grind() -> void:
	grind = {}
	grind_cool = 0.4
	mode = Mode.AIR
	_frame_shape.set_deferred("disabled", false)
	grind_ended.emit()

# ---------------------------------------------------------------- crash

func _bail(reason: String, v: Vector3, w: Vector3) -> void:
	if mode == Mode.BAIL:
		return
	mode = Mode.BAIL
	grind = {}
	manual = 0
	bailed.emit.call_deferred(reason, v, w)
	set_deferred("freeze", true)
	_frame_shape.set_deferred("disabled", true)
	_torso_shape.set_deferred("disabled", true)

func bail(reason: String) -> void:
	_bail(reason, linear_velocity, angular_velocity)
