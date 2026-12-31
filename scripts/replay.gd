class_name Replay
extends RefCounted
## Keeps the last seconds of the ride and plays them back with film cameras.
const RATE := 1.0 / 60.0
const LENGTH := 14.0
var unit: RiderUnit
var frames: Array = []
var t := 0.0
var active := false
var speed := 1.0
var paused := false
var _acc := 0.0
var _nodes: Array[Node3D] = []

func setup(u: RiderUnit) -> void:
	unit = u
	var b := u.bike
	_nodes = [b.tilt, b.steer, b.frame, b.crank, b.pr, b.pl, b.wf, b.wr]

func capture(dt: float) -> void:
	_acc += dt
	if _acc < RATE:
		return
	_acc = fmod(_acc, RATE)
	var f := [unit.bike.global_transform, unit.rig.global_transform, unit.rig.snapshot(), unit.bmx.linear_velocity]
	for n in _nodes:
		f.append(n.transform)
	frames.append(f)
	if frames.size() > int(LENGTH / RATE):
		frames.pop_front()

func start() -> bool:
	if frames.size() < 40:
		return false
	active = true
	t = 0.0
	speed = 1.0
	paused = false
	return true

func length() -> float:
	return (frames.size() - 1) * RATE

func tick(dt: float) -> void:
	if not paused:
		t += dt * speed
	t = fposmod(t, length())
	show_at(t)

func show_at(at: float) -> void:
	var x := clampf(at / RATE, 0.0, frames.size() - 1.001)
	var a: Array = frames[int(x)]
	var b: Array = frames[int(x) + 1]
	var k := x - int(x)
	if (a[0] as Transform3D).origin.distance_to(b[0].origin) > 2.0:
		k = 0.0
	unit.bike.global_transform = (a[0] as Transform3D).interpolate_with(b[0], k)
	unit.rig.global_transform = (a[1] as Transform3D).interpolate_with(b[1], k)
	for i in _nodes.size():
		_nodes[i].transform = (a[4 + i] as Transform3D).interpolate_with(b[4 + i], k)
	var p: PackedFloat32Array = a[2]
	var q: PackedFloat32Array = b[2]
	var o := p.duplicate()
	for i in range(0, p.size(), 7):
		for j in 3:
			o[i + j] = lerpf(p[i + j], q[i + j], k)
		var r := Quaternion(p[i + 3], p[i + 4], p[i + 5], p[i + 6]).normalized().slerp(Quaternion(q[i + 3], q[i + 4], q[i + 5], q[i + 6]).normalized(), k)
		o[i + 3] = r.x; o[i + 4] = r.y; o[i + 5] = r.z; o[i + 6] = r.w
	unit.rig.restore(o)

func centre() -> Vector3:
	return unit.rig.global_transform * unit.rig.pos[RiderRig.HIPS]

func velocity() -> Vector3:
	return frames[clampi(int(t / RATE), 0, frames.size() - 1)][3]
