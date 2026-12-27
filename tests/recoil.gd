extends Node3D
# What firing does to the robot: strips of moments from the side, and how far things travel. Fires as fast as each gun can.
# Run: Godot --path . res://tests/recoil.tscn -- shots=<dir> [guns=0,4]
var vp := SubViewport.new()
var cam := Camera3D.new()
func _ready() -> void:
	var o := {"shots": "", "guns": "0,1,2,4,6,9"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.47, 0.52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.85, 0.9); e.ambient_light_energy = 0.6
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 50, 0); sun.light_energy = 2.4; sun.shadow_enabled = true; add_child(sun)
	vp.size = Vector2i(560, 640); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); vp.add_child(cam); cam.make_current()
	var floor_ := Kit.node(self, BoxMesh.new(), Vector3(0, -0.5, 0)); floor_.scale = Vector3(60, 1, 60); floor_.material_override = Kit.shell(Color(0.33, 0.33, 0.34), 0.9, 0.0)
	Sounds.load_all()
	var shots := Shots.new(); shots.set_process(false); add_child(shots)
	var bad := 0
	for look in 3:
		for g in Rules.GUNS.size():
			for fps in [60.0, 20.0]:
				var gun := Rules.tuned(g, 0)
				var a := Avatar.new(); add_child(a); a.setup(look, 7, 1); a.aiming = true
				var tick := func() -> void: a.show_state(Vector3.ZERO, 0, 0, true, false, false, g, true, -9.0, 1.0 / fps)
				for i in int(fps * 1.5): tick.call()
				var muz := a.muzzle.global_position; var foot: Vector3 = a.part.foot_l.global_position; var sh: Vector3 = a.part.arm_r.global_position; var head: Vector3 = a.part.head.global_position
				var rise := 0.0; var push := 0.0; var skate := 0.0; var nod := 0.0
				var film: bool = o.shots != "" and look == 0 and fps == 60.0 and str(g) in o.guns.split(",")
				cam.look_at_from_position(Vector3(4.6, 1.35, -0.35), Vector3(0, 0.95, -0.25)); cam.fov = 28
				var cool := 0.0; var n := 0
				for i in int(fps * 1.6):
					if cool <= 0.0 and i < fps * 0.5: a.fired(gun); cool = 60.0 / gun.rpm
					cool -= 1.0 / fps; tick.call()
					rise = maxf(rise, a.muzzle.global_position.y - muz.y); push = maxf(push, a.part.arm_r.global_position.z - sh.z); nod = maxf(nod, a.part.head.global_position.distance_to(head)); skate = maxf(skate, a.part.foot_l.global_position.distance_to(foot))
					if film and i in [0, 2, 4, 7, 11, 18, 29]:
						shots._process(0.0001)
						for k in 2: await RenderingServer.frame_post_draw
						vp.get_texture().get_image().save_png("%s/rc_%02d_%d.png" % [o.shots, g, n]); n += 1
				var rest := a.muzzle.global_position.distance_to(muz)
				var ok := rest < 0.03 and skate < 0.03 and rise < 0.7 and rise > (0.015 if fps > 30.0 else 0.0) and is_finite(rise)
				bad += int(not ok)
				if look == 0 or not ok: print("RECOIL %s %-11s %2d fps  muzzle up %.0f cm, shoulder back %.0f cm, head %.0f cm, foot slides %.1f cm, off by %.1f cm after a second%s" % [Avatar.BODIES[look].name, gun.name, fps, rise * 100, push * 100, nod * 100, skate * 100, rest * 100, "" if ok else "   BAD"])
				a.queue_free()
	print("RECOIL PASS" if bad == 0 else "RECOIL %d bad" % bad)
	get_tree().quit()
