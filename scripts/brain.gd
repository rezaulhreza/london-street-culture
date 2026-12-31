class_name Brain
extends RefCounted
## Rides a loop of points like a local: pedals, hops, spins, and tries again after a crash.
const LINES := [
	[Vector3(24, 0, 17.2), Vector3(44, 0, 17.0), Vector3(66, 0, 17.0), Vector3(81, 0, 17), Vector3(85.6, 0, 13), Vector3(81, 0, 9.3), Vector3(62, 0, 9.3), Vector3(40, 0, 9.3), Vector3(24, 0, 9.3), Vector3(19.5, 0, 13)],
	[Vector3(-104, 0, 21.5), Vector3(-80, 0, 21.6), Vector3(-56, 0, 21), Vector3(-34, 0, 21.2), Vector3(-10, 0, 20), Vector3(-4, 0, 15), Vector3(-10, 0, 9.5), Vector3(-34, 0, 10), Vector3(-60, 0, 11), Vector3(-90, 0, 11), Vector3(-104, 0, 12), Vector3(-110, 0, 18)],
]
const MOVES := {0: {1: "Barspin", 2: "hop", 6: "manual", 7: "Tailwhip"}, 1: {1: "manual", 3: "Barspin", 7: "hop", 8: "360", 9: "Tabletop"}}
var unit: RiderUnit
var line := 0
var i := 0
var pace := 5.6
var _st := 0.0
var _move := ""
var _stuck := 0.0
var _air := 0.0

func begin(u: RiderUnit, l: int, at: int) -> void:
	unit = u
	line = l
	i = at
	_restart()

func _restart() -> void:
	var a: Vector3 = LINES[line][i]
	i = (i + 1) % LINES[line].size()
	var b: Vector3 = LINES[line][i]
	unit.place(Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), a + Vector3.UP * 0.05), (b - a).normalized() * 3.0)

func tick(dt: float, others: Array) -> void:
	var b := unit.bmx
	var n := b.input
	n.clear()
	if unit.crash_time > 0.0:
		_move = ""
		return
	var goal: Vector3 = LINES[line][i]
	var p := b.global_position
	var to := goal - p
	to.y = 0
	if to.length() < 2.6:
		if MOVES[line].has(i) and _move == "" and randf() < 0.8:
			_move = MOVES[line][i]
			_st = 0.0
		i = (i + 1) % LINES[line].size()
	var f := -b.global_basis.z
	f.y = 0
	f = f.normalized()
	var side := 0.0
	for o: Vector3 in others:
		var r := o - p
		var ahead := r.dot(f)
		if ahead > 0.4 and ahead < 5.5 and absf(r.y) < 2.0:
			var s := r.dot(f.cross(Vector3.UP))
			if absf(s) < 1.1:
				side -= (1.0 if s > 0.0 else -1.0) * (1.0 - ahead / 5.5)
	var err := f.signed_angle_to(to.normalized(), Vector3.UP)
	n.steer = clampf(-err * 1.6 + side, -1.0, 1.0)
	n.pedal = b.speed < pace and _move != "manual"
	n.brake_rear = 1.0 if b.speed > pace + 2.5 else 0.0
	if b.speed < 0.6:
		_stuck += dt
		if _stuck > 2.5:
			_stuck = 0.0
			_restart()
	else:
		_stuck = 0.0
	if _move == "":
		return
	_st += dt
	n.steer *= 0.3
	if _move == "manual":
		n.trick = Vector2(0, -0.8)
		if _st > 1.5: _move = ""
		return
	if _st < 0.34:
		n.trick = Vector2(0, -1)
	elif _st < 0.42:
		n.trick = Vector2(0, 1)
	elif _st < 0.52:
		pass
	elif _st < 0.60:
		match _move:
			"Barspin": n.trick = Vector2(-1, 0)
			"Tailwhip": n.trick = Vector2(-1, 0); n.mod_l = true
			"Tabletop": n.trick = Vector2(1, 0); n.mod_r = true
			"360": n.spin = 1.0
	elif _st < 0.75 and _move in ["Tabletop", "360"]:
		if _move == "360": n.spin = 1.0
		else: n.trick = Vector2(1, 0); n.mod_r = true
	elif b.mode == Bmx.Mode.GROUND:
		_move = ""
