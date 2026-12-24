class_name Scenery
extends Node3D
# Visuals for an Arena. quality: 0 fast, 1 balanced, 2 beautiful
var arena: Arena
var ground: ShaderMaterial
var sea: MeshInstance3D
var env := Environment.new()
var map_image: ImageTexture
static var cache := {}

static func tex(path: String) -> ImageTexture:
	if not cache.has(path):
		var img: Image = (load(path) as Texture2D).get_image()
		if img.is_compressed(): img.decompress()
		img.generate_mipmaps()
		cache[path] = ImageTexture.create_from_image(img)
	return cache[path]

static func noise() -> NoiseTexture2D:
	if not cache.has("noise"):
		var t := NoiseTexture2D.new()
		t.seamless = true
		t.generate_mipmaps = true
		var n := FastNoiseLite.new()
		n.frequency = 0.012
		n.fractal_octaves = 5
		t.noise = n
		cache["noise"] = t
	return cache["noise"]

func build(a: Arena, quality: int) -> void:
	arena = a
	_light(quality)
	_land()
	_props()
	_alien()
	_kelp([800, 1300, 3000][quality])

func _light(q: int) -> void:
	var az := 0.5
	var el := deg_to_rad(19.0)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)))
	sun.light_color = Color(1.0, 0.74, 0.60)
	sun.light_energy = 3.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [50.0, 70.0, 150.0][q]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/shaders/alien_sky.gdshader")
	mat.set_shader_parameter("sun_dir", Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)))
	var sky := Sky.new()
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_energy = 1.25
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = q > 0
	env.glow_intensity = 0.2
	env.glow_hdr_threshold = 1.7
	env.fog_enabled = true
	env.fog_density = 0.0020
	env.fog_light_color = Color(0.62, 0.36, 0.52)
	env.fog_sky_affect = 0.1
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.1
	env.ssao_enabled = q > 0
	env.ssr_enabled = q == 2
	env.sdfgi_enabled = q == 2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _land() -> void:
	var n := Arena.N
	var hs := arena.heights
	var v := PackedVector3Array()
	var nm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var img := Image.create(n, n, false, Image.FORMAT_RF)
	for j in n:
		for i in n:
			var h := hs[j * n + i]
			var x := i * Arena.STEP - Rules.HALF
			var z := j * Arena.STEP - Rules.HALF
			v.append(Vector3(x, h, z))
			nm.append(Vector3(hs[j * n + maxi(i - 1, 0)] - hs[j * n + mini(i + 1, n - 1)], 2 * Arena.STEP, hs[maxi(j - 1, 0) * n + i] - hs[mini(j + 1, n - 1) * n + i]).normalized())
			uv.append(Vector2(x, z) / 3.5)
			img.set_pixel(i, j, Color(h, 0, 0))
	for j in n - 1:
		for i in n - 1:
			var a := j * n + i
			idx.append_array([a, a + 1, a + n, a + 1, a + n + 1, a + n])
	map_image = ImageTexture.create_from_image(img)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_tangents()
	ground = ShaderMaterial.new()
	ground.shader = load("res://world/shaders/tidal_ground.gdshader")
	for pair in [["sand", "damp_beach_sand_02"], ["rock", "low_tide_rocks"]]:
		var d := "res://assets/textures/%s/" % pair[1]
		ground.set_shader_parameter(pair[0] + "_a", tex(d + "diffuse.jpg"))
		ground.set_shader_parameter(pair[0] + "_n", tex(d + "nor_gl.jpg"))
		ground.set_shader_parameter(pair[0] + "_r", tex(d + "rough.jpg"))
	ground.set_shader_parameter("noise_tex", noise())
	ground.set_shader_parameter("recolor", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = ground
	add_child(mi)
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	pm.subdivide_width = 260
	pm.subdivide_depth = 260
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/shaders/sea.gdshader")
	sm.set_shader_parameter("noise_tex", noise())
	sm.set_shader_parameter("shallow", Color(0.10, 0.75, 0.68))
	sm.set_shader_parameter("deep", Color(0.06, 0.05, 0.30))
	sea = MeshInstance3D.new()
	sea.mesh = pm
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func set_sea(level: float) -> void:
	sea.position.y = level
	ground.set_shader_parameter("sea_level", level)

func _props() -> void:
	for m in 2:
		var list := arena.boxes.filter(func(b): return b[1] == m)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = BoxMesh.new()
		mm.instance_count = list.size()
		for i in list.size(): mm.set_instance_transform(i, list[i][0])
		var sm := ShaderMaterial.new()
		sm.shader = load("res://world/shaders/panel.gdshader")
		sm.set_shader_parameter("paint", [Color(0.86, 0.80, 0.74), Color(0.88, 0.36, 0.20)][m])
		sm.set_shader_parameter("trim", [Color(0.16, 0.17, 0.24), Color(0.20, 0.07, 0.10)][m])
		sm.set_shader_parameter("noise_tex", noise())
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = sm
		add_child(node)
	var rock: PackedScene = load("res://assets/models/namaqualand_boulder_02/namaqualand_boulder_02.gltf")
	var stone := StandardMaterial3D.new()
	var rd := "res://assets/textures/seaside_rock/"
	stone.albedo_texture = tex(rd + "diffuse.jpg")
	stone.normal_enabled = true
	stone.normal_texture = tex(rd + "nor_gl.jpg")
	stone.albedo_color = Color(0.52, 0.46, 0.95)
	stone.roughness = 0.8
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.6
	for r in arena.rocks:
		var n: Node3D = rock.instantiate()
		n.transform = r
		(n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = stone
		add_child(n)
	for s in arena.ships:
		var n := Kit.node(self, hauler())
		n.transform = s[0]

# A broken cargo hauler: ribbed hull, torn-off nose, three engine bells.
func hauler() -> ArrayMesh:
	if cache.has("hauler"): return cache["hauler"]
	var pale := Kit.shell(Color(0.74, 0.72, 0.70), 0.5)
	var paint := Kit.shell(Color(0.12, 0.42, 0.46), 0.45)
	var dark := Kit.shell(Color(0.09, 0.09, 0.13), 0.6, 0.5)
	var lit := Kit.glow(Color(1.0, 0.55, 0.25), 2.0)
	var k := Kit.new()
	k.add(Kit.block(Vector3(27, 6.6, 5.8), 2.4), pale, Vector3(0, 1.6, 0))
	for i in 7: k.add(Kit.block(Vector3(0.7, 7.3, 6.4), 2.6), dark if i % 2 else paint, Vector3(-10.5 + i * 3.4, 1.6, 0))
	k.add(Kit.block(Vector3(6, 1.6, 3.6), 0.6), paint, Vector3(5, 5.3, 0))
	k.add(Kit.block(Vector3(0.3, 0.7, 2.8), 0.12), lit, Vector3(8.0, 5.4, 0))
	for z in [-1.8, 0.0, 1.8]:
		k.add(Kit.tube(0.75, 1.15, 2.2), dark, Vector3(-14.2, 1.6 + (1.4 if z == 0 else 0.0), z), Vector3(0, 0, -90))
	k.add(Kit.block(Vector3(5, 5.5, 0.35), 0.15), paint, Vector3(-10, 6.0, 0), Vector3(0, 0, 18))
	for z in [-1.0, 1.0]: k.add(Kit.block(Vector3(6, 0.3, 4.5), 0.13), pale, Vector3(-7, 1.4, z * 4.6), Vector3(z * 14, 0, 0))
	for i in 5: k.add(Kit.tube(0.06, 0.10, 3.0 + i % 3), dark, Vector3(13.6, 0.2 + i * 0.8, -1.8 + i * 0.9), Vector3(10 * i - 20, 0, 78 + i * 6))
	cache["hauler"] = k.build()
	return cache["hauler"]

func _alien() -> void:
	# parasol trees: pale stalks under stacked, glowing-edged canopies
	var bark := Kit.shell(Color(0.30, 0.20, 0.42), 0.7, 0.0)
	var r := RandomNumberGenerator.new()
	r.seed = 4
	for t in arena.trees:
		var h: float = t[1]
		var hue := [Color(0.95, 0.35, 0.42), Color(0.98, 0.62, 0.30), Color(0.35, 0.75, 0.80)][r.randi() % 3] as Color
		var cap := Kit.shell(hue * 0.75, 0.55, 0.0)
		var rim := Kit.glow(hue.lightened(0.25), 1.6)
		var k := Kit.new()
		k.add(Kit.tube(t[2] * 0.55, t[2] * 1.1, h, 10), bark, Vector3(0, h / 2 - 0.5, 0))
		for i in r.randi_range(1, 3):
			var w := r.randf_range(2.2, 3.8) * (1.0 - i * 0.25)
			var at := Vector3(r.randf_range(-0.3, 0.3), h - 0.5 - i * 1.7, r.randf_range(-0.3, 0.3))
			var tip := Vector3(r.randf_range(-7, 7), 0, r.randf_range(-7, 7))
			k.add(Kit.tube(w * 0.25, w, 0.8, 22), cap, at, tip)
			k.add(Kit.hoop(w * 0.95, w * 1.02), rim, at + Vector3(0, -0.40, 0), tip)
		var n := Kit.node(self, k.build(), t[0])
		n.visibility_range_end = 420
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.30, 0.55, 0.95)
	glass.roughness = 0.08
	glass.metallic = 0.3
	glass.emission_enabled = true
	glass.emission = Color(0.20, 0.45, 1.0)
	glass.emission_energy_multiplier = 0.55
	for s in arena.spires:
		var k := Kit.new()
		k.add(Kit.tube(s[2] * 0.85, s[2], s[1] * 0.78, 6), glass, Vector3(0, s[1] * 0.39, 0))
		k.add(Kit.tube(0.0, s[2] * 0.85, s[1] * 0.22, 6), glass, Vector3(0, s[1] * 0.89, 0))
		Kit.node(self, k.build()).transform = s[0]

func _strap_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for b in 7: # broad ribbons rising from one root, rippled at the edges
		var a := b * TAU / 7 + r.randf() * 0.6
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var tall := r.randf_range(1.5, 2.9)
		var prev := []
		for k in 9:
			var t := k / 8.0
			var c := out * (0.10 + 0.55 * t * t) + Vector3.UP * tall * t * (1.0 - 0.12 * t) + side * sin(t * 6.0 + b * 1.7) * 0.16 * t
			var w := 0.13 * sin(PI * clampf(t * 0.86 + 0.10, 0, 1))
			var rip := out * sin(t * 19.0 + b) * 0.06
			var row := [c - side * w + rip, c + side * w - rip, t]
			if k > 0:
				for q in [[prev[0], 0.0, prev[2]], [prev[1], 1.0, prev[2]], [row[0], 0.0, t], [prev[1], 1.0, prev[2]], [row[1], 1.0, t], [row[0], 0.0, t]]:
					st.set_uv(Vector2(q[1], q[2]))
					st.add_vertex(q[0])
			prev = row
	st.generate_normals()
	return st.commit()

func _kelp(want: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var patch := FastNoiseLite.new()
	patch.seed = arena.rng.seed
	patch.frequency = 0.03
	var cells := {}
	var made := 0
	for i in want * 12:
		if made >= want: break
		var x := rng.randf_range(-205, 205)
		var z := rng.randf_range(-205, 205)
		if patch.get_noise_2d(x, z) < 0.22: continue
		var h := arena.height(x, z)
		if h < 0.3 or h > 9.0: continue
		var clear := true
		for t in arena.taken: clear = clear and Vector2(t.x - x, t.y - z).length_squared() > t.z * t.z
		if not clear: continue
		var key := Vector2i(floori(x / 40), floori(z / 40))
		if not cells.has(key): cells[key] = []
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(x, h - 0.05, z)))
		made += 1
	var mesh := _strap_mesh()
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/frond.gdshader")
	mesh.surface_set_material(0, m)
	for key in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[key].size()
		var mid := Vector3(key.x * 40 + 20, 0, key.y * 40 + 20)
		for i in cells[key].size(): mm.set_instance_transform(i, cells[key][i].translated(-mid))
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.position = mid
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
