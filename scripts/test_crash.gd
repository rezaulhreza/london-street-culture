extends SceneTree
## Headless crash checks: godot --headless --path . -s scripts/test_crash.gd
class FakeWorld extends Node:
	func rails_near(_p: Vector3) -> Array: return []
	func surface_at(_c: Object, _p: Vector3, _n: Vector3) -> String: return "asphalt"
const CASES := [["roll", 6.0, 0.05, 0.0, "Test"], ["fast", 11.0, 0.05, 0.0, "Collision"], ["drop", 6.0, 3.0, 0.0, "Test"], ["sideways", 5.0, 0.8, 1.6, "Test"], ["still", 0.0, 0.05, 0.0, "Test"], ["wall", 9.0, 0.05, 0.0, "Collision"]]

func _initialize() -> void:
	var r := Node3D.new()
	root.add_child(r)
	var w := FakeWorld.new()
	r.add_child(w)
	for e: Array in [[Vector3(400, 1, 400), Vector3(0, -0.5, 0)], [Vector3(8, 5, 1), Vector3(100, 2.5, -4.0)]]:
		var s := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = e[0]
		s.add_child(c)
		s.position = e[1]
		r.add_child(s)
	var units := []
	for i in CASES.size():
		var u := RiderUnit.new()
		r.add_child(u)
		u.setup(w)
		u.recover_after = 99.0
		u.place(Transform3D(Basis(Vector3.UP, CASES[i][3]), Vector3(i * 20.0, CASES[i][2], 0)), Vector3(0, 0, -CASES[i][1]))
		units.append(u)
	for i in 8: await physics_frame
	for i in 3: await process_frame
	for i in CASES.size():
		units[i].bmx.bail(CASES[i][4])
	await process_frame
	await physics_frame
	var bad := 0
	var st := []
	for u: RiderUnit in units:
		st.append({"y0": u.rig.bodies[0].global_position.y, "top": -9.0, "low": 9.0, "vmax": 0.0, "gap": 0.0, "hyper": 0.0, "settle": 0.0, "x0": u.rig.bodies[0].global_position})
	for f in 360:
		await physics_frame
		for i in units.size():
			var rig: RiderRig = units[i].rig
			var d: Dictionary = st[i]
			for k in rig.bodies.size():
				var b := rig.bodies[k]
				d.top = maxf(d.top, b.global_position.y)
				d.low = minf(d.low, b.global_position.y)
				d.vmax = maxf(d.vmax, b.linear_velocity.length())
			for k: int in [4, 6, 8, 10]:
				var p: Array = RiderRig.PARTS[k]
				var par: Array = RiderRig.PARTS[p[4]]
				d.gap = maxf(d.gap, (rig.pos[par[1]]).distance_to(rig.pos[p[0]]) * 0.0 + absf(rig.bodies[p[4]].global_position.distance_to(rig.bodies[k].global_position)) - (rig.rest[par[0]].distance_to(rig.rest[par[1]]) + rig.rest[p[0]].distance_to(rig.rest[p[1]])) * 0.5)
				var side: Vector3 = rig.rot[par[0]] * Vector3.RIGHT
				var u1: Vector3 = (rig.bodies[p[4]].global_basis.y)
				var u2: Vector3 = (rig.bodies[k].global_basis.y)
				# knees bend back, elbows bend forward
				var bend := u1.cross(u2).dot(rig.global_basis * side) * (1.0 if k >= 8 else -1.0)
				d.hyper = maxf(d.hyper, bend)
	for i in units.size():
		var d: Dictionary = st[i]
		var rig: RiderRig = units[i].rig
		for b in rig.bodies: d.settle = maxf(d.settle, b.linear_velocity.length())
		var limit: float = 1.45 + CASES[i][2]
		var ok: bool = d.top < limit + 0.6 and d.low > -0.05 and d.vmax < CASES[i][1] * 1.6 + 9.0 and d.gap < 0.1 and d.hyper < 0.3 and d.settle < 1.0
		if not ok: bad += 1
		print("%-9s %s  top %.2f  low %.2f  vmax %.1f  gap %.3f  hyper %.2f  end speed %.2f  slid %.1f" % [CASES[i][0], "PASS" if ok else "FAIL", d.top, d.low, d.vmax, d.gap, d.hyper, d.settle, rig.bodies[0].global_position.distance_to(d.x0)])
	print("failed: %d" % bad)
	quit(bad)
