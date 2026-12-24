extends Node3D
# Running as a strip of moments seen from the side, and a check that planted feet do not skate.
# Run: Godot --path . res://tests/gait.tscn -- shots=<dir> [body=N]
func _ready() -> void:
	var o := {"shots": "", "body": "0"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.16, 0.17, 0.18); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.7, 0.75, 0.8); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.4
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 40, 0); sun.light_energy = 2.2; sun.shadow_enabled = true; add_child(sun)
	var g := Kit.node(self, PlaneMesh.new()); g.scale = Vector3(30, 1, 60); g.material_override = Kit.shell(Color(0.24, 0.24, 0.25), 0.8, 0.0)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 420); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.5
	# name, forward speed, gun, action
	for q in [["sprint_pistol", 7.2, 0, 0], ["sprint_rifle", 7.2, 2, 0], ["jog", 4.6, 2, 0], ["ladder", 3.6, 2, 2], ["pullup", 0.0, 2, 1]]:
		var made := []
		var slip := 0.0; var n := 0
		for i in 8:
			var a := Avatar.new(); add_child(a); a.setup(int(o.body), 7); a.position = Vector3(0, 0, (i - 3.5) * 1.42); made.append(a)
			var v := Vector3(0, q[1], 0) if q[3] == 2 else Vector3(0, 0, -q[1])
			for s in 90: a.show_state(v, 0, 0, true, false, false, q[2], true, 0, 1 / 60.0)
			a.doing = q[3]
			var was := Vector3.INF
			for s in (i * 4 if q[3] != 1 else i * 6 + 1) + (24 if q[3] == 2 else 0):
				a.show_state(v, 0, 0, true, false, false, q[2], true, 0, 1 / 60.0)
				var f: Vector3 = a.part.foot_l.position * Avatar.SCALE
				if q[3] == 0 and f.y < 0.135 * Avatar.SCALE + 0.005 and was.is_finite():
					slip += absf((f.z - was.z) * 60.0 - q[1]); n += 1
				was = f if f.y < 0.135 * Avatar.SCALE + 0.005 else Vector3.INF
		if n: print("GAIT %-14s planted foot drifts %.2f m/s at %.1f m/s, %.1f steps a second" % [q[0], slip / n, q[1], 0.0 if q[3] else _rate(made[0], q[1], q[2])])
		var h: Vector3 = made[0].to_local(made[0].part.head.global_transform * Vector3(0, 0.110, 0)); print("     head %.2f m high, %.2f m ahead" % [h.y, -h.z])
		cam.look_at_from_position(Vector3(8, 0.98, 0), Vector3(0, 0.98, 0))
		for i in 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if o.shots: vp.get_texture().get_image().save_png("%s/gait_%s.png" % [o.shots, q[0]])
		for a in made: a.queue_free()
	get_tree().quit()
func _rate(a: Avatar, v: float, gun: int) -> float:
	var p := a.phase
	for s in 60: a.show_state(Vector3(0, 0, -v), 0, 0, true, false, false, gun, true, 0, 1 / 60.0)
	return (a.phase - p) / PI
