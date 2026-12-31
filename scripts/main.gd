extends Node3D
## Starts the session and connects the parts.
const SAVE := "user://session.cfg"
const QUALITY := [["Performance", 0.5, false, 2, 24.0], ["Balanced", 0.62, true, 3, 30.0], ["Sharp", 0.8, true, 4, 40.0]]
const PARTS := {"gear": ["Gearing", [["25-9 street", {"gear": 1.0}], ["28-9 fast", {"gear": 1.14}], ["23-9 quick start", {"gear": 0.88}]]],
	"tyres": ["Tyres", [["Street 2.35", {"tyre_grip": 1.0}], ["Park slick", {"tyre_grip": 0.92}], ["Wet compound", {"tyre_grip": 1.14}]]],
	"frame": ["Frame", [["20.75 all-round", {"pop": 1.0, "stability": 1.0}], ["20.4 short", {"pop": 1.09, "stability": 0.86}], ["21.2 long", {"pop": 0.95, "stability": 1.16}]]],
	"brakes": ["Brakes", [["Front and rear", {"brake": 1.0}], ["Light levers", {"brake": 0.75}], ["Strong pads", {"brake": 1.25}]]],
	"pegs": ["Pegs", [["Steel", {"peg_mu": 1.0}], ["Plastic sleeve", {"peg_mu": 0.72}], ["Rough steel", {"peg_mu": 1.3}]]]}
var world := World.new()
var weather := Weather.new()
var traffic := Traffic.new()
var crowd := Crowd.new()
var cam := CameraRig.new()
var player := RiderUnit.new()
var walker := Walker.new()
var sound := Sound.new()
var hud := Hud.new()
var replay := Replay.new()
var challenges := Challenges.new()
var riders: Array[RiderUnit] = []
var brains: Array[Brain] = []
var photo := false
var at_title := false
var _title_t := 0.0
var _scale := 0.5
var _scale_bad := 9.0
var _fr_t := 0.0
var _fr_n := 0
var _good := 0
var auto := {}                   # scripted input for tests
var cfg := {"quality": 0, "steady": true, "people": 1, "cars": 1, "vibration": 1.0, "minimap": true, "assist": 0.65, "weather": "golden", "wear": [0, 0, 0], "paint": [0, 1], "parts": {}, "music": 0.6, "sfx": 1.0, "city": 0.8, "camera": 0}
var spray: GPUParticles3D
var sparks: GPUParticles3D
var _look := Vector2.ZERO
var _foot_yaw := 0.0
var _ped_t := 0.0
var _sky_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RideInput.setup_actions()
	_load()
	for n: Node in [world, player]:
		n.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	add_child(weather)
	weather.setup(world)
	add_child(player)
	player.is_player = true
	player.setup(world)
	_light_shadows(player)
	add_child(cam)
	cam.unit = player
	cam.current = true
	cam.mode = cfg.camera
	add_child(traffic)
	add_child(crowd)
	crowd.setup(world)
	crowd.player = player
	crowd.traffic = traffic
	traffic.crowd = crowd
	traffic.player = player
	traffic.setup(world, [22, 40, 56][cfg.cars])
	add_child(walker)
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	_riders()
	_particles()
	for p: Array in [[sound, "world", world], [sound, "weather", weather], [sound, "traffic", traffic], [sound, "crowd", crowd], [sound, "player", player]]:
		p[0].set(p[1], p[2])
	add_child(sound)
	sound.setup()
	replay.setup(player)
	add_child(hud)
	hud.setup(self)
	challenges.setup(player, traffic)
	_signals()
	apply_all()
	player.place(Transform3D(Basis(Vector3.UP, 0.95), Vector3(-22, 3.05, 57.5)))
	player.marker = player.safe_xf
	crowd.fill(player.bmx.global_position)
	var a := OS.get_cmdline_user_args()
	if a.size() and a[0] == "shots":
		sound.set_volume("Master", 0.0)
		add_child(load("res://scripts/shots.gd").new())
	else:
		sound.next_track(0)
		show_title()

## The street runs behind the title. The bike stands still until the player starts.
func show_title() -> void:
	at_title = true
	_title_t = 0.0
	hud.show_front(true)

func leave_title() -> void:
	at_title = false
	cam.h_offset = 0.0
	cam.snap()
	sound.ui("select")
	hud.show_front(false)
	hud.say("", "Cross: pedal     Right stick down, then up: hop     Options: menu" if Hud.has_pad() else "W: pedal     Down, then up: hop     Esc: menu", 7.0)

func _title_view(dt: float) -> void:
	_title_t += dt
	var c := player.bmx.global_position + Vector3.UP * 0.72
	var a := player.bmx.global_rotation.y + 2.45 + sin(_title_t * 0.09) * 0.45
	cam.fov = 46.0
	cam.h_offset = -0.95
	cam.global_position = c + Vector3(sin(a), 0.02 + 0.05 * sin(_title_t * 0.13), cos(a)) * 3.5
	cam.look_at(c + Vector3.UP * 0.18)

func _riders() -> void:
	for i in 3:
		var u := RiderUnit.new()
		add_child(u)
		u.process_mode = Node.PROCESS_MODE_PAUSABLE
		u.setup(world, "res://assets/people/%s.glb" % ["rider_b", "rider", "rider_b"][i])
		Wardrobe.dress(u, i + 1, ["rider_b", "rider", "rider_b"][i])
		u.bmx.assist = {"balance": 1.0, "landing": 1.0, "grind": 1.0, "steer": 1.0}
		_light_shadows(u)
		riders.append(u)
		var b := Brain.new()
		b.begin(u, [0, 0, 1][i], [0, 5, 2][i])
		brains.append(b)

## Small parts cast no shadow of their own: the frame, wheels and clothes already give the outline.
func _light_shadows(u: RiderUnit) -> void:
	for m: MeshInstance3D in u.find_children("*", "MeshInstance3D", true, false):
		var n := String(m.name).to_lower()
		for k: String in ["chain", "pedal", "peg", "crank", "glove", "hair", "skin", "shoes"]:
			if n.contains(k): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if u != player: m.visibility_range_end = 110.0

func _signals() -> void:
	var b := player.bmx
	var t := player.tricks
	t.trick.connect(func(n: String, p: int, m: int, tot: int) -> void:
		hud.show_trick(n, p, m, tot)
		if p >= 300:
			crowd.shout(b.global_position, "cheer", 16.0, 0.55))
	t.combo_ended.connect(func(n: PackedStringArray, s: int, ok: bool) -> void:
		hud.end_combo(n, s, ok)
		if ok and s > 1200: crowd.shout(b.global_position, "cheer", 24.0, 0.9))
	t.record.connect(func(k: String, v: float) -> void:
		if k == "jump" and v > 6.0: hud.say("", "Longest jump: %.1f m" % v, 2.0))
	b.popped.connect(func(p: float) -> void:
		sound.play("pop", b.global_position, -3.0 + p * 3.0, 1.1 - p * 0.15)
		buzz(0.2, 0.35 * p, 0.08))
	b.landed.connect(func(i: Dictionary) -> void:
		var h: float = clampf(b.air_time, 0.1, 1.2)
		sound.play("land%d" % (randi() % 3), b.global_position, -10.0 + h * 11.0, 1.1 - h * 0.15)
		if b.wet > 0.4: sound.play("splash", b.global_position, -6.0)
		buzz(0.25 + 0.4 * h, 0.7 * h, 0.12 + 0.1 * h)
		cam.shake(h * 0.6))
	b.grind_started.connect(func(k: String) -> void:
		sound.play("grind_on", b.global_position, 0.0, randf_range(0.95, 1.1) * (0.7 if k == "ledge" else 1.0))
		buzz(0.5, 0.3, 0.1))
	b.impact.connect(func(s: float, _k: String) -> void:
		if s > 1.5:
			sound.play("prop_metal", b.global_position, -14.0 + minf(s, 6.0) * 2.0)
			buzz(0.4, clampf(s / 6.0, 0, 1), 0.12))
	player.crashed.connect(func(_r: String) -> void:
		sound.play("crash_bike", b.global_position, 2.0)
		sound.play("crash_body", b.global_position, 1.0)
		buzz(1.0, 1.0, 0.35)
		cam.shake(1.0)
		crowd.shout(b.global_position, "flinch", 14.0, 0.8)
		if randf() < 0.8:
			get_tree().create_timer(1.1).timeout.connect(func() -> void: sound.say("crash", _nearest_person())))
	player.recovered.connect(func() -> void: pass)
	crowd.reacted.connect(func(k: String, at: Vector3) -> void:
		if k == "cheer": sound.say("cheer", _nearest_person())
		elif k == "near_miss": sound.say("miss", at))
	traffic.horn.connect(func(at: Vector3, k: String) -> void: sound.play("horn_bus" if k in ["bus", "van"] else "horn_car", at + Vector3.UP, 2.0, randf_range(0.94, 1.06), 9.0, "City"))
	traffic.near_miss.connect(func(k: String) -> void:
		t.add("Close call: %s" % k, 200))
	challenges.started.connect(func(n: String, l: String) -> void:
		hud.say(n, l, 4.5)
		sound.ui("select")
		if challenges.current >= 0:
			set_weather(Challenges.LIST[challenges.current].wx)
			cam.snap()
			crowd.fill(b.global_position))
	challenges.stepped.connect(func(_d: int, _t: int) -> void: sound.ui("done"))
	challenges.finished.connect(func(n: String, won: bool, s: float, best: bool) -> void:
		hud.say(n if won else "Out of time", ("%.1f seconds%s" % [s, ", a new best" if best else ""]) if won else "D-pad right starts the next one", 4.5)
		sound.ui("done" if won else "fail")
		save())

func _nearest_person() -> Vector3:
	var p := focus()
	var o := p
	var d := 1e9
	for g in crowd.agents:
		var k := g.pos.distance_squared_to(p)
		if k < d:
			d = k
			o = g.pos
	return o

func buzz(weak: float, strong: float, secs: float) -> void:
	if cfg.vibration > 0.0:
		Input.start_joy_vibration(0, clampf(weak * cfg.vibration, 0, 1), clampf(strong * cfg.vibration, 0, 1), secs)

func focus() -> Vector3:
	if replay.active:
		return replay.centre()
	return walker.global_position if player.on_foot else player.bmx.global_position

# ---------------------------------------------------------------- frame

func _physics_process(dt: float) -> void:
	if get_tree().paused and not replay.active:
		return
	var b := player.bmx
	if not get_tree().paused:
		if auto.is_empty():
			if player.on_foot or at_title: b.input.clear()
			else: b.input.read_player()
		b.wet = weather.wetness * (0.0 if weather.covered(b.global_position) else 1.0)
		if player.on_foot and auto.is_empty():
			walker.tick(dt, RideInput._stick(&"steer_left", &"steer_right", &"lean_fwd", &"lean_back"), Input.is_action_pressed(&"sprint") or Input.is_action_pressed(&"pedal"), _foot_yaw)
		var all: Array = [focus()]
		for r in riders: all.append(r.bmx.global_position)
		for i in riders.size():
			var o := all.duplicate()
			o.remove_at(i + 1)
			brains[i].tick(dt, o)
			riders[i].bmx.wet = weather.wetness * (0.0 if weather.covered(riders[i].bmx.global_position) else 1.0)
		challenges.tick(dt)
		_people_contact(dt)
	traffic.tick(dt)

func _people_contact(dt: float) -> void:
	_ped_t -= dt
	var b := player.bmx
	if player.crash_time > 0.0 or player.on_foot or b.speed < 3.2 or _ped_t > 0.0:
		return
	for g in crowd.agents:
		var r := g.pos - b.global_position
		if absf(r.y) < 1.2 and Vector2(r.x, r.z).length() < 0.46 and r.dot(b.linear_velocity) > 0.0:
			_ped_t = 1.0
			crowd._mood(g, "flinch", 1.6)
			g.side = 1.6 * signf(r.dot(Crowd._right(g.yaw)) + 0.01)
			if b.speed > 5.5: b.bail("Pedestrian")
			else: b.linear_velocity *= 0.35
			sound.say("miss", g.pos)
			return

func _process(dt: float) -> void:
	traffic.night = weather.night
	if auto.is_empty():
		_steady(dt)
	var paused := get_tree().paused
	if not paused or replay.active:
		crowd.tick(dt, cam)
	traffic.draw_tick(cam)
	if replay.active:
		replay.tick(dt)
		if cam.mode == 0: cam.film(replay.t, replay.length(), replay.centre(), replay.velocity())
		else: _orbit_replay(dt)
	elif photo:
		_photo(dt)
	elif at_title:
		_title_view(dt)
	elif not auto.has("cam"):
		var lk := Vector2.ZERO
		if not paused:
			# the right stick is for tricks, so it moves the camera only on foot
			if player.on_foot:
				lk = RideInput._stick(&"trick_left", &"trick_right", &"trick_up", &"trick_down")
				_follow_foot(dt, lk)
			else:
				cam.follow(dt, Vector2.ZERO)
	if not paused:
		replay.capture(dt)
	_effects()
	weather.follow(cam, focus(), dt)
	sound.tick(dt, cam)

func _follow_foot(dt: float, lk: Vector2) -> void:
	_foot_yaw -= lk.x * dt * 2.6
	var c := walker.global_position + Vector3.UP * 1.45
	var goal := c + Vector3(sin(_foot_yaw), 0.18 - lk.y * 0.5, cos(_foot_yaw)) * 3.1
	var q := PhysicsRayQueryParameters3D.create(c, goal, 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h: goal = h.position + (c - h.position).normalized() * 0.2
	cam.global_position = cam.global_position.lerp(goal, 1.0 - exp(-10.0 * dt))
	cam.look_at(c)
	cam.yaw = _foot_yaw
	cam.fov = lerpf(cam.fov, 60.0, 0.1)

func _orbit_replay(dt: float) -> void:
	_foot_yaw += dt * 0.35 + Input.get_joy_axis(0, JOY_AXIS_RIGHT_X) * dt * 2.0 * float(absf(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)) > 0.15)
	var c := replay.centre()
	cam.global_position = c + Vector3(sin(_foot_yaw), 0.12, cos(_foot_yaw)) * (2.4 if cam.mode != 4 else 1.5)
	cam.look_at(c)
	cam.fov = 100.0 if cam.mode == 4 else 52.0

func _photo(dt: float) -> void:
	var mv := RideInput._stick(&"steer_left", &"steer_right", &"lean_fwd", &"lean_back")
	var lk := RideInput._stick(&"trick_left", &"trick_right", &"trick_up", &"trick_down")
	var up := Input.get_action_strength(&"mod_right") - Input.get_action_strength(&"mod_left")
	cam.fly(dt, mv, lk, up, Input.is_action_pressed(&"sprint"))
	cam.fov = clampf(cam.fov + (Input.get_action_strength(&"spin_left") - Input.get_action_strength(&"spin_right")) * dt * 40.0, 12.0, 110.0)

# ---------------------------------------------------------------- small effects

func _emitter(n: int, life: float, tex_size: float, col: Color, add: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = life
	p.local_coords = false
	p.emitting = false
	p.visibility_aabb = AABB(Vector3(-8, -4, -8), Vector3(16, 10, 16))
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tex_size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if add else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = col
	m.vertex_color_use_as_albedo = true
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	m.albedo_texture = g
	q.material = m
	p.draw_pass_1 = q
	add_child(p)
	return p

func _particles() -> void:
	spray = _emitter(360, 0.42, 0.05, Color(0.80, 0.86, 0.92, 0.30), false)
	# thin droplets drawn along their path, not round beads
	spray.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	(spray.draw_pass_1 as QuadMesh).size = Vector2(0.010, 0.07)
	((spray.draw_pass_1 as QuadMesh).material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	((spray.draw_pass_1 as QuadMesh).material as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	var a := ParticleProcessMaterial.new()
	a.direction = Vector3(0, 0.9, 1)
	a.spread = 16.0
	a.initial_velocity_min = 1.0
	a.initial_velocity_max = 3.2
	a.scale_min = 0.4
	a.scale_max = 1.6
	spray.process_material = a
	sparks = _emitter(90, 0.35, 0.022, Color(1.0, 0.72, 0.30, 1.0), true)
	var s := ParticleProcessMaterial.new()
	s.direction = Vector3(0, 0.6, 1)
	s.spread = 32.0
	s.initial_velocity_min = 1.0
	s.initial_velocity_max = 4.0
	s.scale_min = 0.4
	s.scale_max = 1.3
	sparks.process_material = s

func _effects() -> void:
	var b := player.bmx
	var on := b.mode == Bmx.Mode.GROUND and player.crash_time <= 0.0 and not player.on_foot
	spray.emitting = on and b.wet > 0.35 and b.speed > 2.5
	spray.amount_ratio = clampf(b.speed / 9.0, 0.1, 1.0) * clampf(b.wet, 0.0, 1.0)
	spray.global_transform = Transform3D(b.global_basis, b.global_transform * Vector3(0, 0.06, 0.62))
	var gr := b.mode == Bmx.Mode.GRIND and String(b.grind.get("kind", "")) != "ledge"
	sparks.emitting = gr and b.speed > 1.5
	sparks.global_transform = Transform3D(b.global_basis, b.global_transform * Vector3(0, 0.14, 0.40))
	if b.mode == Bmx.Mode.GRIND and not get_tree().paused:
		buzz(0.22, 0.06, 0.06)

# ---------------------------------------------------------------- buttons

func _unhandled_input(e: InputEvent) -> void:
	if e.is_echo() or not auto.is_empty():
		return
	if at_title:
		if _title_t < 0.8:      # presses from the time the game loaded
			return
		if e.is_action_pressed(&"pause"):
			leave_title()
			pause()
		elif e.is_action_pressed(&"pedal") or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A) \
				or (e is InputEventKey and e.pressed and e.physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
			leave_title()
		return
	if hud.big.visible:
		if e.is_action_pressed(&"map") or e.is_action_pressed(&"brake_front") or e.is_action_pressed(&"pause"):
			hud.big.visible = false
			get_tree().paused = false
		return
	if photo:
		if e.is_action_pressed(&"pedal"): _snap()
		elif e.is_action_pressed(&"weather_next") or e.is_action_pressed(&"brake_rear"): next_weather()
		elif e.is_action_pressed(&"brake_front") or e.is_action_pressed(&"pause") or e.is_action_pressed(&"photo"):
			photo = false
			hud.help.text = ""
			resume()
		return
	if replay.active:
		if e.is_action_pressed(&"pedal"): replay.paused = not replay.paused
		elif e.is_action_pressed(&"brake_rear"): replay.speed = {1.0: 0.35, 0.35: 0.12}.get(replay.speed, 1.0)
		elif e.is_action_pressed(&"camera"): cam.mode = {0: 1, 1: 4}.get(cam.mode, 0)
		elif e.is_action_pressed(&"brake_front") or e.is_action_pressed(&"pause") or e.is_action_pressed(&"replay"): end_replay()
		return
	if e.is_action_pressed(&"pause"): pause()
	elif e.is_action_pressed(&"camera"):
		cam.mode = (cam.mode + 1) % CameraRig.MODES.size()
		cfg.camera = cam.mode
		cam.snap()
		hud.say("", cam.label() + " camera", 1.2)
	elif e.is_action_pressed(&"marker_set"):
		if not player.on_foot and player.crash_time <= 0.0:
			player.marker = player.safe_xf if not player.bmx.is_grounded() else Transform3D(Basis(Vector3.UP, player.bmx.global_rotation.y), player.bmx.global_position + Vector3.UP * 0.06)
			hud.say("", "Marker set", 1.0)
			sound.ui("select")
	elif e.is_action_pressed(&"marker_go"): to_marker()
	elif e.is_action_pressed(&"challenge_next"): challenges.start(challenges.current + 1 if challenges.current + 1 < Challenges.LIST.size() else -1)
	elif e.is_action_pressed(&"challenge_prev"): challenges.start(challenges.current - 1)
	elif e.is_action_pressed(&"map"):
		hud.big.visible = true
		get_tree().paused = true
	elif e.is_action_pressed(&"replay"): start_replay()
	elif e.is_action_pressed(&"hud_toggle"): hud.hidden = not hud.hidden
	elif e.is_action_pressed(&"photo"): start_photo()
	elif e.is_action_pressed(&"weather_next"): next_weather()
	elif e.is_action_pressed(&"mount"): mount()

func to_marker() -> void:
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	player.reset_to_marker()
	world.tidy(focus())
	cam.snap()

func mount() -> void:
	if player.crash_time > 0.0:
		player.recover()
		return
	if not player.on_foot:
		if player.bmx.speed < 3.5 and player.bmx.is_grounded():
			walker.process_mode = Node.PROCESS_MODE_INHERIT
			_foot_yaw = cam.yaw
			player.step_off()
			walker.begin(player)
	elif walker.global_position.distance_to(player.bike.global_position) < 2.4:
		walker.process_mode = Node.PROCESS_MODE_DISABLED
		player.step_on(walker.yaw)
		cam.snap()
	else:
		hud.say("", "Go back to the bike to pick it up, or press D-pad down", 2.0)

func pause() -> void:
	get_tree().paused = true
	hud.show_menu("Paused", _main_menu())

func resume() -> void:
	hud.close_menu()
	get_tree().paused = false
	save()

func start_replay() -> void:
	if player.on_foot or not replay.start():
		return
	get_tree().paused = true
	cam.replay_shot = -1
	cam.mode = 0
	cam._hide_head(false)
	hud.help.text = "Cross: pause     Square: slow motion     R3: camera     Circle: back"

func end_replay() -> void:
	replay.active = false
	hud.help.text = ""
	cam.mode = cfg.camera
	cam.snap()
	get_tree().paused = false

func start_photo() -> void:
	hud.close_menu()
	photo = true
	get_tree().paused = true
	cam._hide_head(false)
	hud.help.text = "Cross: take the picture     L1 R1: zoom     L2 R2: down, up     Square: weather     Circle: back"

func _snap() -> void:
	hud.visible = false
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("user://photos")
	var f := "user://photos/%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	get_viewport().get_texture().get_image().save_png(f)
	hud.visible = true
	hud.help.text = "Saved: %s" % ProjectSettings.globalize_path(f)
	sound.ui("done")

func next_weather() -> void:
	set_weather(Weather.ORDER[(Weather.ORDER.find(weather.current) + 1) % Weather.ORDER.size()])

func set_weather(n: String) -> void:
	weather.apply(n)
	cfg.weather = n
	crowd.density = int([70, 130, 190][cfg.people] * ({"rain": 0.6, "wetnight": 0.6, "night": 0.7, "fog": 0.7}.get(n, 1.0)))
	_quality()

# ---------------------------------------------------------------- menus

func _pick(key: String, list: Array, after: Callable) -> Array:
	return [func() -> String: return String(list[cfg[key]] if not list[cfg[key]] is Array else list[cfg[key]][0]), func(d: int) -> void:
		cfg[key] = wrapi(cfg[key] + d, 0, list.size())
		after.call()]

func _slide(key: String, after: Callable) -> Array:
	return [func() -> String: return "%d%%" % int(round(cfg[key] * 100)), func(d: int) -> void:
		cfg[key] = clampf(snappedf(cfg[key] + d * 0.05, 0.05), 0.0, 1.0)
		after.call()]

func _main_menu() -> Array:
	return [["Ride", null, null, resume], ["Challenges", null, null, func() -> void: hud.show_menu("Challenges", _challenge_menu())],
		["Weather", func() -> String: return weather.current.capitalize() if weather.current != "wetnight" else "Rain at night", func(d: int) -> void: set_weather(Weather.ORDER[wrapi(Weather.ORDER.find(weather.current) + d, 0, Weather.ORDER.size())]), null],
		["Bike workshop", null, null, func() -> void: hud.show_menu("Workshop", _bike_menu())], ["Clothes", null, null, func() -> void: hud.show_menu("Clothes", _wear_menu())],
		["Replay", null, null, func() -> void:
			hud.close_menu()
			get_tree().paused = false
			start_replay()], ["Photo mode", null, null, start_photo],
		["Riding assistance"] + _slide("assist", apply_ride) + [null],
		["Settings", null, null, func() -> void: hud.show_menu("Settings", _settings_menu())], ["Controls", null, null, func() -> void: hud.show_menu("Controls", _control_menu())],
		["Quit", null, null, func() -> void:
			save()
			get_tree().quit()]]

func _challenge_menu() -> Array:
	var o := []
	for i in Challenges.LIST.size():
		var n: String = Challenges.LIST[i].name
		o.append([n, func() -> String: return "best %.1f s" % challenges.best[n] if challenges.best.has(n) else "", null, func() -> void:
			resume()
			challenges.start(i)])
	o.append(["Free ride", null, null, func() -> void:
		resume()
		challenges.start(-1)])
	return o

func _settings_menu() -> Array:
	return [["Graphics"] + _pick("quality", QUALITY, _quality) + [null], ["Hold the frame rate", func() -> String: return "On" if cfg.steady else "Off", func(_d: int) -> void:
		cfg.steady = not cfg.steady
		_quality(), null], ["People"] + _pick("people", ["Few", "Normal", "Many"], func() -> void: set_weather(weather.current)) + [null],
		["Traffic (after restart)"] + _pick("cars", ["Light", "Normal", "Heavy"], func() -> void: pass) + [null],
		["Music"] + _slide("music", _volumes) + [null], ["Track", func() -> String: return Sound.TRACKS[sound.track][0], func(d: int) -> void: sound.next_track(d), null],
		["Bike sound"] + _slide("sfx", _volumes) + [null], ["City sound"] + _slide("city", _volumes) + [null], ["Vibration"] + _slide("vibration", func() -> void: buzz(0.5, 0.5, 0.15)) + [null],
		["Steering sensitivity", func() -> String: return "%d%%" % int(round(RideInput.sensitivity * 100)), func(d: int) -> void: RideInput.sensitivity = clampf(RideInput.sensitivity + d * 0.05, 0.5, 1.5), null],
		["Stick dead zone", func() -> String: return "%d%%" % int(round(RideInput.deadzone * 100)), func(d: int) -> void: RideInput.deadzone = clampf(RideInput.deadzone + d * 0.01, 0.02, 0.4), null],
		["Small map", func() -> String: return "On" if cfg.minimap else "Off", func(_d: int) -> void:
			cfg.minimap = not cfg.minimap
			hud.minimap = cfg.minimap, null],
		["Riding display", func() -> String: return "Off" if hud.hidden else "On", func(_d: int) -> void: hud.hidden = not hud.hidden, null]]

const PAD := {0: "Cross", 1: "Circle", 2: "Square", 3: "Triangle", 4: "Create", 6: "Options", 7: "L3", 8: "R3", 9: "L1", 10: "R1", 11: "D-pad up", 12: "D-pad down", 13: "D-pad left", 14: "D-pad right", 20: "Touchpad"}
const ACTIONS := {"pedal": "Pedal", "brake_rear": "Rear brake", "brake_front": "Front brake", "mount": "Get off, get on", "spin_left": "Spin left", "spin_right": "Spin right", "sprint": "Sprint", "camera": "Camera", "marker_set": "Set marker", "marker_go": "Return to marker", "map": "Map", "replay": "Replay"}

func _control_menu() -> Array:
	var o := []
	for a: String in ACTIONS:
		o.append([ACTIONS[a], func() -> String:
			for e in InputMap.action_get_events(a):
				if e is InputEventJoypadButton: return PAD.get(e.button_index, "Button %d" % e.button_index)
			return "none", null, func() -> void:
				hud.waiting = a
				hud._paint()])
	return o

func _bike_menu() -> Array:
	var o := [["Frame colour", func() -> String: return Wardrobe.FRAMES[cfg.paint[0]][0], func(d: int) -> void:
		cfg.paint[0] = wrapi(cfg.paint[0] + d, 0, Wardrobe.FRAMES.size())
		apply_look(), null], ["Tyre colour", func() -> String: return Wardrobe.RUBBER[cfg.paint[1]][0], func(d: int) -> void:
		cfg.paint[1] = wrapi(cfg.paint[1] + d, 0, Wardrobe.RUBBER.size())
		apply_look(), null]]
	for k: String in PARTS:
		o.append([PARTS[k][0], func() -> String: return PARTS[k][1][cfg.parts.get(k, 0)][0], func(d: int) -> void:
			cfg.parts[k] = wrapi(cfg.parts.get(k, 0) + d, 0, PARTS[k][1].size())
			apply_ride(), null])
	return o

func _wear_menu() -> Array:
	var o := []
	var l := [["Top", Wardrobe.TOPS], ["Trousers", Wardrobe.LEGS], ["Head", Wardrobe.HEADS]]
	for i in 3:
		o.append([l[i][0], func() -> String: return l[i][1][cfg.wear[i]][0], func(d: int) -> void:
			cfg.wear[i] = wrapi(cfg.wear[i] + d, 0, l[i][1].size())
			apply_look(), null])
	return o

# ---------------------------------------------------------------- settings

func apply_all() -> void:
	set_weather(cfg.weather)
	apply_ride()
	apply_look()
	_volumes()
	hud.minimap = cfg.minimap

func apply_look() -> void:
	Wardrobe.wear(player, cfg.wear[0], cfg.wear[1], cfg.wear[2])
	Wardrobe.bike(player, cfg.paint[0], cfg.paint[1])

func apply_ride() -> void:
	for k: String in player.bmx.assist:
		player.bmx.assist[k] = cfg.assist
	for k: String in PARTS:
		player.bmx.setup.merge(PARTS[k][1][cfg.parts.get(k, 0)][1], true)

func _volumes() -> void:
	sound.set_volume("Music", cfg.music)
	sound.set_volume("SFX", cfg.sfx)
	sound.set_volume("City", cfg.city)

## Holds the frame rate: lowers the 3D resolution when frames come late and raises it again when there is room.
func _steady(dt: float) -> void:
	if not cfg.steady or dt > 0.2:
		return
	_fr_t += dt
	_fr_n += 1
	if _fr_t < 1.0:
		return
	var ms := _fr_t / _fr_n * 1000.0
	_fr_t = 0.0
	_fr_n = 0
	var top: float = QUALITY[cfg.quality][1]
	if ms > 18.2 and _scale > 0.42:
		_scale_bad = _scale
		_scale = maxf(_scale - (0.06 if ms > 23.0 else 0.03), 0.42)
		_good = 0
	elif ms < 17.1:
		_good += 1
		# wait longer before it returns to a size that was too slow
		if _good > (6 if _scale + 0.03 < _scale_bad else 25) and _scale < top:
			_scale = minf(_scale + 0.03, top)
			_good = 0
	if not is_equal_approx(get_viewport().scaling_3d_scale, _scale):
		get_viewport().scaling_3d_scale = _scale

func _quality() -> void:
	var q: Array = QUALITY[cfg.quality]
	_scale = q[1]
	_scale_bad = 9.0
	get_viewport().scaling_3d_scale = _scale
	weather.env.ssr_enabled = weather.wetness > 0.2 and (q[2] or weather.night > 0.9)
	weather.env.ssao_enabled = q[2]
	weather.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q[3] > 3 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	weather.sun.directional_shadow_split_1 = 0.06 if q[3] > 3 else 0.16
	weather.sun.directional_shadow_max_distance = 50.0 + 20.0 * q[3]
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096][cfg.quality], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][cfg.quality])
	weather.lamp_max = int(q[4])

func save() -> void:
	RideInput.save_sticks()
	var f := ConfigFile.new()
	for k: String in cfg:
		f.set_value("s", k, cfg[k])
	f.set_value("s", "times", challenges.best)
	f.set_value("s", "records", player.tricks.best)
	f.save(SAVE)

func _load() -> void:
	var f := ConfigFile.new()
	if "shots" in OS.get_cmdline_user_args() or f.load(SAVE) != OK:
		return
	for k: String in cfg:
		cfg[k] = f.get_value("s", k, cfg[k])
	challenges.best = f.get_value("s", "times", {})

func spot(n: String, yaw := INF) -> Transform3D:
	var s: Array = world.spots[n]
	return Transform3D(Basis(Vector3.UP, s[3] if yaw == INF else yaw), Vector3(s[0], s[1] + 0.05, s[2]))
