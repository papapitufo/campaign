extends Node3D
# Landings of different heights on real ground, seen the way a player sees them.
# Run: Godot --path . res://tests/crater.tscn -- shots=<dir> [map=1] [seed=5]
func _ready() -> void:
	var o := {"shots": "", "seed": "5", "map": "1", "quality": "1"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var vp := SubViewport.new(); vp.size = Vector2i(1600, 900); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; add_child(vp); get_viewport().disable_3d = true
	var arena := Arena.new(); arena.map = int(o.map); add_child(arena); arena.build(int(o.seed))
	var sc := Scenery.new(); add_child(sc); sc.build(arena, int(o.quality)); sc.set_front(Vector3(0, 0, 900), false)
	var shots := Shots.new(); add_child(shots)
	if "scenery" in shots: shots.set("scenery", sc)
	var cam := Camera3D.new(); cam.far = 1500; vp.add_child(cam); cam.make_current()
	for i in 4: await get_tree().physics_frame
	var spots := [["floor", Vector2(-7.0, 120), 5.0], ["three", Vector2(-9, 108), 11.0], ["ten", Vector2(-7.4, 96), 24.0], ["tower", Vector2(-7.4, 74), 45.0], ["kerb", Vector2(-14.4, 121), 45.0], ["park", Vector2(-20, -100), 45.0], ["roof", Vector2.INF, 30.0]]
	if int(o.map) == 0: spots = [["yard", Vector2(4, 4), 45.0], ["yard2", Vector2(-10, 22), 14.0], ["sand", Vector2(90, 20), 45.0], ["hill", Vector2(-80, 70), 45.0], ["roof", Vector2.INF, 30.0]]
	var space := get_world_3d().direct_space_state
	for q in spots:
		var at := Vector3(q[1].x, arena.height(q[1].x, q[1].y), q[1].y)
		if q[1] == Vector2.INF: # some flat roof, near its edge
			if arena.towers.is_empty(): continue
			for t in arena.towers: if t[1].y > 14 and t[1].y < 40 and t[1].x > 9: at = t[0] + Vector3(t[1].x * 0.5 - 1.6, t[1].y, 0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 2.5, at + Vector3.DOWN * 3, 1))
		if hit: at = hit.position
		var a := Avatar.new(); add_child(a); a.setup(0, 7, 1); a.position = at
		for s in 40: a.show_state(Vector3.ZERO, 0.0, 0.0, true, false, false, 2, true, 0, 1 / 60.0)
		var t0 := Time.get_ticks_usec()
		shots.crater(at, q[2])
		print("CRATER %s at %s from %.0f m: %.2f ms" % [q[0], at, q[2], (Time.get_ticks_usec() - t0) / 1000.0])
		for v in [["now", Vector3(0.7, 2.3, 4.2), Vector3(0.3, 0.9, -2), 70.0], ["play", Vector3(0.7, 2.3, 4.2), Vector3(0.3, 0.9, -2), 70.0], ["side", Vector3(4.6, 2.4, 3.4), Vector3(0, 0.2, 0), 62.0], ["low", Vector3(-3.6, 0.9, 3.0), Vector3(0, 0.25, 0), 60.0], ["far", Vector3(10, 5.0, 14), Vector3(0, 0, 0), 55.0]]:
			cam.look_at_from_position(at + v[1], at + v[2]); cam.fov = v[3]
			for i in 9 if v[0] == "now" else (110 if v[0] == "play" else 30): await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if o.shots: vp.get_texture().get_image().save_jpg("%s/cr%s_%s_%s.jpg" % [o.shots, o.map, q[0], v[0]], 0.92)
		a.queue_free()
	get_tree().quit()
