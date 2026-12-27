extends Node3D
# A line-up of the people. Run: Godot --path . res://tests/people.tscn -- shots=<dir>
func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0].get_slice("=", 1)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 900); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); get_viewport().disable_3d = true
	var s := Scenery.new(); CityLook.light(s, 1); add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(60, 60); f.material_override = Kit.shell(Color(0.35, 0.36, 0.38), 0.9, 0.0); add_child(f)
	var rows := [[["cleaner", "Sweep"], ["waiter", "Tray"], ["cook", "Wipe"], ["clerk", "Idle"], ["porter", "Idle_Talking"], ["cleaner", "Hold"], ["cook", "Interact"], ["typist", "Type"], ["cleaner", "Push"], ["clerk", "Cower"]]]
	for i in rows[0].size():
		var p := Person.new(); add_child(p); p.setup(rows[0][i][0], i * 3 + 1); p.enter(Transform3D(Basis(Vector3.UP, PI), Vector3(i * 1.0 - 4.5, 0, 0)), rows[0][i][1])
		for k in 30: p.show_state(0.05, Vector3.ZERO)
	var a := Avatar.new(); add_child(a); a.setup(0, 3, 1); a.position = Vector3(5.6, 0, 0)
	for k in 60: a.show_state(Vector3.ZERO, PI, 0.0, true, false, false, 2, true, 0, 1 / 60.0)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current()
	for v in [["row", Vector3(0.5, 1.5, 7.6), Vector3(0.5, 0.95, 0), 60.0], ["left", Vector3(-3.2, 1.5, 3.3), Vector3(-3.0, 1.1, 0), 50.0], ["right", Vector3(2.4, 1.5, 3.3), Vector3(2.4, 1.1, 0), 50.0], ["back", Vector3(-2.0, 1.6, -3.6), Vector3(-2.6, 1.0, 0), 60.0]]:
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for k in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/people_%s.png" % [dir, v[0]])
	get_tree().quit()
