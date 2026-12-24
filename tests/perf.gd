extends Node3D
# GPU time per feature at a true 1920x1080. Run: Godot --path . res://tests/perf.tscn -- [quality=N] [seed=N]
var vp := SubViewport.new()
func gpu() -> float:
	for i in 25: await get_tree().process_frame
	var t: Array[float] = []
	for i in 40:
		await get_tree().process_frame
		t.append(RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()))
	t.sort()
	return t[20]
func _ready() -> void:
	var o := {"quality": "2", "seed": "5", "scale": "1"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	vp.size = Vector2i(1920, 1080); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; add_child(vp); get_viewport().disable_3d = true
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR; vp.scaling_3d_scale = float(o.scale)
	RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
	var arena := Arena.new(); add_child(arena); arena.build(int(o.seed))
	var sc := Scenery.new(); add_child(sc); sc.build(arena, int(o.quality)); sc.set_front(Vector3(0, 0, 135), true)
	for i in 15:
		var a := Avatar.new(); add_child(a); a.setup(i, i + 1); a.position = Vector3(-19 + (i % 3) * 1.6 - 1.6, 3.45, 20 - i * 3); a.show_state(Vector3.ZERO, 0, 0, true, false, false, i % 5, true, 0, 0.016)
	var cam := Camera3D.new(); cam.far = 1400; cam.fov = 72; vp.add_child(cam); cam.make_current()
	var sun: DirectionalLight3D = sc.find_children("*", "DirectionalLight3D", true, false)[0]
	var lamps := sc.find_children("*", "OmniLight3D", true, false)
	for v in [["street", Vector3(-19.3, 5.1, 27), Vector3(-19.2, 5.3, 0)], ["hill", Vector3(70, 12, 80), Vector3(0, 5, 0)]]:
		cam.look_at_from_position(v[1], v[2])
		var base: float = await gpu()
		if o.has("modes"):
			for m in [["full", 1, 1.0, true, true], ["fsr1 .67", 1, 0.67, true, true], ["fsr2 .67", 2, 0.67, false, true], ["metalfxT .67", 4, 0.67, false, true], ["metalfxT .60", 4, 0.6, false, true], ["metalfxT .67 noGI", 4, 0.67, false, false], ["metalfxT .75 noGI", 4, 0.75, false, false]]:
				vp.use_taa = m[3]; vp.scaling_3d_mode = m[1]; vp.scaling_3d_scale = m[2]; sc.env.sdfgi_enabled = m[4]
				print("MODE %s %s %.1f ms" % [v[0], m[0], await gpu()])
				if o.modes != "1": vp.get_texture().get_image().save_png("%s/%s_%s.png" % [o.modes, v[0], String(m[0]).replace(" ", "_")])
			continue
		print("PERF %s all %.1f ms  draws %d  tris %dk" % [v[0], base, RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME), RenderingServer.viewport_get_render_info(vp.get_viewport_rid(), RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1000])
		for q in ["sdfgi_enabled", "ssr_enabled", "ssao_enabled", "volumetric_fog_enabled", "glow_enabled"]:
			if not sc.env.get(q): continue
			sc.env.set(q, false); print("PERF   without %s: -%.1f" % [q, base - await gpu()]); sc.env.set(q, true)
		sun.shadow_enabled = false; print("PERF   without sun shadow: -%.1f" % (base - await gpu())); sun.shadow_enabled = true
		for l in lamps: l.visible = false
		print("PERF   without lamps: -%.1f" % (base - await gpu()))
		for l in lamps: l.visible = true
		vp.use_taa = false; print("PERF   without TAA: -%.1f" % (base - await gpu())); vp.use_taa = true
		for h in [["sea", sc.sea], ["front", sc.front]]:
			h[1].visible = false; print("PERF   without %s: -%.1f" % [h[0], base - await gpu()]); h[1].visible = true
	get_tree().quit()
