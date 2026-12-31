class_name PersonAnim
extends RefCounted
## Procedural walk cycles and gestures, baked to a texture so that hundreds of people cost no CPU skinning.
## Each row is one frame, each bone uses three texels (a 3 x 4 matrix from the bind pose to the posed model).

const CLIPS := {"walk": 32, "stroll": 32, "jog": 24, "idle": 48, "talk": 48, "cheer": 24, "flinch": 16, "sit": 48}
const STRIDE := {"walk": 1.42, "stroll": 1.05, "jog": 2.05}   # metres for one full cycle
static var start := {}      # clip -> first row
static var rows := 0

static func layout() -> void:
	if rows:
		return
	for k: String in CLIPS:
		start[k] = rows
		rows += CLIPS[k] + 1

static func bake(r: RiderRig, skin: Skin) -> ImageTexture:
	layout()
	var nb := RiderRig.BONES.size()
	var im := Image.create(nb * 3, rows, false, Image.FORMAT_RGBAF)
	var bind: Array[Transform3D] = []
	for i in nb:
		bind.append((Transform3D(r.rest_b[i], r.rest[i])).affine_inverse())
	for k: String in CLIPS:
		for f in CLIPS[k] + 1:
			pose(r, k, fmod(float(f) / CLIPS[k], 1.0))
			for b in nb:
				var m := Transform3D(r.rot[b] * r.rest_b[b], r.pos[b]) * bind[b]
				for c in 3:
					im.set_pixel(b * 3 + c, start[k] + f, Color(m.basis.x[c], m.basis.y[c], m.basis.z[c], m.origin[c]))
	return ImageTexture.create_from_image(im)

static func _leg(r: RiderRig, left: bool, foot: Vector3, pitch: float, toe_bend: float, out := 0.08) -> void:
	var s := -1.0 if left else 1.0
	var th := RiderRig.THIGH_L if left else RiderRig.THIGH_R
	r._fk(th, r.rot[RiderRig.HIPS])
	r._limb(th, th + 1, th + 2, foot, Vector3(s * 0.12, 0.0, -1.0).normalized(), Vector3(0, 0, -1))
	r.rot[th + 2] = Basis.from_euler(Vector3(pitch, -s * out, 0))
	r._fk(th + 3, r.rot[th + 2] * Basis(Vector3.RIGHT, toe_bend))

static func _arm(r: RiderRig, left: bool, wrist: Vector3, pole: Vector3) -> void:
	var a := RiderRig.ARM_L if left else RiderRig.ARM_R
	r._limb(a, a + 1, a + 2, wrist, pole.normalized(), Vector3(0, -0.15, 1.0).normalized())
	r.rot[a + 2] = r.rot[a + 1]

static func _trunk(r: RiderRig, hip: Vector3, pitch: float, yaw: float, roll: float, head_p := 0.0) -> void:
	r.pos[RiderRig.HIPS] = hip
	r.rot[RiderRig.HIPS] = Basis.from_euler(Vector3(-pitch * 0.4, yaw, roll))
	r._fk(RiderRig.SPINE, Basis.from_euler(Vector3(-pitch * 0.8, yaw * 0.2, -roll * 0.3)))
	r._fk(RiderRig.CHEST, Basis.from_euler(Vector3(-pitch, -yaw * 0.8, -roll * 0.6)))
	r._fk(RiderRig.NECK, Basis.from_euler(Vector3(-pitch * 0.5 - head_p * 0.5, -yaw * 0.2, 0)))
	r._fk(RiderRig.HEAD, Basis.from_euler(Vector3(-head_p, 0, 0)))
	for c: int in [RiderRig.CLAV_L, RiderRig.CLAV_R]:
		r._fk(c, r.rot[RiderRig.CHEST])
	r._fk(RiderRig.ARM_L, r.rot[RiderRig.CLAV_L])
	r._fk(RiderRig.ARM_R, r.rot[RiderRig.CLAV_R])

static func _gait(r: RiderRig, t: float, stride: float, stance: float, lift: float, bob: float, lean: float, jog: bool) -> void:
	var h0 := r.rest[RiderRig.HIPS]
	var ank := r.rest[RiderRig.FOOT_L]
	var ph := t * TAU
	var reach := stride * stance * 0.5
	var drop := 0.030 if not jog else 0.055
	var y := h0.y - drop + bob * cos(ph * 2.0 + (0.0 if not jog else PI * 0.75))
	_trunk(r, Vector3(0.016 * sin(ph), y, h0.z), lean, 0.10 * sin(ph + PI * 0.5) * (1.4 if jog else 1.0), 0.025 * sin(ph))
	for side in 2:
		var left := side == 0
		var u := fposmod(t + (0.0 if left else 0.5), 1.0)
		var z: float
		var ly := 0.0
		var pit := 0.0
		var toe := 0.0
		if u < stance:
			var q := u / stance
			z = lerpf(-reach, reach, q)
			pit = lerpf(0.30, 0.0, clampf(q / 0.16, 0, 1)) if not jog else lerpf(0.12, 0.0, clampf(q / 0.2, 0, 1))
			var off := smoothstep(0.62, 1.0, q)
			pit -= off * 0.62
			toe = off * 0.5
			ly = off * 0.085 + 0.012 * clampf(1.0 - q / 0.16, 0, 1)
		else:
			var q := (u - stance) / (1.0 - stance)
			var e := q * q * (3.0 - 2.0 * q)
			z = lerpf(reach, -reach, e)
			ly = lerpf(0.085, 0.012, q) + sin(q * PI) * lift
			pit = lerpf(-0.62, 0.30 if not jog else 0.12, smoothstep(0.0, 0.85, q)) - (0.5 * sin(q * PI) if jog else 0.0)
			toe = lerpf(0.5, 0.0, clampf(q * 3.0, 0, 1))
		_leg(r, left, Vector3(ank.x * (0.86 if left else -0.86), ank.y + ly, h0.z + z + 0.03), pit, toe)
		var sw := cos(ph + (PI if left else 0.0)) # arms swing against the legs
		var s := -1.0 if left else 1.0
		var sh := r.pos[RiderRig.ARM_L if left else RiderRig.ARM_R]
		if jog:
			_arm(r, left, sh + Vector3(-s * 0.02 - s * 0.05 * maxf(-sw, 0), -0.20 + 0.06 * -sw, -0.13 + sw * 0.20), Vector3(s * 0.35, -0.35, 1.0))
		else:
			_arm(r, left, sh + Vector3(s * 0.085, -0.475 + 0.03 * absf(sw), sw * 0.20 - 0.05), Vector3(s * 0.25, -0.1, 1.0))

static func pose(r: RiderRig, k: String, t: float) -> void:
	var h0 := r.rest[RiderRig.HIPS]
	var ank := r.rest[RiderRig.FOOT_L]
	var a := t * TAU
	match k:
		"walk":
			_gait(r, t, STRIDE.walk, 0.60, 0.045, 0.016, 0.05, false)
			return
		"stroll":
			_gait(r, t, STRIDE.stroll, 0.63, 0.035, 0.010, 0.02, false)
			return
		"jog":
			_gait(r, t, STRIDE.jog, 0.36, 0.17, 0.032, 0.14, true)
			return
	var hip := Vector3(0, h0.y - 0.012, h0.z)
	var fl := Vector3(ank.x * 1.05, ank.y, h0.z + 0.02)
	var fr := Vector3(-ank.x * 1.05, ank.y, h0.z + 0.0)
	var pl := 0.0
	var pr := 0.0
	var br := sin(a * 2.0) * 0.004
	match k:
		"idle":
			hip += Vector3(0.028 * sin(a), br, 0)
			_trunk(r, hip, 0.02 + br, 0.04 * sin(a), 0.035 * sin(a), 0.06 * sin(a + 1.0))
		"talk":
			hip += Vector3(0.022 * sin(a), br, 0)
			_trunk(r, hip, 0.05, 0.10 * sin(a), 0.03 * sin(a), 0.07 * sin(a * 3.0))
		"cheer":
			var j := absf(sin(a)) 
			hip.y += j * 0.045 - 0.02
			fl.y += maxf(j - 0.45, 0.0) * 0.05
			fr.y = fl.y
			pl = -maxf(j - 0.3, 0.0) * 0.45
			pr = pl
			_trunk(r, hip, -0.05, 0.06 * sin(a), 0.0, -0.12)
		"flinch":
			var q := 1.0 + 0.02 * sin(a)
			hip += Vector3(0.0, -0.075, 0.10)
			fr += Vector3(0.05, 0, 0.30)
			pr = -0.35
			fr.y += 0.05
			_trunk(r, hip, -0.16 * q, 0.22, 0.0, 0.10)
		"sit":
			hip = Vector3(0, 0.555, 0.0)
			fl = Vector3(ank.x * 1.25, ank.y, -0.46)
			fr = Vector3(-ank.x * 1.25, ank.y, -0.40)
			_trunk(r, hip, -0.06 + br, 0.05 * sin(a), 0.0, 0.07 * sin(a))
	_leg(r, true, fl, pl, -pl)
	_leg(r, false, fr, pr, -pr)
	for side in 2:
		var left := side == 0
		var s := -1.0 if left else 1.0
		var sh := r.pos[RiderRig.ARM_L if left else RiderRig.ARM_R]
		var c := r.pos[RiderRig.CHEST]
		match k:
			"idle":
				_arm(r, left, sh + Vector3(s * 0.075, -0.485, 0.0 - 0.02 * sin(a)), Vector3(s * 0.3, 0, 1))
			"talk":
				if left:
					_arm(r, left, sh + Vector3(s * 0.075, -0.485, 0.0), Vector3(s * 0.3, 0, 1))
				else:
					_arm(r, left, sh + Vector3(-0.02 + 0.07 * sin(a * 2.0), -0.22 + 0.06 * sin(a * 3.0), -0.32), Vector3(s * 0.5, -0.5, 0.6))
			"cheer":
				var pump := sin(a + (0.0 if left else 1.2))
				_arm(r, left, sh + Vector3(s * 0.14, 0.40 + 0.06 * pump, -0.12), Vector3(s * 1.0, -0.2, 0.1))
			"flinch":
				_arm(r, left, c + Vector3(s * 0.17, 0.13 + (0.06 if left else 0.0), -0.40), Vector3(s * 0.8, -0.8, 0.2))
			"sit":
				_arm(r, left, Vector3(s * 0.13, 0.66, -0.27), Vector3(s * 0.9, 0.0, 0.7))
