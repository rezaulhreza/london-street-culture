extends SceneTree
## Headless physics checks: godot --headless --path . -s scripts/test_ride.gd
class FakeWorld extends Node:
	var rails := []
	func rails_near(_p: Vector3) -> Array: return range(rails.size())
	func surface_at(_c: Object, _p: Vector3, _n: Vector3) -> String: return "asphalt"

var root3 := Node3D.new()
var bmx: Bmx
var fw := FakeWorld.new()
var t := 0.0
var log_ := []
var step := 0
var tests := []
var cur := -1
var fails := 0
var data := {}
var verbose := false

func box(size: Vector3, xf: Transform3D) -> void:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	s.add_child(c)
	s.transform = xf
	root3.add_child(s)

func _initialize() -> void:
	verbose = "-v" in OS.get_cmdline_user_args()
	root.add_child(root3)
	root3.add_child(fw)
	box(Vector3(400, 1, 400), Transform3D(Basis(), Vector3(0, -0.5, 0)))
	# stairs at x=20: ten steps down from 1.5 m, and a deck
	for i in 10:
		box(Vector3(8, 1.5 - i * 0.15, 0.32), Transform3D(Basis(), Vector3(20, (1.5 - i * 0.15) / 2, -i * 0.32)))
	box(Vector3(8, 1.5, 30), Transform3D(Basis(), Vector3(20, 0.75, 15.16)))
	# kerb at x=40
	box(Vector3(8, 0.12, 20), Transform3D(Basis(), Vector3(40, 0.06, -15)))
	# flat rail at x=60
	fw.rails.append({"a": Vector3(60, 0.55, 0), "b": Vector3(60, 0.55, -12), "kind": "rail", "rad": 0.025})
	# quarter pipe at x=80
	var r := 2.4
	for i in 16:
		var a0 := i / 16.0 * deg_to_rad(82)
		var a1 := (i + 1) / 16.0 * deg_to_rad(82)
		var p0 := Vector3(80, r - r * cos(a0), -20 - r * sin(a0))
		var p1 := Vector3(80, r - r * cos(a1), -20 - r * sin(a1))
		var m := (p0 + p1) / 2
		var z := (p0 - p1).normalized()
		var y := z.cross(Vector3.RIGHT)
		box(Vector3(8, 0.2, (p1 - p0).length() + 0.02), Transform3D(Basis(Vector3.RIGHT, y, z), m - y * 0.1))
	# wall at x=100
	box(Vector3(1, 6, 60), Transform3D(Basis(), Vector3(102, 3, -30)))
	for rr: Dictionary in fw.rails:
		rr.dir = (rr.b - rr.a).normalized()
		rr.len = (rr.b - rr.a).length()
	bmx = Bmx.new()
	bmx.world = fw
	root3.add_child(bmx)
	bmx.bailed.connect(func(w, _v, _s): log_.append("BAIL " + w))
	bmx.landed.connect(func(i): log_.append("land"); data.land = i)
	bmx.grind_started.connect(func(k): log_.append("grind " + k))
	bmx.grind_ended.connect(func(): log_.append("grind_end"))
	bmx.popped.connect(func(_p): log_.append("pop"))
	tests = [t_roll, t_turn, t_brake, t_front_brake, t_manual, t_hop, t_180, t_360, t_barspin, t_whip, t_stairs, t_kerb, t_rail, t_ice, t_quarter, t_slide, t_wallride, t_flip_flat]
	var half := OS.get_cmdline_user_args()      # "-- a" and "-- b" can run side by side
	if "a" in half: tests = tests.slice(0, 9)
	elif "b" in half: tests = tests.slice(9)
	elif "wall" in half: tests = [t_wallride]
	_next()

func _next() -> void:
	cur += 1
	if cur >= tests.size():
		print("DONE fails=%d" % fails)
		quit(fails)
		return
	t = 0.0
	log_ = []
	data = {"max_y": 0.0}
	bmx.input.clear()
	data.init = true

func start(x: float, y: float, z: float, v: float) -> void:
	if data.init:
		data.init = false
		bmx.teleport(Transform3D(Basis(), Vector3(x, y, z)), Vector3(0, 0, -v))

func done(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + tests[cur].get_method() + "  " + msg + "  " + str(log_))
	if not ok: fails += 1
	_next()

func _physics_process(dt: float) -> bool:
	if cur >= tests.size(): return true
	t += dt
	data.max_y = maxf(data.max_y, bmx.global_position.y)
	if verbose and Engine.get_physics_frames() % 12 == 0:
		print("%s t=%.2f p=%.2v v=%.2f m=%d pitch=%.2f lean=%.2f comp=%.3f/%.3f on=%s" % [tests[cur].get_method(), t, bmx.global_position, bmx.linear_velocity.length(), bmx.mode, bmx.manual_pitch, bmx.lean_angle, bmx.w_comp[0], bmx.w_comp[1], bmx.w_on])
	tests[cur].call()
	return false

func hop(at: float, ry := 0.0) -> void:
	bmx.input.trick.y = -1.0 if t > at - 0.4 and t < at else (1.0 if t >= at and t < at + 0.12 else ry)

func t_roll() -> void:
	start(0, 0.02, 0, 0)
	bmx.input.pedal = t > 0.3
	if t > 6.0: done(bmx.speed > 7.0 and bmx.speed < 11 and absf(bmx.global_position.x) < 0.5, "v=%.2f x=%.2f y=%.3f" % [bmx.speed, bmx.global_position.x, bmx.global_position.y])
func t_turn() -> void:
	start(0, 0.02, 0, 6)
	bmx.input.steer = 1.0 if t > 0.4 else 0.0
	if t > 2.2:
		var h := rad_to_deg(Vector3(0, 0, -1).signed_angle_to(-bmx.global_basis.z, Vector3.UP))
		done(h < -40 or h > 100, "heading=%.0f lean=%.0f v=%.1f" % [h, rad_to_deg(bmx.lean_angle), bmx.speed])
func t_brake() -> void:
	start(0, 0.02, 0, 7)
	bmx.input.brake_rear = 1.0 if t > 0.4 else 0.0
	if bmx.w_locked[1]: data.lock = true
	if t > 4.0: done(bmx.speed < 0.6 and not "BAIL" in str(log_), "v=%.2f dist=%.1f locked=%s" % [bmx.speed, -bmx.global_position.z, data.has("lock")])
func t_front_brake() -> void:
	start(0, 0.02, 0, 7)
	bmx.input.brake_front = 1.0 if t > 0.4 else 0.0
	data.mp = minf(data.get("mp", 0.0), bmx.manual_pitch)
	if t > 3.5: done(bmx.speed < 0.6 and not "BAIL" in str(log_), "v=%.2f dist=%.1f minpitch=%.0f" % [bmx.speed, -bmx.global_position.z, rad_to_deg(data.mp)])
func t_manual() -> void:
	start(0, 0.02, 0, 6)
	bmx.input.trick.y = -0.45 if t > 0.5 else 0.0
	if t > 4.0: done(bmx.manual == 1 and bmx.manual_time > 2.6 and bmx.w_on[1], "time=%.2f pitch=%.0f v=%.1f" % [bmx.manual_time, rad_to_deg(bmx.manual_pitch), bmx.speed])
func t_hop() -> void:
	start(0, 0.02, 0, 5)
	hop(1.0)
	if t > 3.0: done("land" in log_ and data.max_y > 0.75 and data.max_y < 1.3 and not "BAIL" in str(log_), "h=%.2f air=%.2f" % [data.max_y, data.get("land", {}).get("air", 0)])
func t_180() -> void:
	start(0, 0.02, 0, 5)
	hop(1.0)
	bmx.input.spin = 1.0 if t > 0.75 and bmx.spin_total > deg_to_rad(-120) and t < 1.6 else 0.0
	if t > 3.0: done("land" in log_ and bmx.fakie and not "BAIL" in str(log_), "spin=%.0f fakie=%s" % [rad_to_deg(data.get("land", {}).get("spin", 0)), bmx.fakie])
func t_360() -> void:
	start(0, 0.02, 0, 5)
	hop(1.0)
	bmx.input.spin = 1.0 if t > 0.75 and bmx.spin_total > deg_to_rad(-330) and t < 1.9 else 0.0
	if t > 3.0: done("land" in log_ and not "BAIL" in str(log_), "spin=%.0f" % rad_to_deg(data.get("land", {}).get("spin", 0)))
func t_barspin() -> void:
	start(0, 0.02, 0, 5)
	hop(1.0)
	bmx.input.trick.x = 1.0 if t > 1.18 and t < 1.32 else 0.0
	data.bar = maxf(data.get("bar", 0.0), absf(bmx.bar_angle))
	if t > 3.0: done("land" in log_ and data.bar > 6.2 and not "BAIL" in str(log_), "bar=%.0f" % rad_to_deg(data.bar))
func t_whip() -> void:
	start(0, 0.02, 0, 5)
	hop(1.0)
	bmx.input.mod_l = t > 1.12
	bmx.input.trick.x = 1.0 if t > 1.15 and t < 1.4 else 0.0
	data.bar = maxf(data.get("bar", 0.0), absf(bmx.whip_angle))
	if t > 3.0: done("land" in log_ and data.bar > 6.2 and not "BAIL" in str(log_), "whip=%.0f" % rad_to_deg(data.bar))
func t_stairs() -> void:
	start(20, 1.52, 6, 5)
	if t > 4.0: done(bmx.global_position.y < 0.2 and not "BAIL" in str(log_), "y=%.2f v=%.1f" % [bmx.global_position.y, bmx.speed])
func t_kerb() -> void:
	start(40, 0.02, 2, 4)
	if t > 3.0: done(bmx.global_position.y > 0.05 and not "BAIL" in str(log_) and bmx.speed > 2.0, "y=%.2f v=%.1f" % [bmx.global_position.y, bmx.speed])
func t_rail() -> void:
	start(60.12, 0.02, 7.5, 6)
	hop(1.0)
	if t > 4.0: done("grind Double peg" in log_ and not "BAIL" in str(log_) and "land" in log_, "maxy=%.2f v=%.1f" % [data.max_y, bmx.speed])
func t_ice() -> void:
	start(60.12, 0.02, 7.5, 6)
	hop(1.0, -0.8 if t > 1.3 and t < 2.2 else 0.0)
	if t > 4.0: done("grind Ice pick" in log_ and not "BAIL" in str(log_), "v=%.1f" % bmx.speed)
func t_quarter() -> void:
	start(80, 0.02, -8, 8)
	if t > 5.0: done(data.max_y > 2.2 and not "BAIL" in str(log_) and bmx.global_position.z > -22, "maxy=%.2f z=%.1f fakie=%s v=%.1f" % [data.max_y, bmx.global_position.z, bmx.fakie, bmx.speed])
func t_slide() -> void:
	start(0, 0.02, 0, 7)
	bmx.input.spin = 1.0 if t > 0.5 and t < 1.2 else 0.0
	if t < 1.3 and t > 0.5:
		var v: Vector3 = bmx.linear_velocity
		data.psi = maxf(data.get("psi", 0.0), rad_to_deg(v.angle_to(-bmx.global_basis.z)))
	if t > 3.0: done(data.psi > 40 and not "BAIL" in str(log_), "psi=%.0f v=%.1f" % [data.psi, bmx.speed])
func t_wallride() -> void:
	start(99.5, 0.02, 0, 7)
	if data.has("init2") == false:
		data.init2 = true
		bmx.teleport(Transform3D(Basis(Vector3.UP, -0.45), Vector3(99.0, 0.02, 0)), Basis(Vector3.UP, -0.45) * Vector3(0, 0, -7))
	hop(0.45)
	bmx.input.steer = 1.0 if t > 0.5 and t < 1.0 else 0.0
	if bmx.wallriding: data.wall = data.get("wall", 0.0) + 1.0 / 120
	if t > 3.0: done(data.get("wall", 0.0) > 0.15 and not "BAIL" in str(log_), "wall=%.2fs v=%.1f" % [data.get("wall", 0.0), bmx.speed])
func t_flip_flat() -> void:
	start(0, 5.0, 0, 6)
	bmx.input.both_spin = t < 0.95
	bmx.input.lean = -1.0 if t < 0.95 else 0.0
	bmx.launch_speed = 7.0
	if t > 3.0: done(absf(data.get("land", {}).get("flip", 0)) > 4.5, "flip=%.0f" % rad_to_deg(data.get("land", {}).get("flip", 0)))
