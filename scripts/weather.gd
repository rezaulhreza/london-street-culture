class_name Weather
extends Node3D
## Sky, sun, fog, rain and street lighting. One preset is active, changes blend over a few seconds.

const H := "res://assets/hdri/"
const PRESETS := {
	"golden": {"label": "Golden hour", "sky": "evening_road_01_puresky", "sky_e": 0.62, "sky_rot": 0.0, "sun": Vector2(9.5, 238.0), "sun_c": Color(1.0, 0.62, 0.34), "sun_e": 4.2, "amb": 1.05, "fog": 0.0009, "fog_c": Color(0.80, 0.58, 0.44), "wet": 0.62, "rain": 0.0, "night": 0.22, "expo": 1.0},
	"sunny": {"label": "Clear day", "sky": "kloofendal_48d_partly_cloudy_puresky", "sky_e": 0.9, "sky_rot": 0.0, "sun": Vector2(44.0, 215.0), "sun_c": Color(1.0, 0.94, 0.84), "sun_e": 2.4, "amb": 1.0, "fog": 0.0007, "fog_c": Color(0.68, 0.76, 0.86), "wet": 0.0, "rain": 0.0, "night": 0.0, "expo": 0.9},
	"overcast": {"label": "Overcast", "sky": "overcast_soil_puresky", "sky_e": 0.9, "sky_rot": 0.0, "sun": Vector2(55.0, 200.0), "sun_c": Color(0.9, 0.94, 1.0), "sun_e": 0.35, "amb": 1.1, "fog": 0.002, "fog_c": Color(0.66, 0.70, 0.74), "wet": 0.12, "rain": 0.0, "night": 0.05, "expo": 1.0},
	"rain": {"label": "Light rain", "sky": "overcast_soil_puresky", "sky_e": 0.62, "sky_rot": 40.0, "sun": Vector2(50.0, 200.0), "sun_c": Color(0.85, 0.92, 1.0), "sun_e": 0.18, "amb": 1.0, "fog": 0.0045, "fog_c": Color(0.52, 0.57, 0.62), "wet": 1.0, "rain": 0.8, "night": 0.35, "expo": 1.05},
	"night": {"label": "Night", "sky": "qwantani_night_puresky", "sky_e": 0.055, "sky_rot": 0.0, "sun": Vector2(40.0, 160.0), "sun_c": Color(0.55, 0.68, 1.0), "sun_e": 0.10, "amb": 1.0, "fog": 0.0016, "fog_c": Color(0.075, 0.085, 0.13), "wet": 0.15, "rain": 0.0, "night": 1.0, "expo": 1.15},
	"wetnight": {"label": "Rainy night", "sky": "qwantani_night_puresky", "sky_e": 0.035, "sky_rot": 0.0, "sun": Vector2(40.0, 160.0), "sun_c": Color(0.55, 0.68, 1.0), "sun_e": 0.06, "amb": 1.0, "fog": 0.0042, "fog_c": Color(0.11, 0.085, 0.085), "wet": 1.0, "rain": 0.75, "night": 1.0, "expo": 1.2},
	"fog": {"label": "Fog", "sky": "kloppenheim_06_puresky", "sky_e": 0.7, "sky_rot": 0.0, "sun": Vector2(22.0, 220.0), "sun_c": Color(1.0, 0.90, 0.78), "sun_e": 0.5, "amb": 1.1, "fog": 0.022, "fog_c": Color(0.66, 0.68, 0.70), "wet": 0.3, "rain": 0.0, "night": 0.3, "expo": 1.0},
}
const ORDER := ["golden", "sunny", "overcast", "rain", "night", "wetnight", "fog"]
# lamp kinds: 0 shop, 1 pub, 2 undercroft tube, 3 street, 4 thames, 5 modern, 6 bridge
const LAMP := {0: [Color(1.0, 0.80, 0.55), 2.6, 7.0], 1: [Color(1.0, 0.60, 0.28), 2.0, 6.0], 2: [Color(1.0, 0.92, 0.76), 4.4, 12.0], 3: [Color(1.0, 0.66, 0.34), 7.0, 17.0], 4: [Color(1.0, 0.76, 0.46), 7.0, 17.0], 5: [Color(1.0, 0.86, 0.68), 8.0, 19.0], 6: [Color(1.0, 0.76, 0.48), 4.6, 14.0]}
const LAMP_H := {3: Vector3(0, 5.0, 0), 4: Vector3(0, 3.0, 0), 5: Vector3(0, 4.7, 0), 6: Vector3(0, 3.9, 0)}

var env := Environment.new()
var sun := DirectionalLight3D.new()
var current := "golden"
var wetness := 0.0
var rain := 0.0
var night := 0.0
var pool: Array[OmniLight3D] = []
var lamp_max := 26
var world: World
var _sky := PanoramaSkyMaterial.new()
var _drops: GPUParticles3D
var _splash: GPUParticles3D
var _lt := 0.0

func setup(w: World) -> void:
	world = w
	var we := WorldEnvironment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _sky
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_white = 8.0
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.2
	env.ssr_enabled = true
	env.ssr_max_steps = 40
	env.ssr_fade_in = 0.12
	env.ssr_fade_out = 1.6
	env.ssr_depth_tolerance = 0.6
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = 0.35
	env.fog_sun_scatter = 0.25
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.14
	env.adjustment_contrast = 1.14
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0
	sun.directional_shadow_split_1 = 0.16
	sun.directional_shadow_split_2 = 0.18
	sun.directional_shadow_split_3 = 0.45
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.6
	sun.shadow_normal_bias = 1.2
	sun.shadow_bias = 0.04
	add_child(sun)
	for i in 40:
		var l := OmniLight3D.new()
		l.visible = false
		l.shadow_enabled = false
		l.omni_attenuation = 1.3
		l.light_specular = 1.4
		add_child(l)
		pool.append(l)
	_make_rain()
	apply("golden")

func apply(n: String) -> void:
	current = n
	var p: Dictionary = PRESETS[n]
	_sky.panorama = load(H + p.sky + ".hdr")
	_sky.energy_multiplier = p.sky_e
	env.sky_rotation = Vector3(0, deg_to_rad(p.sky_rot), 0)
	sun.rotation_degrees = Vector3(-p.sun.x, p.sun.y, 0)
	sun.light_color = p.sun_c
	sun.light_energy = p.sun_e
	sun.shadow_enabled = p.sun_e > 0.15
	env.ambient_light_energy = p.amb
	# at night a low blue fill keeps shapes readable, the lamps do the rest
	var dark: bool = p.night > 0.9
	env.ambient_light_color = Color(0.40, 0.44, 0.60)
	env.ambient_light_sky_contribution = 0.0 if dark else 1.0
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR if dark else Environment.AMBIENT_SOURCE_SKY
	if dark: env.ambient_light_energy = 0.75
	env.glow_hdr_threshold = 0.85 if dark else 1.1
	env.glow_intensity = 0.8 if dark else 0.45
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN if dark else Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_density = p.fog
	env.fog_aerial_perspective = 0.0 if p.fog > 0.01 else 0.35
	env.fog_light_color = p.fog_c
	env.fog_light_energy = 1.0 if p.night < 0.9 else 0.35
	env.fog_sky_affect = clampf(p.fog * 60.0, 0.05, 1.0)
	env.tonemap_exposure = p.expo
	wetness = p.wet
	rain = p.rain
	night = p.night
	RenderingServer.global_shader_parameter_set("wetness", wetness)
	RenderingServer.global_shader_parameter_set("rain", rain)
	RenderingServer.global_shader_parameter_set("night", night)
	_drops.emitting = rain > 0.0
	_drops.visible = rain > 0.0
	_splash.emitting = rain > 0.0
	_splash.visible = rain > 0.0
	_lt = 0.0

func _make_rain() -> void:
	_drops = GPUParticles3D.new()
	_drops.amount = 4200
	_drops.lifetime = 0.9
	_drops.preprocess = 1.0
	_drops.visibility_aabb = AABB(Vector3(-20, -14, -20), Vector3(40, 28, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 0.5, 14)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.spread = 1.5
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 11.0
	pm.initial_velocity_max = 14.0
	_drops.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.0055, 0.34)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.75, 0.80, 0.88, 0.17)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.disable_receive_shadows = true
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # no thick streaks close to the camera
	m.distance_fade_min_distance = 1.2
	m.distance_fade_max_distance = 4.5
	q.material = m
	_drops.draw_pass_1 = q
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)
	_splash = GPUParticles3D.new()
	_splash.amount = 500
	_splash.lifetime = 0.22
	var sm := ParticleProcessMaterial.new()
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	sm.emission_box_extents = Vector3(10, 0.01, 10)
	sm.gravity = Vector3(0, -4, 0)
	sm.direction = Vector3.UP
	sm.spread = 40.0
	sm.initial_velocity_min = 0.4
	sm.initial_velocity_max = 0.9
	_splash.process_material = sm
	var s := QuadMesh.new()
	s.size = Vector2(0.035, 0.035)
	var m2: StandardMaterial3D = m.duplicate()
	m2.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m2.albedo_color = Color(0.8, 0.85, 0.9, 0.35)
	var g := GradientTexture2D.new()
	g.width = 16
	g.height = 16
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	m2.albedo_texture = g
	s.material = m2
	_splash.draw_pass_1 = s
	add_child(_splash)

func covered(p: Vector3) -> bool:
	return (p.x > 10 and p.x < 102 and p.z > 8 and p.z < 40 and p.y < 3.8) or (p.x > -209 and p.x < -191 and p.z > -20 and p.z < 4 and p.y < 5.6)

func follow(cam: Camera3D, focus: Vector3, dt: float) -> void:
	if rain > 0.0:
		var c := cam.global_position
		var dry := covered(c)
		_drops.global_position = c + Vector3(0, 7, 0) - cam.global_basis.z * 6.0
		_splash.global_position = Vector3(focus.x, focus.y + 0.02, focus.z) - cam.global_basis.z * Vector3(4, 0, 4)
		_drops.visible = not dry
		_splash.visible = not covered(focus)
	_lt -= dt
	if _lt > 0.0:
		return
	_lt = 0.25
	var k := smoothstep(0.1, 0.9, night)
	var o := cam.global_position - cam.global_basis.z * 16.0
	var near := []
	for l: Array in world.lamps:
		if k < 0.05 and l[1] != 2:
			continue
		var d: float = o.distance_squared_to(l[0])
		if d < 6400.0:
			near.append([d, l])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for i in pool.size():
		var li := pool[i]
		if i >= mini(near.size(), lamp_max):
			li.visible = false
			continue
		var e: Array = near[i][1]
		var s: Array = LAMP[e[1]]
		li.visible = true
		li.position = e[0] + LAMP_H.get(e[1], Vector3.ZERO)
		li.light_color = s[0]
		var fade := 1.0 - smoothstep(0.75, 1.0, float(i) / lamp_max) if near.size() > lamp_max else 1.0
		li.light_energy = s[1] * (maxf(k, 0.8) if e[1] == 2 else k) * fade
		li.omni_range = s[2]
