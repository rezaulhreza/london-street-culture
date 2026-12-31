class_name Tricks
extends RefCounted
## Watches the physics and names what really happened. It never drives the bike.

signal trick(name: String, points: int, mult: int, total: int)
signal combo_ended(names: PackedStringArray, score: int, landed: bool)
signal record(kind: String, value: float)

const BASE := {"Bunny hop": 50, "Barspin": 350, "Tailwhip": 600, "Tabletop": 250, "Superman": 400, "No-hander": 350, "No-footer": 250,
	"Backflip": 900, "Frontflip": 1100, "Wall ride": 300, "Wall tap": 200, "Double peg": 150, "Feeble grind": 220, "Smith grind": 280, "Ice pick": 260,
	"Toothpick": 340, "Crooked grind": 260, "Pedal grind": 240, "Rail ride": 320, "Manual": 100, "Nose manual": 160, "Powerslide": 80, "Pivot": 90, "Fakie": 40, "Gap": 150, "Endo": 60}
var b: Bmx
var names := PackedStringArray()
var used := {}
var score := 0.0
var mult := 0
var timer := 0.0
var live := ""             # text that grows while a trick is held
var live_points := 0.0
var best := {"combo": 0.0, "manual": 0.0, "jump": 0.0, "air": 0.0, "grind": 0.0, "speed": 0.0}
var session_score := 0
var _bar0 := 0.0
var _whip0 := 0.0
var _held := {}
var _slide := 0.0
var _switch := false
var _wall := false
var _man := 0
var _man_t := 0.0
var _gr := ""
var _gr_t := 0.0
var _gr_len := 0.0

func _init(bmx: Bmx) -> void:
	b = bmx
	b.took_off.connect(_took_off)
	b.landed.connect(_landed)
	b.grind_started.connect(_grind)
	b.grind_ended.connect(_grind_end)
	b.bailed.connect(func(_r: String, _v: Vector3, _w: Vector3) -> void: end(false))

func add(n: String, pts: float) -> void:
	if b.fakie and not n.begins_with("Fakie") and n not in ["Powerslide", "Pivot"]:
		n = "Fakie " + n.to_lower() if not n.begins_with("Double") else "Fakie double peg"
		pts *= 1.25
	var rep: int = used.get(n, 0)
	used[n] = rep + 1
	pts *= pow(0.6, rep)
	names.append(n)
	mult += 1 if rep < 2 else 0
	score += pts
	timer = 1.7
	trick.emit(n, int(pts), maxi(mult, 1), int(score * maxi(mult, 1)))

func _took_off() -> void:
	_bar0 = b.bar_angle
	_whip0 = b.whip_angle
	_held = {}
	_switch = b.fakie

static func spin_name(deg: float) -> String:
	var n := int(round(absf(deg) / 180.0)) * 180
	return "" if n == 0 else str(n)

func _landed(i: Dictionary) -> void:
	var bars := int(round(absf(_max_bar) / TAU))
	var whips := int(round(absf(_max_whip) / TAU))
	var flips := int(round(absf(i.flip) / TAU))
	var parts := PackedStringArray()
	var p := 0.0
	var sp := spin_name(rad_to_deg(i.spin))
	if flips > 0:
		var n := "Backflip" if i.flip > 0 else "Frontflip"
		parts.append(("Double " + n.to_lower()) if flips > 1 else n)
		p += BASE[n] * flips * flips
	if sp != "":
		parts.append(sp)
		p += pow(float(sp) / 180.0, 1.6) * 200.0
	if bars > 0:
		parts.append(["Barspin", "Double barspin", "Triple barspin"][mini(bars, 3) - 1])
		p += BASE.Barspin * bars * (1.0 + 0.4 * (bars - 1))
	if whips > 0:
		parts.append(["Tailwhip", "Double tailwhip", "Triple tailwhip"][mini(whips, 3) - 1])
		p += BASE.Tailwhip * whips * (1.0 + 0.4 * (whips - 1))
	for k: String in _held:
		if _held[k] > 0.12:
			parts.append(k)
			p += BASE[k] * (0.6 + minf(_held[k], 0.8))
	_max_bar = 0.0
	_max_whip = 0.0
	if i.wall:
		return
	if parts.is_empty():
		if i.air > 0.45:
			add("Gap" if i.distance > 6.0 else "Bunny hop", BASE["Bunny hop"] + i.height * 90.0 + maxf(i.drop, 0.0) * 60.0 + i.distance * 8.0)
	else:
		add(" ".join(parts), p * (0.65 + 0.35 * i.quality) + i.height * 60.0)
	if b.fakie and not _switch and sp == "":
		pass
	_best("jump", i.distance)
	_best("air", i.air)
	if names.size() > 0 and timer < 1.7 and i.air > 0.3:
		timer = 1.7

var _max_bar := 0.0
var _max_whip := 0.0

func _grind(k: String) -> void:
	if _gr != "" and _gr != k and _gr_t > 0.2:
		add(_gr, BASE[_gr] * (0.5 + _gr_t))
	_gr = k
	_gr_t = 0.0
	_gr_len = 0.0

func _grind_end() -> void:
	if _gr != "" and _gr_t > 0.12:
		add(_gr, BASE[_gr] * (0.5 + _gr_t))
	_best("grind", _gr_len)
	_gr = ""

func _best(k: String, v: float) -> void:
	if v > best[k] + 0.05:
		best[k] = v
		record.emit(k, v)

func tick(dt: float) -> void:
	live = ""
	_best("speed", b.speed * 3.6) if b.speed * 3.6 > best.speed + 1.0 else null
	if b.mode == Bmx.Mode.AIR:
		if absf(b.bar_angle) > absf(_max_bar): _max_bar = b.bar_angle
		if absf(b.whip_angle) > absf(_max_whip): _max_whip = b.whip_angle
		for k: Array in [["table", "Tabletop"], ["superman", "Superman"], ["nohand", "No-hander"], ["nofoot", "No-footer"]]:
			if b.pose[k[0]] > 0.7:
				_held[k[1]] = _held.get(k[1], 0.0) + dt
	elif b.mode == Bmx.Mode.GRIND:
		_gr_t += dt
		_gr_len += b.speed * dt
		live = "%s  %.1f m" % [_gr, _gr_len]
	elif b.mode == Bmx.Mode.GROUND:
		if b.manual != 0 and b.manual_time > 0.35:
			_man = b.manual
			_man_t = b.manual_time
			live = "%s  %.1f s" % ["Manual" if _man == 1 else "Nose manual", _man_t]
		elif _man != 0 and b.manual_time == 0.0:
			_finish_manual()
		if b.wallriding and not _wall:
			_wall = true
		elif not b.wallriding and _wall:
			_wall = false
			add("Wall ride" if b.wall_time > 0.22 else "Wall tap", BASE["Wall ride"] * (0.5 + b.wall_time))
		if b.sliding and b.speed > 2.5:
			_slide += dt
		elif _slide > 0.0:
			if _slide > 0.4: add("Powerslide", BASE.Powerslide * (0.5 + _slide))
			_slide = 0.0
	if b.mode == Bmx.Mode.AIR and _man != 0:
		_finish_manual()
	if b.mode == Bmx.Mode.GROUND and names.size() > 0:
		if b.manual == 0 and not b.sliding and not b.wallriding:
			timer -= dt * (1.0 if b.crouch < 0.1 else 0.5)
			if timer <= 0.0:
				end(true)

func _finish_manual() -> void:
	if _man_t > 0.5:
		add("Manual" if _man == 1 else "Nose manual", (BASE.Manual if _man == 1 else BASE["Nose manual"]) * (0.4 + _man_t * 0.9))
		_best("manual", _man_t)
	_man = 0
	_man_t = 0.0

func end(ok: bool) -> void:
	_max_bar = 0.0
	_max_whip = 0.0
	_man = 0
	_man_t = 0.0
	_gr = ""
	if names.size() > 0:
		var s := int(score * maxi(mult, 1)) if ok else 0
		session_score += s
		if ok: _best("combo", s)
		combo_ended.emit(names.duplicate(), s, ok)
	names.clear()
	used.clear()
	score = 0.0
	mult = 0
	timer = 0.0
