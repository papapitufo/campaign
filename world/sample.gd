extends Node3D
# Milestone 0 graphics sample. Everything is composed in code so it can be tuned from text.
# Args after "--": preset=low|high   shots=<absolute dir>
const SIZE := 300.0
const STEP := 0.75
const SUN_AZIMUTH := 0.30 # radians to the right of -Z, which is out to sea
var preset := "high"
var shots := ""
var off: PackedStringArray = []
var only := ""
var sun: DirectionalLight3D
var kelp_node: MultiMeshInstance3D
var sea_level := 0.0
var noise := FastNoiseLite.new()
var ground_mat: ShaderMaterial
var sea: MeshInstance3D
var env: Environment
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("preset="): preset = a.trim_prefix("preset=")
		if a.begins_with("off="): off = a.trim_prefix("off=").split(",")
		if a.begins_with("view="): only = a.trim_prefix("view=")
		if a.begins_with("shots="): shots = a.trim_prefix("shots=")
	rng.seed = 7
	noise.seed = 11
	noise.frequency = 0.018
	noise.fractal_octaves = 4
	_light()
	_ground()
	_sea()
	_props()
	_kelp()
	_crew()
	if shots != "":
		_capture()
	else:
		var p := preload("res://client/walker.gd").new()
		p.position = Vector3(6, height(6, 48) + 1.5, 48)
		add_child(p)

func height(x: float, z: float) -> float:
	var h := (z + 42.0) * 0.034 + noise.get_noise_2d(x, z) * 1.5
	h -= 1.1 * exp(-pow((x - 14.0 + sin(z * 0.06) * 9.0) / 5.5, 2.0)) # drainage channel
	h += 7.0 * smoothstep(48.0, 95.0, -x) # climb towards the cliff
	var inland := smoothstep(-34.0, -20.0, z)
	return lerpf(h, maxf(h, 0.3 + 0.12 * h), inland)

func tex(path: String) -> ImageTexture:
	var img: Image = (load(path) as Texture2D).get_image()
	if img.is_compressed(): img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func noise_tex() -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	var n := FastNoiseLite.new()
	n.frequency = 0.012
	n.fractal_octaves = 5
	t.noise = n
	return t

func _light() -> void:
	var pano: Texture2D = load("res://assets/hdri/qwantani_sunset_puresky.hdr")
	var img := pano.get_image()
	if img.is_compressed(): img.decompress()
	img.resize(512, 256, Image.INTERPOLATE_BILINEAR)
	var best := -1.0
	var at := Vector2.ZERO
	for y in 256:
		for x in 512:
			var l := img.get_pixel(x, y).get_luminance()
			if l > best:
				best = l
				at = Vector2((x + 0.5) / 512.0, (y + 0.5) / 256.0)
	var azimuth := at.x * TAU
	var elevation := PI * 0.5 - at.y * PI
	print("SUN azimuth=%.1f elevation=%.1f peak=%.1f" % [rad_to_deg(azimuth), rad_to_deg(elevation), best])
	var el := maxf(elevation, deg_to_rad(7.0))
	sun = DirectionalLight3D.new()
	var to_sun := Vector3(sin(SUN_AZIMUTH) * cos(el), sin(el), -cos(SUN_AZIMUTH) * cos(el))
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -to_sun)
	sun.light_color = Color(1.0, 0.72, 0.45)
	sun.light_energy = 4.0
	sun.light_angular_distance = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 160.0
	sun.light_volumetric_fog_energy = 0.7
	var mat := PanoramaSkyMaterial.new()
	mat.panorama = pano
	var sky := Sky.new()
	sky.sky_material = mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, azimuth - SUN_AZIMUTH, 0)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.95
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_hdr_threshold = 1.6
	env.fog_enabled = true
	env.fog_density = 0.0009 if preset == "high" else 0.0025
	env.fog_light_color = Color(0.62, 0.50, 0.46)
	env.fog_sky_affect = 0.15
	env.fog_sun_scatter = 0.08
	env.ssao_enabled = true
	env.ssr_enabled = true
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.22
	env.adjustment_contrast = 1.14
	if preset == "high":
		env.sdfgi_enabled = true
		env.sdfgi_use_occlusion = true
		env.ssil_enabled = true
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.0022
		env.volumetric_fog_albedo = Color(0.95, 0.88, 0.80)
		env.volumetric_fog_anisotropy = 0.45
		env.volumetric_fog_length = 120.0
		var mist := FogVolume.new()
		mist.size = Vector3(280, 5, 170)
		mist.position = Vector3(0, 1.5, -50)
		var fm := FogMaterial.new()
		fm.density = 0.012
		fm.height_falloff = 0.6
		fm.edge_fade = 0.4
		mist.material = fm
		add_child(mist)
	else:
		get_viewport().scaling_3d_scale = 0.77
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _ground() -> void:
	var n := int(SIZE / STEP) + 1
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var heights := PackedFloat32Array()
	for j in n:
		for i in n:
			var x := i * STEP - SIZE * 0.5
			var z := j * STEP - SIZE * 0.5
			var h := height(x, z)
			verts.append(Vector3(x, h, z))
			norms.append(Vector3(h - height(x + 0.5, z), 0.5, h - height(x, z + 0.5)).normalized())
			uvs.append(Vector2(x, z) / 3.5)
			heights.append(h / STEP)
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_tangents()
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://world/shaders/tidal_ground.gdshader")
	for pair in [["sand", "damp_beach_sand_02"], ["rock", "low_tide_rocks"]]:
		var d := "res://assets/textures/%s/" % pair[1]
		ground_mat.set_shader_parameter(pair[0] + "_a", tex(d + "diffuse.jpg"))
		ground_mat.set_shader_parameter(pair[0] + "_n", tex(d + "nor_gl.jpg"))
		ground_mat.set_shader_parameter(pair[0] + "_r", tex(d + "rough.jpg"))
	ground_mat.set_shader_parameter("noise_tex", noise_tex())
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ground_mat
	add_child(mi)
	var shape := HeightMapShape3D.new()
	shape.map_width = n
	shape.map_depth = n
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3.ONE * STEP
	var body := StaticBody3D.new()
	body.add_child(cs)
	add_child(body)

func _sea() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	pm.subdivide_width = 500
	pm.subdivide_depth = 500
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/sea.gdshader")
	m.set_shader_parameter("noise_tex", noise_tex())
	sea = MeshInstance3D.new()
	sea.mesh = pm
	sea.material_override = m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func put(id: String, pos: Vector3, rot_deg: Vector3, s := 1.0, solid := false) -> Node3D:
	var n: Node3D = (load("res://assets/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate()
	n.position = Vector3(pos.x, height(pos.x, pos.z) + pos.y, pos.z)
	n.rotation_degrees = rot_deg
	n.scale = Vector3.ONE * s
	add_child(n)
	if solid:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if not (mi.name.contains("rigging") or mi.name.contains("sails")):
				mi.create_convex_collision()
	return n

func _props() -> void:
	put("dutch_ship_large_01", Vector3(-4, 0.4, -12), Vector3(17, 28, 5), 1.0, true)
	var far := put("ship_pinnace", Vector3(46, 0.2, -58), Vector3(-6, 115, -21))
	for mi: MeshInstance3D in far.find_children("*sails*", "MeshInstance3D", true, false):
		mi.visible = false
	put("coastal_cliff_01", Vector3(-72, -1.0, -8), Vector3(0, 78, 0), 1.6)
	put("coast_rocks_01", Vector3(42, 0.6, 2), Vector3(0, 40, 0), 0.7)
	for i in 9:
		var a := rng.randf() * TAU
		var r := rng.randf_range(16.0, 52.0)
		put("namaqualand_boulder_02", Vector3(cos(a) * r, -0.15, sin(a) * r), Vector3(0, rng.randf() * 360, 0), rng.randf_range(1.0, 2.6), true)
	put("coast_rocks_05", Vector3(-13, -0.1, 20), Vector3(0, 60, 0), 1.3)
	for i in 7:
		var id := "wooden_crate_02" if i % 2 == 0 else "wine_barrel_01"
		var lay := 90.0 if id == "wine_barrel_01" and i % 4 == 1 else 0.0
		put(id, Vector3(rng.randf_range(-2, 9), 0.25 if lay > 0 else 0.0, rng.randf_range(2, 17)), Vector3(lay, rng.randf() * 360, rng.randf_range(-8, 8)), 1.15, true)

func _ribbon(st: SurfaceTool, pts: Array, side: Vector3, wide: float, ruffle: float, v0: float, v1: float) -> void:
	var last := pts.size() - 1
	for k in last:
		var quad := []
		for j in [k, k + 1]:
			var t := float(j) / last
			var w := wide * (sin(PI * clampf(t * 0.9 + 0.08, 0, 1)) if ruffle > 0.0 else 1.0 - t * 0.5)
			var wob := Vector3.UP * sin(t * 26.0 + wide * 90.0) * ruffle
			quad.append([pts[j] - side * w + wob, Vector2(0, lerpf(v0, v1, t))])
			quad.append([pts[j] + side * w - wob, Vector2(1, lerpf(v0, v1, t))])
		for q in [0, 1, 2, 1, 3, 2]:
			st.set_uv(quad[q][1])
			st.add_vertex(quad[q][0])

func _crew() -> void:
	var base := {"hair": "", "hair_color": Color(0.05, 0.03, 0.02), "gloves": Color(0.10, 0.06, 0.04), "boots": Color(0.06, 0.045, 0.035), "sheen": 0.7, "coat_len": 0.8}
	var looks := [
		{"body": "Female", "coat": Color(0.52, 0.27, 0.025), "trim": Color(0.25, 0.13, 0.03), "trousers": Color(0.10, 0.12, 0.13), "scarf": Color(0.10, 0.20, 0.24), "head": "hood", "goggles": true, "rope": true, "sheen": 0.55, "anim": "Idle_Loop", "phase": 0.4},
		{"body": "Male", "coat": Color(0.20, 0.095, 0.05), "trim": Color(0.62, 0.48, 0.30), "trousers": Color(0.30, 0.26, 0.20), "scarf": Color(0.42, 0.03, 0.025), "head": "hat", "hat": Color(0.52, 0.44, 0.33), "hair": "Hair_Beard", "coat_len": 0.45, "gun": true, "anim": "Pistol_Aim_Neutral"},
		{"body": "Female", "coat": Color(0.04, 0.16, 0.18), "trim": Color(0.55, 0.36, 0.14), "trousers": Color(0.16, 0.12, 0.09), "scarf": Color(0.70, 0.62, 0.48), "head": "bare", "hair": "Hair_Buns", "tank": true, "lantern": true, "coat_len": 1.05, "anim": "Idle_Loop", "phase": 1.3},
	]
	for i in looks.size():
		var x := 9.6 + i * 1.35
		var z := 22.0 + (0.5 if i != 1 else 0.0)
		var c := SaltCharacter.new(base.merged(looks[i], true))
		c.position = Vector3(x, height(x, z), z)
		c.rotation.y = PI + [0.30, 0.0, -0.30][i]
		add_child(c)

func _kelp_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for s in 3:
		var a0 := s * TAU / 3.0 + r.randf()
		var lean := Vector3(cos(a0), 0, sin(a0)) * r.randf_range(0.3, 0.8)
		var tall := r.randf_range(3.2, 5.4)
		var stalk := []
		for k in 9:
			var t := k / 8.0
			stalk.append(lean * (0.15 + t * t) + Vector3(sin(t * 5.0 + s) * 0.10, tall * t, cos(t * 4.0 + s) * 0.10))
		_ribbon(st, stalk, Vector3.RIGHT, 0.022, 0.0, 0.0, 1.0)
		_ribbon(st, stalk, Vector3.BACK, 0.022, 0.0, 0.0, 1.0)
		for b in 20:
			var t := lerpf(0.10, 1.0, b / 19.0)
			var fi := t * 8.0
			var i0 := mini(int(fi), 7)
			var root: Vector3 = (stalk[i0] as Vector3).lerp(stalk[i0 + 1], fi - i0)
			var ang := b * 2.4 + r.randf() * 0.7
			var out := Vector3(cos(ang), 0, sin(ang))
			var length := r.randf_range(0.8, 1.5) * (1.1 - t * 0.3)
			var pts := []
			for k in 11:
				var q := k / 10.0
				pts.append(root + out * length * 0.42 * (q - 0.45 * q * q) + Vector3(-out.z, 0, out.x) * sin(q * 7.0 + b) * 0.07 * q + Vector3.UP * length * (0.05 * q - 0.95 * q * q))
			_ribbon(st, pts, Vector3(-out.z, 0, out.x), r.randf_range(0.06, 0.11), 0.035, t, minf(t + 0.05, 1.0))
	st.generate_normals()
	return st.commit()

func _kelp() -> void:
	var mesh := _kelp_mesh()
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/kelp.gdshader")
	mesh.surface_set_material(0, m)
	var xf: Array[Transform3D] = []
	var want := 2600 if preset == "high" else 1100
	for i in want * 6:
		if xf.size() >= want: break
		var x := rng.randf_range(-62, 75)
		var z := rng.randf_range(-62, 42)
		if noise.get_noise_2d(x * 2.2 + 300, z * 2.2) < 0.13: continue
		var along := (z - 22.0) * -0.955 + (x - 11.0) * 0.295
		if along > -4.0 and absf((x - 11.0) * 0.955 + (z - 22.0) * 0.295) < 6.0: continue
		if Vector2(x - 9, z - 27).length() < 7 or Vector2(x + 20, z - 20).length() < 5 or Vector2(x - 24, z + 14).length() < 6 or Vector2(x + 4, z + 12).length() < 15 or (absf(x - 5) < 5 and z > 0): continue
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.5, 1.25))
		xf.append(Transform3D(b, Vector3(x, height(x, z) - 0.05, z)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xf.size()
	for i in xf.size(): mm.set_instance_transform(i, xf[i])
	kelp_node = MultiMeshInstance3D.new()
	var node := kelp_node
	node.multimesh = mm
	add_child(node)
	print("KELP ", xf.size())

func set_tide(level: float) -> void:
	sea_level = level
	sea.position.y = level
	ground_mat.set_shader_parameter("sea_level", level)

func _capture() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var cam := Camera3D.new()
	cam.fov = 62
	cam.far = 1500
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1080)
	vp.world_3d = get_world_3d()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.use_taa = true
	vp.scaling_3d_scale = 0.77 if preset == "low" else 1.0
	add_child(vp)
	get_viewport().disable_3d = true
	vp.add_child(cam)
	cam.make_current()
	var views := [
		["wreck", Vector3(9, 1.7, 27), Vector3(-3, 6.0, -12), 0.0],
		["shoreline", Vector3(24, 1.5, -14), Vector3(52, 5.0, -62), 0.0],
		["overview", Vector3(34, 15, 46), Vector3(-8, 3, -20), 0.0],
		["kelp", Vector3(-20, 1.6, 20), Vector3(-42, 3.2, -6), 0.0],
		["crew", Vector3(10.6, 1.45, 17.6), Vector3(10.95, height(11, 22) + 1.0, 22.2), 0.0],
		["crew_close", Vector3(10.2, 1.65, 20.0), Vector3(10.95, height(11, 22) + 1.45, 22.2), 0.0],
		["crew_back", Vector3(12.6, 1.7, 26.4), Vector3(9.5, height(11, 22) + 1.5, 20.0), 0.0],
		["tide_rising", Vector3(9, 2.6, 27), Vector3(-3, 6.0, -12), 1.5],
	]
	if "sdfgi" in off: env.sdfgi_enabled = false
	if "ssil" in off: env.ssil_enabled = false
	if "ssr" in off: env.ssr_enabled = false
	if "ssao" in off: env.ssao_enabled = false
	if "volfog" in off: env.volumetric_fog_enabled = false
	if "shadow" in off: sun.shadow_enabled = false
	if "kelpshadow" in off: kelp_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if "kelp" in off: kelp_node.visible = false
	if "sea" in off: sea.visible = false
	if "taa" in off: vp.use_taa = false
	if "scale" in off:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
		vp.scaling_3d_scale = 0.67
	for v in views:
		if only != "" and not String(v[0]).begins_with(only): continue
		set_tide(v[3])
		var eye: Vector3 = v[1]
		eye.y += maxf(height(eye.x, eye.z), v[3])
		cam.look_at_from_position(eye, v[2])
		for i in 150: await get_tree().process_frame
		var times: Array[float] = []
		var last := Time.get_ticks_usec()
		for i in 200:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		times.sort()
		print("BENCH %s off=%s %s median=%.1fms p95=%.1fms fps=%.0f" % [preset, ",".join(off), v[0], times[100], times[190], 1000.0 / times[100]])
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s_%s%s.png" % [shots, preset, v[0], "" if off.is_empty() else "_no_" + "_".join(off)])
	print("RES ", vp.get_texture().get_size())
	get_tree().quit()
