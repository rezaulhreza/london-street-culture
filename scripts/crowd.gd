class_name Crowd
extends Node3D
## Pedestrians on the pavement graph. They walk, wait, sit, look at the rider, step aside and react.

const TYPES := ["commuter_m", "commuter_f", "jacket_m", "jacket_m2", "shirt_m", "elder_m", "tee_m", "tee_f", "tee_f2", "jog_f", "work_m", "long_m", "elder_f"]
const NEAR := 11.0
const MID := 32.0
const FAR := 135.0

class Agent:
	var type := 0
	var pos := Vector3.ZERO
	var yaw := 0.0
	var a := 0            # node indices
	var b := 0
	var off := 0.0
	var speed := 1.35
	var v := 0.0
	var clip := "walk"
	var clip_b := "walk"
	var mix := 0.0
	var phase := 0.0
	var phase_b := 0.0
	var seed := 0.0
	var mood := ""        # "", flinch, cheer, look
	var mood_t := 0.0
	var head := 0.0
	var fixed := false
	var home := "idle"
	var home_yaw := 0.0
	var side := 0.0       # sideways step away from danger
	var edge_w := 1.0
	var wait := 0.0
	var dog := false

var agents: Array[Agent] = []
var nodes: PackedVector3Array = []
var edges: Array = []            # a, b, width, signal, phase
var links := {}                  # node -> [edge ids]
var density := 150
var world: World
var traffic: Node
var player: RiderUnit
var focus := Vector3.ZERO
var danger: Array = []           # other riders
var _mm := []                    # [type][lod] -> MultiMesh
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _frame := 0
signal reacted(kind: String, at: Vector3)

func setup(w: World) -> void:
	world = w
	_rng.seed = 11
	for n: Array in w.data.walks.nodes:
		nodes.append(World.v3(n))
	edges = w.data.walks.edges
	for i in edges.size():
		for k in 2:
			var n := int(edges[i][k])
			if not links.has(n):
				links[n] = []
			links[n].append(i)
	for t in TYPES.size():
		_mm.append(_load(TYPES[t]))
	_fixed_people()

func _load(n: String) -> Array:
	var rig := RiderRig.new()
	add_child(rig)
	rig.load_model("res://assets/people/%s.glb" % n)
	var out := []
	var anim: ImageTexture
	for l in 3:
		var mi: MeshInstance3D = rig.meshes[n + ["_near", "_mid", "_far"][l]]
		if anim == null:
			anim = PersonAnim.bake(rig, mi.skin)
		var map := {}
		for i in mi.skin.get_bind_count():
			var bn := String(mi.skin.get_bind_name(i))
			var bi := RiderRig.BONES.find(bn) if bn != "" else rig.idx.find(mi.skin.get_bind_bone(i))
			map[i] = maxi(bi, 0)
		var src := mi.mesh.surface_get_arrays(0)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
			arr[k] = src[k]
		var bones: PackedInt32Array = src[Mesh.ARRAY_BONES]
		var wts: PackedFloat32Array = src[Mesh.ARRAY_WEIGHTS]
		var c0 := PackedFloat32Array()
		var c1 := PackedByteArray()
		c0.resize(bones.size())
		c1.resize(bones.size())
		for i in bones.size():
			c0[i] = map[bones[i]]
			c1[i] = int(round(wts[i] * 255.0))
		arr[Mesh.ARRAY_CUSTOM0] = c0
		arr[Mesh.ARRAY_CUSTOM1] = c1
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/person.gdshader")
		m.set_shader_parameter("anim", anim)
		m.set_shader_parameter("tex", load("res://assets/people/%s_d.png" % n))
		m.set_shader_parameter("tex_n", load("res://assets/people/%s_n.jpg" % n))
		m.set_shader_parameter("lod", l)
		m.set_shader_parameter("head_rest", rig.rest[RiderRig.HEAD])
		am.surface_set_material(0, m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true
		mm.mesh = am
		mm.instance_count = [24, 40, 90][l]
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-300, -10, -300), Vector3(600, 60, 600))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		if l >= 1:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		out.append(mm)
	rig.queue_free()
	return out

func _new_agent() -> Agent:
	var g := Agent.new()
	g.type = _rng.randi() % TYPES.size()
	g.seed = _rng.randf()
	g.phase = _rng.randf()
	if TYPES[g.type] == "jog_f":
		g.speed = _rng.randf_range(2.6, 3.1)
		g.clip = "jog"
	elif TYPES[g.type].begins_with("elder"):
		g.speed = _rng.randf_range(0.8, 1.0)
		g.clip = "stroll"
	else:
		g.speed = _rng.randf_range(1.15, 1.6)
		g.clip = "walk" if g.speed > 1.2 else "stroll"
	return g

func stand(p: Vector3, yaw: float, clip := "idle", type := -1) -> Agent:
	var g := _new_agent()
	while TYPES[g.type] == "jog_f":
		g.type = _rng.randi() % TYPES.size()
	if type >= 0:
		g.type = type
	g.fixed = true
	g.home = clip
	g.clip = clip
	g.pos = p
	g.home_yaw = yaw
	g.yaw = yaw
	agents.append(g)
	return g

func _fixed_people() -> void:
	var inst: Dictionary = world.data.instances
	for a: Array in inst.get("busstop", []):
		for k in 4:
			var o := Vector3(-1.5 + k * 0.95 + _rng.randf_range(-0.2, 0.2), 0, 0.75 + _rng.randf_range(-0.15, 0.35))
			stand(Vector3(a[0], a[1], a[2]) + o.rotated(Vector3.UP, a[3]), a[3] + PI + _rng.randf_range(-0.7, 0.7), "idle" if k != 2 else "talk")
	for a: Array in inst.get("bench", []):
		if _rng.randf() < 0.75:
			var x := _rng.randf_range(-0.5, 0.5)
			stand(Vector3(a[0], a[1], a[2]) + Vector3(x, 0.0, -0.02).rotated(Vector3.UP, a[3]), a[3], "sit")
	for a: Array in inst.get("cafe_set", []):
		for s: float in [1.0, -1.0]:
			if _rng.randf() < 0.55:
				stand(Vector3(a[0], a[1], a[2]) + Vector3(0, 0, 0.60 * s).rotated(Vector3.UP, a[3]), a[3] + (0.0 if s > 0 else PI), "sit")
	# watchers at the skatepark and at the top of the stairs
	for q: Array in [[Vector3(22, 0, 9.5), PI], [Vector3(23.1, 0, 9.3), 2.8], [Vector3(35, 0, 8.6), PI], [Vector3(58, 0, 8.8), 3.3], [Vector3(59, 0, 9.2), 2.7], [Vector3(80, 0, 9.0), PI], [Vector3(-48.5, 0, 30), -1.2], [Vector3(-49.4, 0, 31.2), -1.0], [Vector3(-15.8, 3, 43), 0.6], [Vector3(84, 0.75, 35.6), 0.2]]:
		stand(q[0], q[1], ["idle", "talk"][_rng.randi() % 2])
	# a listener ring around the busker by the river
	for k in 9:
		var an := -0.9 + k * 0.32
		stand(Vector3(-68, 0, 2) + Vector3(sin(an), 0, cos(an)) * _rng.randf_range(3.2, 4.2), an, ["idle", "idle", "talk"][k % 3])
	stand(Vector3(-68, 0, 2), PI, "talk", 6)

func fill(c: Vector3) -> void:
	focus = c
	for i in range(agents.size() - 1, -1, -1):
		if not agents[i].fixed:
			agents.remove_at(i)
	for i in density:
		var g := _new_agent()
		_place(g, true)
		agents.append(g)

func _place(g: Agent, first := false) -> void:
	for tries in 14:
		var e: Array = edges[_rng.randi() % edges.size()]
		var p := nodes[int(e[0])].lerp(nodes[int(e[1])], _rng.randf())
		var d := p.distance_to(focus)
		if d > FAR - 5.0 or (d < 55.0 and not first) or (int(e[3]) != -1):
			continue
		var fw := _rng.randf() < 0.5
		g.a = int(e[0]) if fw else int(e[1])
		g.b = int(e[1]) if fw else int(e[0])
		g.edge_w = e[2]
		g.off = _rng.randf_range(-1.0, 1.0) * e[2]
		g.pos = p + _side(g) * g.off
		var dir := nodes[g.b] - nodes[g.a]
		g.yaw = atan2(-dir.x, -dir.z)
		g.v = g.speed
		return

func _side(g: Agent) -> Vector3:
	var d := nodes[g.b] - nodes[g.a]
	d.y = 0
	return d.normalized().cross(Vector3.UP)

func _next(g: Agent) -> void:
	var opts: Array = links[g.b]
	var best := -1
	for t in 6:
		var id: int = opts[_rng.randi() % opts.size()]
		var e: Array = edges[id]
		var o := int(e[1]) if int(e[0]) == g.b else int(e[0])
		if o == g.a and opts.size() > 1:
			continue
		best = id
		break
	if best < 0:
		best = opts[0]
	var e: Array = edges[best]
	if int(e[3]) != -1 and traffic and not traffic.may_cross(int(e[3]), int(e[4]), nodes[g.b]):
		g.wait = 0.6
		return
	var from := g.b
	g.b = int(e[1]) if int(e[0]) == from else int(e[0])
	g.a = from
	g.edge_w = e[2]
	g.off = clampf(g.off, -e[2], e[2])

func shout(at: Vector3, kind: String, r := 18.0, chance := 0.7) -> void:
	var n := 0
	for g in agents:
		var d := g.pos.distance_to(at)
		if d < r and _rng.randf() < chance * (1.0 - 0.5 * d / r):
			if kind == "cheer" and g.home == "sit" and _rng.randf() < 0.6:
				continue
			_mood(g, kind, _rng.randf_range(1.4, 2.6) if kind == "cheer" else _rng.randf_range(0.7, 1.2))
			n += 1
	if n:
		reacted.emit(kind, at)

func _mood(g: Agent, m: String, t: float) -> void:
	if g.mood != m:
		g.mood = m
	g.mood_t = t

func tick(dt: float, cam: Camera3D) -> void:
	_frame += 1
	_t += dt
	var pp := player.bmx.global_position if player else focus
	var pv := player.bmx.linear_velocity if player and player.crash_time <= 0.0 else Vector3.ZERO
	focus = pp
	var cp := cam.global_position
	var cf := -cam.global_basis.z
	for i in agents.size():
		var g := agents[i]
		var dc := g.pos.distance_to(cp)
		if not g.fixed and g.pos.distance_to(focus) > FAR:
			_place(g)
			continue
		if dc > 60.0 and (i + _frame) % 4 != 0:
			continue
		_step(g, dt * (4.0 if dc > 60.0 else 1.0), pp, pv)
	_draw_people(cp, cf)

func _step(g: Agent, dt: float, pp: Vector3, pv: Vector3) -> void:
	var rel := pp - g.pos
	var dist := rel.length()
	var want := g.speed
	var target_clip := g.clip if not g.fixed else g.home
	var walk_clip := "jog" if g.speed > 2.0 else ("walk" if g.speed > 1.2 else "stroll")
	var head := 0.0
	# ---- awareness of the rider
	if dist < 14.0 and absf(rel.y) < 2.5:
		var sp := pv.length()
		var tca := clampf(-(-rel).dot(pv) / maxf(sp * sp, 0.01), 0.0, 2.0) if sp > 1.0 else 0.0
		var near := (g.pos - (pp + pv * tca))
		near.y = 0
		if sp > 2.0 and near.length() < 1.15 and tca < 1.1 and rel.dot(pv) < 0.0:
			var s := signf(near.dot(_right(g.yaw))) if near.length() > 0.05 else 1.0
			g.side = s * 1.0
			if tca < 0.55 and g.mood != "flinch":
				_mood(g, "flinch", 0.9)
				reacted.emit("near_miss", g.pos)
		if dist < 11.0 and (sp > 3.0 or g.mood == "cheer"):
			var ly := atan2(-rel.x, -rel.z)
			head = clampf(wrapf(ly - g.yaw, -PI, PI) / 1.3, -1.0, 1.0)
			if absf(wrapf(ly - g.yaw, -PI, PI)) > 2.2:
				head = 0.0
	g.head = lerpf(g.head, head, 1.0 - exp(-5.0 * dt))
	if g.mood_t > 0.0:
		g.mood_t -= dt
		want = 0.0
		target_clip = g.mood
		if g.home == "sit" and g.mood == "flinch":
			target_clip = "sit"
		if dist < 25.0 and g.home != "sit":
			g.yaw = lerp_angle(g.yaw, atan2(-rel.x, -rel.z), 1.0 - exp(-4.0 * dt))
		if g.mood_t <= 0.0:
			g.mood = ""
	elif g.fixed:
		g.yaw = lerp_angle(g.yaw, g.home_yaw, 1.0 - exp(-2.0 * dt))
	if absf(g.side) > 0.02:
		var mv := g.side * dt * 2.4
		g.pos += _right(g.yaw) * mv * (1.0 if g.home != "sit" or not g.fixed else 0.0)
		g.side = move_toward(g.side, 0.0, dt * 2.0)
		if not g.fixed:
			g.off = clampf(g.off + mv, -g.edge_w - 0.6, g.edge_w + 0.6)
	if not g.fixed:
		if g.wait > 0.0:
			g.wait -= dt
			want = 0.0
			if g.wait <= 0.0:
				_next(g)
		if player and player.crash_time > 0.0 and dist < 2.6 and absf(wrapf(atan2(-rel.x, -rel.z) - g.yaw, -PI, PI)) < 1.3:
			want = 0.0          # nobody walks over a fallen rider
		g.v = move_toward(g.v, want, dt * (3.0 if want > 0.0 else 7.0))
		if g.mood == "" and g.wait <= 0.0:
			target_clip = walk_clip if g.v > 0.15 else "idle"
		elif g.wait > 0.0 and g.mood == "":
			target_clip = "idle"
		var b := nodes[g.b]
		var goal := b + _side(g) * g.off
		var d := goal - g.pos
		var flat := Vector2(d.x, d.z)
		if flat.length() < 0.5 and g.wait <= 0.0:
			_next(g)
		elif g.v > 0.02:
			var dir := flat.normalized()
			g.yaw = lerp_angle(g.yaw, atan2(-dir.x, -dir.y), 1.0 - exp(-5.0 * dt))
			g.pos.x += dir.x * g.v * dt
			g.pos.z += dir.y * g.v * dt
			# height follows the edge
			var a := nodes[g.a]
			var ab := Vector2(b.x - a.x, b.z - a.z)
			var k := clampf(Vector2(g.pos.x - a.x, g.pos.z - a.z).dot(ab) / maxf(ab.length_squared(), 0.01), 0, 1)
			g.pos.y = lerpf(g.pos.y, _height(a.lerp(b, k).y, g.pos), 1.0 - exp(-14.0 * dt))
	# ---- animation
	if target_clip != g.clip_b:
		if g.mix > 0.5:
			g.clip = g.clip_b
			g.phase = g.phase_b
		g.clip_b = target_clip
		g.mix = 0.0
		g.phase_b = g.phase if PersonAnim.STRIDE.has(g.clip) and PersonAnim.STRIDE.has(target_clip) else g.seed
	if g.clip_b != g.clip:
		g.mix = minf(g.mix + dt * (7.0 if g.clip_b == "flinch" else 4.0), 1.0)
		if g.mix >= 1.0:
			g.clip = g.clip_b
			g.phase = g.phase_b
			g.mix = 0.0
	g.phase = _advance(g.clip, g.phase, g.v, dt)
	g.phase_b = _advance(g.clip_b, g.phase_b, g.v, dt)

func _height(y: float, p: Vector3) -> float:
	# the carriageway is lower than the pavement
	if y > 2.9 and y < 3.1 and p.z > 57.0:
		for z: float in [68.0, 168.0]:
			if absf(p.z - z) < 5.0 and absf(p.x) < 206.0:
				return y - 0.12
		for x: float in [-200.0, 10.0, 200.0]:
			if absf(p.x - x) < 5.0 and p.z > 63.0 and p.z < 173.0:
				return y - 0.12
	return y

func _advance(c: String, ph: float, v: float, dt: float) -> float:
	if PersonAnim.STRIDE.has(c):
		return fposmod(ph + v * dt / PersonAnim.STRIDE[c], 1.0)
	return fposmod(ph + dt * {"idle": 0.16, "talk": 0.22, "cheer": 0.95, "flinch": 1.0, "sit": 0.13}[c], 1.0)

static func _right(yaw: float) -> Vector3:
	return Vector3(cos(yaw), 0, -sin(yaw))

func _draw_people(cp: Vector3, cf: Vector3) -> void:
	var count := []
	for t in TYPES.size():
		count.append([0, 0, 0])
	for g in agents:
		var r := g.pos - cp
		var d := r.length()
		if d > FAR or (d > 14.0 and r.dot(cf) < d * 0.25):
			continue
		var l := 0 if d < NEAR else (1 if d < MID else 2)
		var c: Array = count[g.type]
		var mm: MultiMesh = _mm[g.type][l]
		if c[l] >= mm.instance_count:
			continue
		var s := 0.95 + 0.09 * fmod(g.seed * 13.0, 1.0)
		mm.set_instance_transform(c[l], Transform3D(Basis(Vector3.UP, g.yaw).scaled(Vector3.ONE * s), g.pos))
		mm.set_instance_custom_data(c[l], Color(PersonAnim.start[g.clip] + g.phase * PersonAnim.CLIPS[g.clip], PersonAnim.start[g.clip_b] + g.phase_b * PersonAnim.CLIPS[g.clip_b], g.mix, g.seed))
		var show := 1.0
		if d < 6.0:
			var ax := focus - cp
			var al := ax.length()
			var k := r.dot(ax) / maxf(al, 0.1)
			show = smoothstep(0.8, 1.9, Vector2(r.x, r.z).length())
			if al < 7.0 and k > 0.0 and k < al - 0.7:
				show = minf(show, smoothstep(0.35, 0.95, (Vector2(r.x, r.z) - Vector2(ax.x, ax.z).normalized() * k).length()))
		mm.set_instance_color(c[l], Color(g.head * 0.5 + 0.5, show, 1))
		c[l] += 1
	for t in TYPES.size():
		for l in 3:
			(_mm[t][l] as MultiMesh).visible_instance_count = count[t][l]
