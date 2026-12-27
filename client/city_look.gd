class_name CityLook
extends RefCounted
# How Meridian looks: facades, landmark tops, trees, traffic, screens and the skyline across the water. Collision is in shared/city.gd.
const TAXI := Color(0.95, 0.62, 0.03)
static var made := {}

static func sun() -> Vector3: return Vector3(0.52, 0.80, 0.42).normalized()

static func facade(style: int, round_ := false) -> ShaderMaterial:
	var k := "f%d%s" % [style, round_]
	if made.has(k): return made[k]
	# texture, wall, between windows, glass, mirror, tile, bay, floor, window share, bars, depth, shop
	var p: Array = [
		["sandstone_blocks_08", Color(0.98, 1.06, 1.19), Color(0.40, 0.38, 0.35), Color(0.30, 0.36, 0.40), 0.30, 3.6, 2.3, 3.4, Vector2(0.52, 0.62), 1.0, 0.34, 4.8, 0.55, Color(0.62, 0.59, 0.52)],
		["brick_wall_09", Color(1.10, 0.86, 0.74), Color(0.42, 0.29, 0.22), Color(0.30, 0.36, 0.40), 0.26, 2.6, 2.7, 3.3, Vector2(0.46, 0.58), 1.0, 0.26, 4.6, 0.75, Color(0.60, 0.56, 0.48)],
		["white_plaster_02", Color(0.50, 0.53, 0.56), Color(0.10, 0.13, 0.15), Color(0.50, 0.62, 0.70), 0.72, 4.0, 1.7, 3.8, Vector2(0.93, 0.82), 0.0, 0.10, 5.2, 0.35, Color(0.4, 0.4, 0.4)],
		["metal_plate_02", Color(0.42, 0.30, 0.19), Color(0.10, 0.075, 0.055), Color(0.42, 0.40, 0.36), 0.58, 4.0, 1.5, 3.7, Vector2(0.80, 0.74), 0.0, 0.26, 5.2, 0.4, Color(0.3, 0.25, 0.2)],
		["white_plaster_02", Color(1.35, 1.32, 1.24), Color(1.15, 1.12, 1.05), Color(0.32, 0.40, 0.46), 0.46, 4.0, 3.2, 3.6, Vector2(0.70, 0.72), 0.0, 0.42, 5.0, 0.4, Color(0.6, 0.6, 0.58)],
		["white_plaster_02", Color(0.52, 0.60, 0.56), Color(0.055, 0.14, 0.12), Color(0.36, 0.54, 0.50), 0.66, 4.0, 1.4, 3.6, Vector2(0.90, 0.64), 0.0, 0.10, 5.0, 0.3, Color(0.4, 0.45, 0.42)],
		["brick_wall_001", Color(1.25, 1.02, 0.92), Color(0.30, 0.18, 0.13), Color(0.28, 0.32, 0.36), 0.24, 2.4, 2.5, 3.3, Vector2(0.44, 0.62), 1.0, 0.28, 4.5, 0.85, Color(0.50, 0.42, 0.34)],
		["metal_plate_02", Color(1.0, 1.02, 1.04), Color(0.24, 0.27, 0.30), Color(0.44, 0.54, 0.62), 0.66, 4.0, 2.0, 3.7, Vector2(0.95, 0.58), 0.0, 0.14, 5.2, 0.35, Color(0.5, 0.5, 0.5)]][style]
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/facade.gdshader")
	var d := "res://assets/textures/%s/" % p[0]
	for q in [["wall_a", Scenery.tex(d + "diffuse.jpg")], ["wall_n", Scenery.tex(d + "nor_gl.jpg")], ["noise_tex", Scenery.noise()], ["wall", p[1]], ["band", p[2]], ["glass", p[3]], ["mirror", p[4]], ["tile", p[5]], ["bay", p[6]], ["floor_h", p[7]], ["open", p[8]], ["sash", p[9]], ["deep", p[10]], ["shop", p[11]], ["vary", p[12]], ["trim", p[13]], ["rooms", Scenery.tex("res://assets/city/rooms.png")], ["signs", Scenery.tex("res://assets/city/signs.png")]]: m.set_shader_parameter(q[0], q[1])
	made[k] = m
	return m

static func light(s: Scenery, q: int) -> void:
	var l := DirectionalLight3D.new()
	s.add_child(l)
	l.look_at_from_position(Vector3.ZERO, -sun())
	l.light_color = Color(1.0, 0.94, 0.84)
	l.light_energy = 3.5
	l.light_cull_mask = 0xFFFFF & ~2 # not down in the subway
	l.shadow_enabled = true
	l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if q > 0 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	l.directional_shadow_max_distance = [90.0, 140.0, 200.0][q]
	l.directional_shadow_blend_splits = q == 2
	var mat := ShaderMaterial.new()
	mat.shader = load("res://world/shaders/city_sky.gdshader")
	mat.set_shader_parameter("sun_dir", sun())
	var sky := Sky.new()
	sky.sky_material = mat
	var e := s.env
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.86, 0.90, 0.96)
	e.ambient_light_sky_contribution = 0.45
	e.ambient_light_energy = 0.62
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.glow_enabled = q > 0
	e.glow_intensity = 0.25
	e.glow_hdr_threshold = 1.6
	e.fog_enabled = true
	e.fog_density = 0.00055
	e.fog_light_color = Color(0.58, 0.68, 0.78)
	e.fog_sky_affect = 0.0
	e.adjustment_enabled = true
	e.adjustment_saturation = 1.12
	e.adjustment_contrast = 1.08
	e.ssao_enabled = q > 0
	e.ssao_radius = 1.6
	e.ssao_intensity = 2.2
	e.ssr_enabled = q == 2
	var we := WorldEnvironment.new()
	we.environment = e
	s.add_child(we)

static func ground() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/city_ground.gdshader")
	for q in [["road", "worn_asphalt"], ["pave", "granite_tile"], ["grass", "leafy_grass"]]:
		m.set_shader_parameter(q[0] + "_a", Scenery.tex("res://assets/textures/%s/diffuse.jpg" % q[1]))
		m.set_shader_parameter(q[0] + "_n", Scenery.tex("res://assets/textures/%s/nor_gl.jpg" % q[1]))
	m.set_shader_parameter("noise_tex", Scenery.noise())
	m.set_shader_parameter("avenues", PackedFloat32Array(City.AVENUES))
	m.set_shader_parameter("streets", PackedFloat32Array(City.STREETS))
	m.set_shader_parameter("wide", PackedFloat32Array(City.WIDE))
	m.set_shader_parameter("bway", PackedVector2Array(City.BROADWAY))
	m.set_shader_parameter("park", Vector4(City.PARK.position.x, City.PARK.position.y, City.PARK.end.x, City.PARK.end.y))
	m.set_shader_parameter("lake", City.LAKE)
	m.set_shader_parameter("rink", City.RINK)
	return m

static func map_image(a: Arena) -> ImageTexture:
	var n := 480
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	for j in n:
		for i in n:
			var x := (i + 0.5) / n * Rules.HALF * 2 - Rules.HALF
			var z := (j + 0.5) / n * Rules.HALF * 2 - Rules.HALF
			var c := Color(0.62, 0.62, 0.60)
			if City.edge(x, z) > 200: c = Color(0.10, 0.24, 0.34)
			elif City.PARK.has_point(Vector2(x, z)): c = Color(0.12, 0.26, 0.36) if a.height(x, z) < 0.0 else Color(0.27, 0.42, 0.22)
			elif x > -2 and x < 23 and z > 82 and z < 104: c = Color(0.27, 0.42, 0.22)
			img.set_pixel(i, j, c)
	var fill := func(p: Vector3, w: float, d: float, c: Color) -> void: img.fill_rect(Rect2i(Vector2i(int(p.x - w / 2 + Rules.HALF), int(p.z - d / 2 + Rules.HALF)), Vector2i(ceili(w), ceili(d))), c)
	for t in a.towers: if t[0].y < 5: fill.call(t[0], t[1].x, t[1].z, Color(0.24, 0.26, 0.30).lerp(Color(0.10, 0.12, 0.18), clampf(t[1].y / 60.0, 0, 1)))
	for h in a.houses: fill.call(h.t.origin, h.w, h.d, Color(0.72, 0.42, 0.24)) # the ones you can go into
	for h in a.halls: fill.call(h[0].origin, h[1], h[2], Color(0.78, 0.56, 0.26))
	fill.call(Vector3(City.HIGHLINE, 0, 57), 5, 226, Color(0.36, 0.52, 0.28))
	if a.rail: # the elevated line, and a blue square at every station entrance
		fill.call(Vector3(Rail.LINES[1].x, 0, 32), 4, 270, Color(0.20, 0.24, 0.25))
		for e in a.rail.exits: fill.call(e.top, 5, 5, Color(0.05, 0.42, 0.85) if e.line == 0 else Color(0.80, 0.22, 0.12))
	return ImageTexture.create_from_image(img)

# Copies of a finished model, in map squares so that out-of-view ones are skipped
static func many(s: Scenery, mesh: Mesh, spots: Array, far := 0.0, shadow := true, cell := 64.0) -> void:
	var cells := {}
	for t: Transform3D in spots: cells.get_or_add(Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell)), []).append(t)
	for k in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[k].size()
		var mid := Vector3((k.x + 0.5) * cell, 0, (k.y + 0.5) * cell)
		for i in cells[k].size(): mm.set_instance_transform(i, (cells[k][i] as Transform3D).translated(-mid))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = mid
		if far > 0: n.visibility_range_end = far
		if not shadow: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.add_child(n)

static func build(s: Scenery, q: int) -> void:
	var a := s.arena
	var stone := s.mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0)
	var iron := Kit.shell(Color(0.035, 0.038, 0.04), 0.5, 0.5)
	_towers(s, stone)
	_dressing(s, stone, iron)
	_crowns(s, stone, iron)
	_halls(s, stone)
	_escapes(s, iron)
	_greens(s, q)
	_street(s, stone, iron)
	_screens(s, iron)
	PlacesLook.build(s, q)
	_highline(s, iron)
	_skyline(s, iron)

static func _towers(s: Scenery, stone: Material) -> void:
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var tar := Kit.shell(Color(0.20, 0.20, 0.21), 0.9, 0.0)
	var box := Kit.shell(Color(0.45, 0.46, 0.47), 0.6, 0.3)
	var wood := Kit.shell(Color(0.24, 0.15, 0.09), 0.85, 0.0)
	var pot := Kit.tube(1.0, 1.0, 1.0, 20)
	var hat := Kit.tube(0.05, 1.12, 1.0, 20)
	var hedge := _hedge()
	for t in a.towers:
		var at: Vector3 = t[0]
		var z: Vector3 = t[1]
		var style: int = t[2]
		s.slab(facade(style), at + Vector3(0, z.y / 2, 0), z)
		var top := at + Vector3(0, z.y, 0)
		var trim: Material = {City.STONE: stone, City.BRICK: stone, City.BROWN: facade_trim(), City.GRID: stone}.get(style, box)
		var out := 0.55 if style in [City.STONE, City.BRICK, City.BROWN] else 0.12
		for x in [-1, 1]: # cornice and parapet
			s.slab(trim, top + Vector3(x * (z.x / 2 + out / 2 - 0.2), 0.25, 0), Vector3(out + 0.2, 0.9, z.z + out * 1.2))
			s.slab(trim, top + Vector3(0, 0.25, x * (z.z / 2 + out / 2 - 0.2)), Vector3(z.x + out * 1.2, 0.9, out + 0.2))
		if out > 0.3 and at.y < 5: # a string course above the shops
			for x in [-1, 1]:
				s.slab(trim, at + Vector3(x * (z.x / 2 + 0.08), 4.75, 0), Vector3(0.36, 0.34, z.z + 0.4))
				s.slab(trim, at + Vector3(0, 4.75, x * (z.z / 2 + 0.08)), Vector3(z.x + 0.4, 0.34, 0.36))
		if not t[3]:
			if z.x > 12 and z.y > 8 and r.randf() < 0.7: # planted terraces where a building steps back
				for x in [-1, 1]: for k in int(z.x / 2.2): if r.randf() < 0.8: hedge[1].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.0, r.randf_range(0.8, 1.6), 1.0)), top + Vector3(-z.x / 2 + 1.2 + k * 2.2, 0.5, x * (z.z / 2 - 0.75))))
			continue
		if z.x < 7 or z.z < 7: continue
		var p := Vector3(r.randf_range(-0.2, 0.2) * z.x, 0, r.randf_range(-0.2, 0.2) * z.z)
		s.slab(trim if out > 0.3 else box, top + p + Vector3(0, 1.4, 0), Vector3(z.x * 0.32, 2.8, z.z * 0.34))
		if out > 0.3 and at.y + z.y < 62: # the wooden water tank every old roof has
			var w := top + Vector3(-signf(p.x + 0.01) * z.x * 0.26, 0, -signf(p.z + 0.01) * z.z * 0.26)
			for x in [-0.8, 0.8]: for y in [-0.8, 0.8]: s.slab(tar, w + Vector3(x, 1.3, y), Vector3(0.14, 2.6, 0.14))
			s.put(wood, Transform3D(Basis.from_scale(Vector3(1.35, 2.5, 1.35)), w + Vector3(0, 3.8, 0)), pot)
			for y in [2.9, 3.6, 4.4]: s.put(tar, Transform3D(Basis.from_scale(Vector3(1.38, 0.05, 1.38)), w + Vector3(0, y, 0)), pot)
			s.put(tar, Transform3D(Basis.from_scale(Vector3(1.35, 0.9, 1.35)), w + Vector3(0, 5.5, 0)), hat)
		elif out < 0.3: # gardens and solar on the new ones
			for k in 7: hedge[1].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.9, 1.7)), top + Vector3(r.randf_range(-0.4, 0.4) * z.x, 0.4, (0.36 if k % 2 else -0.36) * z.z)))
			for k in 3: s.slab(Kit.shell(Color(0.02, 0.04, 0.10), 0.15, 0.6), top + Vector3(z.x * 0.3, 1.2, (k - 1) * 2.0), Vector3(z.x * 0.24, 0.06, 1.5), Basis(Vector3.RIGHT, 0.45))
	for t in a.rounds_: if t[1] > 10: # the arena drum
		s.put(facade(City.STONE), Transform3D(Basis.from_scale(Vector3(t[1], t[2], t[1])), t[0] + Vector3(0, t[2] / 2, 0)), Kit.tube(1.0, 1.0, 1.0, 64))
	many(s, hedge[0], hedge[1], 260.0, false)

# What sticks out of the walls near the street: awnings, hanging signs, brackets under the cornices, air conditioners,
# and stone round the windows of the buildings you can enter. None of it is solid.
static func _dressing(s: Scenery, stone: Material, iron: Material) -> void:
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 8
	var cloth: Array = []
	for c in [Color(0.04, 0.16, 0.10), Color(0.33, 0.045, 0.035), Color(0.045, 0.085, 0.19), Color(0.60, 0.55, 0.44), Color(0.03, 0.032, 0.035), Color(0.42, 0.20, 0.04)]: cloth.append(Kit.shell(c, 0.95, 0.0))
	var pale := Kit.shell(Color(0.66, 0.63, 0.55), 0.9, 0.0)
	var unit := Kit.shell(Color(0.52, 0.52, 0.49), 0.6, 0.2)
	var dark := Kit.shell(Color(0.03, 0.03, 0.032), 0.8, 0.0)
	for t in a.towers:
		var at: Vector3 = t[0]
		var z: Vector3 = t[1]
		var style: int = t[2]
		var old: bool = style in [City.STONE, City.BRICK, City.BROWN]
		var set_: Vector4 = {City.STONE: Vector4(2.3, 3.4, 4.8, 0.62), City.BRICK: Vector4(2.7, 3.3, 4.6, 0.58), City.BROWN: Vector4(2.5, 3.3, 4.5, 0.62)}.get(style, Vector4.ZERO) # bay, floor, street floor, window share: as in facade()
		for side in 4:
			var turn := Basis(Vector3.UP, side * PI / 2)
			var wide: float = z.x if side % 2 == 0 else z.z
			var out: float = (z.z if side % 2 == 0 else z.x) / 2
			var face := Transform3D(turn, at) * Transform3D(Basis.IDENTITY, Vector3(0, 0, out)) # Z out of the wall
			if old and z.y > 6.0 and at.y < 60.0: # brackets
				var n := int(wide / 1.15)
				for k in n: s.slab(stone, face * Vector3(-wide / 2 + (k + 0.5) * wide / n, z.y - 0.42, 0.16), Vector3(0.12, 0.46, 0.34), turn)
			if at.y > 5.0: continue
			var clear: Vector3 = face * Vector3(0, 0, 2.6)
			if not a.open(clear.x, clear.z): continue
			var shops := maxi(1, roundi(wide / 4.2))
			for k in shops:
				var x := -wide / 2 + (k + 0.5) * wide / shops
				var w := wide / shops * 0.86
				var die := r.randf()
				var top: float = (set_.z if old else 5.1) - 0.78
				if die < (0.42 if old else 0.12): # awning: cloth on a frame, with a hanging edge
					var c: Material = cloth[r.randi() % cloth.size()]
					var slope := turn * Basis(Vector3.RIGHT, 0.42)
					if r.randf() < 0.4: # striped
						for q in 8: s.slab(c if q % 2 else pale, face * Vector3(x - w / 2 + (q + 0.5) * w / 8, top - 0.27, 0.62), Vector3(w / 8, 0.035, 1.36), slope)
						for q in 8: s.slab(c if q % 2 else pale, face * Vector3(x - w / 2 + (q + 0.5) * w / 8, top - 0.68, 1.24), Vector3(w / 8, 0.26, 0.02), turn)
					else:
						s.slab(c, face * Vector3(x, top - 0.27, 0.62), Vector3(w, 0.035, 1.36), slope)
						s.slab(c, face * Vector3(x, top - 0.68, 1.24), Vector3(w, 0.26, 0.02), turn)
					for q in [-0.5, 0.5]: s.slab(iron, face * Vector3(x + q * (w - 0.06), top - 0.56, 0.62), Vector3(0.03, 0.03, 1.24), turn)
				elif die < 0.62: # a sign hung out over the pavement
					var c: Material = cloth[r.randi() % cloth.size()]
					s.slab(iron, face * Vector3(x + w / 2 + 0.05, top + 0.42, 0.45), Vector3(0.05, 0.05, 0.9), turn)
					s.slab(c, face * Vector3(x + w / 2 + 0.05, top - 0.02, 0.50), Vector3(0.07, 0.72, 0.62), turn)
					s.slab(pale, face * Vector3(x + w / 2 + 0.05, top - 0.02, 0.50), Vector3(0.085, 0.46, 0.38), turn)
				if old: # a lamp between shops
					s.slab(iron, face * Vector3(x - w / 2 - 0.18, 2.72, 0.14), Vector3(0.10, 0.34, 0.22), turn)
					s.slab(Kit.glow(Color(1.0, 0.82, 0.55), 1.5), face * Vector3(x - w / 2 - 0.18, 2.70, 0.20), Vector3(0.11, 0.20, 0.13), turn)
			if not old: continue
			var n := maxi(1, roundi(wide / set_.x))
			for f in int((minf(z.y, 24.0) - set_.z) / set_.y): # air conditioners in some windows
				for k in n:
					if r.randf() > 0.09: continue
					var p := face * Vector3(-wide / 2 + (k + 0.5) * wide / n, set_.z + (f + 0.5 - set_.w / 2) * set_.y + 0.22, 0.12)
					s.slab(unit, p, Vector3(0.66, 0.42, 0.52), turn)
					s.slab(dark, p + turn * Vector3(0, 0, 0.262), Vector3(0.56, 0.32, 0.01), turn)

static func facade_trim() -> Material: return Kit.shell(Color(0.33, 0.17, 0.11), 0.8, 0.0)

static func _hedge() -> Array:
	if not made.has("hedge"): made["hedge"] = _leaf_ball(70, Vector3(0.95, 0.55, 0.6), 0.42, _leaf_mat(Color(0.10, 0.24, 0.06), Color(0.24, 0.36, 0.10)), 4, 0.35)
	return [made["hedge"], []]

static func _leaf_mat(a: Color, b: Color) -> ShaderMaterial:
	if not made.has("leaf"): # one spray of leaves, drawn once
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 0))
		var r := RandomNumberGenerator.new()
		r.seed = 2
		for k in 34:
			var c := Vector2(r.randf_range(18, n - 18), r.randf_range(18, n - 18))
			if c.distance_to(Vector2(n, n) / 2) > 50: continue
			var ang := r.randf() * TAU
			var long := r.randf_range(12, 18)
			var tone := r.randf_range(0.35, 1.0)
			for y in range(-18, 19):
				for x in range(-18, 19):
					var p := Vector2(x, y).rotated(ang)
					var w := long * 0.42 * (1.0 - pow(absf(p.x) / long, 1.6))
					if absf(p.x) < long and absf(p.y) < w:
						var at := Vector2i(c) + Vector2i(x, y)
						if at.x >= 0 and at.y >= 0 and at.x < n and at.y < n: img.set_pixelv(at, Color(tone * (0.72 if absf(p.y) < 0.8 else 1.0), 0.5, 0.5, 1))
		img.generate_mipmaps()
		made["leaf"] = ImageTexture.create_from_image(img)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/leaves.gdshader")
	m.set_shader_parameter("leaf", made["leaf"])
	m.set_shader_parameter("tone", a)
	m.set_shader_parameter("tone2", b)
	return m

# Leaf cards spread over a few overlapping balls
static func _leaf_ball(cards: int, size: Vector3, card: float, m: Material, balls: int, sd: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	_cards(st, cards, size, card, balls, sd, Vector3.ZERO)
	var mesh := st.commit()
	mesh.surface_set_material(0, m)
	return mesh

static func _cards(st: SurfaceTool, cards: int, size: Vector3, card: float, balls: int, sd: float, at: Vector3) -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = int(sd * 1000)
	var mids: Array = []
	for b in balls: mids.append([Vector3(r.randf_range(-0.5, 0.5), r.randf_range(-0.35, 0.45), r.randf_range(-0.5, 0.5)) * size, r.randf_range(0.5, 0.72)])
	for i in cards:
		var b: Array = mids[i % balls]
		var d := Vector3(r.randfn(), r.randfn() * 0.9 + 0.25, r.randfn()).normalized()
		var p: Vector3 = b[0] + d * size * b[1] * r.randf_range(0.72, 1.0)
		var up := (p / size).normalized()
		var x := d.cross(Vector3(r.randfn(), r.randfn(), r.randfn())).normalized()
		var y := d.cross(x).normalized().rotated(x, r.randf_range(-0.7, 0.7))
		var half := card * r.randf_range(0.75, 1.25)
		var deep := clampf(0.35 + 0.65 * (p.y / size.y * 0.5 + 0.5) * (p / size).length(), 0, 1)
		var c := Color(clampf(p.length(), 0, 1), r.randf(), deep)
		for v in [[-1, -1], [1, -1], [1, 1], [-1, -1], [1, 1], [-1, 1]]:
			st.set_color(c)
			st.set_normal((up * 0.8 + d * 0.4).normalized())
			st.set_uv(Vector2(v[0] * 0.5 + 0.5, v[1] * 0.5 + 0.5))
			st.add_vertex(at + p + (x * v[0] + y * v[1]) * half)

static func _tree(kind: int, detail: int) -> ArrayMesh: # one metre tall in spirit: scaled by height / 8
	var k := "tree%d%d" % [kind, detail]
	if made.has(k): return made[k]
	var bark := Kit.shell(Color(0.28, 0.22, 0.17), 0.95, 0.0)
	var kit := Kit.new()
	kit.add(Kit.tube(0.09, 0.15, 3.6, 8), bark, Vector3(0, 1.75, 0))
	for i in 5: kit.add(Kit.tube(0.03, 0.085, 2.4, 5), bark, Vector3(0, 4.0, 0) + Vector3(cos(i * 1.26), 0.15, sin(i * 1.26)) * 0.62, Vector3(sin(i * 1.26) * 36, 0, -cos(i * 1.26) * 36))
	var mesh := kit.build()
	var tones: Array = [[Color(0.10, 0.23, 0.05), Color(0.27, 0.38, 0.09)], [Color(0.72, 0.30, 0.36), Color(0.88, 0.56, 0.58)], [Color(0.20, 0.32, 0.09), Color(0.48, 0.50, 0.16)]][kind]
	var st := SurfaceTool.new()
	_cards(st, [150, 260, 420][detail], Vector3(2.5, 2.15, 2.5), [0.62, 0.50, 0.42][detail], 8, 0.7 + kind, Vector3(0, 5.6, 0))
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, _leaf_mat(tones[0], tones[1]))
	made[k] = mesh
	return mesh

static func _greens(s: Scenery, q: int) -> void:
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 6
	for kind in 3:
		var spots: Array = []
		for g in a.greens:
			if g[2] != kind: continue
			var k: float = g[1] / 8.0
			spots.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(k * r.randf_range(0.9, 1.15), k, k * r.randf_range(0.9, 1.15))), g[0]))
			if absf(g[0].y - City.Y) < 0.02: # a square of earth in the pavement
				s.slab(Kit.shell(Color(0.10, 0.075, 0.05), 1.0, 0.0), g[0] + Vector3(0, 0.0, 0), Vector3(1.2, 0.05, 1.2))
				s.slab(Kit.shell(Color(0.05, 0.05, 0.05), 0.6, 0.4), g[0] + Vector3(0, 0.02, 0), Vector3(1.32, 0.03, 1.32))
		many(s, _tree(kind, q), spots, 0.0, true, 48.0)
	# grass standing up out of the lawns
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 9:
		var ang := r.randf() * TAU
		var at := Vector3(r.randf_range(-0.22, 0.22), 0, r.randf_range(-0.22, 0.22))
		var side := Vector3(cos(ang), 0, sin(ang)) * 0.010
		var tip := at + Vector3(r.randf_range(-0.09, 0.09), r.randf_range(0.07, 0.16), r.randf_range(-0.09, 0.09))
		for v in [[at - side, 0.45], [at + side, 0.45], [tip, 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(v[1], v[1], v[1]))
			st.add_vertex(v[0])
	var tuft := st.commit()
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.30, 0.43, 0.13)
	gm.vertex_color_use_as_albedo = true
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	gm.roughness = 0.9
	tuft.surface_set_material(0, gm)
	var tufts: Array = []
	for i in [9000, 20000, 44000][q]:
		var x := r.randf_range(-70, 42)
		var z := r.randf_range(-198, -94)
		if i % 9 == 0:
			x = r.randf_range(-1.5, 22.5)
			z = r.randf_range(83, 103)
		elif City.path(x, z) < 1.7: continue
		var y := a.height(x, z)
		if y > 1.4: tufts.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.3)), Vector3(x, y - 0.02, z)))
	many(s, tuft, tufts, [28.0, 42.0, 60.0][q], false, 16.0)

static func _escapes(s: Scenery, iron: Material) -> void:
	for h in s.arena.houses:
		if not h.has("escape"): continue
		var t: Transform3D = h.t
		var z: float = h.d / 2
		for f in range(1, h.floors):
			var y: float = f * Buildings.H
			for k in 9: s.slab(iron, t * Vector3(h.escape, y - 0.02, z + 0.12 + k * 0.13), Vector3(3.6, 0.10, 0.07), t.basis)
			for k in [0.5, 1.0]:
				s.slab(iron, t * Vector3(h.escape, y + k, z + 1.18), Vector3(3.6, 0.045, 0.045), t.basis)
				for x in [-1.78, 1.78]: s.slab(iron, t * Vector3(h.escape + x, y + k, z + 0.6), Vector3(0.045, 0.045, 1.16), t.basis)
			for k in 10: s.slab(iron, t * Vector3(h.escape - 1.78 + k * 3.56 / 9, y + 0.5, z + 1.18), Vector3(0.03, 1.0, 0.03), t.basis)
			for x in [-1.6, 1.6]: s.slab(iron, t * Vector3(h.escape + x, y - 0.42, z + 0.55), Vector3(0.06, 0.06, 1.35), t.basis * Basis(Vector3.RIGHT, 0.7))
	ladders(s, iron)

static func ladders(s: Scenery, iron: Material) -> void:
	for l in s.arena.ladders:
		var t: Transform3D = l[0]
		for x in [-0.24, 0.24]: s.slab(iron, t * Vector3(x, l[1] / 2, 0.06), Vector3(0.05, l[1], 0.05), t.basis)
		for k in int(l[1] / 0.36): s.slab(iron, t * Vector3(0, 0.3 + k * 0.36, 0.06), Vector3(0.46, 0.035, 0.035), t.basis)

static func _halls(s: Scenery, stone: Material) -> void:
	var a := s.arena
	var bronze := s.mat("rusty_metal_02", Color(0.55, 0.42, 0.34), 1.5)
	for o in a.arches: # round heads and lamps over the arches
		var t: Transform3D = o[0]
		for k in 9:
			var g := (k + 0.5) / 9.0 * PI
			s.slab(stone, t * Vector3(cos(g) * (o[1] / 2 + 0.15), o[2] - 1.6 + sin(g) * 1.75, 0.42), Vector3(0.75, 0.42, 0.34), t.basis * Basis(Vector3.BACK, g + PI / 2))
		for x in [-1, 1]:
			s.put(stone, t * Transform3D(Basis.from_scale(Vector3(0.42, o[2] + 0.6, 0.42)), Vector3(x * (o[1] / 2 + 0.75), o[2] / 2 + 0.3, 0.65)), Kit.tube(0.9, 1.0, 1.0, 20))
			s.slab(stone, t * Vector3(x * (o[1] / 2 + 0.75), o[2] + 0.75, 0.62), Vector3(1.15, 0.4, 1.0), t.basis)
			s.slab(Kit.glow(Color(1.0, 0.80, 0.5), 2.0), t * Vector3(x * (o[1] / 2 + 0.05), 3.0, 0.5), Vector3(0.18, 0.42, 0.18), t.basis)
	for h in a.halls:
		var t: Transform3D = h[0]
		var w: float = h[1]
		var d: float = h[2]
		var tall: float = h[3]
		var sky := Kit.shell(Color(0.10, 0.34, 0.33), 0.8, 0.0)
		s.slab(sky, t * Vector3(0, tall - 0.12, 0), Vector3(w - 1, 0.1, d - 1), t.basis)
		var r := RandomNumberGenerator.new()
		r.seed = 4
		for k in 90: s.slab(Kit.glow(Color(1.0, 0.85, 0.5), 3.0), t * Vector3(r.randf_range(-0.45, 0.45) * w, tall - 0.19, r.randf_range(-0.45, 0.45) * d), Vector3.ONE * r.randf_range(0.03, 0.09), t.basis)
		for x in [-1, 1]:
			for k in int(d / 4): s.slab(bronze, t * Vector3(x * (w / 2 - 0.45), tall * 0.55, -d / 2 + 2 + k * 4), Vector3(0.12, tall * 0.5, 0.5), t.basis)
			s.slab(stone, t * Vector3(x * (w / 2 + 0.3), tall + 0.1, 0), Vector3(0.9, 0.7, d + 1.4), t.basis)
			s.slab(stone, t * Vector3(0, tall + 0.1, x * (d / 2 + 0.3)), Vector3(w + 1.4, 0.7, 0.9), t.basis)
			s._lamp(t * Vector3(0, tall * 0.55, x * d * 0.25), Color(1.0, 0.84, 0.6), 5.0, maxf(w, d) * 0.7)

static func _crowns(s: Scenery, stone: Material, iron: Material) -> void:
	var steel := Kit.shell(Color(0.72, 0.74, 0.76), 0.18, 0.9)
	var gold := Kit.shell(Color(0.95, 0.62, 0.16), 0.24, 0.95)
	var warm := Kit.glow(Color(1.0, 0.86, 0.6), 1.6)
	var pole := Kit.tube(1.0, 1.0, 1.0, 16)
	var cone := Kit.tube(0.02, 1.0, 1.0, 16)
	var rod := func(m: Material, at: Vector3, r: float, h: float, mesh: Mesh) -> void: s.put(m, Transform3D(Basis.from_scale(Vector3(r, h, r)), at + Vector3(0, h / 2, 0)), mesh)
	for q in s.arena.crowns:
		var at: Vector3 = q[1]
		match q[0]:
			"beacon": # stepped mooring mast with fins, then the needle
				rod.call(stone, at, 3.4, 2.4, pole)
				rod.call(steel, at + Vector3(0, 2.4, 0), 2.3, 7.5, pole)
				for i in 8: s.slab(steel, at + Basis(Vector3.UP, i * TAU / 8) * Vector3(2.5, 5.6, 0), Vector3(0.9, 6.4, 0.25), Basis(Vector3.UP, i * TAU / 8))
				rod.call(Kit.glow(Color(0.75, 0.90, 1.0), 1.2), at + Vector3(0, 9.9, 0), 1.9, 1.6, pole)
				rod.call(steel, at + Vector3(0, 11.5, 0), 2.0, 3.2, cone)
				rod.call(iron, at + Vector3(0, 13.0, 0), 0.32, 14.0, cone)
			"sunburst": # curved steel crown: arches inside arches, lit triangles, a needle
				for i in 9:
					var f := i / 9.0
					var w := 11.0 * sqrt(maxf(0.0, 1.0 - pow(f, 1.7)))
					s.slab(steel, at + Vector3(0, i * 1.75 + 0.9, 0), Vector3(w, 1.9, w))
				for side in 4:
					var b := Basis(Vector3.UP, side * PI / 2)
					for k in 6:
						var rad := 5.2 - k * 0.72
						var y0 := k * 2.1 - 1.4
						for j in 15:
							var g := (j + 0.5) / 15.0 * PI
							s.slab(steel, at + b * Vector3(cos(g) * rad, y0 + sin(g) * rad, 5.75 - k * 0.62), Vector3(rad * 0.23, 0.26, 0.5), b * Basis(Vector3.BACK, g + PI / 2))
							if j % 2 == 0 and k < 5: s.slab(warm, at + b * Vector3(cos(g) * (rad - 0.42), y0 + sin(g) * (rad - 0.42), 5.72 - k * 0.62), Vector3(0.34, 0.34, 0.2), b * Basis(Vector3.BACK, g + PI / 4))
				rod.call(steel, at + Vector3(0, 14.0, 0), 1.5, 5.0, cone)
				rod.call(steel, at + Vector3(0, 16.0, 0), 0.42, 21.0, cone)
				for x in [-1, 1]: for z in [-1, 1]: s.slab(steel, at + Vector3(x * 6.0, -1.2, z * 6.0), Vector3(0.7, 0.8, 2.8), Basis(Vector3.UP, atan2(x, z)))
			"terminal": # clock and figures over the south front
				s.slab(stone, at + Vector3(0, 0.9, -0.3), Vector3(9.0, 1.8, 1.0))
				s.slab(stone, at + Vector3(0, 2.4, -0.3), Vector3(5.2, 1.6, 0.9))
				s.put(gold, Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1.35, 0.5, 1.35)), at + Vector3(0, 1.7, 0.2)), Kit.tube(1.0, 1.0, 1.0, 32))
				s.put(Kit.glow(Color(1.0, 0.95, 0.82), 0.9), Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1.12, 0.6, 1.12)), at + Vector3(0, 1.7, 0.2)), Kit.tube(1.0, 1.0, 1.0, 32))
				s.slab(iron, at + Vector3(0.18, 2.0, 0.54), Vector3(0.09, 0.8, 0.04), Basis(Vector3.BACK, -0.5))
				s.slab(iron, at + Vector3(-0.22, 1.55, 0.54), Vector3(0.10, 0.6, 0.04), Basis(Vector3.BACK, -1.1))
				for x in [-3.2, 0.0, 3.2]: # a robot trio in stone
					var y := 3.2 if x == 0.0 else 1.8
					s.slab(stone, at + Vector3(x, y + 0.9, -0.3), Vector3(0.9, 1.3, 0.6))
					s.slab(stone, at + Vector3(x, y + 1.85, -0.3), Vector3(0.5, 0.5, 0.5))
					for k in [-1, 1]: s.slab(stone, at + Vector3(x + k * 0.62, y + 1.0 + (0.5 if x == 0.0 else 0.0), -0.2), Vector3(0.28, 1.3, 0.3), Basis(Vector3.BACK, k * (2.4 if x == 0.0 else 0.35)))
				s._sign(Transform3D(Basis.IDENTITY, at + Vector3(0, -1.7, 0.95)), "MERIDIAN TERMINAL", Color(0.10, 0.09, 0.07), 0.014)
			"mast": rod.call(steel, at, 0.5, 26.0, cone)
			"spire":
				s.put(stone, Transform3D(Basis(Vector3.UP, PI / 4) * Basis.from_scale(Vector3(2.6, 13, 2.6)), at + Vector3(0, 6.5, 0)), Kit.tube(0.02, 1.0, 1.0, 4))
				for x in [-1, 1]: for z in [-1, 1]: rod.call(stone, at + Vector3(x * 1.8, 0, z * 1.8), 0.42, 4.6, cone)
				for y in [-15.0, -8.0]: for b in 4: s.slab(iron, at + Basis(Vector3.UP, b * PI / 2) * Vector3(0, y, 2.12), Vector3(1.1, 4.4, 0.06), Basis(Vector3.UP, b * PI / 2))
			"rink":
				for k in 26: # flags right round
					var g := k * TAU / 26
					var p := at + Vector3(cos(g) * 6.6, 1.0, sin(g) * 8.0)
					if not s.arena.open(p.x, p.z): continue
					rod.call(steel, p, 0.05, 5.0, pole)
					s.slab(Kit.shell(Color.from_hsv(k * 0.137, 0.75, 0.75), 0.8, 0.0), p + Vector3(0.45, 4.4, 0), Vector3(0.9, 0.6, 0.03), Basis(Vector3.UP, 0.3 * sin(k)))
				# the golden runner
				var f := at + Vector3(-5.0, 1.0, 0)
				s.slab(iron, f + Vector3(0, 0.6, 0), Vector3(1.4, 1.2, 2.4))
				s.slab(gold, f + Vector3(0, 2.2, 0), Vector3(0.6, 1.0, 0.5), Basis(Vector3.BACK, -0.5))
				s.slab(gold, f + Vector3(0.45, 2.95, 0), Vector3(0.42, 0.42, 0.42))
				for k in [-1, 1]:
					s.slab(gold, f + Vector3(0.1, 2.7, k * 0.55), Vector3(1.1, 0.2, 0.2), Basis(Vector3.UP, k * 0.9))
					s.slab(gold, f + Vector3(-0.55 + k * 0.4, 1.55, k * 0.2), Vector3(1.2, 0.24, 0.24), Basis(Vector3.BACK, 0.7 * k))
				s.put(gold, Transform3D(Basis(Vector3.RIGHT, 1.2) * Basis.from_scale(Vector3(1.5, 1.5, 1.5)), f + Vector3(0, 2.4, 0)), Kit.hoop(0.95, 1.0))
			"flags":
				for k in 12:
					var p := at + Vector3(0, 0, -13 + k * 2.3)
					rod.call(steel, p, 0.05, 6.5, pole)
					s.slab(Kit.shell(Color.from_hsv(k * 0.21, 0.7, 0.8), 0.8, 0.0), p + Vector3(-0.55, 5.9, 0), Vector3(1.1, 0.7, 0.03))
			"drum":
				rod.call(Kit.shell(Color(0.50, 0.50, 0.50), 0.7, 0.1), at + Vector3(0, 10, 0), 12.9, 0.7, Kit.tube(1.0, 1.0, 1.0, 64))
				for i in 24: s.slab(stone, at + Basis(Vector3.UP, i * TAU / 24) * Vector3(12.7, 5.2, 0), Vector3(0.5, 10.4, 0.55), Basis(Vector3.UP, i * TAU / 24))
				s._sign(Transform3D(Basis.IDENTITY, at + Vector3(0, 7.4, 13.1)), "THE DRUM", Color(1.0, 0.55, 0.15), 0.03)
			"column":
				for k in 3: rod.call(stone, at + Vector3(0, k * 0.34, 0), 2.6 - k * 0.5, 0.36, Kit.tube(1.0, 1.0, 1.0, 40))
				rod.call(stone, at, 0.55, 14.0, pole)
				s.slab(stone, at + Vector3(0, 14.2, 0), Vector3(1.5, 0.4, 1.5))
				s.slab(gold, at + Vector3(0, 15.4, 0), Vector3(0.7, 1.5, 0.5))
				s.slab(gold, at + Vector3(0, 16.4, 0), Vector3(0.45, 0.45, 0.45))
			"steps":
				var red := Kit.glow(Color(0.85, 0.03, 0.03), 0.5)
				for k in 9: s.slab(red, at + Vector3(0, 0.18 + k * 0.335, 3.2 - k * 0.80), Vector3(6.0, 0.34 if k else 0.3, 0.86))
				for k in 9: s.slab(Kit.glow(Color(1.0, 0.75, 0.7), 1.2), at + Vector3(0, 0.33 + k * 0.335, 3.61 - k * 0.80), Vector3(5.9, 0.03, 0.03))
				s.slab(Kit.shell(Color(0.30, 0.02, 0.02), 0.2, 0.2), at + Vector3(0, 1.5, -4.2), Vector3(6.0, 3.0, 1.6))

static func _street(s: Scenery, stone: Material, iron: Material) -> void:
	var a := s.arena
	var wood := Kit.shell(Color(0.30, 0.18, 0.09), 0.75, 0.0)
	var green := Kit.shell(Color(0.02, 0.13, 0.08), 0.4, 0.3)
	var steel := Kit.shell(Color(0.62, 0.64, 0.66), 0.28, 0.85)
	var dark := Kit.shell(Color(0.02, 0.02, 0.022), 0.9, 0.0)
	var hedge := _hedge()
	var pole := Kit.tube(1.0, 1.0, 1.0, 12)
	var r := RandomNumberGenerator.new()
	r.seed = 14
	for q in a.things:
		var t: Transform3D = q[1]
		var z: Vector3 = q[2]
		var b := t.basis
		match q[0]:
			"planter", "bed":
				s.slab(stone, t * Vector3(0, z.y * 0.42, 0), Vector3(z.x, z.y * 0.84, z.z), b)
				var long := maxf(z.x, z.z)
				var way := Vector3(0, 0, 1) if z.z >= z.x else Vector3(1, 0, 0)
				for k in maxi(1, int(long / 1.1)): hedge[1].append(Transform3D(b * Basis(Vector3.UP, (0.0 if z.x > z.z else PI / 2)) * Basis.from_scale(Vector3(0.95, 0.75 + r.randf() * 0.5, minf(z.x, z.z) * 0.85)), t * (way * (-long / 2 + (k + 0.5) * long / maxi(1, int(long / 1.1))) + Vector3(0, z.y * 0.95, 0))))
			"stand": # newsstand
				s.slab(green, t * Vector3(0, z.y / 2, 0), Vector3(z.x, z.y, z.z), b)
				s.slab(steel, t * Vector3(-0.15, z.y + 0.05, 0), Vector3(z.x + 0.7, 0.10, z.z + 0.4), b)
				s.slab(dark, t * Vector3(-z.x / 2 - 0.01, 1.45, 0), Vector3(0.04, 1.0, z.z - 0.5), b)
				for k in 12: s.slab(Kit.shell(Color.from_hsv(r.randf(), 0.6, 0.8), 0.6, 0.0), t * Vector3(-z.x / 2 - 0.05, 0.55 + (k / 6) * 0.36, -z.z / 2 + 0.35 + (k % 6) * 0.38), Vector3(0.03, 0.30, 0.24), b)
				s.slab(Kit.glow(Color(1.0, 0.95, 0.85), 1.0), t * Vector3(-z.x / 2 - 0.03, 2.15, 0), Vector3(0.05, 0.26, z.z - 0.4), b)
			"cart": # noodle cart under an umbrella
				s.slab(steel, t * Vector3(0, 0.72, 0), Vector3(z.x, 0.85, z.z), b)
				for k in [-0.6, 0.6]: s.put(dark, t * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.26, z.x + 0.06, 0.26)), Vector3(0, 0.26, k)), pole)
				s.put(steel, t * Transform3D(Basis.from_scale(Vector3(0.025, 1.5, 0.025)), Vector3(0, 1.8, 0)), pole)
				for k in 8: s.put(Kit.shell(Color(0.85, 0.10, 0.05) if k % 2 else Color(0.95, 0.80, 0.25), 0.8, 0.0), t * Transform3D(Basis(Vector3.UP, k * PI / 4) * Basis(Vector3.RIGHT, 0.36), Vector3(0, 2.5, 0) + Basis(Vector3.UP, k * PI / 4) * Vector3(0, -0.16, 0.55)), _umbrella())
			"subway": # stairs down behind green railings, with globes
				s.slab(dark, t * Vector3(0, 0.03, 0), Vector3(z.x - 0.1, 0.06, z.z - 0.1), b)
				for k in 6: s.slab(stone, t * Vector3(0, 0.62 - k * 0.09, z.z / 2 - 0.4 - k * 0.42), Vector3(z.x - 0.2, 0.08, 0.36), b)
				s.slab(dark, t * Vector3(0, 0.45, 0), Vector3(z.x - 0.16, 0.86, z.z - 0.16), b)
				for x in [-1, 1]:
					s.slab(green, t * Vector3(x * z.x / 2, z.y, 0), Vector3(0.07, 0.08, z.z), b)
					s.slab(green, t * Vector3(x * z.x / 2, 0.12, 0), Vector3(0.07, 0.24, z.z), b)
					for k in 16: s.slab(green, t * Vector3(x * z.x / 2, z.y / 2, -z.z / 2 + k * z.z / 15), Vector3(0.035, z.y, 0.035), b)
					s.put(green, t * Transform3D(Basis.from_scale(Vector3(0.05, 2.0, 0.05)), Vector3(x * z.x / 2, 1.0, z.z / 2)), pole)
					s.put(Kit.glow(Color(0.35, 1.0, 0.45), 1.4), t * Transform3D(Basis.from_scale(Vector3.ONE * 0.34), Vector3(x * z.x / 2, 2.1, z.z / 2)), _ball())
				s.slab(green, t * Vector3(0, z.y, -z.z / 2), Vector3(z.x, 0.08, 0.07), b)
				s.slab(dark, t * Vector3(0, 1.75, z.z / 2), Vector3(z.x, 0.34, 0.06), b)
				s._sign(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.75, z.z / 2 + 0.035)), "TUBE", Color(0.9, 0.9, 0.85), 0.0036)
			"bench", "pew":
				for k in 3: s.slab(wood, t * Vector3((k - 1) * z.x * 0.3 if z.z > z.x else 0.0, 0.46, 0.0 if z.z > z.x else (k - 1) * z.z * 0.3), Vector3(z.x * 0.27, 0.05, z.z) if z.z > z.x else Vector3(z.x, 0.05, z.z * 0.27), b)
				for k in [-0.4, 0.4]: s.slab(iron, t * Vector3(0.0 if z.z > z.x else k * z.x, 0.23, k * z.z if z.z > z.x else 0.0), Vector3(z.x * 0.9, 0.46, 0.06) if z.z > z.x else Vector3(0.06, 0.46, z.z * 0.9), b)
				if q[0] == "pew": s.slab(wood, t * Vector3(0, z.y * 0.6, z.z * 0.46), Vector3(z.x, z.y * 0.8, 0.07), b)
			"booth", "clock":
				s.slab(stone, t * Vector3(0, minf(z.y, 1.2) / 2, 0), Vector3(z.x, minf(z.y, 1.2), z.z), b)
				s.slab(wood, t * Vector3(0, minf(z.y, 1.2) + 0.03, 0), Vector3(z.x + 0.14, 0.07, z.z + 0.14), b)
				if q[0] == "clock":
					s.put(Kit.shell(Color(0.9, 0.6, 0.18), 0.25, 0.9), t * Transform3D(Basis.from_scale(Vector3(0.12, 1.2, 0.12)), Vector3(0, 1.8, 0)), pole)
					s.put(Kit.glow(Color(1.0, 0.93, 0.75), 1.3), t * Transform3D(Basis.from_scale(Vector3.ONE * 0.8), Vector3(0, 2.7, 0)), _ball())
			"shelf":
				for k in 5: s.slab(wood, t * Vector3(0, 0.08 + k * 0.5, 0), Vector3(z.x, 0.05, z.z), b)
				for k in [-0.5, -0.17, 0.17, 0.5]: s.slab(wood, t * Vector3(0, z.y / 2, k * (z.z - 0.06)), Vector3(z.x, z.y, 0.06), b)
				s.slab(wood, t * Vector3(0, z.y / 2, 0), Vector3(0.04, z.y, z.z), b)
				for x in [-1, 1]: for k in 4: for j in 14: s.slab(Kit.shell(Color.from_hsv(float(j * 7 % 11) / 11.0, 0.5, 0.35), 0.8, 0.0), t * Vector3(x * 0.15, 0.30 + k * 0.5 - (j % 3) * 0.02, -z.z / 2 + 0.25 + j * 0.34), Vector3(0.22, 0.38 - (j % 3) * 0.04, 0.27), b)
			"beast": # stone hounds by the library steps, robots like everyone else
				s.slab(stone, t * Vector3(0, 0.4, 0), Vector3(1.3, 0.8, 2.6), b)
				s.slab(stone, t * Vector3(0, 1.2, 0.25), Vector3(0.7, 0.6, 1.5), b)
				s.slab(stone, t * Vector3(0, 1.75, -0.55), Vector3(0.6, 0.6, 0.65), b)
				s.slab(stone, t * Vector3(0, 1.65, -0.95), Vector3(0.36, 0.3, 0.3), b)
				for x in [-1, 1]:
					s.slab(stone, t * Vector3(x * 0.24, 2.15, -0.45), Vector3(0.14, 0.3, 0.14), b)
					s.slab(stone, t * Vector3(x * 0.26, 0.95, -0.95), Vector3(0.24, 0.24, 0.9), b)
	many(s, hedge[0], hedge[1], 140.0, true)
	for q in a.posts: # lamp, street names, crossing lights
		var p: Vector3 = q[0]
		s.put(iron, Transform3D(Basis.from_scale(Vector3(0.075, 6.2, 0.075)), p + Vector3(0, 3.1, 0)), pole)
		s.put(iron, Transform3D(Basis.from_scale(Vector3(0.17, 0.9, 0.17)), p + Vector3(0, 0.45, 0)), pole)
		var side: float = -q[3]
		s.slab(iron, p + Vector3(side * 0.9, 6.15, 0), Vector3(1.9, 0.08, 0.10))
		s.slab(Kit.shell(Color(0.75, 0.76, 0.77), 0.4, 0.5), p + Vector3(side * 1.75, 6.1, 0), Vector3(0.75, 0.12, 0.30))
		for w in [[City.AVENUE_NAMES[q[1]], PI / 2, 3.05], [City.STREET_NAMES[q[2]], 0.0, 3.34]]:
			var turn := Basis(Vector3.UP, w[1])
			s.slab(Kit.shell(Color(0.01, 0.20, 0.11), 0.5, 0.0), p + Vector3(0, w[2], 0) + turn * Vector3(0.55, 0, 0), Vector3(1.05, 0.25, 0.03), turn)
			for f in [0.0, PI]: s._sign(Transform3D(turn * Basis(Vector3.UP, f), p + Vector3(0, w[2], 0) + turn * Vector3(0.55, 0, 0.02 if f == 0.0 else -0.02)), w[0], Color(0.8, 0.8, 0.78), 0.0032)
		s.slab(Kit.shell(TAXI, 0.5, 0.1), p + Vector3(side * 0.24, 2.5, 0), Vector3(0.24, 0.5, 0.22))
		s.slab(Kit.glow(Color(1.0, 0.45, 0.1), 2.0), p + Vector3(side * 0.24, 2.62, 0.115), Vector3(0.15, 0.15, 0.01))
	for z in 5: # steam from the street
		var at := Vector3(City.AVENUES[2 + z % 3] + 1.5, City.Y, -28.0 + z * 40.0)
		if s.arena.halls.any(func(h): return h[0].origin.distance_to(at) < 20.0): continue
		s.slab(Kit.shell(Color(0.08, 0.08, 0.085), 0.6, 0.5), at + Vector3(0, 0.02, 0), Vector3(0.9, 0.04, 0.9))
		s.steam(at)

static func _umbrella() -> ArrayMesh:
	if made.has("umb"): return made["umb"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0.02, -0.55), Vector3(0.46, 0, 0.55), Vector3(-0.46, 0, 0.55), Vector3(0, 0, -0.55), Vector3(-0.46, -0.02, 0.55), Vector3(0.46, -0.02, 0.55)]: st.add_vertex(v)
	st.generate_normals()
	made["umb"] = st.commit()
	return made["umb"]

static func _ball() -> SphereMesh:
	if not made.has("ball"):
		var b := SphereMesh.new()
		b.radial_segments = 20
		b.rings = 10
		made["ball"] = b
	return made["ball"]

# The square on Broadway: screens on every wall that faces it, with invented shops
static func _screens(s: Scenery, iron: Material) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/billboard.gdshader")
	var words := ["OIL BAR", "NEW KNEES", "SOLAR NOODLES", "BOLT & SON", "RUST NEVER", "TOCK LIVE!", "HOTEL ZERO", "SPARE PARTS", "MOON DINER", "GO OUTSIDE", "CHROME", "THE GASKETS"]
	var n := 0
	var flat := QuadMesh.new()
	flat.orientation = PlaneMesh.FACE_X
	for t in s.arena.towers:
		var at: Vector3 = t[0]
		var z: Vector3 = t[1]
		if at.y > 5 or at.z < -30 or at.z > 74 or z.y < 9: continue
		var gap := at.x - City.broadway(at.z)
		if absf(gap) - z.x / 2 > 15: continue
		var side := -signf(gap) # the wall that faces Broadway
		var y := 5.6
		while y < minf(z.y - 2.5, 30.0):
			var tall: float = minf([5.5, 8.0, 4.0][n % 3], z.y - y - 0.4)
			var wide: float = z.z * [0.92, 0.7, 0.85][n % 3]
			var p := Vector3(at.x + side * (z.x / 2 + 0.28), City.Y + y + tall / 2, at.z)
			s.slab(iron, p, Vector3(0.5, tall + 0.3, wide + 0.3))
			s.put(m, Transform3D(Basis(Vector3.UP, 0.0 if side > 0 else PI) * Basis.from_scale(Vector3(1, tall, wide)), p + Vector3(side * 0.26, 0, 0)), flat)
			if n % 3 != 1: s._sign(Transform3D(Basis(Vector3.UP, PI / 2 * side), p + Vector3(side * 0.31, 0, 0)), words[n % words.size()], Color(1, 1, 1), minf(tall * 0.0085, wide / words[n % words.size()].length() * 0.022), false, 170.0)
			y += tall + 0.7
			n += 1

static func _highline(s: Scenery, iron: Material) -> void:
	var x := City.HIGHLINE
	var top := City.Y + City.DECK
	var plank := s.mat("concrete_layers_02", Color(0.62, 0.62, 0.60), 3.5)
	var pole := Kit.tube(1.0, 1.0, 1.0, 14)
	for t in s.arena.rounds_: if absf(absf(t[0].x - x) - 2.4) < 0.05 and t[1] < 0.3 and absf(t[2] - City.DECK + 0.4) < 0.01:
		s.put(iron, Transform3D(Basis.from_scale(Vector3(0.26, t[2], 0.26)), t[0] + Vector3(0, t[2] / 2, 0)), pole)
		if t[0].x > x: s.slab(iron, Vector3(x, top - 0.75, t[0].z), Vector3(6.2, 0.6, 0.35))
	for side in [-1, 1]:
		s.slab(iron, Vector3(x + side * 2.4, top - 0.75, 57), Vector3(0.3, 0.6, 226))
		s.slab(Kit.shell(Color(0.62, 0.64, 0.66), 0.28, 0.85), Vector3(x + side * 3.1, top + 0.95, 57), Vector3(0.10, 0.08, 226))
	for k in 75: s.slab(plank, Vector3(x, top + 0.01, -55 + k * 3.0), Vector3(6.0, 0.03, 2.9))
	for side in [-0.55, 0.55]: s.slab(iron, Vector3(x + side, top + 0.05, 57), Vector3(0.07, 0.08, 224)) # the old rails

# Across the water: the low far shores, a cluster of towers to the south, two bridges
static func _skyline(s: Scenery, iron: Material) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 19
	for i in 190:
		var a := i * TAU / 190.0
		var south := maxf(0.0, sin(a)) # +Z
		var north := maxf(0.0, -sin(a))
		var d := r.randf_range(330, 560)
		var tall := 10.0 + r.randf() * 16.0 + pow(south, 6.0) * r.randf_range(10, 110) + pow(north, 4.0) * r.randf_range(4, 40)
		var w := Vector3(r.randf_range(13, 30), tall, r.randf_range(13, 30))
		var at := Vector3(cos(a) * d, tall / 2 + 1.0, sin(a) * d)
		s.slab(facade([City.STONE, City.BRICK, City.GLASS, City.GRID, City.STEEL, City.GREEN][r.randi() % 6]), at, w)
		if tall > 60: s.slab(facade([City.GLASS, City.STONE][i % 2]), at + Vector3(0, tall * 0.6, 0), Vector3(w.x * 0.6, tall * 0.35, w.z * 0.6))
	var shore := Kit.shell(Color(0.26, 0.30, 0.20), 0.95, 0.0)
	for i in 40: s.slab(shore, Vector3(cos(i * TAU / 40) * 470, 0.4, sin(i * TAU / 40) * 470), Vector3(290, 2.2, 86), Basis(Vector3.UP, -i * TAU / 40 + PI / 2))
	var far := PlaneMesh.new() # open water out to the horizon, under the edge of the moving sea
	far.size = Vector2(9000, 9000)
	var deep := MeshInstance3D.new()
	deep.mesh = far
	deep.position.y = -5.8 # below the subway too
	deep.material_override = Kit.shell(Color(0.030, 0.085, 0.125), 0.25, 0.0)
	deep.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hole := Node3D.new()
	hole.add_child(deep)
	s.add_child(hole)
	var steel := Kit.shell(Color(0.52, 0.50, 0.44), 0.6, 0.3)
	# the iron bridge at 59th, heading east
	s.slab(steel, Vector3(330, 17, -88), Vector3(250, 1.6, 11))
	for x in [235.0, 300.0, 365.0, 430.0]:
		for z in [-5, 5]:
			s.slab(steel, Vector3(x, 22, -88 + z), Vector3(3, 48, 2))
			s.put(steel, Transform3D(Basis.from_scale(Vector3(1.2, 7, 1.2)), Vector3(x, 49.5, -88 + z)), Kit.tube(0.02, 1.0, 1.0, 10))
			for k in 10:
				var f := (k + 0.5) / 10.0
				var y := 18.0 + 24.0 * pow(absf(f - 0.5) * 2.0, 1.6)
				if x < 430: s.slab(steel, Vector3(x + f * 65, y, -88 + z), Vector3(7.2, 0.9, 0.7), Basis(Vector3.BACK, signf(f - 0.5) * 0.75 * pow(absf(f - 0.5) * 2.0, 0.7)))
				if x < 430: s.slab(steel, Vector3(x + f * 65, (17 + y) / 2, -88 + z), Vector3(0.5, y - 17, 0.5))
	# the stone and cable bridge to the south-east
	var turn := Basis(Vector3.UP, -0.75)
	var o := Vector3(195, 0, 210)
	s.slab(steel, o + turn * Vector3(130, 15, 0), Vector3(270, 1.4, 12), turn)
	var stone := s.mat("concrete_wall_008", Color(0.74, 0.73, 0.70), 3.0)
	for x in [70.0, 190.0]:
		for z in [-7, 0, 7]: s.slab(stone, o + turn * Vector3(x, 22, z), Vector3(6, 46, 3), turn)
		for y in [44.0, 13.0]: s.slab(stone, o + turn * Vector3(x, y, 0), Vector3(6.6, 4, 18), turn)
	for z in [-6, 6]:
		for k in 24:
			var x := 10.0 + k * 10.0
			var u := (x - 130.0) / 60.0
			var y := 17.0 + 27.0 * u * u if absf(u) <= 1.0 else 44.0 - (absf(u) - 1.0) * 26.0
			var u2 := (x + 10.0 - 130.0) / 60.0
			var y2 := 17.0 + 27.0 * u2 * u2 if absf(u2) <= 1.0 else 44.0 - (absf(u2) - 1.0) * 26.0
			s.slab(iron, o + turn * Vector3(x + 5, (y + y2) / 2, z), Vector3(Vector2(10, y2 - y).length() + 0.2, 0.55, 0.55), turn * Basis(Vector3.BACK, atan2(y2 - y, 10)))
			s.slab(iron, o + turn * Vector3(x, (15 + y) / 2, z), Vector3(0.18, maxf(0.2, y - 15), 0.18), turn)
