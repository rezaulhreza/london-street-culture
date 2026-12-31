class_name Sound
extends Node3D
## Mixes the bicycle, the city, voices and the soundtrack.
const A := "res://assets/audio/"
const TRACKS := [["Two Step at Dusk", "m_garage"], ["Wet Tarmac", "m_dnb"], ["Night Bus Riddim", "m_grime"]]
const LOOPS := {"roll": "SFX", "roll_wet": "SFX", "freehub": "SFX", "chain": "SFX", "skid": "SFX", "brake": "SFX", "grind_metal": "SFX", "grind_stone": "SFX", "tyres": "SFX", "city": "City", "babble": "City", "rain": "City", "river": "City"}
const COUNT := {"cheer": 10, "miss": 8, "crash": 7}
var loops := {}
var pool: Array[AudioStreamPlayer3D] = []
var engines: Array = []
var music := AudioStreamPlayer.new()
var track := 0
var world: World
var weather: Weather
var traffic: Traffic
var crowd: Crowd
var player: RiderUnit
var volume := {"Master": 1.0, "Music": 0.6, "SFX": 1.0, "City": 0.8}
var _say := 0.0
var _chime := 50.0
var _verb := AudioEffectReverb.new()
var _pool_i := 0
var _cache := {}

func _s(n: String, loop := false) -> AudioStream:
	if not _cache.has(n):
		var st: AudioStreamOggVorbis = load(A + n + ".ogg")
		st.loop = loop
		_cache[n] = st
	return _cache[n]

func setup() -> void:
	for b: String in ["Music", "SFX", "City"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_verb.room_size = 0.62
	_verb.damping = 0.35
	_verb.wet = 0.04
	AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), _verb)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for k: String in LOOPS:
		var p := AudioStreamPlayer.new()
		p.stream = _s(k, true)
		p.bus = LOOPS[k]
		p.volume_db = -80
		add_child(p)
		loops[k] = p
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.max_distance = 70.0
		p.unit_size = 5.0
		add_child(p)
		pool.append(p)
	for i in 6:
		var p := AudioStreamPlayer3D.new()
		p.bus = "City"
		p.unit_size = 4.5
		p.max_distance = 60.0
		p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
		add_child(p)
		engines.append([p, null])
	music.bus = "Music"
	add_child(music)
	music.finished.connect(next_track.bind(1))
	for k: String in volume:
		set_volume(k, volume[k])

func set_volume(bus: String, v: float) -> void:
	volume[bus] = v
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.0001)))
	AudioServer.set_bus_mute(i, v <= 0.001)

func next_track(d: int) -> void:
	track = wrapi(track + d, 0, TRACKS.size())
	music.stream = _s(TRACKS[track][1], false)
	music.play()

func play(n: String, at: Vector3, vol := 0.0, pitch := 1.0, size := 5.0, bus := "SFX") -> void:
	_pool_i = (_pool_i + 1) % pool.size()
	var p := pool[_pool_i]
	p.stream = _s(n)
	p.bus = bus
	p.global_position = at
	p.volume_db = vol
	p.pitch_scale = pitch
	p.unit_size = size
	p.max_distance = size * 16.0
	p.play()

func ui(n: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = _s(n)
	p.bus = "SFX"
	p.volume_db = -6
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func say(kind: String, at: Vector3) -> void:
	if _say > 0.0:
		return
	_say = randf_range(1.6, 3.2)
	play("v_%s%d" % [kind, randi() % COUNT[kind]], at + Vector3.UP * 1.6, 2.0, randf_range(0.94, 1.07), 4.0)

func _loop(k: String, v: float, pitch := 1.0) -> void:
	var p: AudioStreamPlayer = loops[k]
	var goal := linear_to_db(clampf(v, 0.0001, 1.5))
	p.volume_db = lerpf(p.volume_db, goal, 0.35) if goal > -60 else move_toward(p.volume_db, -80.0, 6.0)
	p.pitch_scale = clampf(pitch, 0.3, 2.5)
	if p.volume_db > -58.0:
		if not p.playing: p.play(randf() * 1.5)
	elif p.playing:
		p.stop()

func tick(dt: float, cam: Camera3D) -> void:
	_say -= dt
	var b := player.bmx
	var g := b.mode == Bmx.Mode.GROUND and player.crash_time <= 0.0 and not player.on_foot
	var riding := not player.on_foot and player.crash_time <= 0.0
	var sp := b.speed if riding else 0.0
	var k := clampf(sp / 11.0, 0.0, 1.0)
	var wet := clampf(b.wet * 1.4, 0.0, 1.0)
	var rough: float = {"smooth": 0.45, "asphalt": 0.9, "paving": 0.8, "cobble": 1.5, "wood": 1.0, "grass": 0.6}.get(b.surface, 0.8)
	_loop("roll", (0.7 * k * rough * (1.0 - 0.6 * wet)) if g else 0.0, 0.6 + k * 0.75)
	_loop("roll_wet", (0.8 * k * wet) if g else 0.0, 0.7 + k * 0.6)
	_loop("tyres", clampf(sp / 13.0 - 0.25, 0.0, 1.0) * 0.5 if riding else 0.0, 0.8 + k * 0.5)
	var coast: bool = riding and not b.input.pedal and sp > 0.7
	_loop("freehub", (0.34 if b.mode == Bmx.Mode.GROUND else 0.24) if coast else 0.0, clampf(sp / 5.5, 0.35, 2.4))
	_loop("chain", clampf(absf(b.crank_vel) / 14.0, 0.0, 1.0) * 0.5 if riding and b.input.pedal else 0.0, clampf(absf(b.crank_vel) / 9.0, 0.6, 1.8))
	_loop("skid", clampf(maxf(absf(b.w_slip[1]), 1.0 if b.sliding else 0.0), 0.0, 1.0) * clampf(sp / 5.0, 0.0, 1.0) * (0.55 if wet < 0.5 else 0.25) if g and (b.sliding or b.w_locked[1]) and sp > 1.0 else 0.0, 0.8 + k * 0.4)
	_loop("brake", maxf(b.input.brake_front, b.input.brake_rear) * 0.22 if g and sp > 1.0 and not b.w_locked[1] else 0.0, 0.8 + k * 0.5)
	var gr := b.mode == Bmx.Mode.GRIND and riding
	var metal: bool = gr and String(b.grind.get("kind", "rail")) != "ledge"
	_loop("grind_metal", clampf(sp / 5.0, 0.3, 1.0) * 0.8 if metal else 0.0, 0.8 + k * 0.5)
	_loop("grind_stone", clampf(sp / 5.0, 0.3, 1.0) * 0.8 if gr and not metal else 0.0, 0.8 + k * 0.5)
	# ---- city bed
	var p := cam.global_position
	var under := weather.covered(p)
	_verb.wet = lerpf(_verb.wet, 0.34 if under else 0.035, 1.0 - exp(-4.0 * dt))
	_loop("city", 0.42 if not under else 0.25)
	_loop("river", clampf(1.0 - absf(p.z + 8.0) / 40.0, 0.0, 1.0) * clampf(1.0 - p.y / 25.0, 0.0, 1.0) * 0.55)
	_loop("rain", weather.rain * (0.75 if not under else 0.35))
	var n := 0
	for a in crowd.agents:
		if a.pos.distance_squared_to(p) < 260.0: n += 1
	_loop("babble", clampf(n / 22.0, 0.0, 1.0) * 0.4)
	_engines(p)
	_chime -= dt
	if _chime < 0.0:
		_chime = 210.0
		play("chime", Vector3(-226, 60, -168), 6.0, 1.0, 60.0, "City")

func _engines(p: Vector3) -> void:
	var near := traffic.cars.duplicate()
	near.sort_custom(func(a: Traffic.Car, b: Traffic.Car) -> bool: return a.pos.distance_squared_to(p) < b.pos.distance_squared_to(p))
	near = near.slice(0, engines.size())
	for e: Array in engines:
		if e[1] != null and not e[1] in near:
			e[1] = null
			e[0].stop()
	for c: Traffic.Car in near:
		var slot: Array = []
		for e: Array in engines:
			if e[1] == c: slot = e
		if slot.is_empty():
			for e: Array in engines:
				if e[1] == null:
					slot = e
					break
			if slot.is_empty(): continue
			slot[1] = c
			var siren: bool = c.kind == "police" and fposmod(traffic.clock, 70.0) < 25.0
			slot[0].stream = _s("siren" if siren else {"bus": "eng_bus", "taxi": "eng_taxi", "van": "eng_taxi", "moto": "eng_moto"}.get(c.kind, "eng_car"), true)
			slot[0].play(randf() * 2.0)
		var pl: AudioStreamPlayer3D = slot[0]
		pl.global_position = c.pos + Vector3.UP
		pl.pitch_scale = 0.8 + fposmod(c.v / 4.2, 1.0) * 0.45 + minf(c.v / 14.0, 0.5) + clampf(c.acc, 0.0, 2.0) * 0.06
		pl.volume_db = -9.0 + clampf(c.acc, 0.0, 2.0) * 2.0 + minf(c.v * 0.3, 3.0)
