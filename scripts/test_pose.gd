extends SceneTree
## Renders the rider in many poses to one contact sheet: godot --path . -s scripts/test_pose.gd -- out.png [rider|rider_b]
const POSES := ["idle", "pedal_a", "pedal_b", "lean", "crouch", "manual", "hop", "barspin", "tailwhip", "table", "superman", "nohand", "nofoot", "icepick", "grindlean", "brake"]
var u: RiderUnit
var cam := Camera3D.new()
var vp := SubViewport.new()
var sheet: Image
var i := 0
var f := 0
var ang := 0
var W := 420
var H := 420
func _initialize() -> void:
	root.size = Vector2i(320, 200)
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_SKY
	env.environment.sky = Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/hdri/kloofendal_48d_partly_cloudy_puresky.hdr")
	env.environment.sky.sky_material = pm
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	vp.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 150, 0)
	l.light_energy = 1.6
	l.shadow_enabled = true
	vp.add_child(l)
	var fl := MeshInstance3D.new()
	fl.mesh = PlaneMesh.new()
	fl.mesh.size = Vector2(30, 30)
	vp.add_child(fl)
	vp.add_child(cam)
	cam.fov = 32
	cam.current = true
	var a := OS.get_cmdline_user_args()
	u = RiderUnit.new()
	vp.add_child(u)
	u.setup(null, "res://assets/people/%s.glb" % (a[1] if a.size() > 1 else "rider"))
	u.set_physics_process(false)
	u.set_process(false)
	u.bmx.set_off(true)
	sheet = Image.create(W * 8, H * 4, false, Image.FORMAT_RGB8)
func _setup(n: String) -> void:
	var b := u.bmx
	b.input.clear()
	b.global_transform = Transform3D(Basis(), Vector3.ZERO)
	b.mode = Bmx.Mode.GROUND; b.speed = 6.0; b.w_comp = [0.045, 0.045]; b.crouch = 0; b.tuck = 0; b.manual = 0; b.crank = 0; b.bar_angle = 0; b.whip_angle = 0; b.lean_angle = 0; b.steer_angle = 0; b.grind = {}
	for k: String in b.pose: b.pose[k] = 0.0
	match n:
		"idle": b.speed = 0.0
		"pedal_a": b.input.pedal = true; b.crank = 0.9
		"pedal_b": b.input.pedal = true; b.crank = 3.9
		"lean": b.lean_angle = 0.55; b.steer_angle = 0.2; b.global_transform.basis = Basis(Vector3.FORWARD, 0.55)
		"crouch": b.crouch = 1.0; b.input.trick.y = -1.0
		"manual": b.manual = 1; b.input.trick.y = -0.5; b.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, 0.12, 0))
		"brake": b.input.brake_front = 1.0
		"icepick": b.mode = Bmx.Mode.GRIND; b.global_transform = Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 0.2, 0))
		"grindlean": b.mode = Bmx.Mode.GRIND; b.grind = {"bal": 0.7}; b.global_transform = Transform3D(Basis(Vector3.FORWARD, 0.35), Vector3(0, 0.2, 0))
	if n in ["hop", "barspin", "tailwhip", "table", "superman", "nohand", "nofoot"]:
		b.mode = Bmx.Mode.AIR; b.tuck = 1.0; b.air_time = 0.4
		b.global_position.y = 0.5
		match n:
			"barspin": b.bar_angle = 2.4
			"tailwhip": b.whip_angle = 2.4
			"table": b.pose.table = 1.0
			"superman": b.pose.superman = 1.0
			"nohand": b.pose.nohand = 1.0
			"nofoot": b.pose.nofoot = 1.0
	for k in 40: u._process(0.05)
	b.set_physics_process(false)
func _process(_d: float) -> bool:
	f += 1
	if f == 1: _setup(POSES[i])
	var y := 0.95 + u.bmx.global_position.y * 0.6
	cam.position = Vector3(3.4, y + 0.35, -2.0) if ang == 0 else Vector3(-2.6, y + 0.9, 3.0)
	cam.look_at(Vector3(0, y - 0.1, 0.05))
	if f == 6:
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var col := i % 8
		var row := int(i / 8.0) * 2 + ang
		sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(col * W, row * H))
		f = 0
		ang += 1
		if ang == 2:
			ang = 0
			i += 1
			if i >= POSES.size():
				sheet.save_png(OS.get_cmdline_user_args()[0])
				return true
	return false
