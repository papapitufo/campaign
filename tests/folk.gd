extends Node3D
# Townsfolk in a row. Run: Godot --path . res://tests/folk.tscn -- shots=<dir> [ply=<dir>: also writes posed models for art/city/interiors.py]
func _ready() -> void:
	var o := {"shots": "", "ply": ""}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.30, 0.32, 0.33); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.85, 0.9); e.ambient_light_energy = 0.8; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.3
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 150, 0); sun.light_energy = 2.4; sun.shadow_enabled = true; add_child(sun)
	var g := Kit.node(self, PlaneMesh.new()); g.scale = Vector3(30, 1, 30); g.material_override = Kit.shell(Color(0.34, 0.34, 0.35), 0.8, 0.0)
	var list := [["clerk", "Idle", 3], ["clerk", "Idle_Talking", 10], ["cook", "Interact", 5], ["waiter", "Idle_Talking", 7], ["porter", "Idle", 9], ["office", "Sitting_Idle", 1], ["office", "Idle_Talking", 14], ["shopper", "Idle_Talking", 4], ["shopper", "Idle", 8], ["shopper", "Idle_Talking", 21], ["shopper", "Idle", 18], ["shopper", "Idle", 33]]
	for i in list.size():
		var f := Folk.new(); add_child(f); f.setup(list[i][0], list[i][2]); f.enter(Transform3D(Basis(Vector3.UP, 0.25), Vector3((i % 6 - 2.5) * 1.15, 0, (i / 6) * 1.9)), list[i][1])
		for s in 40: f.av.show_state(Vector3.ZERO, 0, 0, true, false, false, -1, true, 0, 1 / 30.0)
		if o.ply: _ply(f, "%s/folk_%02d.ply" % [o.ply, i])
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1000); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp)
	var cam := Camera3D.new(); vp.add_child(cam); cam.make_current(); cam.fov = 50
	for v in [["a", Vector3(0, 1.5, -5.2), Vector3(0, 0.85, 0)], ["b", Vector3(0.5, 2.1, -2.6), Vector3(0.0, 0.9, 1.9)]]:
		cam.look_at_from_position(v[1], v[2]); cam.fov = 50 if v[0] == "a" else 72
		for i in 10: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if o.shots: vp.get_texture().get_image().save_png("%s/folk_%s.png" % [o.shots, v[0]])
	get_tree().quit()
# One posed robot as coloured triangles
const FLAT := [Color.WHITE, Color.WHITE, Color(0.09, 0.09, 0.10), Color(0.42, 0.42, 0.43), Color(0.7, 0.7, 0.72), Color(0.04, 0.04, 0.04), Color(0.03, 0.04, 0.06), Color(0.06, 0.06, 0.07), Color(0.7, 0.7, 0.66), Color(0.5, 0.06, 0.04), Color(1.0, 0.45, 0.1), Color(1.0, 0.45, 0.1)]
func _ply(f: Folk, path: String) -> void:
	var v := PackedStringArray(); var n := 0
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		if f.av.sail.is_ancestor_of(mi) or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY or (mi.has_meta("lod") and mi.get_meta("lod") != 1): continue
		var t := f.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s); var m := mi.get_active_material(s)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(a[Mesh.ARRAY_VERTEX].size()))
			for k in range(0, idx.size(), 3):
				for q in [0, 2, 1]:
					var p: Vector3 = t * a[Mesh.ARRAY_VERTEX][idx[k + q]]; var c := Color(0.5, 0.5, 0.5)
					if m == Avatar.skin:
						var id := clampi(int(a[Mesh.ARRAY_COLOR][idx[k + q]].g * 16.0 + 0.5), 0, 11); c = f.av.paint if id == 0 else (f.av.accent if id == 1 else FLAT[id])
					elif m is StandardMaterial3D: c = m.albedo_color
					v.append("%.4f %.4f %.4f %d %d %d" % [p.x, p.z, p.y, c.r8, c.g8, c.b8]); n += 1
	var out := FileAccess.open(path, FileAccess.WRITE)
	out.store_string("ply\nformat ascii 1.0\nelement vertex %d\nproperty float x\nproperty float y\nproperty float z\nproperty uchar red\nproperty uchar green\nproperty uchar blue\nelement face %d\nproperty list uchar int vertex_indices\nend_header\n" % [n, n / 3])
	out.store_string("\n".join(v) + "\n"); var fs := PackedStringArray()
	for k in n / 3: fs.append("3 %d %d %d" % [k * 3, k * 3 + 1, k * 3 + 2])
	out.store_string("\n".join(fs) + "\n")
