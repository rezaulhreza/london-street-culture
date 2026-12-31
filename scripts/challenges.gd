class_name Challenges
extends RefCounted
## Six sessions with a story. They are optional: the ride never stops when one starts or ends.
signal started(name: String, line: String)
signal stepped(done: int, total: int)
signal finished(name: String, won: bool, time: float, best: bool)

## step: kind, value, text. A place is a point and a radius.
const LIST := [
	{"name": "First Ride", "place": Vector3(-62, 3, 60.6), "yaw": -1.57, "wx": "golden", "intro": "New city, second-hand bike. Learn how it moves.", "steps": [["speed", 18.0, "Pedal to 18 km/h"], ["trick", "Bunny hop", "Bunny hop: right stick down, then flick up"], ["manual", 1.0, "Hold a manual for one second: right stick a little down"], ["trick", "Barspin", "Barspin: hop, then flick the right stick sideways"], ["place", [Vector3(-34, 0, 14), 7.0], "Ride down to the river"]]},
	{"name": "Street Session", "place": Vector3(-32, 3, 57), "yaw": 0.0, "wx": "golden", "intro": "The locals meet at the big stairs. Show them something.", "steps": [["grind", 1.0, "Grind a handrail or a ledge"], ["jump", 5.0, "Jump five metres or more"], ["combo", 1500.0, "Land one combo worth 1,500"], ["combo", 3000.0, "Now one worth 3,000"]]},
	{"name": "Rush Hour", "place": Vector3(-60, 3, 60.5), "yaw": -1.57, "wx": "overcast", "time": 100.0, "intro": "One parcel, 100 seconds, and all of London in the way.", "steps": [["place", [Vector3(-6, 3, 60), 6.0], "Collect the parcel by the junction"], ["place", [Vector3(15.5, 3, 118), 6.0], "Go south, past the yard"], ["near", 1.0, "Pass close to a moving vehicle"], ["place", [Vector3(-60, 3, 160.5), 7.0], "Deliver on the market street"]]},
	{"name": "Underground", "place": Vector3(44, 0.03, 14.5), "yaw": 3.14, "wx": "rain", "time": 120.0, "intro": "It rains, so everyone is under the terrace. Two minutes.", "steps": [["grind", 2.0, "Grind two obstacles"], ["air", 0.7, "Stay in the air for 0.7 seconds"], ["trick", "Tailwhip", "Land a tailwhip"], ["score", 6000.0, "Score 6,000 in this session"]]},
	{"name": "Thames Run", "place": Vector3(-191.5, 6.55, -40), "yaw": 3.14, "wx": "sunny", "time": 75.0, "intro": "Bridge to skatepark. The local record is 75 seconds.", "steps": [["place", [Vector3(-183, 2.6, 34), 7.0], "Take the ramp beside the bridge"], ["place", [Vector3(-135, 0, 10), 9.0], "Go under the wheel"], ["place", [Vector3(-68, 0, 14), 9.0], "Past the busker"], ["place", [Vector3(24, 0, 16), 8.0], "Finish in the skatepark"]]},
	{"name": "London Calling", "place": Vector3(-32, 3, 57), "yaw": 0.0, "wx": "wetnight", "intro": "Last session of the year. Wet ground, city lights, one line.", "steps": [["grind", 1.0, "Handrail, in the wet"], ["trick", "Barspin", "Barspin"], ["manual", 1.5, "Manual along the river, 1.5 seconds"], ["combo", 4000.0, "Put it together: one combo worth 4,000"], ["place", [Vector3(-128, 0, 4), 9.0], "Roll home under the wheel"]]},
]
var current := -1
var step := 0
var time := 0.0
var count := 0.0
var base_score := 0
var best := {}
var unit: RiderUnit

func setup(u: RiderUnit, traffic: Traffic) -> void:
	unit = u
	u.tricks.trick.connect(func(n: String, _p: int, _m: int, _t: int) -> void: _event("trick", n))
	u.tricks.combo_ended.connect(func(_n: PackedStringArray, s: int, ok: bool) -> void: if ok: _event("combo", s))
	u.bmx.grind_ended.connect(func() -> void: _event("grind", 1.0))
	u.bmx.landed.connect(func(_i: Dictionary) -> void:
		_event("jump", Vector2(u.bmx.global_position.x - u.bmx.takeoff_pos.x, u.bmx.global_position.z - u.bmx.takeoff_pos.z).length())
		_event("air", u.bmx.air_time))
	traffic.near_miss.connect(func(_k: String) -> void: _event("near", 1.0))

func start(i: int) -> void:
	current = wrapi(i, -1, LIST.size())
	step = 0
	time = 0.0
	count = 0.0
	if current < 0:
		started.emit("Free ride", "No goals. The city is yours.")
		return
	base_score = unit.tricks.session_score
	var c: Dictionary = LIST[current]
	unit.place(Transform3D(Basis(Vector3.UP, c.yaw), c.place + Vector3.UP * 0.05))
	started.emit(c.name, c.intro)

func goal() -> String:
	return "" if current < 0 else LIST[current].steps[step][2]

func target() -> Variant:
	if current < 0 or LIST[current].steps[step][0] != "place":
		return null
	return LIST[current].steps[step][1][0]

func left() -> float:
	return -1.0 if current < 0 or not LIST[current].has("time") else maxf(LIST[current].time - time, 0.0)

func _event(kind: String, v: Variant) -> void:
	if current < 0:
		return
	var s: Array = LIST[current].steps[step]
	if s[0] != kind:
		return
	match kind:
		"trick":
			if String(v).contains(s[1]): _advance()
		"grind", "near":
			count += v
			if count >= s[1]: _advance()
		_:
			if v >= s[1]: _advance()

func tick(dt: float) -> void:
	if current < 0:
		return
	time += dt
	var c: Dictionary = LIST[current]
	if c.has("time") and time > c.time:
		_end(false)
		return
	var s: Array = c.steps[step]
	match s[0]:
		"speed":
			if unit.bmx.speed * 3.6 > s[1]: _advance()
		"manual":
			if unit.bmx.manual != 0 and unit.bmx.manual_time > s[1]: _advance()
		"score":
			if unit.tricks.session_score - base_score >= s[1]: _advance()
		"place":
			var p: Vector3 = s[1][0]
			if unit.bmx.global_position.distance_to(p) < s[1][1]: _advance()

func _advance() -> void:
	step += 1
	count = 0.0
	stepped.emit(step, LIST[current].steps.size())
	if step >= LIST[current].steps.size():
		_end(true)

func _end(won: bool) -> void:
	var n: String = LIST[current].name
	var b: bool = won and time < float(best.get(n, INF))
	if b:
		best[n] = snappedf(time, 0.1)
	var t := time
	current = -1
	finished.emit(n, won, t, b)
