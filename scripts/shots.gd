extends Node
## Test harness: rides scripted lines and saves pictures. Arguments: shots <dir> <weather> <set>
var m: Node3D
var dir: String
const VIEWS := {"start": [Vector3(-12, 5.2, 60), Vector3(-60, 6, 10)], "street": [Vector3(-60, 4.8, 68), Vector3(0, 7, 68)], "stairs": [Vector3(-20, 3.2, 16), Vector3(-34, 2, 40)], "park": [Vector3(14, 2.2, 11), Vector3(60, 1.2, 30)],
	"ben": [Vector3(-150, 3, 5), Vector3(-222, 30, -168)], "square": [Vector3(-80, 7, 80), Vector3(-80, 9, 140)], "soho": [Vector3(60, 5, 168), Vector3(120, 8, 169)], "yard": [Vector3(95, 6, 120), Vector3(150, 4, 118)], "over": [Vector3(60, 90, -60), Vector3(-20, 0, 80)], "bridge": [Vector3(-193, 8.4, 20), Vector3(-215, 20, -150)]}

func _ready() -> void:
	m = get_parent()
	var a := OS.get_cmdline_user_args()
	dir = a[1]
	m.set_weather(a[2] if a.size() > 2 else "golden")
	await frames(20)
	var which := a[3] if a.size() > 3 else "views"
	if which == "views":
		await views(VIEWS.keys())
	elif which in ["play", "flow"]:
		var t: Node = load("res://scripts/test_%s.gd" % which).new()
		add_child(t)
		await t.go(m)
	elif VIEWS.has(which.get_slice(",", 0)):
		await views(which.split(","))
	else:
		await call("run_" + which)
	get_tree().quit()

func frames(n: int) -> void:
	for i in n: await get_tree().process_frame

func save(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, n], 0.9)

## Reports the fastest tenth of the frames without vsync: other programs on the Mac disturb the average.
func perf(n: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await frames(3)
	var t: Array[float] = []
	for i in 40:
		var t0 := Time.get_ticks_usec()
		await get_tree().process_frame
		t.append((Time.get_ticks_usec() - t0) / 1000.0)
	t.sort()
	print("%-10s best tenth %.1f ms  median %.1f ms  draws %d  prims %dk" % [n, t[4], t[20], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

func views(list: Array) -> void:
	m.auto = {"cam": true}
	for k: String in list:
		m.player.place(Transform3D(Basis(), VIEWS[k][0] * Vector3(1, 0, 1) + Vector3(0, 60, 0)))
		m.crowd.focus = VIEWS[k][0]
		m.crowd.player = null
		m.player.bmx.set_off(true)
		m.cam.global_position = VIEWS[k][0]
		m.cam.look_at(VIEWS[k][1])
		m.crowd.fill(VIEWS[k][0])
		m.weather._lt = 0
		await frames(16)
		await perf(k)
		await save(k)

func ride(xf: Transform3D, v: Vector3) -> void:
	m.auto = {"on": true}
	m.player.place(xf, v)
	m.player.bmx.input.clear()
	m.cam.snap()
	await phys(3)

func phys(n: int) -> void:
	for i in n: await get_tree().physics_frame

func run_ride() -> void:
	var inp: RideInput = m.player.bmx.input
	await ride(m.spot("square", 0.9), Vector3.ZERO)
	await frames(40)
	await save("r0_idle")
	inp.pedal = true
	await phys(200)
	await save("r1_pedal")
	await perf("pedal")
	inp.steer = 0.8
	await phys(50)
	await save("r2_turn")
	inp.steer = 0.0
	# straight down the big stairs
	await ride(Transform3D(Basis(), Vector3(-35.5, 3.05, 50)), Vector3(0, 0, -7.0))
	await phys(110)
	await save("r3_stairs")
	await phys(80)
	await save("r4_after")
	# hop
	await ride(Transform3D(Basis(Vector3.UP, 1.57), Vector3(-20, 3.05, 57)), Vector3(-7, 0, 0))
	inp.trick = Vector2(0, -1)
	await phys(40)
	inp.trick = Vector2(0, 1)
	await phys(8)
	inp.trick = Vector2.ZERO
	await phys(34)
	await save("r5_hop")
	# handrail
	await ride(Transform3D(Basis(), Vector3(-32.0, 3.05, 49)), Vector3(0, 0, -6.5))
	inp.trick = Vector2(0, -1)
	await phys(92)
	inp.trick = Vector2(0, 1)
	await phys(8)
	inp.trick = Vector2.ZERO
	await phys(70)
	await save("r6_rail")
	await phys(40)
	await save("r7_rail2")
	# crash into the wall
	await ride(Transform3D(Basis(Vector3.UP, -1.57), Vector3(20, 0.05, 30)), Vector3(9, 0, 0))
	m.player.bmx.bail("Test")
	await phys(25)
	await save("r8_crash")
	await phys(70)
	await save("r9_crash2")

func eye(off: Vector3, look := 0.75, fov := 40.0) -> void:
	var b: Transform3D = m.player.bmx.global_transform
	m.auto = {"cam": true}
	m.cam.fov = fov
	m.cam.global_position = b.origin + b.basis * off
	m.cam.look_at(b.origin + Vector3.UP * look)

func run_close() -> void:
	var inp: RideInput = m.player.bmx.input
	await ride(Transform3D(Basis(Vector3.UP, 1.57), Vector3(-10, 3.05, 60)), Vector3(-5, 0, 0))
	inp.pedal = true
	await phys(60)
	eye(Vector3(1.6, 1.1, -2.2)); await frames(6); eye(Vector3(1.6, 1.1, -2.2)); await frames(1)
	await save("c0_front")
	eye(Vector3(2.8, 0.8, 0)); await frames(1); eye(Vector3(2.8, 0.8, 0)); await frames(1)
	await save("c1_side")
	inp.clear()
	inp.trick = Vector2(0, -1)
	await phys(50)
	inp.trick = Vector2(0, 1)
	await phys(8)
	inp.trick = Vector2(-1, 0)
	await phys(26)
	eye(Vector3(2.4, 0.5, -1.4)); await frames(1)
	await save("c2_barspin")
	inp.clear()
	await phys(110)
	m.player.bmx.bail("Collision")
	for i in 4:
		await phys([14, 30, 50, 90][i])
		var c: Vector3 = m.player.rig.bodies[0].global_position
		m.cam.fov = 45.0
		m.cam.global_position = c + Vector3(1.8, 1.3, 2.4)
		m.cam.look_at(c)
		await frames(2)
		await save("c%d_crash" % (3 + i))
	m.player.recover()
	m.crowd.player = null
	m.player.bmx.set_off(true)
	m.cam.fov = 55.0
	m.cam.global_position = Vector3(-14, 4.6, 64.5)
	m.cam.look_at(Vector3(-50, 4.2, 69))
	await frames(12)
	await save("c7_traffic")

func run_game() -> void:
	var inp: RideInput = m.player.bmx.input
	await ride(Transform3D(Basis(Vector3.UP, 0.95), Vector3(-22, 3.05, 57.5)), Vector3(-3, 0, 0))
	m.challenges.start(0)
	inp.pedal = true
	await phys(110)
	await save("g0_hud")
	await perf("ride")
	# handrail with the display
	await ride(Transform3D(Basis(), Vector3(-32.0, 3.05, 49)), Vector3(0, 0, -6.5))
	inp.trick = Vector2(0, -1)
	await phys(92)
	inp.trick = Vector2(0, 1)
	await phys(8)
	inp.trick = Vector2.ZERO
	await phys(80)
	await save("g1_rail")
	await phys(130)
	await save("g2_land")
	m.hud.big.visible = true
	await frames(3)
	await save("g3_map")
	m.hud.big.visible = false
	m.pause()
	await frames(3)
	await save("g4_menu")
	m.hud.show_menu("Workshop", m._bike_menu())
	await frames(3)
	await save("g5_workshop")
	m.resume()
	m.start_replay()
	await frames(70)
	await save("g6_replay")
	m.end_replay()
	for i in 4:
		m.cam.mode = [3, 4, 2, 5][i]
		await ride(Transform3D(Basis(Vector3.UP, 1.57), Vector3(-10, 3.05, 60)), Vector3(-6, 0, 0))
		inp.pedal = true
		await phys(70)
		await save("g%d_%s" % [7 + i, m.cam.label().to_lower()])
	m.cam.mode = 0
	await ride(Transform3D(Basis(Vector3.UP, 0.3), Vector3(-24, 3.05, 57)), Vector3.ZERO)
	await phys(30)
	m.mount()
	for i in 90:
		m.walker.tick(1.0 / 120, Vector2(0.2, 1), i > 45, m._foot_yaw)
		await phys(1)
	await save("h1_foot")
	m.mount()
	var r: RiderUnit = m.riders[0]
	m.auto = {"cam": true}
	for i in 3:
		await phys([60, 90, 120][i])
		var c := r.bmx.global_position
		m.cam.fov = 50
		m.cam.global_position = c + Vector3(1.5, 1.4, -4.2)
		m.cam.look_at(c + Vector3.UP * 0.7)
		await frames(2)
		await save("h%d_rider" % (2 + i))

func run_cost() -> void:
	await ride(Transform3D(Basis(Vector3.UP, 1.3), Vector3(-14, 3.05, 60)), Vector3.ZERO)
	await frames(60)
	await perf("all")
	var w: Weather = m.weather
	for e: Array in [["no people", func(on: bool) -> void: m.crowd.visible = on], ["no cars", func(on: bool) -> void: m.traffic.visible = on], ["no riders", func(on: bool) -> void:
			m.player.visible = on
			for r in m.riders: r.visible = on], ["no world", func(on: bool) -> void: m.world.visible = on], ["no shadow", func(on: bool) -> void: w.sun.shadow_enabled = on], ["no glow", func(on: bool) -> void: w.env.glow_enabled = on], ["no fog", func(on: bool) -> void: w.env.fog_enabled = on], ["no lamps", func(on: bool) -> void:
			for l in w.pool: l.visible = on], ["no ssr", func(on: bool) -> void: w.env.ssr_enabled = on], ["msaa/taa off", func(on: bool) -> void: get_viewport().scaling_3d_mode = (Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if on else Viewport.SCALING_3D_MODE_BILINEAR)], ["scale .4", func(on: bool) -> void: get_viewport().scaling_3d_scale = 0.5 if on else 0.4]]:
		e[1].call(false)
		await frames(8)
		await perf(e[0])
		e[1].call(true)
	await frames(8)
	await perf("all again")

## The title screen in each weather of the list, at the start and later in the camera move.
func run_title() -> void:
	m.auto = {}
	m.cfg.steady = false
	m.show_title()
	for w: String in OS.get_cmdline_user_args()[4].split(","):
		m.set_weather(w)
		for i in 2:
			m._title_t = [0.0, 17.0][i]
			m.weather._lt = 0
			await get_tree().create_timer(1.8).timeout
			await save("title_%s%d" % [w, i])

func run_wx() -> void:
	var inp: RideInput = m.player.bmx.input
	for w: String in (OS.get_cmdline_user_args()[4].split(",") if OS.get_cmdline_user_args().size() > 4 else Weather.ORDER):
		m.set_weather(w)
		for i in 3:
			await ride([Transform3D(Basis(Vector3.UP, 1.45), Vector3(-14, 3.05, 60)), Transform3D(Basis(Vector3.UP, 0.25), Vector3(-33, 3.05, 57)), Transform3D(Basis(Vector3.UP, 1.4), Vector3(-60, 0.05, 6))][i], Vector3(-5, 0, 0))
			inp.pedal = true
			m.weather._lt = 0
			await phys(70 if w in ["wetnight", "rain"] else 45)
			await save("w_%s%d" % [w, i])
		await perf(w)

func run_tour() -> void:
	m.auto = {"cam": true}
	m.hud.hidden = true
	for v: Array in [["t0", Vector3(-96, 1.6, 12), Vector3(-190, 26, -120), 60.0], ["t1", Vector3(-30, 5.5, 44), Vector3(-140, 14, -20), 62.0], ["t2", Vector3(-95, 2.2, 24), Vector3(-60, 1.0, 33), 60.0], ["t3", Vector3(50, 4.6, 167), Vector3(120, 6, 168), 60.0], ["t4", Vector3(30, 1.7, 13), Vector3(64, 1.2, 30), 65.0], ["t5", Vector3(-88, 5.0, 84), Vector3(-80, 9, 130), 60.0]]:
		m.player.place(Transform3D(Basis(), Vector3(v[1].x, 0, v[1].z) + Vector3(0, 90, 0)))
		m.player.bmx.set_off(true)
		m.crowd.player = null
		m.cam.fov = v[3]
		m.cam.global_position = v[1]
		m.cam.look_at(v[2])
		m.crowd.focus = v[1]
		m.crowd.fill(v[1])
		m.weather._lt = 0
		await frames(14)
		await save("%s_%s" % [v[0], OS.get_cmdline_user_args()[2]])

func run_bench() -> void:
	var inp: RideInput = m.player.bmx.input
	print("window %s px" % DisplayServer.window_get_size())
	var a := OS.get_cmdline_user_args()
	for q: int in ([int(a[4])] if a.size() > 4 else [0, 1, 2]):
		m.cfg.quality = q
		for w: String in ["golden", "wetnight"]:
			m.set_weather(w)
			for p: Array in [["street", Vector3(-14, 3.05, 60), 1.45], ["river", Vector3(-60, 0.05, 6), 1.4], ["skatepark", Vector3(30, 0.05, 26), -1.57]]:
				await ride(Transform3D(Basis(Vector3.UP, p[2]), p[1]), Vector3(-5 if p[2] > 0.0 else 5, 0, 0))
				inp.pedal = true
				m.weather._lt = 0
				if a.size() > 5: get_viewport().scaling_3d_scale = float(a[5])
				await phys(30)
				await perf("%s %s %s" % [["Performance", "Balanced", "Sharp"][q], w, p[0]])

## A real ride with the controller path and vsync on: what a player gets. Prints once every two seconds.
func run_live() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	var T: Node = load("res://scripts/test_flow.gd").new()
	print("window %s px" % DisplayServer.window_get_size())
	for p: Array in [["street", Vector3(-14, 3.05, 60), 1.5], ["river", Vector3(-20, 0.05, 6), 1.55], ["skatepark", Vector3(20, 0.05, 26), -1.57]]:
		m.auto = {}
		m.player.place(Transform3D(Basis(Vector3.UP, p[2]), p[1]))
		m.crowd.fill(p[1])
		T.btn(0, true)
		await frames(20)
		for k in 4:
			var t0 := Time.get_ticks_usec()
			var n := 0
			var late := 0
			while Time.get_ticks_usec() - t0 < 2000000:
				var a := Time.get_ticks_usec()
				await get_tree().process_frame
				n += 1
				if Time.get_ticks_usec() - a > 25000: late += 1
			print("%-9s %.0f fps  late %d of %d  3D scale %.2f" % [p[0], n / 2.0, late, n, get_viewport().scaling_3d_scale])
		T.btn(0, false)
	T.free()

## Black outlines of the real rider and bike on white, for the logo and the app icon.
func run_brand() -> void:
	for n: Node3D in [m.world, m.crowd, m.traffic, m.walker]: n.visible = false
	for r in m.riders: r.visible = false
	m.hud.visible = false
	var we: Environment = m.weather.env
	we.background_mode = Environment.BG_COLOR
	we.background_color = Color.WHITE
	we.background_energy_multiplier = 1.0
	we.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.glow_enabled = false; we.fog_enabled = false; we.volumetric_fog_enabled = false; we.adjustment_enabled = false
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.0
	get_viewport().msaa_3d = Viewport.MSAA_8X
	m.cfg.steady = false
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color.BLACK
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	for g: GeometryInstance3D in m.player.find_children("*", "GeometryInstance3D", true, false): g.material_override = ink
	m.sparks.visible = false; m.spray.visible = false
	var inp: RideInput = m.player.bmx.input
	for p: Array in [["hop", 0.0, false, false, 0.0], ["table", 1.0, false, true, 0.0], ["bars", -1.0, false, false, 0.0], ["spin", 0.0, false, false, 1.0]]:
		await ride(Transform3D(Basis(), Vector3(-35.5, 12.0, 40)), Vector3(0, 5.0, -6.0))
		inp.trick = Vector2(p[1], 0)
		inp.mod_r = p[3]
		inp.spin = p[4]
		for k in 5:
			await phys(14)
			get_tree().paused = true
			for v in 3:
				m.auto = {"cam": true}
				var c: Vector3 = m.player.bmx.global_position + Vector3.UP * 0.62
				m.cam.fov = 22.0
				m.cam.global_position = c + [Vector3(7, 0.2, 0), Vector3(5.6, -0.6, -4.2), Vector3(5.6, 0.5, 4.2)][v]
				m.cam.look_at(c)
				await frames(3)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/%s_%d_%d.png" % [dir, p[0], k, v])
			get_tree().paused = false
