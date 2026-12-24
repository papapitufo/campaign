# solid-block harbour
extends Node3D
# Visuals for an Arena. quality: 0 fast, 1 balanced, 2 beautiful
var arena: Arena
var ground: ShaderMaterial
var sea: MeshInstance3D
var front: MeshInstance3D
var env := Environment.new()
var map_image: ImageTexture
var heaps := {} # material key -> [mesh, material, transforms], drawn as one batch each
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
	_masts()
	_district(quality)
	_skyline()
	_front()
	_flush()
	_kelp([900, 1700, 3600][quality])

func _light(q: int) -> void:
	var az := 0.5
	var el := deg_to_rad(24.0)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, -Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)))
	sun.light_color = Color(1.0, 0.82, 0.64)
	sun.light_energy = 2.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [50.0, 70.0, 150.0][q]
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/shaders/port_sky.gdshader")
	mat.set_shader_parameter("sun_dir", Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el)))
	mat.set_shader_parameter("planet_dir", Vector3(-0.55, 0.30, -0.78))
	var sky := Sky.new()
	sky.sky_material = mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_energy = 2.3
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.glow_enabled = q > 0
	env.glow_intensity = 0.3
	env.glow_hdr_threshold = 1.4
	env.fog_enabled = true
	env.fog_density = 0.0024
	env.fog_light_color = Color(0.50, 0.49, 0.46)
	env.fog_sky_affect = 0.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.95
	env.adjustment_contrast = 1.14
	env.ssao_enabled = q > 0
	env.ssr_enabled = q == 2
	env.sdfgi_enabled = q == 2
	env.volumetric_fog_enabled = q == 2
	env.volumetric_fog_density = 0.0018
	env.volumetric_fog_length = 80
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
	ground.set_shader_parameter("road_a", tex("res://assets/textures/worn_asphalt/diffuse.jpg"))
	ground.set_shader_parameter("road_n", tex("res://assets/textures/worn_asphalt/nor_gl.jpg"))
	ground.set_shader_parameter("yard", Arena.YARD)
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
	sm.set_shader_parameter("shallow", Color(0.16, 0.24, 0.22))
	sm.set_shader_parameter("deep", Color(0.012, 0.030, 0.036))
	sea = MeshInstance3D.new()
	sea.mesh = pm
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func _front() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 160
	for i in n:
		for q in [[i, 0], [i + 1, 0], [i, 1], [i + 1, 0], [i + 1, 1], [i, 1]]:
			var a: float = q[0] * TAU / n
			st.set_uv(Vector2(a * 80.0, q[1]))
			st.add_vertex(Vector3(cos(a), q[1] * 170.0 - 12.0, sin(a)))
	front = MeshInstance3D.new()
	front.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/front.gdshader")
	m.set_shader_parameter("noise_tex", noise())
	front.material_override = m
	front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	front.extra_cull_margin = 1000
	add_child(front)

func set_front(r: Vector3, moving: bool) -> void:
	front.position = Vector3(r.x, 0, r.y)
	front.scale = Vector3(maxf(r.z, 0.05), 1, maxf(r.z, 0.05))
	(front.material_override as ShaderMaterial).set_shader_parameter("moving", 1.0 if moving else 0.0)

# Scan-textured surface from the look-development port. Keep the palette small: each one is a draw batch.
func mat(id: String, tint: Color, tile := 3.0, puddles := 0.0) -> ShaderMaterial:
	var k := "port %s%s%.1f%.1f" % [id, tint, tile, puddles]
	if not cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/shaders/port_surface.gdshader")
		for q in [["tex_a", "diffuse.jpg"], ["tex_n", "nor_gl.jpg"], ["tex_r", "rough.jpg"]]: m.set_shader_parameter(q[0], tex("res://assets/textures/%s/%s" % [id, q[1]]))
		for q in [["noise_tex", noise()], ["tint", tint], ["tile", tile], ["puddles", puddles], ["tide_line", 5.6], ["crust_amt", 0.06]]: m.set_shader_parameter(q[0], q[1])
		cache[k] = m
	return cache[k]

func put(m: Material, t: Transform3D, mesh: Mesh = null) -> void:
	var k := [m, mesh]
	if not heaps.has(k): heaps[k] = []
	heaps[k].append(t)

func slab(m: Material, at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	put(m, Transform3D(turn * Basis.from_scale(size), at))

func _flush() -> void:
	var cube := BoxMesh.new()
	for k in heaps:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = k[1] if k[1] else cube
		mm.instance_count = heaps[k].size()
		for i in heaps[k].size(): mm.set_instance_transform(i, heaps[k][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = k[0]
		add_child(n)
	heaps.clear()

const CARGO := [Color(0.60, 0.33, 0.18), Color(0.30, 0.41, 0.46), Color(0.70, 0.58, 0.30), Color(0.52, 0.52, 0.48)]
# A cargo pod: ribbed steel box with corner posts, filling exactly the given box
func pod(t: Transform3D, size: Vector3, i: int) -> void:
	var m := mat("rusty_painted_metal", CARGO[posmod(i, 4)], 2.5)
	var r := t.basis.orthonormalized()
	slab(m, t.origin, size - Vector3(0.12, 0.10, 0.12), r)
	var n := int(size.z / 0.42)
	for k in n: slab(m, t * Vector3(0, 0, -size.z / 2 + (k + 0.5) * size.z / n), Vector3(size.x, size.y - 0.22, 0.14), r)
	var post := mat("metal_plate_02", Color(0.30, 0.31, 0.33), 2.0)
	for x in [-1, 1]:
		for z in [-1, 1]: slab(post, t * Vector3(x * (size.x / 2 - 0.06), 0, z * (size.z / 2 - 0.06)), Vector3(0.15, size.y + 0.02, 0.15), r)
		slab(post, t * Vector3(x * 0.35, 0, size.z / 2 + 0.01), Vector3(0.05, size.y - 0.3, 0.05), r)

func _props() -> void:
	var skin := [mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0), mat("rusty_painted_metal", Color(0.50, 0.44, 0.36), 2.4)]
	var i := 0
	for q in arena.boxes:
		var t: Transform3D = q[0]
		var sz := t.basis.get_scale()
		i += 1
		if q[1] == 2 or (q[1] == 1 and sz.x > 1.0 and sz.z > 1.0 and sz.y > 0.9): pod(Transform3D(t.basis.orthonormalized(), t.origin), sz, i)
		else: put(skin[q[1]], t)
	var rock: PackedScene = load("res://assets/models/namaqualand_boulder_02/namaqualand_boulder_02.gltf")
	var stone := StandardMaterial3D.new()
	var rd := "res://assets/textures/seaside_rock/"
	stone.albedo_texture = tex(rd + "diffuse.jpg")
	stone.normal_enabled = true
	stone.normal_texture = tex(rd + "nor_gl.jpg")
	stone.albedo_color = Color(0.50, 0.49, 0.47)
	stone.roughness = 0.8
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.6
	for r in arena.rocks:
		var n: Node3D = rock.instantiate()
		n.transform = r
		(n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).material_override = stone
		add_child(n)
	for s in arena.ships: # spilled container stacks, filling the 28 x 7.4 x 6.4 collision box
		for x in 4:
			for y in 3:
				for z in 2:
					pod((s[0] as Transform3D) * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-10.5 + x * 7.0, -0.87 + y * 2.47, -1.6 + z * 3.2)), Vector3(3.12, 2.45, 6.85), x * 5 + y * 3 + z * 7 + s[1])

# Light masts where the ground is open, broken pilings where the old quay ran
func _masts() -> void:
	var steel := mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0)
	var pile := mat("concrete_layers_02", Color(0.55, 0.54, 0.50), 2.2)
	var bar := mat("rusty_metal_02", Color(0.55, 0.42, 0.34), 1.5)
	var lit := Kit.glow(Color(1.0, 0.70, 0.40), 5.0)
	var pole := Kit.tube(0.6, 1.0, 1.0, 12)
	var i := 0
	for t in arena.trees:
		i += 1
		var h: float = t[1]
		var at: Vector3 = t[0]
		var r := Basis(Vector3.UP, i * 2.4)
		put(steel, Transform3D(Basis.from_scale(Vector3(t[2] * 0.62, h, t[2] * 0.62)), at + Vector3(0, h / 2 - 0.5, 0)), pole)
		slab(mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0), at + Vector3(0, 0.1, 0), Vector3(t[2] * 1.8, 0.9, t[2] * 1.8), r)
		slab(steel, at + Vector3(0, h - 0.6, 0), Vector3(2.6, 0.12, 0.16), r)
		for x in [-1.05, -0.35, 0.35, 1.05]:
			slab(steel, at + r * Vector3(x, h - 0.38, 0.05), Vector3(0.52, 0.36, 0.22), r * Basis(Vector3.RIGHT, 0.5))
			slab(lit, at + r * Vector3(x, h - 0.42, 0.17), Vector3(0.42, 0.26, 0.03), r * Basis(Vector3.RIGHT, 0.5))
		for y in int(h * 1.6): slab(steel, at + r * Vector3(0, 1.2 + y * 0.55, -t[2] * 0.75), Vector3(0.34, 0.03, 0.10), r)
	for s in arena.spires:
		var b: Transform3D = s[0]
		put(pile, b * Transform3D(Basis.from_scale(Vector3(s[2], s[1], s[2])), Vector3(0, s[1] / 2, 0)), Kit.tube(0.96, 1.0, 1.0, 9))
		for k in 4: put(bar, b * Transform3D(Basis.from_euler(Vector3(k * 0.15 - 0.2, 0, 0.2 - k * 0.12)) * Basis.from_scale(Vector3(0.022, 0.8, 0.022)), Vector3(cos(k * 1.6), 0, sin(k * 1.6)) * s[2] * 0.6 + Vector3(0, s[1] + 0.25, 0)), pole)

func _pane(c: Color, power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/window.gdshader")
	m.set_shader_parameter("glow", c)
	m.set_shader_parameter("power", power)
	return m

func _lamp(at: Vector3, c: Color, e: float, r: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45
	l.distance_fade_length = 15
	add_child(l)

# The harbour: blocks along narrow streets
func _district(q: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var walls := [mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0), mat("concrete_layers_02", Color(0.62, 0.62, 0.60), 3.5), mat("rusty_painted_metal", Color(0.50, 0.44, 0.36), 2.4)]
	var steel := mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0)
	var paint := mat("rusty_painted_metal", CARGO[0], 2.5)
	var panes := [_pane(Color.BLACK, 0.0), _pane(Color(1.0, 0.58, 0.28), 1.6), _pane(Color(0.55, 0.78, 0.92), 1.1)]
	var strip := Kit.glow(Color(1.0, 0.68, 0.38), 3.0)
	var glass := BoxMesh.new()
	glass.size = Vector3(0.3, 1.5, 1.35)
	var ac: Mesh = null
	var unit: Node = (load("res://assets/models/exterior_aircon_unit/exterior_aircon_unit.gltf") as PackedScene).instantiate()
	var um: MeshInstance3D = unit.find_children("*", "MeshInstance3D", true, false)[0]
	ac = um.mesh
	var ac_mat: Material = ac.surface_get_material(0)
	unit.free()
	for b in arena.blocks:
		var at: Vector3 = b[0]
		var sz: Vector3 = b[1]
		var wall: Material = walls[r.randi() % 3]
		slab(wall, at + Vector3(0, sz.y / 2 - 1, 0), Vector3(sz.x, sz.y + 2, sz.z))
		slab(steel, at + Vector3(0, sz.y + 0.12, 0), Vector3(sz.x + 0.5, 0.35, sz.z + 0.5)) # parapet
		slab(wall, at + Vector3(sz.x * 0.2, sz.y + 0.35, sz.z * 0.15), Vector3(2.4, 0.5, 3.0))
		for x in [-1, 1]:
			for z in [-1, 1]: slab(steel, at + Vector3(x * sz.x / 2, sz.y / 2, z * sz.z / 2), Vector3(0.36, sz.y, 0.36))
		for f in 4: # four fronts; window mesh faces along its local X
			var turn := Basis(Vector3.UP, f * PI / 2)
			var deep: float = (sz.x if f % 2 == 0 else sz.z) / 2
			var wide: float = sz.z if f % 2 == 0 else sz.x
			var o := func(out: float, y: float, along: float) -> Vector3: return at + turn * Vector3(deep + out, y, along)
			slab(steel, o.call(0.18, 3.35, 0), Vector3(0.42, 0.26, wide - 0.4), turn)
			var y := 4.7
			while y < sz.y - 0.9:
				var z := -wide / 2 + 1.5
				while z < wide / 2 - 1.0:
					var roll := r.randf()
					put(panes[1 if roll < 0.14 else (2 if roll < 0.20 else 0)], Transform3D(turn, o.call(-0.06, y, z)), glass)
					slab(steel, o.call(0.12, y - 0.84, z), Vector3(0.32, 0.12, 1.6), turn)
					slab(steel, o.call(0.15, y + 0.84, z), Vector3(0.40, 0.12, 1.6), turn)
					if r.randf() < 0.16: put(ac_mat, Transform3D(turn * Basis(Vector3.UP, PI / 2), o.call(0.32, y - 0.78, z)), ac)
					z += 2.1
				y += 2.7
			if r.randf() < 0.8: # roller door under a strip light
				var z := r.randf_range(-wide / 4, wide / 4)
				slab(paint, o.call(0.03, 1.45, z), Vector3(0.14, 2.9, 2.8), turn)
				for k in 7: slab(steel, o.call(0.12, 0.35 + k * 0.40, z), Vector3(0.06, 0.05, 2.7), turn)
				slab(strip, o.call(0.42, 3.18, z), Vector3(0.16, 0.05, 1.1), turn)
				if r.randf() < [0.25, 0.45, 0.8][q]: _lamp(o.call(1.0, 2.8, z), Color(1.0, 0.66, 0.36), 2.6, 8.0)
			for k in r.randi_range(1, 4): slab(steel, o.call(0.12, sz.y / 2, wide / 2 - 0.7 - k * 0.24), Vector3(0.13, sz.y, 0.13), turn)
	for d: Transform3D in arena.decks: # the deck itself is solid; rails and trusses are dressing
		var w := d.basis.get_scale()
		put(steel, d)
		for z in [-1.12, 1.12]:
			for k in 2: slab(steel, d.origin + Vector3(0, 0.6 + k * 0.45, z), Vector3(w.x, 0.06, 0.06))
			for k in 7: slab(steel, d.origin + Vector3(-w.x / 2 + 0.3 + k * (w.x - 0.6) / 6, 0.62, z), Vector3(0.09, 1.0, 0.09))
		slab(paint, d.origin + Vector3(0, -0.34, 0.5), Vector3(w.x, 0.26, 0.26))
		for x in [-2.0, 2.0]: slab(Kit.glow(Color(0.85, 0.93, 1.0), 4.0), d.origin + Vector3(x, -0.24, -0.6), Vector3(1.4, 0.06, 0.12))
		_lamp(d.origin + Vector3(0, -0.8, -0.6), Color(0.80, 0.90, 1.0), 3.0, 10.0)
	var names := [["BERTH 12", Color(1.0, 0.50, 0.16)], ["PORT OFFICE", Color(0.45, 0.90, 1.0)], ["NIGHT SHIFT BAR", Color(1.0, 0.32, 0.22)], ["DRY DOCK 3", Color(1.0, 0.66, 0.25)], ["ROPE & SALVAGE", Color(0.70, 1.0, 0.55)], ["PUMP HOUSE", Color(0.55, 0.75, 1.0)]]
	for i in mini(names.size(), arena.blocks.size()): # blade signs, readable along the street
		var b: Array = arena.blocks[(i * 5 + 1) % arena.blocks.size()]
		var tall: float = String(names[i][0]).length() * 0.235 + 0.2
		var at: Vector3 = b[0] + Vector3(b[1].x / 2 + 0.75, minf(b[1].y - tall / 2, 3.6 + tall / 2), b[1].z / 2 - 1.2)
		slab(steel, at, Vector3(0.56, tall, 0.14))
		slab(steel, at + Vector3(-0.45, tall * 0.3, 0), Vector3(0.7, 0.05, 0.05))
		var c: Color = names[i][1]
		for f in [0.0, PI]:
			var t := Label3D.new()
			t.text = "\n".join(String(names[i][0]).replace(" ", "·").split(""))
			t.font_size = 64
			t.pixel_size = 0.0034
			t.line_spacing = -22
			t.outline_size = 0
			t.modulate = Color(c.r * 2, c.g * 2, c.b * 2)
			t.rotation.y = f
			t.position = at + Vector3(0, 0, 0.076 if f == 0 else -0.076)
			t.visibility_range_end = 90
			add_child(t)

# Towers and cranes standing offshore, out of reach
func _skyline() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var walls := [mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0), mat("concrete_layers_02", Color(0.62, 0.62, 0.60), 3.5)]
	var paint := mat("rusty_painted_metal", CARGO[0], 2.5)
	for i in 26:
		var a := i * TAU / 26 + r.randf_range(-0.1, 0.1)
		var turn := Basis(Vector3.UP, r.randf() * TAU)
		var at := Vector3(cos(a), 0, sin(a)) * r.randf_range(310, 460)
		if i % 4 == 0: # quay crane
			for x in [-6, 6]:
				for z in [-5, 5]: slab(paint, at + turn * Vector3(x, 18, z), Vector3(1.3, 44, 1.3), turn)
			slab(paint, at + turn * Vector3(0, 40, 14), Vector3(4, 3, 66), turn)
			slab(paint, at + turn * Vector3(0, 50, 0), Vector3(1.6, 20, 1.6), turn)
			slab(paint, at + turn * Vector3(0, 50, 17), Vector3(0.6, 0.6, 38), turn * Basis(Vector3.RIGHT, 0.5))
			continue
		var h := r.randf_range(26, 78)
		var w := Vector3(r.randf_range(14, 26), h, r.randf_range(14, 24))
		slab(walls[i % 2], at + Vector3(0, h / 2 - 8, 0), w, turn)
		var dark := mat("metal_plate_02", Color(0.16, 0.17, 0.19), 2.0)
		for f in int(h / 4.2): # recessed floors, a few lit
			var y := 2.0 + f * 4.2
			if y > h - 11: break
			slab(dark, at + Vector3(0, y, 0), Vector3(w.x + 0.2, 1.5, w.z * 0.86), turn)
			slab(dark, at + Vector3(0, y, 0), Vector3(w.x * 0.86, 1.5, w.z + 0.2), turn)
			for k in 2: if r.randf() < 0.45: slab(Kit.glow(Color(1.0, 0.62, 0.32), 1.6), at + Vector3(0, y, 0) + turn * Vector3(r.randf_range(-0.38, 0.38) * w.x, 0, 0), Vector3(1.6, 1.1, w.z + 0.35), turn)
		for x in [-0.5, 0.5]:
			for z in [-0.5, 0.5]: slab(walls[1 - i % 2], at + Vector3(0, h / 2 - 8, 0) + turn * Vector3(x * w.x, 0, z * w.z), Vector3(1.6, h + 1, 1.6), turn)
		slab(walls[1 - i % 2], at + Vector3(0, h - 4, 0) + turn * Vector3(3, 0, 2), Vector3(w.x * 0.6, 14, w.z * 0.6), turn)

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
			var c := out * (0.10 + 1.5 * t * t) + Vector3.UP * tall * t * (1.0 - 0.62 * t) + side * sin(t * 6.0 + b * 1.7) * 0.16 * t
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
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.30, 0.62)), Vector3(x, h - 0.05, z)))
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
