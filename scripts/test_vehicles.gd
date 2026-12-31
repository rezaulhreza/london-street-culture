extends SceneTree
## Contact sheet of the vehicles: godot --path . -s scripts/test_vehicles.gd -- out.png
func _initialize() -> void:
	var W := 640
	var H := 400
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	root.size = Vector2i(320, 200)
	root.add_child(vp)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load("res://assets/hdri/kloofendal_48d_partly_cloudy_puresky.hdr")
	e.sky.sky_material = pm
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	we.environment = e
	vp.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	l.light_energy = 1.8
	l.shadow_enabled = true
	vp.add_child(l)
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	g.mesh.size = Vector2(60, 60)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.25, 0.25, 0.26)
	g.material_override = gm
	vp.add_child(g)
	var cam := Camera3D.new()
	cam.fov = 28
	vp.add_child(cam)
	cam.current = true
	var fleet := Fleet.new()
	var names := ["bus", "taxi", "van", "hatch", "saloon", "police", "moto"]
	var sheet := Image.create(W * 3, H * names.size(), false, Image.FORMAT_RGB8)
	for i in names.size():
		var m := fleet.make(names[i])
		vp.add_child(m)
		m.set_instance_shader_parameter("steer", 0.3)
		var len: float = fleet.meta[names[i]].length
		var h: float = fleet.meta[names[i]].height
		for a in 3:
			var d: Vector3 = [Vector3(-0.8, 0.32, -1), Vector3(1, 0.1, 0.02), Vector3(0.75, 0.45, 1)][a]
			var r := maxf(len, h * 1.4) * (1.75 if a != 1 else 2.0)
			cam.position = Vector3(0, h * 0.45, 0) + d.normalized() * r
			cam.look_at(Vector3(0, h * 0.45, 0))
			for k in 4: await process_frame
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(a * W, i * H))
		m.free()
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
