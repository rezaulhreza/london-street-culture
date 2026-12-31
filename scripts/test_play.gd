extends Node
## Rides the real district without a window and logs what happens.
## godot --headless --fixed-fps 60 --path . -- shots - golden play      (see shots.gd)
var m: Node3D
var log_: Array = []

func go(main: Node3D) -> void:
	m = main
	m.crowd.density = 0
	m.crowd.fill(Vector3.ZERO)
	var b: Bmx = m.player.bmx
	b.bailed.connect(func(r: String, v: Vector3, _w: Vector3) -> void: log_.append("BAIL %s v=%.1f at %s" % [r, v.length(), b.global_position.snappedf(0.1)]))
	b.grind_started.connect(func(k: String) -> void: log_.append("grind %s" % k))
	b.grind_ended.connect(func() -> void: log_.append("grind end %s" % b.global_position.snappedf(0.1)))
	b.landed.connect(func(i: Dictionary) -> void: log_.append("land air %.2f %s" % [b.air_time, str(i).left(150)]))
	var T := [
		["rail straight", Vector3(-32.0, 3.05, 49), 0.0, 6.5, [[92, 0, -1], [8, 0, 1], [330, 0, 0]]],
		["rail slow", Vector3(-39.0, 3.05, 47), 0.0, 4.5, [[95, 0, -1], [8, 0, 1], [330, 0, 0]]],
		["rail hop out", Vector3(-25.0, 3.05, 49), 0.0, 6.5, [[92, 0, -1], [8, 0, 1], [40, 0, -1], [8, 0, 1], [250, 0, 0]]],
		["stairs roll", Vector3(-35.5, 3.05, 48), 0.0, 5.0, [[420, 0, 0]]],
		["stairs jump", Vector3(-35.5, 3.05, 49.5), 0.0, 9.0, [[92, 0, -1], [8, 0, 1], [250, 0, 0]]],
		["hubba", Vector3(-45.7, 3.05, 49), 0.0, 6.5, [[92, 0, -1], [8, 0, 1], [330, 0, 0]]],
		["funbox", Vector3(38, 0.05, 28.5), -PI / 2, 7.5, [[420, 0, 0]]],
		["quarter", Vector3(85, 0.8, 32), -PI / 2, 7.5, [[420, 0, 0]]],
		["ledge", Vector3(-20, 3.05, 56.4), PI / 2, 6.0, [[70, 0, -1], [8, 0, 1], [300, 0, 0]]],
		["flat rail", Vector3(24, 0.05, 29.0), -PI / 2, 6.0, [[70, 0, -1], [8, 0, 1], [300, 0, 0]]]]
	var only := OS.get_cmdline_user_args().size() > 4
	if only:      # how early or late can the hop be: handrail at 6.5 and 5 m/s
		T.clear()
		for v: float in [float(OS.get_cmdline_user_args()[4])]:
			for k in 6:
				var z := 41.0 + k * 0.6 + v * 0.83
				T.append(["hop %.1f m before, %.1f" % [z - v * 0.83 - 40.3, v], Vector3(-32.0, 3.05, z), 0.0, v, [[92, 0, -1], [8, 0, 1], [150, 0, 0]]])
	for t: Array in T:
		log_.clear()
		m.auto = {"on": true}
		var i: RideInput = b.input
		i.clear()
		var bas := Basis(Vector3.UP, t[2])
		m.player.place(Transform3D(bas, t[1]), -bas.z * t[3])
		for s: Array in t[4]:
			i.trick = Vector2(s[1], s[2])
			for k in s[0]:
				await get_tree().physics_frame
		print("%-14s end v=%.1f at %s\n     %s" % [t[0], b.speed, b.global_position.snappedf(0.1), "\n     ".join(log_)])
	if only: return
	m.crowd.density = 130
	m.crowd.fill(Vector3(-20, 3, 50))
	for i in 30: await get_tree().process_frame
	for e: Array in [["crowd", func() -> void: m.crowd.tick(0.016, m.cam)], ["traffic", func() -> void: m.traffic.tick(0.008)], ["traffic draw", func() -> void: m.traffic.draw_tick(m.cam)], ["sound", func() -> void: m.sound.tick(0.016, m.cam)], ["hud", func() -> void: m.hud._process(0.016)], ["weather", func() -> void: m.weather.follow(m.cam, Vector3.ZERO, 0.016)], ["replay", func() -> void: m.replay.capture(0.02)], ["rider", func() -> void: m.player._process(0.016)], ["effects", func() -> void: m._effects()]]:
		var best := 1e9
		for k in 25:
			var t0 := Time.get_ticks_usec()
			e[1].call()
			best = minf(best, Time.get_ticks_usec() - t0)
		print("%-13s %.2f ms" % [e[0], best / 1000.0])
