extends Node3D
# Still views of the playable map at 1920x1080. Run: Godot --path . res://tests/tour.tscn -- shots=<dir> [seed=N] [ring=N] [quality=N]
func _ready() -> void:
	var o := {"shots": "", "seed": "5", "ring": "262", "quality": "2"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1080); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; add_child(vp); get_viewport().disable_3d = true
	var arena := Arena.new(); add_child(arena); arena.build(int(o.seed))
	var sc := Scenery.new(); add_child(sc); sc.build(arena, int(o.quality)); sc.set_front(Vector3(0, 0, float(o.ring)), true)
	var h := func(x: float, z: float) -> Vector3: return Vector3(x, arena.height(x, z), z)
	var list := [[Vector3(-20.2, 0, 22), Vector3(0, 0, -4.0), 2, 2.33, 0.0], [Vector3(-17.0, 0, 14), Vector3(0, 0, 0), 1, 2.0, 2.6], [Vector3(-21, 0, 2), Vector3(0, 0, -7), 3, 2.5, -0.2], [Vector3(1.5, 0, 30), Vector3(-2, 0, 0), 2, 1.8, 0.9]]
	for i in list.size():
		var q: Array = list[i]; var a := Avatar.new(); add_child(a); a.setup(i, [7, 12, 3, 4][i]); a.position = h.call(q[0].x, q[0].z)
		for s in int(q[3] * 60): a.show_state(q[1], q[4], 0.0, true, false, false, q[2], true, 0, 1 / 60.0)
	var hill := arena.hills[0]
	var cam := Camera3D.new(); cam.far = 1500; vp.add_child(cam); cam.make_current()
	for v in [["street", Vector3(-19.3, 5.1, 27), Vector3(-19.2, 5.3, 0), 60.0], ["squad", Vector3(-18.4, 4.9, 10.2), Vector3(-19.4, 4.6, 20), 60.0], ["corner", Vector3(3.0, 5.0, 34), Vector3(-6, 5.6, 0), 65.0], ["over", Vector3(75, 34, 95), Vector3(0, 2, 0), 55.0], ["hill", h.call(hill.x, hill.y) + Vector3(0, 4, 0), Vector3(0, 6, 0), 60.0]]:
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for i in 90: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/tour_%s.png" % [o.shots, v[0]])
	var extra := []
	for q in arena.sites:
		var c := Vector3(q[0], q[2], q[1]); var out := Vector3(q[0], 0, q[1]).normalized()
		extra.append(["site%d" % q[3], c - out * 34 + Vector3(0, 9, 0) + out.cross(Vector3.UP) * 14, c + Vector3(0, 1.5, 0), 60.0])
	var h0: Dictionary = arena.houses[0]; var t0: Transform3D = h0.t
	extra.append(["room", t0 * Vector3(h0.w / 2 - 0.8, 1.6, h0.d / 2 - 0.9), t0 * Vector3(-h0.w / 2, 1.2, -h0.d / 2 + 2), 75.0])
	extra.append(["room2", t0 * Vector3(h0.w / 2 - 0.8, 4.9, -h0.d / 2 + 0.9), t0 * Vector3(-h0.w / 2 + 1, 4.4, h0.d / 2), 75.0])
	var tk: Dictionary = arena.houses.filter(func(b): return b.decks.size() > 0)[0]
	extra.append(["roof", tk.t * Vector3(-tk.w / 2 + 1, tk.floors * Buildings.H + 1.65, -tk.d / 2 + 1), tk.t * Vector3(tk.w / 2 + 5, tk.floors * Buildings.H + 0.6, 4.2), 70.0])
	extra.append(["crown", Vector3(hill.x, 24, hill.y) + Vector3(-hill.x, 0, -hill.y).normalized() * 30, Vector3(hill.x, 21, hill.y), 60.0])
	extra.append(["road", Vector3(arena.roads[0][0].x, 6.2, arena.roads[0][0].y).lerp(Vector3(arena.roads[0][1].x, 6.2, arena.roads[0][1].y), 0.3), Vector3(arena.roads[0][1].x, 4.5, arena.roads[0][1].y), 60.0])
	extra.append(["map", Vector3(0, 260, 190), Vector3(0, 0, 15), 60.0])
	sc.set_front(Vector3(0, 0, 900), false)
	for v in extra:
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for i in 50: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/tour_%s.png" % [o.shots, v[0]])
	for v in [["front", Vector3(-19.3, 5.1, 27), Vector3(-19.2, 6.3, 0), Vector3(10, 30, 45.0)], ["front_far", Vector3(75, 34, 95), Vector3(0, 6, 0), Vector3(20, 0, 70.0)], ["front_in", Vector3(-19.3, 5.1, 27), Vector3(-19.2, 6.3, 0), Vector3(-19, 60, 40.0)]]:
		sc.set_front(v[3], true); cam.look_at_from_position(v[1], v[2]); cam.fov = 65
		for i in 60: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/tour_%s.png" % [o.shots, v[0]])
	print("blocks ", arena.houses.size(), " boxes ", arena.boxes.size(), " loot ", arena.loot_spots.size())
	get_tree().quit()
