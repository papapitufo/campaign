extends Node3D
# A line-up of the people. Run: Godot --path . res://tests/people.tscn -- shots=<dir>
func _ready() -> void:
	var dir := OS.get_cmdline_user_args()[0].get_slice("=", 1)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 900); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); get_viewport().disable_3d = true
	var s := Scenery.new(); CityLook.light(s, 1); add_child(s)
	var f := MeshInstance3D.new(); f.mesh = PlaneMesh.new(); f.mesh.size = Vector2(60, 60); f.material_override = Kit.shell(Color(0.35, 0.36, 0.38), 0.9, 0.0); add_child(f)
	var row := [["cleaner", 0, "Sweep"], ["cleaner", 1, "Push"], ["cook", 0, "Wipe"], ["cook", 1, "Idle"], ["cook", 2, "Interact"], ["waiter", 0, "Tray"], ["waiter", 1, "Tray"], ["clerk", 0, "Idle_Talking"], ["clerk", 1, "Phone"], ["clerk", 2, "Idle"], ["clerk", 3, "Idle"], ["porter", 0, "Idle"], ["porter", 1, "Idle_Talking"], ["typist", 0, "Type"], ["typist", 1, "Phone"], ["busker", 0, "Strum"], ["walker", 0, "Lead"], ["courier", 0, "Walk"], ["courier", 1, "Carry"], ["builder", 0, "Hold"], ["builder", 1, "Fixing_Kneeling"], ["gardener", 0, "Water"], ["cleaner", 2, "Cower"]]
	for i in row.size():
		var p := Person.new(); add_child(p); p.setup(row[i][0], row[i][1]); p.enter(Transform3D(Basis(Vector3.UP, PI), Vector3(i * 1.5, 0, 0)), row[i][2])
		for k in 30: p.show_state(0.05, Vector3(i * 1.5, 1, 3))
	var a := Avatar.new(); add_child(a); a.setup(0, 3, 1); a.position = Vector3(-1.6, 0, 0)
	for k in 60: a.show_state(Vector3.ZERO, PI, 0.0, true, false, false, 2, true, 0, 1 / 60.0)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current()
	var views: Array = []
	for i in 8: views.append(["g%d" % i, Vector3(i * 4.5 - 0.2, 1.45, 3.9), Vector3(i * 4.5 - 0.2, 0.98, 0), 62.0])
	for i in 23: views.append(["f%d" % i, Vector3(i * 1.5 + 0.12, 1.60, 0.95), Vector3(i * 1.5, 1.50, 0), 38.0])
	for i in 4: views.append(["b%d" % i, Vector3(i * 6.0 + 1.0, 1.6, -4.2), Vector3(i * 6.0 + 1.0, 0.98, 0), 68.0])
	for v in views:
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for k in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/people_%s.png" % [dir, v[0]])
	get_tree().quit()
