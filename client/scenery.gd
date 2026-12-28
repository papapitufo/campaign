class_name Scenery
extends Node3D
# Visuals for an Arena. quality: 0 fast, 1 balanced, 2 beautiful
var arena: Arena
var ground: ShaderMaterial
var sea: MeshInstance3D
var front: MeshInstance3D
var env := Environment.new()
var map_image: ImageTexture
var trim_far := 150.0
var town := false
var heaps := {} # material key -> [mesh, material, transforms], drawn as one batch each
static var cache := {}

static func tex(path: String) -> Texture2D: # imported compressed, with mipmaps
	return load(path)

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
	trim_far = [90.0, 130.0, 190.0][quality]
	town = a.map == 1
	if town: CityLook.light(self, quality)
	else: _light(quality)
	_land()
	_props()
	_masts()
	_district(quality)
	_landmarks(quality)
	if town: CityLook.build(self, quality)
	else:
		CityLook.ladders(self, mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0))
		_skyline()
	for c in arena.cars.list:
		var v := CarView.new()
		add_child(v)
		v.setup(c, town)
		car_views.append(v)
	doors = Doors.new()
	add_child(doors)
	doors.setup(arena)
	if arena.rail:
		trains = RailLook.new()
		add_child(trains)
		trains.build(self, quality)
	_front()
	_flush()
	_dry()
	if town: _cast()
	for n in car_views + [doors, trains, front, sea]: if n: loose(n)
	for t in idle.values(): for f in t: loose(f)
	if not town: _kelp([900, 1700, 3600][quality])

# Things that move are lit by the light the street throws back, but are not part of what throws it
static func loose(n: Node) -> void:
	if n is GeometryInstance3D: n.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	for c: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false): c.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC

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
	sun.directional_shadow_max_distance = [50.0, 70.0, 110.0][q]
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
	env.ssil_enabled = false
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
			if arena.holes.has(Vector2i(i, j)) or arena.holes.has(Vector2i(i + 1, j)) or arena.holes.has(Vector2i(i, j + 1)) or arena.holes.has(Vector2i(i + 1, j + 1)): continue # stairs go down here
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
	if town: map_image = CityLook.map_image(arena)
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
	ground.set_shader_parameter("roads", arena.roads.map(func(q): return Vector4(q[0].x, q[0].y, q[1].x, q[1].y)))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	land = CityLook.ground() if town else ground
	mi.material_override = land
	add_child(mi)
	var pm := PlaneMesh.new()
	pm.size = Vector2(1600, 1600)
	pm.subdivide_width = 260
	pm.subdivide_depth = 260
	var sm := ShaderMaterial.new()
	sm.shader = load("res://world/shaders/sea.gdshader")
	sm.set_shader_parameter("noise_tex", noise())
	sm.set_shader_parameter("shallow", Color(0.12, 0.30, 0.32) if town else Color(0.16, 0.24, 0.22))
	sm.set_shader_parameter("deep", Color(0.010, 0.070, 0.105) if town else Color(0.012, 0.030, 0.036))
	if arena.rail: sm.set_shader_parameter("dug", Vector4(Rail.LINES[0].x - 8.5, Rail.STOPS[0] - 27.0, Rail.LINES[0].x + 8.5, Rail.STOPS[3] + 27.0))
	sea = MeshInstance3D.new()
	sea.mesh = pm
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

var land: ShaderMaterial # what the ground is drawn with
# What a slab broken out of the floor here looks like on top, and what is underneath
func surface(at: Vector3) -> Material:
	if absf(arena.height(at.x, at.z) - at.y) < 0.25: return land
	for t in arena.towers: if absf(t[0].y + t[1].y - at.y) < 0.6 and absf(at.x - t[0].x) <= t[1].x / 2 and absf(at.z - t[0].z) <= t[1].z / 2: return CityLook.facade(t[2])
	return Kit.shell(Color(0.46, 0.45, 0.43) if town else Color(0.27, 0.26, 0.25), 0.9, 0.0)

func soil(at: Vector3) -> Color:
	if absf(arena.height(at.x, at.z) - at.y) >= 0.25: return Color(0.70, 0.78, 0.96)
	var lawn := town and (City.PARK.has_point(Vector2(at.x, at.z)) or at.x > -2 and at.x < 23 and at.z > 82 and at.z < 104)
	if lawn: return Color(0.50, 0.40, 0.30)
	return Color(0.68, 0.72, 0.98) if town else Color(0.50, 0.46, 0.41)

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

# A smoke canister's cloud: soft puffs that swell, hang and thin out.
func cloud(at: Vector3) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/smoke.gdshader")
	m.set_shader_parameter("noise_tex", noise())
	m.set_shader_parameter("amount", 0.0)
	var r := RandomNumberGenerator.new()
	var hold := Node3D.new()
	add_child(hold)
	hold.position = at
	hold.scale = Vector3.ONE * 0.2
	for i in 34:
		var a := r.randf() * TAU
		var d := sqrt(r.randf()) * Rules.SMOKE_R * 0.72
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * r.randf_range(4.2, 6.6)
		mi.mesh = q
		mi.material_override = m
		mi.set_instance_shader_parameter("seed", r.randf())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(cos(a) * d, r.randf_range(0.4, 4.2) * (1.0 - d / Rules.SMOKE_R * 0.5), sin(a) * d)
		hold.add_child(mi)
	var tw := create_tween()
	tw.set_parallel()
	tw.tween_property(hold, "scale", Vector3.ONE, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "shader_parameter/amount", 0.92, 0.7)
	tw.chain().tween_property(m, "shader_parameter/amount", 0.0, 3.0).set_delay(Rules.SMOKE_T - 4.3)
	tw.parallel().tween_property(hold, "position:y", at.y + 1.2, 3.0).set_delay(Rules.SMOKE_T - 4.3)
	tw.chain().tween_callback(hold.queue_free)

# Slow white steam from a street grating
func steam(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = puff()
	m.proximity_fade_enabled = true
	q.material = m
	p.mesh = q
	p.amount = 14
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.direction = Vector3.UP
	p.spread = 12
	p.gravity = Vector3(0.25, 0.1, 0.1)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.2
	p.angle_max = 360
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.30), Color(1, 1, 1, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = 90
	p.position = at
	add_child(p)

static func puff() -> ImageTexture:
	if not cache.has("puff"):
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64: for x in 64: img.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0.0, 1.0 - Vector2(x - 31.5, y - 31.5).length() / 31.0), 1.6)))
		cache["puff"] = ImageTexture.create_from_image(img)
	return cache["puff"]

func set_front(r: Vector3, moving: bool) -> void:
	front.position = Vector3(r.x, 0, r.y)
	front.scale = Vector3(maxf(r.z, 0.05), 1, maxf(r.z, 0.05))
	(front.material_override as ShaderMaterial).set_shader_parameter("moving", 1.0 if moving else 0.0)

# Scan-textured surface from the look-development port. Keep the palette small: each one is a draw batch.
func mat(id: String, tint: Color, tile := 3.0, puddles := 0.0) -> ShaderMaterial:
	var clean := town
	if clean: # the same parts list, built from stone, brass and fresh paint
		match id:
			"concrete_wall_008": id = "marble_01"; tint = Color(0.94, 0.98, 1.04)
			"concrete_layers_02": id = "white_plaster_02"; tint = Color(1.25, 1.22, 1.15)
			"concrete_panels": id = "granite_tile"; tint = Color(2.6, 2.4, 2.1)
			"rusty_painted_metal": id = "white_plaster_02"; tint = Color(tint.r * 1.5, tint.g * 1.5, tint.b * 1.5)
			"rusty_metal_02": id = "metal_plate_02"; tint = Color(0.80, 0.56, 0.26)
			"metal_plate_02": if tint.is_equal_approx(Color(0.36, 0.38, 0.42)): id = "marble_01"; tint = Color(0.88, 0.92, 0.96)
	var k := "port %s%s%.1f%.1f%s" % [id, tint, tile, puddles, clean]
	if not cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/shaders/port_surface.gdshader")
		for q in [["tex_a", "diffuse.jpg"], ["tex_n", "nor_gl.jpg"], ["tex_r", "rough.jpg"]]: m.set_shader_parameter(q[0], tex("res://assets/textures/%s/%s" % [id, q[1]]))
		for q in [["noise_tex", noise()], ["tint", tint], ["tile", tile], ["puddles", puddles], ["tide_line", 5.6], ["crust_amt", 0.0 if clean else 0.06], ["grime", 0.12 if clean else 1.0]]: m.set_shader_parameter(q[0], q[1])
		if clean: m.set_shader_parameter("tide_line", -60.0)
		cache[k] = m
	return cache[k]

var car_views: Array = []
var doors: Doors
var trains: RailLook
var folk := {} # townsfolk now about: number -> Folk

# Who can be about at once. Robots shop, travel and sit in offices; people do the work.
const CAST := {"shopper": 8, "office": 2, "commuter": 8}
const CREW := {"clerk": 4, "cook": 3, "waiter": 4, "porter": 3, "cleaner": 7, "typist": 3, "busker": 1, "walker": 2, "courier": 2, "builder": 2, "gardener": 1}
var idle := {} # trade -> townsfolk without a place right now
var folk_turn := 0
func _place_of(p: Array) -> Vector3: return (p[0] as Transform3D).origin if p.size() < 5 or p[4] is not int else trains.cars[p[4]].position + (p[0] as Transform3D).origin

func show_folk(dt: float, eye: Vector3) -> void: # a small cast, made while loading, plays whoever is nearby
	for i in folk.keys():
		if eye.distance_to(_place_of(arena.folk[i])) > 58.0:
			folk[i].visible = false
			idle[folk[i].trade].append(folk[i])
			folk.erase(i)
		else: folk[i].show_state(dt, eye)
	if idle.is_empty(): return
	for n in mini(24, arena.folk.size()): # look through a few places each frame
		folk_turn = (folk_turn + 1) % arena.folk.size()
		var p: Array = arena.folk[folk_turn]
		if folk.has(folk_turn): continue
		var at := _place_of(p)
		if eye.distance_to(at) > 46.0 or Rail.dug(at) != Rail.dug(eye) and eye.distance_to(at) > 14.0: continue
		if idle[p[2]].is_empty() and not _borrow(p[2], eye.distance_to(at), eye): continue
		var f: Node3D = idle[p[2]].pop_back()
		var aboard: bool = p.size() > 4 and p[4] is int
		var home: Node = trains.cars[p[4]] if aboard else self
		if f.get_parent() != home: f.reparent(home, false)
		f.enter(p[0], p[1], p[4] if p.size() > 4 and not aboard else 0.0)
		folk[folk_turn] = f

# Everybody of a trade is busy: whoever is furthest off, and out of sight, comes over to a place much nearer by
func _borrow(trade: String, near: float, eye: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	var worst := near + 7.0
	var who := -1
	for i in folk:
		if folk[i].trade != trade: continue
		var at := _place_of(arena.folk[i])
		var far := eye.distance_to(at)
		if far > worst and (far > 34.0 or cam == null or not cam.is_position_in_frustum(at + Vector3.UP)):
			worst = far
			who = i
	if who < 0: return false
	folk[who].visible = false
	idle[trade].append(folk[who])
	folk.erase(who)
	return true

func _cast() -> void:
	var die := 3
	for trade in CAST.keys() + CREW.keys():
		idle[trade] = []
		for k in CAST.get(trade, 0) + CREW.get(trade, 0):
			die += 7
			var f: Node3D = Folk.new() if CAST.has(trade) else Person.new()
			add_child(f)
			f.setup(trade, die if CAST.has(trade) else k)
			idle[trade].append(f)

func noise_at(at: Vector3, reach: float) -> void: # shots and blasts send people ducking
	for f in folk.values(): f.hear(at, reach)

func show_cars(dt: float) -> void:
	for v in car_views: v.show_state(dt)

const CELL := 64.0 # batches are split into map squares so whatever is out of view is skipped
func put(m: Material, t: Transform3D, mesh: Mesh = null) -> void:
	var w := t.basis.get_scale()
	var fine := mesh == null and minf(w.x, minf(w.y, w.z)) < 0.13 and maxf(w.x, maxf(w.y, w.z)) < 3.2 # trim: no shadow, not drawn far away
	var k := [m, mesh, floori(t.origin.x / CELL), floori(t.origin.z / CELL), fine, town and Rail.dug(t.origin)]
	if not heaps.has(k): heaps[k] = []
	heaps[k].append(t)

# Plain coloured parts, all in one batch per small map square whatever their colour. For the insides of buildings: no shadow, not drawn from afar.
var dabs := {}
const ROOM := 32.0
func daub(c: Color, t: Transform3D, mesh: Mesh = null) -> void:
	var k := [mesh, floori(t.origin.x / ROOM), floori(t.origin.z / ROOM), town and Rail.dug(t.origin)]
	if not dabs.has(k): dabs[k] = [[], []]
	dabs[k][0].append(t)
	dabs[k][1].append(c)

func dab(c: Color, at: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void: daub(c, Transform3D(turn * Basis.from_scale(size), at))

func _dry() -> void:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.62
	var cube := BoxMesh.new()
	for k in dabs:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = k[0] if k[0] else cube
		mm.instance_count = dabs[k][0].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, dabs[k][0][i])
			mm.set_instance_color(i, dabs[k][1][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 62.0
		if k[3]: _bury(n)
		add_child(n)
	dabs.clear()

# Things under the street: no sun reaches them, and they are only drawn when they could be seen
var deep: Array = []
func _bury(n: GeometryInstance3D) -> void:
	n.layers = 2
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deep.append(n)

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
		if k[4]:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.visibility_range_end = trim_far
		if k[5]: _bury(n)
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
	var built := {10: mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0), 11: mat("concrete_layers_02", Color(0.62, 0.62, 0.60), 3.5), 12: mat("rusty_painted_metal", Color(0.50, 0.44, 0.36), 2.4),
		20: mat("concrete_panels", Color(0.50, 0.50, 0.49), 3.0), 21: mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0), 22: mat("rusty_metal_02", Color(0.50, 0.48, 0.45), 1.6), 23: mat("metal_plate_02", Color(0.30, 0.34, 0.30), 1.4), 24: mat("rusty_painted_metal", CARGO[1], 1.8)}
	for q in [[30, "sandstone_blocks_08", Color(0.98, 1.06, 1.19), 3.6], [31, "brick_wall_001", Color(1.25, 1.02, 0.92), 2.4], [32, "brick_wall_09", Color(1.10, 0.86, 0.74), 2.6], [33, "white_plaster_02", Color(1.28, 1.27, 1.22), 4.0]]: if town: built[q[0]] = mat(q[1], q[2], q[3])
	if town: RailLook.stuff(self, built)
	for q in Fronts.SKINS: if town: built[q[0]] = mat(q[1], q[2], q[3])
	var i := 0
	for q in arena.boxes:
		var t: Transform3D = q[0]
		var sz := t.basis.get_scale()
		i += 1
		if q[1] >= 10:
			put(built[q[1]], t)
			continue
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

func _model(id: String) -> Array: # [mesh, material] of a single-part model
	var n: Node = (load("res://assets/models/%s/%s.gltf" % [id, id]) as PackedScene).instantiate()
	var m: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var out := [m.mesh, m.get_active_material(0)]
	n.free()
	return out

func _sign(at: Transform3D, words: String, c: Color, size: float, upright := false, far := 90.0) -> void:
	var t := Label3D.new()
	t.text = "\n".join(words.replace(" ", "·").split("")) if upright else words
	t.font_size = 64
	t.pixel_size = size
	if upright: t.line_spacing = -22
	t.outline_size = 0
	t.modulate = Color(c.r * 2, c.g * 2, c.b * 2)
	t.transform = at
	t.visibility_range_end = far
	add_child(t)

# Everything that makes the bare walls of Buildings.house look built and used
func _district(q: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var steel := mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0)
	var dark := mat("metal_plate_02", Color(0.16, 0.17, 0.19), 2.0)
	var paint := mat("rusty_painted_metal", CARGO[0], 2.5)
	var panes := [_pane(Color.BLACK, 0.0), _pane(Color(1.0, 0.58, 0.28), 0.5 if town else 1.6), _pane(Color(0.55, 0.78, 0.92), 0.35 if town else 1.1)]
	var strip := Kit.glow(Color(1.0, 0.68, 0.38), 3.0)
	var cool := Kit.glow(Color(0.80, 0.92, 1.0), 2.6)
	var glass := BoxMesh.new()
	glass.size = Vector3(0.3, 1.5, 1.35)
	var ac := _model("exterior_aircon_unit")
	for q2 in arena.windows: # [frame, closed?]
		var w: Transform3D = q2[0]
		if not town: slab(steel, w * Vector3(0, -0.78, 0.10), Vector3(1.56, 0.10, 0.36), w.basis)
		if not town: slab(steel, w * Vector3(0, 0.78, 0.13), Vector3(1.56, 0.10, 0.40), w.basis)
		if not town: for x in [-0.72, 0.72]: slab(steel, w * Vector3(x, 0, 0.02), Vector3(0.09, 1.5, 0.28), w.basis)
		if q2[1]:
			var roll := r.randf()
			put(panes[1 if roll < 0.40 else (2 if roll < 0.55 else 0)], w * Transform3D(Basis(Vector3.UP, -PI / 2) * Basis.from_scale(Vector3(0.62, 0.97, 1.0)), Vector3.ZERO), glass)
		if r.randf() < 0.10: put(ac[1], w * Transform3D(Basis(Vector3.UP, 0), Vector3(0, -0.72, 0.42)), ac[0])
	var n := 0
	for h in arena.houses:
		if h.has("plan"): continue
		var t: Transform3D = h.t
		var w: float = h.w
		var d: float = h.d
		var tall: float = h.floors * Buildings.H
		n += 1
		if not town: for x in [-1, 1]:
			for z in [-1, 1]: slab(steel, t * Vector3(x * w / 2, tall / 2 + 0.4, z * d / 2), Vector3(0.36, tall + 0.9, 0.36), t.basis)
		for f in h.floors: # belts between floors, pipes, floor lights
			var y: float = (f + 1) * Buildings.H - 0.05
			if not town: for x in [-1, 1]:
				slab(steel, t * Vector3(x * (w / 2 + 0.05), y, 0), Vector3(0.16, 0.24, d - 0.3), t.basis)
				slab(steel, t * Vector3(0, y, x * (d / 2 + 0.05)), Vector3(w - 0.3, 0.24, 0.16), t.basis)
			if not town: for z in [-1, 1]:
				slab(cool if (n + f) % 3 else strip, t * Vector3(w * 0.12, y - 0.22, z * d * 0.24), Vector3(1.3, 0.05, 0.14), t.basis)
				slab(dark, t * Vector3(w * 0.12, y - 0.18, z * d * 0.24), Vector3(1.4, 0.05, 0.22), t.basis)
			if r.randf() < [0.0, 0.5, 1.0][q]: _lamp(t * Vector3(w * 0.12, y - 0.7, 0), Color(0.80, 0.90, 1.0) if (n + f) % 3 and not town else Color(1.0, 0.72, 0.42), 3.4, 9.5)
		for x in [-1, 1]:
			for k in r.randi_range(1, 3): slab(steel, t * Vector3(x * (w / 2 + 0.10), tall / 2, d / 2 - 0.7 - k * 0.24), Vector3(0.12, tall, 0.12), t.basis)
		for k in r.randi_range(2, 4): slab(dark, t * Vector3(w * 0.30, tall + 0.35 + k * 0.05, d * 0.05 * k), Vector3(0.8, 0.7 + k * 0.1, 0.5), t.basis)
		slab(steel, t * Vector3(w * 0.4, tall + 1.9, -d * 0.4), Vector3(0.06, 3.8, 0.06), t.basis) # aerial
		for k in 4: slab(steel, t * Vector3(w * 0.4, tall + 2.2 + k * 0.4, -d * 0.4), Vector3(0.9 - k * 0.16, 0.03, 0.03), t.basis)
		for o: Transform3D in h.doors: # frame, canopy and light over each doorway
			if town: continue
			for x in [-0.88, 0.88]: slab(paint, o * Vector3(x, 1.25, 0.03), Vector3(0.16, 2.5, 0.36), o.basis)
			slab(paint, o * Vector3(0, 2.54, 0.03), Vector3(1.92, 0.18, 0.36), o.basis)
			if h.canopies.has(o):
				slab(steel, o * Vector3(0, 2.95, 0.65), Vector3(2.4, 0.12, 1.2), o.basis)
				slab(strip, o * Vector3(0, 2.86, 0.85), Vector3(1.1, 0.05, 0.12), o.basis)
			slab(dark, o * Vector3(1.35, 1.3, 0.16), Vector3(0.24, 0.34, 0.10), o.basis)
			slab(Kit.glow(Color(0.35, 1.0, 0.55), 3.0), o * Vector3(1.35, 1.36, 0.22), Vector3(0.10, 0.05, 0.02), o.basis)
			if r.randf() < [0.2, 0.4, 0.8][q]: _lamp(o * Vector3(0, 2.5, 1.0), Color(1.0, 0.66, 0.36), 2.4, 7.5)
	for s: Transform3D in arena.stairs:
		var steps := 15
		for k in steps: slab(steel, s * Vector3(0, (k + 0.75) * Buildings.H / steps, (k + 0.5) * Buildings.RUN * 2 / steps - Buildings.RUN), Vector3(Buildings.LANE - 0.2, 0.07, 0.30), s.basis)
		var up := Basis(Vector3.RIGHT, -atan(Buildings.H / (Buildings.RUN * 2)))
		for x in [-0.78, 0.78]: slab(dark, s * Vector3(x, Buildings.H / 2, 0), Vector3(0.07, 0.26, 5.8), s.basis * up)
		slab(steel, s * Vector3(0.78, Buildings.H / 2 + 0.95, 0), Vector3(0.05, 0.05, 5.6), s.basis * up)
	for t: Transform3D in arena.ramps:
		slab(steel, t.origin, t.basis.get_scale(), t.basis.orthonormalized())
	for d: Transform3D in arena.decks: # the deck itself is solid; rails and trusses are dressing
		var w := d.basis.get_scale()
		put(steel, d)
		for z in [-1.06, 1.06]:
			for k in 2: slab(steel, d.origin + Vector3(0, 0.6 + k * 0.45, z), Vector3(w.x, 0.05, 0.05))
			for k in 7: slab(steel, d.origin + Vector3(-w.x / 2 + 0.3 + k * (w.x - 0.6) / 6, 0.58, z), Vector3(0.07, 1.0, 0.07))
		slab(paint, d.origin + Vector3(0, -0.28, 0), Vector3(w.x, 0.30, 0.26))
	var names: Array = [["OIL BAR", Color(1.0, 0.45, 0.16)], ["DELI", Color(1.0, 0.25, 0.18)], ["BOOKS", Color(0.45, 0.90, 1.0)], ["ROBOT REPAIR", Color(1.0, 0.66, 0.25)], ["PIZZA", Color(1.0, 0.32, 0.22)], ["JAZZ", Color(0.75, 0.55, 1.0)], ["LAUNDRY", Color(0.55, 0.75, 1.0)], ["HOTEL", Color(1.0, 0.30, 0.45)], ["RECORDS", Color(0.70, 1.0, 0.55)], ["DINER", Color(0.60, 0.95, 0.90)]] if town else [["BERTH 12", Color(1.0, 0.50, 0.16)], ["PORT OFFICE", Color(0.45, 0.90, 1.0)], ["NIGHT SHIFT BAR", Color(1.0, 0.32, 0.22)], ["DRY DOCK 3", Color(1.0, 0.66, 0.25)], ["ROPE & SALVAGE", Color(0.70, 1.0, 0.55)], ["PUMP HOUSE", Color(0.55, 0.75, 1.0)], ["PARTS", Color(1.0, 0.70, 0.30)], ["CANTEEN", Color(0.60, 0.95, 0.90)]]
	for i in mini(names.size(), arena.houses.size()): # blade signs, readable along the street
		var h: Dictionary = arena.houses[(i * 5 + 1) % arena.houses.size()]
		if h.has("plan") or town: continue
		var long: float = String(names[i][0]).length() * 0.235 + 0.2
		var at: Vector3 = h.t * Vector3(h.w / 2 + 0.75, 3.6 + long / 2, h.d / 2 - 1.2)
		slab(steel, at, Vector3(0.56, long, 0.14), h.t.basis)
		slab(steel, at + h.t.basis * Vector3(-0.45, long * 0.3, 0), Vector3(0.7, 0.05, 0.05), h.t.basis)
		for f in [0.0, PI]: _sign(Transform3D(h.t.basis * Basis(Vector3.UP, f), at + h.t.basis * Vector3(0, 0, 0.076 if f == 0 else -0.076)), names[i][0], names[i][1], 0.0034, true)
	if not town: _cables(r)
	else:
		Fronts.build(self)
		Homes.build(self)
	_furniture(steel, dark, paint, cool)

func _furniture(steel: Material, dark: Material, paint: Material, cool: Material) -> void:
	var tan := mat("rusty_painted_metal", CARGO[2], 1.6)
	var olive := mat("metal_plate_02", Color(0.42, 0.46, 0.36), 1.4)
	var r := RandomNumberGenerator.new()
	for f in arena.furniture:
		var t: Transform3D = f[0]
		var z: Vector3 = f[1]
		r.seed = f[3]
		match f[2]:
			0: # racking with boxes on it
				for x in [-1, 1]:
					for y in [-1, 1]: slab(steel, t * Vector3(x * (z.x / 2 - 0.03), z.y / 2, y * (z.z / 2 - 0.03)), Vector3(0.05, z.y, 0.05), t.basis)
				for k in 4:
					var h := 0.12 + k * 0.62
					slab(steel, t * Vector3(0, h, 0), Vector3(z.x, 0.04, z.z), t.basis)
					var at := -z.z / 2 + 0.08
					while at < z.z / 2 - 0.4 and k < 3:
						var w := r.randf_range(0.25, 0.5)
						var tall := r.randf_range(0.18, 0.46)
						if r.randf() < 0.75: slab([tan, olive, dark, paint][r.randi() % 4], t * Vector3(0, h + tall / 2 + 0.02, at + w / 2), Vector3(z.x * r.randf_range(0.6, 0.9), tall, w), t.basis)
						at += w + 0.05
			1: # workbench with a terminal
				slab(steel, t * Vector3(0, z.y - 0.03, 0), Vector3(z.x, 0.06, z.z), t.basis)
				for x in [-1, 1]: slab(dark, t * Vector3(0, z.y / 2, x * (z.z / 2 - 0.05)), Vector3(z.x - 0.1, z.y, 0.05), t.basis)
				slab(olive, t * Vector3(0.05, z.y - 0.28, z.z * 0.26), Vector3(z.x - 0.2, 0.44, z.z * 0.36), t.basis)
				slab(dark, t * Vector3(-0.12, z.y + 0.24, 0.1), Vector3(0.06, 0.36, 0.56), t.basis)
				slab(cool if r.randf() < 0.6 else dark, t * Vector3(-0.085, z.y + 0.24, 0.1), Vector3(0.012, 0.30, 0.50), t.basis)
				slab(dark, t * Vector3(0.18, z.y + 0.02, 0.1), Vector3(0.18, 0.03, 0.46), t.basis)
			2: pod(t * Transform3D(Basis.IDENTITY, Vector3(0, z.y / 2, 0)), z, r.randi() % 4)
			_ when f[2] >= 10: Homes.piece(self, t, z, f[2], r)
			3: # lockers
				var c: Material = [olive, tan, paint][r.randi() % 3]
				slab(c, t * Vector3(0, z.y / 2, 0), z, t.basis)
				for s in [-1, 1]:
					for k in 2:
						slab(c, t * Vector3(s * z.x / 2, z.y / 2, (k - 0.5) * z.z * 0.49), Vector3(0.04, z.y - 0.1, z.z * 0.46), t.basis)
						slab(dark, t * Vector3(s * (z.x / 2 + 0.025), z.y * 0.55, (k - 0.5) * z.z * 0.16), Vector3(0.03, 0.16, 0.03), t.basis)
						for g in 3: slab(dark, t * Vector3(s * (z.x / 2 + 0.015), z.y * 0.82 + g * 0.05, (k - 0.5) * z.z * 0.49), Vector3(0.02, 0.018, z.z * 0.26), t.basis)

# A point on a building's parapet, on the side facing `to`
func _edge(h: Dictionary, to: Vector3, r: RandomNumberGenerator) -> Vector3:
	var q: Vector3 = (h.t as Transform3D).affine_inverse() * to
	var e := r.randf_range(-0.4, 0.4)
	if absf(q.x) / h.w > absf(q.z) / h.d: return h.t * Vector3(signf(q.x) * h.w / 2, h.floors * Buildings.H + 0.95, e * h.d)
	return h.t * Vector3(e * h.w, h.floors * Buildings.H + 0.95, signf(q.z) * h.d / 2)

# Sagging cables between rooftops
func _cables(r: RandomNumberGenerator) -> void:
	var rubber := Kit.shell(Color(0.02, 0.02, 0.022), 0.7, 0.0)
	var pole := Kit.tube(1.0, 1.0, 1.0, 5)
	for i in arena.houses.size():
		for j in range(i + 1, arena.houses.size()):
			var a: Dictionary = arena.houses[i]
			var b: Dictionary = arena.houses[j]
			if (a.t.origin as Vector3).distance_to(b.t.origin) > 21.0: continue
			for c in r.randi_range(1, 3):
				var p := _edge(a, b.t.origin, r)
				var q := _edge(b, a.t.origin, r)
				var was := p
				var sag := r.randf_range(0.5, 1.4)
				for k in range(1, 11):
					var f := k / 10.0
					var now := p.lerp(q, f) - Vector3(0, sin(f * PI) * sag, 0)
					var dir := (now - was)
					var up := dir.normalized()
					var x := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
					put(rubber, Transform3D(Basis(x * 0.022, up * dir.length(), x.cross(up) * 0.022), (now + was) / 2), pole)
					was = now

# Settlements beyond the harbour, and the things scattered along the roads
func _landmarks(q: int) -> void:
	var steel := mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0)
	var dark := mat("metal_plate_02", Color(0.16, 0.17, 0.19), 2.0)
	var rust := mat("rusty_metal_02", Color(0.55, 0.42, 0.34), 1.5)
	var pale := mat("metal_plate_02", Color(0.78, 0.76, 0.68), 3.4)
	var strip := Kit.glow(Color(1.0, 0.68, 0.38), 3.0)
	var red := Kit.glow(Color(1.0, 0.12, 0.05), 6.0)
	var drum := Kit.tube(1.0, 1.0, 1.0, 40)
	var thin := Kit.tube(1.0, 1.0, 1.0, 12)
	var round_ := func(m: Material, t: Transform3D, r: float, h: float, mesh: Mesh) -> void: put(m, t * Transform3D(Basis.from_scale(Vector3(r, h, r)), Vector3.ZERO), mesh)
	for k in arena.tanks.size():
		var at: Vector3 = arena.tanks[k][0]
		var r: float = arena.tanks[k][1]
		var h: float = arena.tanks[k][2]
		var t := Transform3D(Basis(Vector3.UP, k * 1.3), at)
		round_.call(pale, t.translated(Vector3(0, h / 2 - 0.3, 0)), r, h + 0.6, drum)
		for y in [0.25, h * 0.36, h * 0.70, h - 0.1]: round_.call(steel, t.translated(Vector3(0, y, 0)), r + 0.07, 0.16, drum)
		put(pale, t * Transform3D(Basis.from_scale(Vector3(1, 1, 1)), Vector3(0, h + 0.35, 0)), Kit.tube(0.6, r, 0.7, 40))
		for i in int(h / 0.4): slab(steel, t * Vector3(0, 0.4 + i * 0.4, r + 0.16), Vector3(0.5, 0.04, 0.05), t.basis)
		for x in [-0.27, 0.27]: slab(steel, t * Vector3(x, h / 2, r + 0.16), Vector3(0.05, h, 0.05), t.basis)
		for i in 20: slab(steel, t * (Basis(Vector3.UP, i * TAU / 20) * Vector3(0, h + 0.55, r - 0.15)), Vector3(0.05, 1.0, 0.05), t.basis)
		for y in [0.55, 1.0]:
			for i in 20: slab(steel, t * (Basis(Vector3.UP, (i + 0.5) * TAU / 20) * Vector3(0, h + y, r - 0.17)), Vector3(r * TAU / 20, 0.05, 0.05), t.basis * Basis(Vector3.UP, (i + 0.5) * TAU / 20))
		_sign(Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z)), at + Vector3(-at.x, 0, -at.z).normalized() * (r + 0.05) + Vector3(0, h * 0.54, 0)), "T-%d" % (k + 1), Color(0.10, 0.09, 0.08), 0.022)
	for t in arena.sheds:
		var b: Transform3D = t[0]
		var w: float = t[1]
		var d: float = t[2]
		var h: float = t[3]
		for i in 6: # portal frames and roof trusses
			var z: float = -d / 2 + 0.5 + i * (d - 1.0) / 5
			for s in [-1, 1]:
				slab(rust, b * Vector3(s * (w / 2 - 0.3), h / 2, z), Vector3(0.3, h, 0.34), b.basis)
				slab(rust, b * Vector3(s * (w / 2 - 1.3), h - 1.0, z), Vector3(0.18, 2.8, 0.2), b.basis * Basis(Vector3.BACK, -s * 0.9))
			slab(rust, b * Vector3(0, h - 0.25, z), Vector3(w - 0.6, 0.34, 0.26), b.basis)
			slab(rust, b * Vector3(0, h - 1.1, z), Vector3(w - 3.0, 0.16, 0.18), b.basis)
			for k in 7: slab(rust, b * Vector3(-w / 2 + 2.4 + k * 2.03, h - 0.7, z), Vector3(0.09, 1.1, 0.1), b.basis * Basis(Vector3.BACK, 0.75 if k % 2 else -0.75))
			if i % 2 == 0:
				slab(strip, b * Vector3(0, h - 1.25, z), Vector3(2.4, 0.08, 0.22), b.basis)
				_lamp(b * Vector3(0, h - 2.2, z), Color(1.0, 0.76, 0.48), 3.2, 13.0)
		for s in [-1, 1]:
			for x in [-4.1, 4.1]: slab(steel, b * Vector3(x, 2.6, s * (d / 2 + 0.05)), Vector3(0.24, 5.3, 0.45), b.basis)
			for k in 12: slab(steel, b * Vector3(-w / 2 + 0.7 + k * (w - 1.4) / 11, 6.6, s * (d / 2 + 0.17)), Vector3(0.10, 2.7, 0.06), b.basis)
			_sign(b * Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3(0, 6.6, s * (d / 2 + 0.24))), "REPAIR SHED", Color(0.55, 0.50, 0.40), 0.020)
		for k in 9: slab(steel, b * Vector3(-w / 2 + 2.6, 3.9, -d / 2 + 5 + k * 2.3), Vector3(0.09, 1.0, 0.09), b.basis)
	for m: Vector3 in arena.masts:
		for x in [-0.55, 0.55]:
			for z in [-0.55, 0.55]: slab(rust, m + Vector3(x, 13, z), Vector3(0.13, 27, 0.13))
		for k in 26:
			for s in [-1, 1]:
				slab(rust, m + Vector3(0, k + 0.5, s * 0.55), Vector3(1.5, 0.06, 0.06), Basis(Vector3.BACK, 0.73 * (1 if k % 2 else -1)))
				slab(rust, m + Vector3(s * 0.55, k + 0.5, 0), Vector3(0.06, 0.06, 1.5), Basis(Vector3.RIGHT, 0.73 * (1 if k % 2 else -1)))
		for k in 3: # dishes
			var f := Basis(Vector3.UP, k * 2.1) * Basis(Vector3.RIGHT, PI / 2 - 0.2)
			put(pale, Transform3D(f, m + Vector3(0, 17 + k * 3.2, 0) + Basis(Vector3.UP, k * 2.1) * Vector3(0, 0, 1.3)), Kit.tube(1.5 - k * 0.25, 0.5, 0.55, 28))
			put(steel, Transform3D(f * Basis.from_scale(Vector3(0.05, 1.3, 0.05)), m + Vector3(0, 17 + k * 3.2, 0) + Basis(Vector3.UP, k * 2.1) * Vector3(0, 0.1, 2.0)), thin)
		for y in [13.0, 26.6]: slab(red, m + Vector3(0, y, 0.6), Vector3(0.22, 0.22, 0.22))
		_lamp(m + Vector3(0, 26.6, 1.0), Color(1.0, 0.1, 0.05), 4.0, 12.0)
	var barrel := _model("Barrel_01")
	for t: Transform3D in arena.barrels: put(barrel[1], t, barrel[0])
	var block := _model("concrete_road_barrier")
	for t: Transform3D in arena.barriers: put(block[1], t, block[0])
	for i in arena.haulers.size(): _hauler(arena.haulers[i], i, steel, dark, rust)

# A six-wheeled cargo hauler: cab over the front axle, flat bed with a load
func _hauler(t: Transform3D, i: int, steel: Material, dark: Material, rust: Material) -> void:
	var body := mat("rusty_painted_metal", [Color(0.62, 0.56, 0.42), Color(0.32, 0.40, 0.40), Color(0.60, 0.30, 0.16)][i % 3], 2.6)
	var wheel := Kit.tube(0.52, 0.52, 0.42, 22)
	var hub := Kit.tube(0.26, 0.30, 0.46, 12)
	var rubber := Kit.shell(Color(0.018, 0.018, 0.02), 0.85, 0.0)
	var b := t.basis
	slab(body, t * Vector3(0, 1.05, -2.6), Vector3(2.3, 0.95, 1.9), b)
	slab(body, t * Vector3(0, 2.05, -2.35), Vector3(2.2, 1.15, 1.4), b)
	slab(body, t * Vector3(0, 1.78, -3.1), Vector3(2.1, 0.7, 0.5), b * Basis(Vector3.RIGHT, -0.55))
	slab(Kit.shell(Color(0.01, 0.014, 0.016), 0.08, 0.4), t * Vector3(0, 2.1, -3.02), Vector3(1.86, 0.72, 0.08), b * Basis(Vector3.RIGHT, -0.18))
	for x in [-1, 1]:
		slab(Kit.shell(Color(0.01, 0.014, 0.016), 0.08, 0.4), t * Vector3(x * 1.11, 2.14, -2.4), Vector3(0.04, 0.62, 0.95), b)
		slab(steel, t * Vector3(x * 0.85, 1.05, -3.6), Vector3(0.34, 0.22, 0.08), b)
		slab(Kit.glow(Color(1.0, 0.85, 0.60), 2.0) if i % 2 else dark, t * Vector3(x * 0.85, 1.05, -3.65), Vector3(0.26, 0.14, 0.04), b)
		slab(steel, t * Vector3(x * 1.32, 2.2, -3.0), Vector3(0.10, 0.42, 0.22), b)
		slab(dark, t * Vector3(x * 0.45, 0.72, 0.8), Vector3(0.18, 0.28, 6.2), b)
		slab(rust, t * Vector3(x * 1.0, 0.72, 0.05), Vector3(0.45, 0.5, 1.0), b)
		for z in [-2.55, 1.6, 2.85]:
			put(rubber, t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x * 0.98, 0.52, z)), wheel)
			put(steel, t * Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(x * 0.98, 0.52, z)), hub)
	slab(dark, t * Vector3(0, 0.62, -3.62), Vector3(2.35, 0.34, 0.22), b)
	slab(rust, t * Vector3(0, 1.16, 1.0), Vector3(2.35, 0.16, 5.0), b)
	for z in 6: slab(steel, t * Vector3(0, 1.3, -1.3 + z * 0.92), Vector3(2.4, 0.12, 0.09), b)
	slab(steel, t * Vector3(0, 1.8, -1.42), Vector3(2.3, 1.3, 0.08), b)
	pod(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.76, 1.9)), Vector3(2.0, 1.0, 2.6), i + 1)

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
