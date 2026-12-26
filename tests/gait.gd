extends Node3D
# Running as a strip of moments seen from the side, and a check that planted feet do not skate.
# Run: Godot --path . res://tests/gait.tscn -- shots=<dir> [body=N]
func _ready() -> void:
	var o := {"shots": "", "body": "0", "heft": "0"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.16, 0.17, 0.18); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.8); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.4
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 40, 0); sun.light_energy = 2.2; sun.shadow_enabled = true; add_child(sun)
	var g := Kit.node(self, PlaneMesh.new()); g.scale = Vector3(30, 1, 60); g.material_override = Kit.shell(Color(0.24, 0.24, 0.25), 0.8, 0.0)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 420); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.5
	# name, velocity, gun (-1 none), action, gun up
	var only := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("only="): only = a.trim_prefix("only=")
	for q in [["walk", Vector3(0, 0, -1.8), 2, 0, false], ["stroll", Vector3(0, 0, -1.2), 2, 0, false], ["brisk", Vector3(0, 0, -3.0), 2, 0, false], ["jog", Vector3(0, 0, -4.5), 2, 0, false], ["jog_aim", Vector3(0, 0, -3.1), 2, 0, true], ["sprint_rifle", Vector3(0, 0, -6.9), 2, 0, false], ["sprint_pistol", Vector3(0, 0, -6.9), 0, 0, false], ["strafe", Vector3(3.1, 0, 0), 2, 0, true], ["back", Vector3(0, 0, 3.1), 2, 0, true], ["crouch", Vector3(0, 0, -2.5), 2, 3, true], ["ladder", Vector3(0, 3.6, 0), 2, 2, false], ["pullup", Vector3.ZERO, 2, 1, false], ["land", Vector3(0, 0, -3), 2, 9, false], ["idle", Vector3.ZERO, 2, 0, false]]:
		if only != "" and not only.split(",").has(q[0]): continue
		var made := []
		var slip := 0.0; var n := 0
		for i in 8:
			var a := Avatar.new(); add_child(a); a.setup(int(o.body), 7); a.heft = int(o.heft); a.treadmill = true; a.position = Vector3(0, 0, (i - 3.5) * 1.42); made.append(a)
			var v: Vector3 = q[1]; var gun: int = q[2]; var low: bool = q[3] == 3
			a.aiming = q[4]
			if q[3] == 9:
				for s in 40: a.show_state(Vector3(0, -21, -3), 0, 0, false, false, false, gun, true, 0, 1 / 60.0)
				for s in [0, 2, 5, 14, 30, 44, 54, 66][i]: a.show_state(Vector3.ZERO, 0, 0, true, false, s < 30, gun, true, 0, 1 / 60.0)
				continue
			for s in 90: a.show_state(v, 0, 0, true, false, low, gun, true, 0, 1 / 60.0)
			if q[3] < 3: a.doing = q[3]
			a.stride_u = i / 8.0; a.gait.u = i / 8.0
			if q[3] == 0: for s in 90: a.show_state(v, 0, 0, true, false, low, gun, true, 0, 1 / 60.0)
			var was := [Vector3.INF, Vector3.INF]
			for s in (30 if q[3] != 1 else i * 6 + 1) + (i * 4 if q[3] == 2 else 0):
				a.show_state(v, 0, 0, true, false, low, gun, true, 0, 1 / 60.0)
				if q[3] == 0 and v.length() > 1.0:
					for k in 2: # a foot on the ground should move back exactly as fast as the body moves on
						var f: Vector3 = a.part[["foot_l", "foot_r"][k]].position * Avatar.SCALE
						var on: bool = a.gait.up[k] < 0.0 if a.heft < 2 else f.y < (a.body.ankle + 0.02) * Avatar.SCALE
						if on and was[k].is_finite(): slip += Vector2((f - was[k]).x * 60.0 + v.x, (f - was[k]).z * 60.0 + v.z).length(); n += 1
						was[k] = f if on else Vector3.INF
		if n: print("GAIT %-14s planted foot drifts %.2f m/s at %.1f m/s, %.1f steps a second" % [q[0], slip / n, (q[1] as Vector3).length(), made[0].gait.steps_a_second])
		var top := Vector3.ZERO
		for a in made: top += (a as Avatar).to_local(a.part.head.global_transform * Vector3(0, 0.110, 0)) / 8.0
		print("     %-14s head %.2f m high, %.2f m ahead" % [q[0], top.y, -top.z])
		cam.look_at_from_position(Vector3(8, 0.98, 0), Vector3(0, 0.98, 0))
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if o.shots: vp.get_texture().get_image().save_png("%s/gait_%s.png" % [o.shots, q[0]])
		for a in made: a.queue_free()
	get_tree().quit()
