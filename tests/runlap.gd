extends Node3D
# Films one robot of each style starting, running, turning and stopping, seen from the side. Run: Godot --path . res://tests/runlap.tscn -- shots=<dir>
func _ready() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): dir = a.trim_prefix("shots=")
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.47, 0.52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.85, 0.9); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.2
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 50, 0); sun.light_energy = 2.4; sun.shadow_enabled = true; add_child(sun)
	for i in 60: var t := Kit.node(self, BoxMesh.new(), Vector3(0, -0.05, 10 - i)); t.scale = Vector3(14, 0.1, 0.98); t.material_override = Kit.shell(Color(0.30, 0.30, 0.31) if i % 2 else Color(0.36, 0.36, 0.37), 0.9, 0.0)
	var vp := SubViewport.new(); vp.size = Vector2i(1280, 400); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current(); cam.fov = 17
	var n := 0
	var paces := [] # paces=1.4,2.6,4.5 films the first style at those speeds instead
	for a in OS.get_cmdline_user_args(): if a.begins_with("paces="): paces = Array(a.trim_prefix("paces=").split_floats(","))
	for q in (paces.size() if paces else 3):
		var h: int = 0 if paces else q
		var g: Dictionary = Rules.GAIT.duplicate()
		if paces: g.run = paces[q]
		var a := Avatar.new(); add_child(a); a.setup(0, 7); a.heft = h; a.aiming = false; a.position = Vector3(0, 0, 4); var v := 0.0
		var label := Label3D.new(); label.text = Rules.WEIGHTS[h] if not paces else ["Slow walk", "Brisk walk", "Normal pace", "Sprint"][mini(q, 3)]; label.font_size = 64; label.pixel_size = 0.0032; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; add_child(label)
		for f in 60 * 5:
			var t := f / 60.0; var want: float = 0.0 if t < 0.4 or t > 3.4 else g.run
			v = move_toward(v, want, (lerpf(g.off, g.late, clampf(v / g.run, 0, 1)) if want > v else g.stop) / 60.0)
			a.position.z -= v / 60.0; a.show_state(Vector3(0, 0, -v), 0, 0, true, false, false, 2, true, 0, 1 / 60.0)
			if f % 2: continue
			cam.look_at_from_position(a.position * Vector3(0, 0, 1) + Vector3(8.5, 1.3, -0.4), a.position * Vector3(0, 0, 1) + Vector3(0, 0.95, -0.4)); label.position = Vector3(0, 1.98, a.position.z)
			await RenderingServer.frame_post_draw
			if dir: vp.get_texture().get_image().save_jpg("%s/lap_%04d.jpg" % [dir, n], 0.9)
			n += 1
		a.queue_free(); label.queue_free()
	get_tree().quit()
