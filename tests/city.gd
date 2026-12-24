extends Node3D
# Still views of Meridian. Run: Godot --path . res://tests/city.tscn -- shots=<dir> [seed=N] [quality=N] [only=a,b]
func _ready() -> void:
	var o := {"shots": "", "seed": "5", "quality": "2", "only": ""}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1080); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; add_child(vp); get_viewport().disable_3d = true
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var t0 := Time.get_ticks_msec()
	var arena := Arena.new(); arena.map = 1; add_child(arena); arena.build(int(o.seed)); var t1 := Time.get_ticks_msec()
	var sc := Scenery.new(); add_child(sc); sc.build(arena, int(o.quality)); sc.set_front(Vector3(0, 0, 900), false)
	print("CITY built in %d + %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
	for q in [[Vector3(-7.4, 3, 121), Vector3(0, 0, -7.2), 2, 1.9], [Vector3(-33, 3, 60), Vector3(0, 0, -7.2), 0, 2.2], [Vector3(-30.5, 3, 56.5), Vector3(0, 0, 4), 1, 2.0]]:
		var a := Avatar.new(); add_child(a); a.setup(q[2], 7, q[2] * 2); a.position = q[0]
		for s in int(q[3] * 60): a.show_state(q[1], 0.0, 0.0, true, false, false, q[2], true, 0, 1 / 60.0)
	var cam := Camera3D.new(); cam.far = 1500; vp.add_child(cam); cam.make_current()
	var views := [["avenue", Vector3(-7.0, 4.9, 126), Vector3(-9.5, 6.6, 60), 72.0], ["square", Vector3(-31.0, 4.8, 66), Vector3(-38, 9.0, 20), 75.0], ["aerial", Vector3(-70, 120, 250), Vector3(10, 20, 20), 60.0], ["drop", Vector3(10, 165, -205), Vector3(5, 20, 0), 72.0], ["park", Vector3(-34, 6.5, -186), Vector3(-12, 16, -90), 70.0], ["terminal", Vector3(103, 5.0, 92), Vector3(108, 24, 50), 75.0], ["hall", Vector3(100, 5, 60.5), Vector3(99, 6, 40), 80.0], ["houses", Vector3(-104, 5.2, -7), Vector3(-122, 7.5, 2), 75.0], ["highline", Vector3(-149, 10.2, 110), Vector3(-148.5, 10, 60), 72.0], ["library", Vector3(56, 5, 100), Vector3(36, 7, 90), 75.0], ["plaza", Vector3(47, 6, 24), Vector3(16, 20, 2), 80.0], ["fifth", Vector3(47, 5.2, 146), Vector3(30, 60, 175), 80.0], ["map", Vector3(0, 430, 10), Vector3(0, 0, 0), 62.0], ["skyline", Vector3(-240, 30, 200), Vector3(20, 40, 0), 60.0]]
	for v in views:
		if o.only != "" and not o.only.split(",").has(v[0]): continue
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for i in 60: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("VIEW %-9s gpu %.1f ms, %d draws, %.1f M triangles" % [v[0], RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6])
		if o.shots: vp.get_texture().get_image().save_png("%s/city_%s.png" % [o.shots, v[0]])
	get_tree().quit()
