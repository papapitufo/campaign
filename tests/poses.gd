extends Node3D
# Pose sheet for the in-game robot, plus a check that the head sits on the server's head hitbox.
# Run: Godot --path . res://tests/poses.tscn -- shots=<dir>
func _ready() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): dir = a.trim_prefix("shots=")
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.10, 0.11, 0.12); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.6, 0.7, 0.8); e.ambient_light_energy = 0.6; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3; e.ssao_enabled = true
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 150, 0); sun.light_energy = 2.2; sun.shadow_enabled = true; add_child(sun)
	var g := Kit.node(self, PlaneMesh.new()); g.scale = Vector3(30, 1, 30); g.material_override = Kit.shell(Color(0.20, 0.20, 0.21), 0.8, 0.0)
	# name, velocity, tilt, grounded, gliding, low, gun, alive, seconds
	var list := [["stand", Vector3.ZERO, 0.0, true, false, false, 2, true, 2.0], ["pistol", Vector3.ZERO, 0.15, true, false, false, 0, true, 2.0], ["walk", Vector3(0, 0, -4.6), 0.0, true, false, false, 1, true, 2.1], ["sprint", Vector3(0, 0, -7.2), 0.0, true, false, false, 2, true, 2.13], ["strafe", Vector3(4.6, 0, 0), -0.2, true, false, false, 3, true, 2.2], ["crouch", Vector3.ZERO, 0.0, true, false, true, 4, true, 2.0], ["jump", Vector3(0, 3, -4), 0.0, false, false, false, 2, true, 1.0], ["glide", Vector3(0, -8, -9), 0.0, false, true, false, -1, true, 2.0], ["dead", Vector3.ZERO, 0.0, true, false, false, -1, false, 2.0]]
	var kind := -1
	for a in OS.get_cmdline_user_args(): if a.begins_with("body="): kind = int(a.trim_prefix("body="))
	for i in list.size():
		var q: Array = list[i]; var a := Avatar.new(); add_child(a); a.setup(i if kind < 0 else kind, i + 1, i + 6 if OS.get_cmdline_user_args().has("earned") else -1); a.position = Vector3((i % 5 - 2) * 1.7, 0, (i / 5) * -3.4)
		for s in int(q[8] * 60): a.show_state(q[1], PI, q[2], q[3], q[4], q[5], q[6], q[7], 0, 1 / 60.0)
		var h: Vector3 = a.to_local(a.part.head.global_transform * Vector3(0, 0.110, 0))
		var gap := {}
		for s in ["_l", "_r"]: gap[s] = snappedf(a.part["hand" + s].position.distance_to(a.mount.transform * (Avatar.FORES[maxi(q[6], 0)] + Vector3(-0.075, -0.034, 0) if s == "_l" else Vector3(0.030, -0.015, 0.112))), 0.001)
		print("POSE %-7s head %.2f m high, %.2f forward (hitbox %.2f)  hand gap %s" % [q[0], h.y, -h.z, 1.17 if q[5] else 1.62, gap if q[6] >= 0 else "-"])
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1080); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current()
	for v in [["row1", Vector3(1.2, 1.7, 6.6), Vector3(0, 0.95, 0), 58.0], ["row2", Vector3(-1.2, 1.9, -0.9), Vector3(-1.1, 1.0, -3.4), 90.0], ["back", Vector3(3.4, 2.0, -3.0), Vector3(-0.6, 0.9, 0), 62.0], ["close", Vector3(-4.4, 1.7, 2.0), Vector3(-3.3, 1.2, 0), 50.0], ["rear", Vector3(-4.2, 1.7, -2.2), Vector3(-2.6, 1.1, 0), 62.0]]:
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if dir: vp.get_texture().get_image().save_png("%s/poses_%s.png" % [dir, v[0]])
	get_tree().quit()
