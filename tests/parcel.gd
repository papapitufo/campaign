extends Node3D
# A delivery from the call to the open crate. Run: Godot --path . res://tests/parcel.tscn -- shots=<dir> [map=1] [seed=N]
func _ready() -> void:
	var o := {"shots": "", "seed": "5", "map": "1"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1080); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; add_child(vp); get_viewport().disable_3d = true
	Sounds.load_all(); Avatar.prepare(self)
	for sd in 40: # every seed has to find open ground for all three, inside the circle it is meant for
		var t := Arena.new(); t.map = int(o.map) if sd < 6 else 0; add_child(t); t.build(sd + 1); var z := Zone.new(sd + 1, t); var p := Parcels.new(sd + 1, t, z)
		if p.list.size() < 3 or p.list.any(func(q): return z.outside(q.at, q.lands) > 0): print("PARCEL seed %d: only %d placed, or outside" % [sd + 1, p.list.size()])
		t.free()
	var arena := Arena.new(); arena.map = int(o.map); add_child(arena); arena.build(int(o.seed)); var zone := Zone.new(int(o.seed), arena); var parcels := Parcels.new(int(o.seed), arena, zone)
	var sc := Scenery.new(); add_child(sc); sc.build(arena, 1); sc.set_front(Vector3(0, 0, 900), false)
	var look := ParcelLook.new(); add_child(look); look.setup(parcels)
	print("PARCEL ", parcels.list)
	var q: Dictionary = parcels.list[1]; var at: Vector3 = q.at
	var g := Loot.model(Rules.GOLD); add_child(g); g.position = at + Vector3(0, 0.12, 0); g.visible = false
	var a := Avatar.new(); add_child(a); a.setup(0, 7, 4); a.position = at + Vector3(1.9, 0, 1.2); a.gild(true); a.visible = false
	for s in 60: a.show_state(Vector3.ZERO, 3.6, 0.0, true, false, false, 9, true, 0, 1 / 60.0)
	var cam := Camera3D.new(); cam.far = 1500; vp.add_child(cam); cam.make_current()
	for v in [["fly", q.lands - Parcels.FALL - 1.2, Vector3(1.5, 1.8, 24), 40.0, 85.0], ["fall", q.lands - 6.5, Vector3(1.5, 1.8, 24), 17.0, 75.0], ["low", q.lands - 0.9, Vector3(1.5, 1.7, 9), 3.5, 70.0], ["open", q.lands + 0.45, Vector3(1.0, 1.7, 6.5), 1.2, 70.0], ["done", q.lands + 9.0, Vector3(0.8, 1.7, 5), 0.8, 60.0], ["far", q.lands + 5.0, Vector3(4, 1.7, 60), 12.0, 70.0]]:
		cam.look_at_from_position(at + v[2], at + Vector3(0, v[3], 0)); cam.fov = v[4]; g.visible = v[0] in ["done"]; a.visible = v[0] == "done"
		for i in 60:
			look.show_state(v[1] - 1.0 + i / 60.0, 1 / 60.0)
			await get_tree().process_frame
		look.show_state(v[1], 0.016)
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/parcel_%s.png" % [o.shots, v[0]])
	get_tree().quit()
