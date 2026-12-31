extends SceneTree
## Contact sheet: every gesture of a few people from two sides. godot --path . -s scripts/test_people.gd -- out.png
func _initialize() -> void:
	var W := 300
	var H := 420
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	root.size = Vector2i(320, 200)
	root.add_child(vp)
	await process_frame
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.62, 0.66, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.75, 0.8)
	e.ambient_light_energy = 0.6
	we.environment = e
	vp.add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 150, 0)
	l.light_energy = 1.2
	l.shadow_enabled = true
	vp.add_child(l)
	var g := MeshInstance3D.new()
	g.mesh = PlaneMesh.new()
	g.mesh.size = Vector2(60, 60)
	vp.add_child(g)
	var cam := Camera3D.new()
	cam.fov = 26
	vp.add_child(cam)
	cam.current = true
	var crowd := Crowd.new()
	vp.add_child(crowd)
	PersonAnim.layout()
	var types := ["commuter_m", "tee_f", "elder_m", "jog_f"]
	var poses := [["walk", 0.0], ["walk", 0.25], ["walk", 0.45], ["stroll", 0.7], ["jog", 0.05], ["jog", 0.35], ["idle", 0.2], ["talk", 0.3], ["cheer", 0.3], ["flinch", 0.0], ["sit", 0.0]]
	var sheet := Image.create(W * poses.size(), H * types.size() * 2, false, Image.FORMAT_RGB8)
	for t in types.size():
		var mm: MultiMesh = crowd._load(types[t])[0]
		mm.visible_instance_count = 1
		for p in poses.size():
			var row: float = PersonAnim.start[poses[p][0]] + poses[p][1] * PersonAnim.CLIPS[poses[p][0]]
			mm.set_instance_transform(0, Transform3D())
			mm.set_instance_custom_data(0, Color(row, row, 0, 0.13 * t + 0.1))
			mm.set_instance_color(0, Color(0.5, 1, 1))
			for a in 2:
				cam.position = Vector3(0, 1.0, 0) + ([Vector3(-0.5, 0.12, -1), Vector3(1, 0.05, 0)][a] as Vector3).normalized() * 5.0
				cam.look_at(Vector3(0, 0.95, 0))
				await process_frame
				await process_frame
				await RenderingServer.frame_post_draw
				var im := vp.get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(p * W, (t * 2 + a) * H))
		mm.visible_instance_count = 0
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()
