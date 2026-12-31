extends Node
## Presses real controller buttons and checks that every screen opens, works and closes.
## godot --path . -- shots shots golden flow
const CFG := "user://session.cfg"
var m: Node3D
var fails := 0

func check(what: String, ok: bool, more := "") -> void:
	fails += 0 if ok else 1
	print("%s %s  %s" % ["PASS" if ok else "FAIL", what, more])

func btn(b: int, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)

func tap(b: int) -> void:
	btn(b, true)
	await secs(0.06)
	btn(b, false)
	await secs(0.12)

func axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = 5      # not the number of a pad that lies on the desk and sends stick noise
	e.axis = a as JoyAxis
	e.axis_value = v
	Input.parse_input_event(e)

func secs(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout

func until(t: float, f: Callable) -> bool:
	var end := Time.get_ticks_msec() + t * 1000.0
	while Time.get_ticks_msec() < end:
		if f.call(): return true
		await get_tree().process_frame
	return f.call()

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	if DisplayServer.get_name() != "headless":
		get_viewport().get_texture().get_image().save_jpg("%s/f_%s.jpg" % [OS.get_cmdline_user_args()[1], n], 0.9)

func go(main: Node3D) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m = main
	var keep := FileAccess.get_file_as_bytes(CFG)
	m.auto = {}
	m.crowd.density = 40
	var b: Bmx = m.player.bmx
	var c: Challenges = m.challenges
	await secs(0.5)
	# title screen
	m.show_title()
	var from := b.global_position
	axis(5, 1.0); btn(7, true)
	await secs(1.6)
	axis(5, 0.0); btn(7, false)
	check("The title shows and the bike stands still", m.hud.front.visible and not m.hud.ride.visible and b.global_position.distance_to(from) < 0.15 and m.player.crash_time <= 0.0, "%.2f m" % b.global_position.distance_to(from))
	await shot("title")
	await tap(6)
	check("Options goes from the title to the menu", not m.at_title and m.hud.open)
	await tap(1)
	m.show_title()
	await tap(0)
	check("A press from the loading time does not skip the title", m.at_title)
	await secs(1.2)
	await tap(0)
	check("Cross leaves the title", not m.at_title and not m.hud.front.visible and m.cam.h_offset == 0.0)
	await secs(0.9)
	await shot("start")
	# menus
	await tap(6)
	check("Options opens the menu", m.hud.open and get_tree().paused)
	await tap(12); await tap(12)
	check("D-pad moves the selection", m.hud._sel == 2, str(m.hud._sel))
	await shot("menu")
	await tap(1)
	check("Circle closes the menu", not m.hud.open and not get_tree().paused)
	await tap(20)
	check("Touchpad opens the map", m.hud.big.visible)
	await tap(1)
	check("Circle closes the map", not m.hud.big.visible and not get_tree().paused)
	# first challenge, ridden with the sticks
	await tap(14)
	check("D-pad right starts First Ride", c.current == 0, m.hud.goal.text)
	var won := [false]
	c.finished.connect(func(_n: String, w: bool, _t: float, _b: bool) -> void: won[0] = w)
	btn(0, true); btn(7, true)
	check("Pedal to 18 km/h", await until(9.0, func() -> bool: return c.step >= 1), "%.0f km/h" % (b.speed * 3.6))
	btn(7, false)
	for k in 3:
		if c.step >= 2: break
		axis(3, 1.0); await secs(0.35); axis(3, -1.0); await secs(0.12); axis(3, 0.0)
		await until(1.6, func() -> bool: return c.step >= 2)
	check("Bunny hop", c.step >= 2)
	for k in 4:
		if c.step >= 3: break
		c.unit.place(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-62, 3.05, 60.6)), Vector3(5.5, 0, 0))
		await secs(0.2)
		axis(3, [0.45, 0.55, 0.38, 0.65][k])
		await until(3.0, func() -> bool: return c.step >= 3)
		axis(3, 0.0)
	check("Manual for one second", c.step >= 3, "%.1f s" % b.manual_time)
	for k in 4:
		if c.step >= 4: break
		c.unit.place(Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-62, 3.05, 60.6)), Vector3(6, 0, 0))
		await secs(0.2)
		axis(3, 1.0); await secs(0.35); axis(3, -1.0); await secs(0.1); axis(3, 0.0); await secs(0.05)
		axis(2, 1.0); await secs(0.12); axis(2, 0.0)
		if k == 0: await secs(0.12); await shot("spin")
		await until(1.8, func() -> bool: return c.step >= 4)
	check("Barspin", c.step >= 4, "%s" % c.goal())
	c.unit.place(Transform3D(Basis(), Vector3(-35.5, 3.05, 52)), Vector3(0, 0, -5))
	await until(9.0, func() -> bool: return won[0])
	check("Down the stairs to the river: challenge won", won[0])
	btn(0, false)
	await secs(0.6)
	await shot("won")
	# replay
	await tap(4)
	check("Create starts the replay", m.replay.active, "%.1f s" % m.replay.length())
	await secs(0.8)
	await shot("replay")
	await tap(2)
	check("Square slows it down", m.replay.speed < 1.0)
	await tap(1)
	check("Circle ends the replay", not m.replay.active and not get_tree().paused)
	# marker, walking, crash
	btn(2, true); await until(4.0, func() -> bool: return b.speed < 0.3); btn(2, false)
	await tap(11)
	var at := b.global_position
	await tap(3)
	check("Triangle steps off", m.player.on_foot)
	axis(1, -1.0); await secs(1.0); axis(1, 0.0)
	await shot("foot")
	var d: float = m.walker.global_position.distance_to(at)
	check("The rider walks", d > 0.8, "%.1f m" % d)
	await tap(12)
	await secs(0.3)
	check("D-pad down returns to the marker", not m.player.on_foot and b.global_position.distance_to(at) < 0.8, "%.2f m" % b.global_position.distance_to(at))
	c.unit.place(Transform3D(Basis(Vector3.RIGHT, 1.9), at + Vector3.UP * 1.6), Vector3(0, -2, -5))
	c.unit.safe_xf = Transform3D(Basis(), at + Vector3.UP * 0.06)
	check("A nose dive crashes", await until(2.0, func() -> bool: return m.player.crash_time > 0.0))
	await secs(0.5); await shot("crash0"); await secs(0.7); await shot("crash1")
	await tap(3)
	await secs(0.5)
	check("Triangle recovers from the crash", m.player.crash_time <= 0.0 and b.global_position.is_finite() and b.global_basis.y.y > 0.7)
	await shot("up")
	for i in 6:
		var was: int = m.cam.mode
		await tap(8)
		if m.cam.mode == was: check("R3 changes the camera", false)
	check("R3 goes through six cameras", true)
	print("DONE fails=%d" % fails)
	if keep.size() > 0:
		FileAccess.open(CFG, FileAccess.WRITE).store_buffer(keep)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(CFG))
