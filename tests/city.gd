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
	if o.has("list"): for t in arena.things: if t[0] == o.list: print("LIST ", t[1].origin, t[2])
	print("CITY built in %d + %d ms" % [t1 - t0, Time.get_ticks_msec() - t1])
	for q in [[Vector3(-7.4, 3, 121), Vector3(0, 0, -7.2), 2, 1.9], [Vector3(-33, 3, 60), Vector3(0, 0, -7.2), 0, 2.2], [Vector3(-30.5, 3, 56.5), Vector3(0, 0, 4), 1, 2.0]]:
		var a := Avatar.new(); add_child(a); a.setup(q[2], 7, q[2] * 2); a.position = q[0]
		for s in int(q[3] * 60): a.show_state(q[1], 0.0, 0.0, true, false, false, q[2], true, 0, 1 / 60.0)
	for i in 7: # a row to look at: one of each, one with a driver, one hurt, one burnt
		var at := Transform3D(Basis(Vector3.UP, 0.12), Vector3(-31.0 + i * 3.1, 3.0, 85.5 - i * 0.6))
		arena.cars.add(arena, at, [0, 0, 2, 3, 4, 5, 3][i], [0, 990, 180, 550, 410, 60, 440][i]); var c: Dictionary = arena.cars.list[-1]
		if i == 6: c.hp = 0.0
		var v := CarView.new(); add_child(v); v.setup(c, true); sc.car_views.append(v)
		if i == 0:
			var a := Avatar.new(); add_child(a); a.setup(0, 3, 1); a.doing = 3; a.position = at * (Cars.KINDS[0].seat as Vector3)
			for s in 60: a.show_state(Vector3.ZERO, 0.12, 0.0, true, false, false, 2, true, 0, 1 / 60.0)
	sc.show_cars(0.016)
	var extra := []
	var seen := {}
	for h in arena.houses: # inside and outside one of each kind
		if not h.has("plan") or seen.get(h.plan, 0) > 1: continue
		seen[h.plan] = seen.get(h.plan, 0) + 1; var n: String = h.plan + ("" if seen[h.plan] == 1 else "2"); var t: Transform3D = h.t
		extra.append([n + "_out", t * Vector3(-3.0, 1.8, h.d / 2 + 8.5), t * Vector3(0.6, 2.6, h.d / 2), 78.0])
		extra.append([n + "_in", t * Vector3(h.w / 2 - 0.9, 1.75, h.d / 2 - 1.0), t * Vector3(-h.w / 2 + 2.0, 1.3, -h.d / 2 + 2.5), 82.0])
		if h.floors > 1: extra.append([n + "_up", t * Vector3(-h.w / 2 + 2.4, (3.3 if h.plan != "store" else 2.95) + 1.65, h.d / 2 - 1.2 if h.plan != "store" else -h.d / 2 + 1.0), t * Vector3(h.w / 2 - 1.0, 4.0, -h.d / 2 + 1.5 if h.plan != "store" else h.d / 2), 82.0])
	for q in arena.doorways: # doors from close by
		if seen.has("door_" + q[3]): continue
		seen["door_" + q[3]] = 1; var at_: Transform3D = q[0]
		extra.append(["door_" + q[3], at_ * Vector3(1.1, 1.6, 2.3), at_ * Vector3(-0.1, 1.15, 0), 70.0])
	for h in arena.houses: # and the smaller ones, one of each skin and one of each trade
		if h.has("plan"): continue
		var t: Transform3D = h.t
		for n in ["s%d" % h.skin, h.life[0]]:
			if seen.has(n) or absf(t.origin.x) > 170: continue
			seen[n] = 1
			if n[0] == "s" and n.length() == 3: extra.append([n, t * Vector3(-4.5, 2.2, h.d / 2 + 9.0), t * Vector3(0.4, 4.4, h.d / 2), 75.0])
			else: extra.append([n, t * Vector3(h.w / 2 - 0.8, 1.8, h.d / 2 - 0.9), t * Vector3(-h.w / 2 + 2.6, 1.0, -h.d / 2 + 3.0), 85.0])
		for f in range(1, h.floors):
			if seen.has("up_" + h.life[f]): continue
			seen["up_" + h.life[f]] = 1
			extra.append(["up_" + h.life[f], t * Vector3(-h.w / 2 + 2.3, f * 3.3 + 1.75, h.d / 2 - 0.7), t * Vector3(h.w / 2 - 1.5, f * 3.3 + 0.9, 1.0), 85.0])
	var cam := Camera3D.new(); cam.far = 1500; vp.add_child(cam); cam.make_current()
	var views := [["avenue", Vector3(-7.0, 4.9, 126), Vector3(-9.5, 6.6, 60), 72.0], ["square", Vector3(-31.0, 4.8, 66), Vector3(-38, 9.0, 20), 75.0], ["aerial", Vector3(-70, 120, 250), Vector3(10, 20, 20), 60.0], ["drop", Vector3(10, 165, -205), Vector3(5, 20, 0), 72.0], ["park", Vector3(-34, 6.5, -186), Vector3(-12, 16, -90), 70.0], ["terminal", Vector3(103, 5.0, 92), Vector3(108, 24, 50), 75.0], ["hall", Vector3(100, 5, 60.5), Vector3(99, 6, 40), 80.0], ["houses", Vector3(-104, 5.2, -7), Vector3(-122, 7.5, 2), 75.0], ["highline", Vector3(-149, 10.2, 110), Vector3(-148.5, 10, 60), 72.0], ["library", Vector3(56, 5, 100), Vector3(36, 7, 90), 75.0], ["plaza", Vector3(47, 6, 24), Vector3(16, 20, 2), 80.0], ["fifth", Vector3(47, 5.2, 146), Vector3(30, 60, 175), 80.0], ["map", Vector3(0, 430, 10), Vector3(0, 0, 0), 62.0], ["cars", Vector3(-31.4, 4.7, 90.5), Vector3(-27, 3.7, 82), 62.0], ["cars2", Vector3(-12.5, 4.9, 76.5), Vector3(-20, 3.6, 83), 60.0], ["coupe", Vector3(-24.6, 4.3, 87.5), Vector3(-21.8, 3.7, 83.7), 50.0], ["seat", Vector3(-34.6, 4.4, 87.6), Vector3(-30.9, 3.95, 85.6), 38.0], ["wall", Vector3(-4.6, 4.8, 128), Vector3(4, 7.5, 118), 75.0], ["wall2", Vector3(56, 4.8, -20), Vector3(42, 9, -34), 75.0], ["corner", Vector3(-72, 4.8, 24), Vector3(-88, 12, 8), 80.0], ["sub_in", Vector3(57.8, 4.9, 103), Vector3(55.4, 3.2, 92), 70.0, 43.0], ["sub_down", Vector3(55.6, 4.5, 95.5), Vector3(55.6, -2.5, 82), 75.0, 43.0], ["sub_low", Vector3(55.6, 0.6, 89.8), Vector3(55.0, -2.5, 80), 80.0, 43.0], ["platform", Vector3(55.8, -1.2, 85), Vector3(51.5, -1.9, 66), 78.0, 43.0], ["platform2", Vector3(45.0, -1.2, 59), Vector3(55.5, -1.6, 74), 78.0, 46.0], ["tunnel", Vector3(50.9, -2.4, 100), Vector3(49.0, -2.9, 70), 75.0, 43.0], ["train_in", Vector3(48.3, -1.35, 83.5), Vector3(48.2, -1.8, 70), 82.0, 43.0], ["el", Vector3(149.6, 4.8, 104), Vector3(155.5, 8.5, 74), 78.0, 33.0], ["el_under", Vector3(154.8, 4.7, 46), Vector3(156, 6.5, 10), 75.0, 33.0], ["el_plat", Vector3(160.5, 11.8, 84), Vector3(155, 11.2, 62), 78.0, 33.0], ["el_side", Vector3(118, 13, 112), Vector3(156, 8, 74), 60.0, 33.0], ["el_in", Vector3(154.4, 11.6, 83), Vector3(154.2, 11.1, 70), 82.0, 33.0], ["crowd", Vector3(-73.5, 4.7, 60), Vector3(-72.5, 4.2, 40), 75.0], ["crowd2", Vector3(-20, 4.7, 76.4), Vector3(0, 4.0, 77.0), 70.0], ["skyline", Vector3(-240, 30, 200), Vector3(20, 40, 0), 60.0]]
	if o.has("eye"): # eye=x,y,z,tx,ty,tz;... : any place at all, saved as city_eye0.png and on
		extra = []; views = []; o.only = ""
		for e in o.eye.split(";"): var n: PackedFloat64Array = e.split_floats(","); views.append(["eye%d" % views.size(), Vector3(n[0], n[1], n[2]), Vector3(n[3], n[4], n[5]), 75.0])
	for v in views + extra:
		if o.only != "" and not o.only.split(",").has(v[0]): continue
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		if sc.trains: sc.trains.show_state(v[4] if v.size() > 4 else 43.0, v[1], 0.05)
		for k in 220: sc.show_folk(0.05, v[1])
		for i in 80: await get_tree().process_frame
		if o.has("ajar"): for k in arena.doors.size(): arena.set_door(k, 1)
		sc.doors.look = 0.0; for k in 30: sc.doors.show_state(v[1], 0.05)
		for i in 60: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("VIEW %-9s gpu %.1f ms, %d draws, %.1f M triangles" % [v[0], RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6])
		if o.shots: vp.get_texture().get_image().save_png("%s/city_%s.png" % [o.shots, v[0]])
	get_tree().quit()
