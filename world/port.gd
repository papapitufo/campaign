extends Node3D
# Look-development slice: a flooded dock street in Slack Tide's alien port. Args: shots=<dir>
var rng := RandomNumberGenerator.new()
var M := {}
func mat(id: String, tint: Color, tile := 3.0, puddles := 0.0) -> ShaderMaterial:
	var k := "%s%s%.1f" % [id, tint, puddles]
	if not M.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://world/shaders/port_surface.gdshader")
		var d := "res://assets/textures/%s/" % id
		for p in [["tex_a", "diffuse.jpg"], ["tex_n", "nor_gl.jpg"], ["tex_r", "rough.jpg"]]: m.set_shader_parameter(p[0], Scenery.tex(d + p[1]))
		m.set_shader_parameter("noise_tex", Scenery.noise()); m.set_shader_parameter("tint", tint); m.set_shader_parameter("tile", tile); m.set_shader_parameter("puddles", puddles)
		M[k] = m
	return M[k]
func box(at: Vector3, size: Vector3, m: Material, rot := Vector3.ZERO, bevel := 0.04) -> MeshInstance3D:
	var n := Kit.node(self, Kit.block(size, bevel), at); n.material_override = m; n.rotation_degrees = rot; return n
func tube(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var n := Kit.node(self, Kit.tube(r, r, a.distance_to(b), 14), (a + b) / 2); n.material_override = m
	var d := (b - a).normalized(); n.basis = Basis(Quaternion(Vector3.UP, d)) if absf(d.y) < 0.999 else Basis.IDENTITY
func lamp(at: Vector3, c: Color, e: float, r: float, fog := 1.5) -> void:
	var l := OmniLight3D.new(); l.position = at; l.light_color = c; l.light_energy = e; l.omni_range = r; l.light_volumetric_fog_energy = fog; add_child(l)
func model(id: String, at: Vector3, yaw := 0.0, s := 1.0) -> void:
	var n: Node3D = (load("res://assets/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate(); n.position = at; n.rotation_degrees.y = yaw; n.scale = Vector3.ONE * s; add_child(n)

func _ready() -> void:
	rng.seed = 21
	_light(); _street(); _blocks(); _gantries(); _clutter()
	for q in [[Vector3(0.6, 0, 2.2), 14.0, "idle", 0], [Vector3(-1.9, 0, -2.6), 24.0, "ready", 1], [Vector3(3.1, 0, -7.0), 200.0, "idle", 2]]: _longshore(q[0], q[1], q[2], q[3])
	for q in [[Vector3(3.4, 3.2, 5.6), Vector3(0.6, 1.1, 2.2), Color(0.78, 0.88, 1.0), 5.0], [Vector3(-1.8, 2.6, 0.2), Vector3(0.6, 1.1, 2.2), Color(1.0, 0.62, 0.32), 6.0], [Vector3(-4.4, 3.0, 0.8), Vector3(-1.9, 1.1, -2.6), Color(1.0, 0.72, 0.46), 9.0], [Vector3(0.2, 3.0, -5.4), Vector3(-1.9, 1.1, -2.6), Color(0.62, 0.80, 1.0), 9.0]]:
		var l := SpotLight3D.new(); add_child(l); l.look_at_from_position(q[0], q[1]); l.light_color = q[2]; l.light_energy = q[3]; l.spot_range = 9; l.spot_angle = 38; l.light_volumetric_fog_energy = 0.3; l.shadow_enabled = true
	_signs()
	_capture()

func _light() -> void:
	var dir := Vector3(0.34, 0.74, 0.58).normalized()
	var sun := DirectionalLight3D.new(); add_child(sun); sun.look_at_from_position(Vector3.ZERO, -dir)
	sun.light_color = Color(1.0, 0.86, 0.70); sun.light_energy = 2.0; sun.light_angular_distance = 2.0; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 110; sun.light_volumetric_fog_energy = 1.2
	var sm := ShaderMaterial.new(); sm.shader = load("res://world/shaders/port_sky.gdshader"); sm.set_shader_parameter("sun_dir", dir)
	sm.set_shader_parameter("planet_dir", Vector3(-0.10, 0.30, -0.95)); var sky := Sky.new(); sky.sky_material = sm
	var e := Environment.new(); e.background_mode = Environment.BG_SKY; e.sky = sky; e.ambient_light_energy = 1.7
	e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.45; e.glow_enabled = true; e.glow_intensity = 0.35; e.glow_hdr_threshold = 1.3
	e.ssao_enabled = true; e.ssao_intensity = 3.0; e.ssil_enabled = true; e.ssr_enabled = true; e.ssr_max_steps = 96; e.sdfgi_enabled = true
	e.fog_enabled = true; e.fog_density = 0.0028; e.fog_light_color = Color(0.46, 0.48, 0.48); e.fog_sky_affect = 0.25
	e.volumetric_fog_enabled = true; e.volumetric_fog_density = 0.007; e.volumetric_fog_albedo = Color(0.80, 0.84, 0.86); e.volumetric_fog_anisotropy = 0.5; e.volumetric_fog_length = 90
	e.adjustment_enabled = true; e.adjustment_contrast = 1.14; e.adjustment_saturation = 0.92
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)

func pane(c: Color, power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://world/shaders/window.gdshader"); m.set_shader_parameter("glow", c); m.set_shader_parameter("power", power); return m

func _street() -> void:
	var pm := PlaneMesh.new(); pm.size = Vector2(120, 160); var g := Kit.node(self, pm); g.material_override = mat("worn_asphalt", Color(0.75, 0.77, 0.80), 3.2, 1.0)
	for s in [-1, 1]:
		box(Vector3(s * 6.4, 0.08, -20), Vector3(2.4, 0.24, 90), mat("concrete_panels", Color(0.7, 0.7, 0.7), 2.5, 0.6))
		for i in 14: box(Vector3(s * 5.15, 0.09, 18 - i * 6.0), Vector3(0.22, 0.26, 2.94), mat("concrete_panels", Color(0.80, 0.62, 0.22) if i % 2 == 0 else Color(0.55, 0.55, 0.55), 2.0, 0.3))

# Port blocks: stacked, stepped volumes with deep window bays and a skewed crown
func _blocks() -> void:
	var walls := [mat("concrete_wall_008", Color(0.72, 0.72, 0.72), 4.0), mat("concrete_layers_02", Color(0.62, 0.63, 0.66), 4.0), mat("concrete_panels", Color(0.70, 0.67, 0.62), 4.0)]
	var steel := mat("metal_plate_02", Color(0.42, 0.45, 0.50), 2.5); var paint := mat("rusty_painted_metal", Color(0.80, 0.62, 0.22), 3.0); var dark := Kit.shell(Color(0.02, 0.025, 0.03), 0.12, 0.6)
	var warm := pane(Color(1.0, 0.58, 0.28), 1.5); var cold := pane(Color(0.55, 0.78, 0.92), 1.0); var strip := Kit.glow(Color(1.0, 0.68, 0.38), 3.0)
	for s in [-1, 1]:
		var z := 16.0
		while z > -62:
			var w := rng.randf_range(8, 13); var h := rng.randf_range(11, 26); var x: float = s * (7.6 + 5.0 + rng.randf_range(0, 1.2)); var wall: Material = walls[rng.randi() % 3]
			box(Vector3(x, h / 2, z - w / 2), Vector3(10, h, w - 0.5), wall, Vector3.ZERO, 0.12)
			var fx: float = x - s * 5.0
			box(Vector3(fx - s * 0.45, 4.3, z - w / 2), Vector3(1.5, 0.5, w - 0.2), steel); box(Vector3(fx - s * 0.2, h - 0.6, z - w / 2), Vector3(1.1, 1.4, w - 0.1), wall, Vector3(0, 0, s * 6), 0.1)
			for zz in [z - 0.5, z - w + 0.5]: box(Vector3(fx - s * 0.25, h / 2, zz), Vector3(0.8, h, 0.55), steel)
			var fl := 6.0
			while fl < h - 2.5:
				var bay := z - 1.8
				while bay > z - w + 1.6:
					var roll := rng.randf()
					box(Vector3(fx + s * 0.05, fl, bay), Vector3(0.3, 1.5, 1.35), warm if roll < 0.10 else (cold if roll < 0.15 else dark), Vector3.ZERO, 0.02)
					box(Vector3(fx - s * 0.12, fl - 0.85, bay), Vector3(0.45, 0.14, 1.6), steel); box(Vector3(fx - s * 0.12, fl + 0.85, bay), Vector3(0.55, 0.16, 1.6), steel)
					if rng.randf() < 0.22: model("exterior_aircon_unit", Vector3(fx - s * 0.35, fl - 0.75, bay), 90.0 * s)
					bay -= 2.1
				fl += 3.1
			box(Vector3(fx - s * 0.05, 1.7, z - w * 0.35), Vector3(0.25, 3.0, 2.8), paint, Vector3.ZERO, 0.03)
			for k in 7: box(Vector3(fx - s * 0.20, 0.5 + k * 0.42, z - w * 0.35), Vector3(0.08, 0.06, 2.7), steel, Vector3.ZERO, 0.02)
			for k in rng.randi_range(2, 4): tube(Vector3(fx - s * 0.35, 0, z - w * 0.72 - k * 0.32), Vector3(fx - s * 0.35, h - 1, z - w * 0.72 - k * 0.32), rng.randf_range(0.06, 0.14), steel)
			box(Vector3(fx - s * 0.85, 3.85, z - w * 0.35), Vector3(0.9, 0.06, 0.16), strip, Vector3.ZERO, 0.02)
			if rng.randf() < 0.75: lamp(Vector3(fx - s * 1.2, 3.5, z - w * 0.35), Color(1.0, 0.66, 0.36), 3.2, 8)
			z -= w
	# distant towers and cranes closing the view
	for i in 9:
		var h := rng.randf_range(34, 75); box(Vector3((26 + i * 6.0) * (1 if i % 2 else -1) * 0.8, h / 2, rng.randf_range(-120, -85)), Vector3(rng.randf_range(9, 18), h, 12), walls[i % 3], Vector3(0, rng.randf_range(-20, 20), 0), 0.3)
	for x in [-19.0, 15.0]:
		for k in 2: box(Vector3(x + k * 5, 24, -76), Vector3(1.0, 48, 1.0), paint)
		box(Vector3(x + 2, 46, -66), Vector3(2.2, 2.2, 46), paint); box(Vector3(x + 2, 52, -76), Vector3(1.4, 12, 1.4), paint); tube(Vector3(x + 2, 57, -76), Vector3(x + 2, 47, -48), 0.12, steel)

func _gantries() -> void:
	var steel := mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0); var paint := mat("rusty_painted_metal", Color(0.75, 0.60, 0.24), 2.0)
	for q in [[-14.0, 7.4], [-37.0, 10.5]]:
		var z: float = q[0]; var y: float = q[1]
		box(Vector3(0, y, z), Vector3(16, 0.35, 2.6), steel); box(Vector3(0, y + 2.9, z), Vector3(16, 0.25, 2.8), paint)
		for zz in [-1.25, 1.25]:
			for k in 2: box(Vector3(0, y + 0.65 + k * 0.5, z + zz), Vector3(16, 0.07, 0.07), steel, Vector3.ZERO, 0.02)
			for i in 9: box(Vector3(-8 + i * 2.0, y + 1.5, z + zz), Vector3(0.12, 2.8, 0.12), steel, Vector3.ZERO, 0.02)
			for i in 8: tube(Vector3(-8 + i * 2.0, y + 0.2, z + zz), Vector3(-6 + i * 2.0, y + 2.8, z + zz), 0.04, steel)
		for k in 3: tube(Vector3(-8, y - 0.45 - k * 0.05, z - 0.8 + k * 0.7), Vector3(8, y - 0.45 - k * 0.05, z - 0.8 + k * 0.7), 0.13 + k * 0.05, paint if k == 1 else steel)
		for x in [-3.0, 3.0]: box(Vector3(x, y - 0.25, z + 1.1), Vector3(1.6, 0.08, 0.12), Kit.glow(Color(0.85, 0.93, 1.0), 4.0), Vector3.ZERO, 0.02); lamp(Vector3(x, y - 0.8, z + 1.1), Color(0.80, 0.90, 1.0), 4.0, 11, 2.5)
	for i in 9: # sagging cables across the street
		var z := 9.0 - i * 6.5 + rng.randf_range(-2, 2); var a := Vector3(-7.4, rng.randf_range(8, 13), z); var b := Vector3(7.4, rng.randf_range(8, 13), z + rng.randf_range(-3, 3)); var prev := a
		for k in range(1, 13):
			var t := k / 12.0; var p := a.lerp(b, t) - Vector3(0, sin(t * PI) * 1.3, 0); tube(prev, p, 0.025, Kit.shell(Color(0.02, 0.02, 0.02), 0.8)); prev = p

func _clutter() -> void:
	for i in 6: model("concrete_road_barrier", Vector3([-3.9, 4.0][i % 2], 0, 5.5 - i * 6.2), rng.randf_range(-14, 14) + 90)
	for i in 4: model("utility_box_01", Vector3([-7.0, 7.0][i % 2], 0.2, 8.0 - i * 9.0), 90.0 if i % 2 == 0 else -90.0)
	for i in 9: drum(Vector3([-6.3, 6.4][i % 2] + rng.randf_range(-0.4, 0.4), 0.2, rng.randf_range(-26, 9)), i)
	model("portable_generator", Vector3(5.6, 0.2, 3.0), 200)
	var cont := [Color(0.62, 0.36, 0.20), Color(0.32, 0.42, 0.46), Color(0.72, 0.60, 0.30)] # ribbed cargo pods, stacked
	for q in [[Vector3(-4.6, 1.3, -20), 4.0, 0], [Vector3(-4.7, 3.9, -20.4), -5.0, 1], [Vector3(4.4, 1.3, -27), -8.0, 2]]:
		var m := mat("rusty_painted_metal", cont[q[2]], 2.5); box(q[0], Vector3(2.5, 2.5, 6.4), m, Vector3(0, q[1], 0), 0.10)
		var b := Basis(Vector3.UP, deg_to_rad(q[1]))
		for i in 15: box(q[0] + b * Vector3(0, 0, -3.0 + i * 0.43), Vector3(2.62, 2.35, 0.13), m, Vector3(0, q[1], 0), 0.04)

func drum(at: Vector3, i: int) -> void:
	var m := mat("rusty_painted_metal", [Color(0.30, 0.36, 0.40), Color(0.62, 0.50, 0.24), Color(0.34, 0.33, 0.32)][i % 3], 1.4)
	tube(at, at + Vector3(0, 0.88, 0), 0.29, m)
	for y in [0.03, 0.31, 0.59, 0.86]: tube(at + Vector3(0, y - 0.015, 0), at + Vector3(0, y + 0.015, 0), 0.305, m)

func _breacher(at: Vector3, yaw: float) -> void:
	var n: Node3D = (load("res://assets/characters/breacher.glb") as PackedScene).instantiate(); n.position = at; n.rotation_degrees.y = yaw; add_child(n)
	var look := {"suit": [Color(0.060, 0.064, 0.072), 0.9, 0.0, 1.0], "cowl": [Color(0.050, 0.048, 0.055), 0.62, 0.0, 0.0], "webbing": [Color(0.19, 0.16, 0.115), 0.9, 0.0, 1.0], "ceramic": [Color(0.30, 0.31, 0.33), 0.5, 0.05, 0.0], "sulphur": [Color(0.62, 0.43, 0.05), 0.55, 0.05, 0.0], "marking": [Color(0.46, 0.45, 0.42), 0.6, 0.05, 0.0], "steel": [Color(0.36, 0.36, 0.37), 0.38, 0.95, 0.0], "rubber": [Color(0.040, 0.040, 0.045), 0.6, 0.0, 0.0], "glass": [Color(0.01, 0.012, 0.016), 0.08, 0.3, 0.0]}
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var id := String(mi.mesh.surface_get_material(i).resource_name).get_slice(".", 0)
			if id == "amber": mi.set_surface_override_material(i, Kit.glow(Color(1.0, 0.45, 0.10), 5.0)); continue
			if not look.has(id): continue
			if not M.has(id):
				var m := ShaderMaterial.new(); m.shader = load("res://world/shaders/gear.gdshader"); var q: Array = look[id]
				m.set_shader_parameter("base", q[0]); m.set_shader_parameter("rough", q[1]); m.set_shader_parameter("metal", q[2]); m.set_shader_parameter("weave", q[3]); m.set_shader_parameter("noise_tex", Scenery.noise()); m.set_shader_parameter("worn", Color(0.55, 0.53, 0.50)); m.set_shader_parameter("chip", 0.0 if id in ["rubber", "cowl", "glass"] else (0.35 if id == "steel" else 0.8)); M[id] = m
			mi.set_surface_override_material(i, M[id])

# Invented port businesses, lit or stencilled
func _signs() -> void:
	for q in [[Vector3(4.55, 4.3, 0.5), -90.0, "BERTH 12", Color(1.0, 0.50, 0.16), 2.2], [Vector3(-4.55, 5.6, -7.0), 90.0, "TIDE OFFICE", Color(0.45, 0.90, 1.0), 2.8], [Vector3(4.55, 5.4, -13.0), -90.0, "LOW WATER BAR", Color(1.0, 0.32, 0.22), 3.2], [Vector3(-4.55, 4.6, -20.0), 90.0, "DRY DOCK 3", Color(1.0, 0.66, 0.25), 2.6]]:
		var h := Node3D.new(); h.position = q[0]; add_child(h) # blade sign, stands off the wall and faces along the street
		var b := Kit.node(h, Kit.block(Vector3(0.62, q[4], 0.16), 0.03)); b.material_override = mat("rusty_painted_metal", Color(0.22, 0.24, 0.26), 1.5)
		for f in [0.0, 180.0]:
			var t := Label3D.new(); t.text = "\n".join(String(q[2]).replace(" ", "·").split("")); t.font_size = 96; t.pixel_size = q[4] / (String(q[2]).length() * 110.0); t.line_spacing = -26; t.outline_size = 0; t.modulate = Color(q[3].r * 2.2, q[3].g * 2.2, q[3].b * 2.2); t.rotation_degrees.y = f; t.position = Vector3(0, 0, 0.086 if f == 0.0 else -0.086); h.add_child(t)
		for y in [-0.35, 0.35]: box(q[0] + Vector3(signf(q[0].x) * 0.7, y * q[4], 0), Vector3(0.9, 0.05, 0.05), mat("rusty_painted_metal", Color(0.22, 0.24, 0.26), 1.5), Vector3.ZERO, 0.01)
		lamp(q[0] + Vector3(-signf(q[0].x) * 0.2, 0, 0.7), q[3], 1.6, 6.0)

const PAINTS := [[Color(0.42, 0.43, 0.40), Color(0.72, 0.45, 0.03)], [Color(0.43, 0.31, 0.17), Color(0.40, 0.10, 0.05)], [Color(0.12, 0.13, 0.145), Color(0.62, 0.60, 0.53)]]
func _longshore(at: Vector3, yaw: float, stance: String, livery: int) -> void:
	var n: Node3D = (load("res://assets/characters/longshore_%s.glb" % stance) as PackedScene).instantiate(); n.position = at; n.rotation_degrees.y = yaw; add_child(n)
	# id: colour, roughness, metal, chipping, grime
	var look := {"paint": [PAINTS[livery][0], 0.46, 0.0, 1.0, 1.0], "sulphur": [PAINTS[livery][1], 0.46, 0.0, 1.0, 0.8], "graphite": [Color(0.085, 0.09, 0.10), 0.44, 0.45, 0.6, 0.5], "steel": [Color(0.42, 0.42, 0.43), 0.32, 1.0, 0.0, 0.45], "chrome": [Color(0.72, 0.72, 0.73), 0.12, 1.0, 0.0, 0.0], "rubber": [Color(0.035, 0.035, 0.038), 0.68, 0.0, 0.0, 0.5], "glass": [Color(0.01, 0.012, 0.016), 0.08, 0.3, 0.0, 0.0], "marking": [Color(0.06, 0.063, 0.068), 0.6, 0.0, 0.5, 0.3], "stencil": [Color(0.7, 0.7, 0.66), 0.6, 0.0, 0.5, 0.3], "wire_red": [Color(0.50, 0.06, 0.03), 0.5, 0.0, 0.0, 0.3]}
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var id := String(mi.mesh.surface_get_material(i).resource_name).get_slice(".", 0)
			if id == "amber": mi.set_surface_override_material(i, Kit.glow(Color(1.0, 0.42, 0.08), 4.0)); continue
			if not look.has(id): push_warning("no look for " + id); continue
			var key := "ls_%d_%s" % [livery, id]
			if not M.has(key):
				var m := ShaderMaterial.new(); m.shader = load("res://world/shaders/plating.gdshader"); var q: Array = look[id]
				for u in [["base", q[0]], ["rough", q[1]], ["metal", q[2]], ["chip", q[3]], ["grime", q[4]], ["under", Color(0.17, 0.165, 0.16)], ["noise_tex", Scenery.noise()], ["salt", 0.55 if id == "paint" else 0.0]]: m.set_shader_parameter(u[0], u[1])
				if id == "graphite": m.set_shader_parameter("under", Color(0.42, 0.41, 0.40))
				M[key] = m
			mi.set_surface_override_material(i, M[key])

func _capture() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): dir = a.trim_prefix("shots=")
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1080); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; add_child(vp); get_viewport().disable_3d = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var cam := Camera3D.new(); cam.far = 600; vp.add_child(cam); cam.make_current()
	for v in [["street", Vector3(-1.3, 1.55, 6.4), Vector3(0.4, 2.6, -10), 58.0], ["hero", Vector3(1.75, 1.35, 5.2), Vector3(0.25, 1.25, 1.6), 36.0], ["bust", Vector3(1.15, 1.80, 3.95), Vector3(0.62, 1.62, 2.2), 34.0], ["pair", Vector3(-2.9, 1.15, 0.2), Vector3(-1.75, 1.15, -2.6), 44.0], ["high", Vector3(5.5, 9.5, 14), Vector3(-1.5, 3.0, -16), 60.0]]:
		cam.look_at_from_position(v[1], v[2]); cam.fov = v[3]
		for i in 120: await get_tree().process_frame
		var t := Time.get_ticks_usec()
		for i in 60: await get_tree().process_frame
		print("SHOT %s %.1f ms" % [v[0], (Time.get_ticks_usec() - t) / 60000.0])
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/port_%s.png" % [dir, v[0]])
	get_tree().quit()
