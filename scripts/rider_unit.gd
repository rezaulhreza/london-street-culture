class_name RiderUnit
extends Node3D
## A complete rider: physics, bicycle, body, tricks and crash handling. The player and the AI riders use the same unit.

signal crashed(reason: String)
signal recovered

var bmx := Bmx.new()
var bike := BikeModel.new()
var rig := RiderRig.new()
var tricks: Tricks
var is_player := false
var crash_time := 0.0
var on_foot := false
var safe_xf := Transform3D()
var marker: Variant = null
var _safe_t := 0.0
var _bp := Transform3D()
var recover_after := 2.4

func setup(world: Node, model := "res://assets/people/rider.glb") -> void:
	bmx.name = "Bmx"
	bmx.world = world
	add_child(bmx)
	add_child(bike)
	add_child(rig)
	rig.load_model(model)
	tricks = Tricks.new(bmx)
	bmx.bailed.connect(_crash)

func place(xf: Transform3D, v := Vector3.ZERO) -> void:
	_clear_crash()
	bmx.teleport(xf, v)
	bmx.global_transform = xf
	safe_xf = xf
	tricks.end(false)

func _clear_crash() -> void:
	if rig.ragging:
		rig.ragdoll_stop()
		bike.drop_body()
	crash_time = 0.0
	if on_foot:
		on_foot = false
		bike.drop_body()

## Leaves the bicycle on the ground, or picks it up again.
func step_off() -> void:
	on_foot = true
	tricks.end(true)
	bike.make_body(self, bmx.linear_velocity, bmx.global_basis.z * 1.1)
	bmx.set_off(true)

func step_on(yaw: float) -> void:
	var p := bike.global_position
	place(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, maxf(p.y, rig.global_position.y) + 0.06, p.z)))

func _crash(reason: String, v: Vector3, w: Vector3) -> void:
	if rig.ragging:
		return
	bike.make_body(self, v * 0.9, w + Vector3(randf_range(-1, 1), randf_range(-2, 2), randf_range(-1, 1)))
	var over := 1.0 if reason == "Collision" else 0.3
	rig.ragdoll_start(self, v + Vector3.UP * over * 1.2, w + bmx.global_basis.x * -over * 2.5, bmx.global_position + Vector3.UP)
	for r in rig.bodies:
		r.add_collision_exception_with(bike.body)
	crash_time = 0.001
	crashed.emit(reason)

func recover() -> void:
	place(safe_xf)
	recovered.emit()

func reset_to_marker() -> void:
	place(marker if marker != null else safe_xf)
	recovered.emit()

func _physics_process(dt: float) -> void:
	if on_foot:
		bike.follow_body()
		return
	if crash_time > 0.0:
		crash_time += dt
		rig.global_transform = _bp
		rig.ragdoll_step(dt)
		bike.follow_body()
		if crash_time > recover_after:
			recover()
		return
	tricks.tick(dt)
	if bmx.mode == Bmx.Mode.GROUND and bmx.global_basis.y.y > 0.93 and not bmx.wallriding:
		_safe_t += dt
		if _safe_t > 0.5:
			_safe_t = 0.0
			var f := -bmx.global_basis.z
			f.y = 0.0
			safe_xf = Transform3D(Basis.looking_at(f.normalized(), Vector3.UP), bmx.global_position + Vector3.UP * 0.06)
	if bmx.global_position.y < -12.0:
		recover()

func _process(dt: float) -> void:
	if crash_time > 0.0 or on_foot:
		return
	_bp = bmx.bike_transform()
	bike.global_transform = _bp
	bike.pose(bmx)
	rig.global_transform = _bp
	rig.ride(bmx, bike, bmx.global_transform, dt)
