class_name Traffic
extends Node3D
## Left-hand traffic on the lane graph. Car following uses the intelligent driver model.
## Front axles follow the lane, rear axles are towed, so long vehicles cut corners as they do in reality.

class Car:
	var kind := ""
	var lane := 0
	var s := 0.0            # front bumper position along the lane
	var v := 0.0
	var acc := 0.0
	var next := -1
	var len := 4.0
	var wb := 2.6
	var fr := 0.8           # front bumper to front axle
	var vmax := 8.0
	var node: MeshInstance3D
	var body: AnimatableBody3D
	var rear := Vector3.ZERO
	var spin := 0.0
	var steer := 0.0
	var blink := 0.0
	var brake := false
	var stop_t := 0.0       # bus stop time left
	var stopped_at := -1.0
	var blocked := 0.0
	var near_t := 0.0
	var width := 1.8
	var height := 1.5
	var pos := Vector3.ZERO
	var fwd := Vector3.FORWARD

const CYCLE := [14.0, 3.0, 2.0]      # green, amber, all red
const BUS_STOPS := [[-48.0, 68.0], [70.0, 68.0], [-60.0, 168.0]]
var lanes: Array = []
var lens: PackedFloat32Array = []
var cums: Array = []
var on := []                        # lane -> cars, front first
var conflicts := {}
var turn := {}
var cars: Array[Car] = []
var world: World
var fleet: Fleet
var crowd: Crowd
var player: RiderUnit
var sig_nodes := []                 # signal -> [[node, phase]]
var clock := 0.0
var _beams: Array[SpotLight3D] = []
var _rng := RandomNumberGenerator.new()
var night := 0.0
signal near_miss(car_kind: String)
signal horn(at: Vector3, kind: String)

func setup(w: World, count := 40) -> void:
	world = w
	_rng.seed = 5
	fleet = Fleet.new()
	for l: Dictionary in w.data.lanes:
		var p := PackedVector3Array()
		for q: Array in l.pts:
			p.append(World.v3(q))
		var c := PackedFloat32Array([0.0])
		for i in range(1, p.size()):
			c.append(c[-1] + p[i].distance_to(p[i - 1]))
		lanes.append({"p": p, "next": l.next, "sig": int(l.sig), "phase": int(l.phase), "conn": bool(l.conn)})
		cums.append(c)
		lens.append(c[-1])
		on.append([])
	for i in lanes.size():
		if not lanes[i].conn:
			continue
		var a: PackedVector3Array = lanes[i].p
		var d0 := (a[1] - a[0]).normalized()
		var d1 := (a[-1] - a[-2]).normalized()
		turn[i] = d0.cross(d1).y       # positive is left
		conflicts[i] = []
		for j in lanes.size():
			if j == i or not lanes[j].conn or a[0].distance_to(lanes[j].p[0]) < 0.5 or a[0].distance_to(lanes[j].p[0]) > 40.0:
				continue
			var hit := false
			for q in a:
				for r: Vector3 in lanes[j].p:
					if q.distance_to(r) < 2.3:
						hit = true
			if hit:
				conflicts[i].append(j)
	_signals()
	_spawn(count)
	for i in 5:
		var b := SpotLight3D.new()
		b.spot_range = 22.0
		b.spot_angle = 32.0
		b.light_energy = 5.0
		b.light_color = Color(1.0, 0.94, 0.82)
		b.visible = false
		add_child(b)
		_beams.append(b)

func _signals() -> void:
	var mesh: Mesh = world.library.get("signal")
	var body := StaticBody3D.new()
	body.set_meta("surface", "metal")
	add_child(body)
	var cy := CylinderShape3D.new()
	cy.radius = 0.07
	cy.height = 3.2
	for g: Dictionary in world.signals:
		var list := []
		for a: String in g.arms:
			var o: Vector3 = {"e": Vector3(9.5, 0, 5.75), "w": Vector3(-9.5, 0, -5.75), "s": Vector3(-5.75, 0, 9.5), "n": Vector3(5.75, 0, -9.5)}[a]
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.position = Vector3(g.x, g.y, g.z) + o
			m.rotation.y = {"e": -PI / 2, "w": PI / 2, "s": PI, "n": 0.0}[a]
			m.visibility_range_end = 160.0
			add_child(m)
			list.append([m, 0 if a in "ew" else 1])
			var cs := CollisionShape3D.new()
			cs.shape = cy
			cs.position = m.position + Vector3.UP * 1.6
			body.add_child(cs)
		sig_nodes.append(list)

func _phase_time(sig: int, ph: int) -> float:
	var half: float = CYCLE[0] + CYCLE[1] + CYCLE[2]
	return fposmod(clock + sig * 6.1 + (0.0 if ph == 0 else half), half * 2.0)

## 0 red, 1 red and amber, 2 green, 3 amber
func light(sig: int, ph: int) -> int:
	var t := _phase_time(sig, ph)
	if t < CYCLE[0]:
		return 2
	if t < CYCLE[0] + CYCLE[1]:
		return 3
	return 1 if t > 2.0 * (CYCLE[0] + CYCLE[1] + CYCLE[2]) - 1.6 else 0

## People may start to cross when the traffic that would hit them has a red light for long enough.
func may_cross(sig: int, ph: int, at: Vector3) -> bool:
	if sig == -2:
		for c in cars:
			if absf(c.pos.z - at.z) < 14.0 and absf(c.pos.x + 76.2) < 13.0 and c.v > 1.5 and (c.pos.x + 76.2) * c.fwd.x < 0.0:
				return false
		return true
	return _phase_time(sig, ph) < CYCLE[0] - 6.5

func at(l: int, s: float) -> Vector3:
	var p: PackedVector3Array = lanes[l].p
	var c: PackedFloat32Array = cums[l]
	if s <= 0.0:
		return p[0] + (p[0] - p[1]).normalized() * -s
	var i := c.bsearch(s)
	if i >= c.size():
		return p[-1]
	i = maxi(i, 1)
	return p[i - 1].lerp(p[i], (s - c[i - 1]) / maxf(c[i] - c[i - 1], 0.001))

func _spawn(count: int) -> void:
	var mix := ["bus", "taxi", "hatch", "saloon", "van", "taxi", "hatch", "moto", "bus", "saloon", "taxi", "van", "hatch", "police", "saloon", "taxi", "moto", "bus", "hatch", "van"]
	var free := []
	for i in lanes.size():
		if lanes[i].conn:
			continue
		var s := lens[i] - 8.0
		while s > 14.0:
			free.append([i, s])
			s -= _rng.randf_range(17.0, 30.0)
	var k := 0
	while k < count and free.size():
		var f: Array = free.pop_at(_rng.randi() % free.size())
		var c := Car.new()
		c.kind = mix[k % mix.size()]
		var m: Dictionary = fleet.meta[c.kind]
		c.len = m.length
		c.width = m.width
		c.height = m.height
		var z0: float = m.wheels[0][2]
		var z1: float = m.wheels[-1][2]
		c.wb = z1 - z0
		c.fr = c.len / 2 + z0
		c.lane = f[0]
		c.s = f[1]
		c.vmax = _rng.randf_range(7.5, 10.0) * (0.85 if c.kind == "bus" else 1.0) * (1.15 if c.kind == "moto" else 1.0)
		c.v = c.vmax * 0.6
		c.node = fleet.make(c.kind, _rng.randi())
		c.node.set_meta("z_mid", (z0 + z1) / 2)
		c.node.visibility_range_end = 260.0
		add_child(c.node)
		c.body = AnimatableBody3D.new()
		c.body.sync_to_physics = false
		c.body.collision_layer = 4
		c.body.collision_mask = 0
		c.body.set_meta("surface", "metal")
		c.body.set_meta("car", c)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(c.width, c.height * (0.62 if c.kind in ["hatch", "saloon", "police", "taxi"] else 0.94), c.len)
		cs.shape = b
		cs.position.y = b.size.y / 2 + 0.16
		c.body.add_child(cs)
		if c.kind in ["hatch", "saloon", "police", "taxi"]:
			var c2 := CollisionShape3D.new()
			var b2 := BoxShape3D.new()
			b2.size = Vector3(c.width * 0.8, c.height * 0.4, c.len * 0.42)
			c2.shape = b2
			c2.position = Vector3(0, c.height * 0.78, 0.15)
			c.body.add_child(c2)
		add_child(c.body)
		c.rear = at(c.lane, c.s - c.fr - c.wb)
		cars.append(c)
		(on[c.lane] as Array).append(c)
		k += 1
	for l: Array in on:
		l.sort_custom(func(a: Car, b: Car) -> bool: return a.s > b.s)
	for c in cars:
		_choose(c)
		_place(c, 0.016)

func _choose(c: Car) -> void:
	var n: Array = lanes[c.lane].next
	if n.is_empty():
		c.next = -1
		return
	c.next = int(n[_rng.randi() % n.size()])
	if c.kind == "bus" and turn.has(c.next):
		for i: float in n:
			if absf(turn[int(i)]) < 0.3:
				c.next = int(i)

func _gap_to_leader(c: Car, idx: int) -> Array:
	# distance to the vehicle ahead, across one lane boundary, and its speed
	if idx > 0:
		var o: Car = on[c.lane][idx - 1]
		return [o.s - o.len - c.s, o.v]
	var d := lens[c.lane] - c.s
	var l := c.next
	for hop in 2:
		if l < 0 or d > 45.0:
			break
		var q: Array = on[l]
		if q.size():
			var o: Car = q[-1]
			return [d + o.s - o.len, o.v]
		d += lens[l]
		l = int(lanes[l].next[0]) if lanes[l].next.size() == 1 else -1
	return [999.0, 0.0]

func tick(dt: float) -> void:
	clock += dt
	var pp := player.bmx.global_position if player else Vector3(0, -99, 0)
	var pv := player.bmx.linear_velocity if player else Vector3.ZERO
	var road_people := []
	if crowd:
		for g in crowd.agents:
			if g.pos.y < 2.95 and g.pos.y > 2.7:
				road_people.append(g.pos)
	for i in on.size():
		var list: Array = on[i]
		var ln: Dictionary = lanes[i]
		for k in list.size():
			var c: Car = list[k]
			var end := lens[i] - c.s
			var lead := _gap_to_leader(c, k)
			var gap: float = lead[0]
			var lv: float = lead[1]
			var vmax := c.vmax
			if ln.conn:
				vmax = lerpf(vmax, 3.6, clampf(absf(turn[i]) * 1.4, 0, 1))
			elif end < 16.0 and c.next >= 0 and turn.has(c.next) and absf(turn[c.next]) > 0.3:
				vmax = minf(vmax, 4.0 + end * 0.3)
			# ---- signals and give way
			if not ln.conn and end < 45.0:
				var hold := false
				if ln.sig >= 0:
					var li := light(ln.sig, ln.phase)
					hold = li == 0 or li == 1 or (li == 3 and end > c.v * c.v / 6.0)
				if not hold and end < 7.0 and c.next >= 0 and lanes[c.next].conn:
					for j: int in conflicts[c.next]:
						for o: Car in on[j]:
							if o.v > 0.3 or o.s > 1.0:
								hold = true
						if turn[c.next] < -0.3 and absf(turn[j]) < 0.3:
							for src in lanes.size():
								if not lanes[src].conn and j in lanes[src].next.map(func(x: float) -> int: return int(x)):
									for o: Car in on[src]:
										if lens[src] - o.s < 20.0 and o.v > 2.0:
											hold = true
				if hold and end - 0.6 < gap:
					gap = end - 0.6
					lv = 0.0
			# ---- bus stops
			if c.kind == "bus":
				if c.stop_t > 0.0:
					c.stop_t -= dt
					gap = minf(gap, 0.5)
					lv = 0.0
				else:
					for b: Array in BUS_STOPS:
						var dx: float = (b[0] - c.pos.x) * signf(c.fwd.x)
						if absf(b[1] - c.pos.z) < 5.0 and absf(c.fwd.x) > 0.9 and (c.fwd.x > 0) == (b[1] == 68.0) and dx > 0.0 and dx < 30.0 and c.stopped_at != b[0]:
							if dx < 1.6 and c.v < 0.5:
								c.stop_t = 7.0
								c.stopped_at = b[0]
							elif dx < gap:
								gap = dx - 0.4 + 2.0
								lv = 0.0
			# ---- people and riders in the way
			var hit := _ahead(c, pp, 0.65)
			if absf(pp.y - c.pos.y) < 1.6 and hit < gap:
				gap = hit
				lv = maxf(pv.dot(c.fwd), 0.0)
				if hit < 7.0 and c.v < 1.0 and lv < 0.5:
					c.blocked += dt
					if c.blocked > 2.2:
						c.blocked = -4.0
						horn.emit(c.pos, c.kind)
				elif hit < 5.0 and c.v > 4.5 and c.blocked >= 0.0:
					c.blocked = -4.0
					horn.emit(c.pos, c.kind)
			else:
				c.blocked = move_toward(c.blocked, 0.0, dt)
			for p: Vector3 in road_people:
				var h := _ahead(c, p, 0.8)
				if h < gap:
					gap = h
					lv = 0.0
			# ---- intelligent driver model
			var s0 := 1.8
			var des := s0 + maxf(0.0, c.v * 1.15 + c.v * (c.v - lv) / 6.0)
			var a := 2.0 * (1.0 - pow(c.v / vmax, 4.0) - pow(des / maxf(gap, 0.15), 2.0))
			c.acc = clampf(a, -8.5, 2.0)
			c.v = maxf(c.v + c.acc * dt, 0.0)
			if gap < 0.4:
				c.v = 0.0
			c.brake = c.acc < -0.7 or c.v < 0.05
	for c in cars:
		c.s += c.v * dt
		if c.s >= lens[c.lane] and c.next >= 0:
			c.s -= lens[c.lane]
			(on[c.lane] as Array).erase(c)
			c.lane = c.next
			(on[c.lane] as Array).append(c)
			if c.stopped_at > -999.0 and not lanes[c.lane].conn:
				c.stopped_at = -1.0
			_choose(c)
		_place(c, dt)
		# near misses for the score
		c.near_t -= dt
		if player and c.near_t <= 0.0 and player.crash_time <= 0.0 and pv.length() > 4.0 and c.v > 2.0:
			var r := c.body.global_transform.affine_inverse() * pp
			if absf(r.x) < c.width / 2 + 0.75 and absf(r.z) < c.len / 2 + 0.4 and absf(r.y) < 1.5:
				c.near_t = 3.0
				near_miss.emit(c.kind)

func _ahead(c: Car, p: Vector3, half: float) -> float:
	var r := p - c.pos
	var f := r.dot(c.fwd)
	if f < 0.0 or f > 26.0:
		return 999.0
	var side := absf(r.dot(c.fwd.cross(Vector3.UP)))
	if side > c.width / 2 + half - 0.25:
		return 999.0
	return maxf(f - 0.5, 0.1)

func _place(c: Car, dt: float) -> void:
	var f := at(c.lane, c.s - c.fr) if c.s - c.fr >= 0.0 or not c.node.has_meta("prev") else _behind(c, c.s - c.fr)
	if not c.node.has_meta("prev"):
		c.node.set_meta("prev", true)
	var d := f - c.rear
	c.rear = f - d.normalized() * c.wb
	var fw := (f - c.rear).normalized()
	var ld := (at(c.lane, c.s + 0.6) - at(c.lane, maxf(c.s - 0.4, 0.0)))
	var st := clampf(-fw.cross(ld.normalized() if ld.length() > 0.01 else fw).y, -0.6, 0.6)
	c.steer = lerpf(c.steer, st, 1.0 - exp(-6.0 * dt))
	c.fwd = fw
	c.pos = f + fw * c.fr
	c.spin = fposmod(c.spin + c.v * dt, TAU * 10.0 * 0.32)
	var b := Basis.looking_at(fw, Vector3.UP)
	if c.kind == "moto":
		b = b * Basis(Vector3.BACK, -c.steer * clampf(c.v / 6.0, 0, 1) * 0.8)
	var xf := Transform3D(b, (f + c.rear) * 0.5 - fw * 0.0 + b.z * -float(c.node.get_meta("z_mid")))
	c.node.global_transform = xf
	c.body.global_transform = xf
	c.body.constant_linear_velocity = fw * c.v
	c.node.set_instance_shader_parameter("spin", c.spin)
	c.node.set_instance_shader_parameter("steer", c.steer)
	c.node.set_instance_shader_parameter("brake", 1.0 if c.brake else 0.0)
	var bl := 0.0
	var t: float = turn.get(c.lane, turn.get(c.next, 0.0) if lens[c.lane] - c.s < 28.0 else 0.0)
	if absf(t) > 0.3:
		bl = -signf(t)
	if c.stop_t > 0.0:
		bl = -1.0
	c.node.set_instance_shader_parameter("blink", 2.0 if c.kind == "police" and fposmod(clock, 70.0) < 25.0 else bl)

func _behind(c: Car, s: float) -> Vector3:
	# the front axle is still on the previous lane
	for i in lanes.size():
		if lanes[i].next.size() and lanes[i].p[-1].distance_to(lanes[c.lane].p[0]) < 0.3:
			if lanes[c.lane].conn or lanes[i].conn:
				var q := at(i, lens[i] + s)
				if q.distance_to(c.rear) < c.wb + 1.5:
					return q
	return at(c.lane, s)

func draw_tick(cam: Camera3D) -> void:
	for i in sig_nodes.size():
		for e: Array in sig_nodes[i]:
			(e[0] as MeshInstance3D).set_instance_shader_parameter("state", [1.0, 3.0, 4.0, 2.0][light(i, e[1])])
	if night < 0.3:
		for b in _beams: b.visible = false
		return
	var o := cam.global_position - cam.global_basis.z * 8.0
	var near := cars.duplicate()
	near.sort_custom(func(a: Car, b: Car) -> bool: return a.pos.distance_squared_to(o) < b.pos.distance_squared_to(o))
	for i in _beams.size():
		var c: Car = near[i]
		_beams[i].visible = c.pos.distance_to(o) < 60.0
		_beams[i].global_transform = Transform3D(Basis.looking_at((c.fwd + Vector3.DOWN * 0.12).normalized(), Vector3.UP), c.pos + Vector3.UP * 0.7)
		_beams[i].light_energy = 6.0 * night
