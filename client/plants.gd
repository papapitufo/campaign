class_name Plants
extends RefCounted
# Everything that grows in Meridian: trees by kind, bushes, beds, planters, window boxes, ivy, grass and reeds. Shapes: art/plants/grow.gd.
# Trees and the big bushes come from the arena (a.greens, a.bushes), so everybody has the same cover; the rest is only for the eye.
const LOOK := { # tint, young tint, light through the leaves
	"plane": [Color(0.86, 0.94, 0.72), Color(1.05, 1.0, 0.62), 0.55], "locust": [Color(0.98, 1.0, 0.70), Color(1.16, 1.06, 0.50), 0.70], "elm": [Color(0.80, 0.92, 0.70), Color(1.0, 0.98, 0.62), 0.5],
	"oak": [Color(0.78, 0.84, 0.62), Color(0.98, 0.88, 0.52), 0.5], "cherry": [Color(1.0, 0.90, 0.92), Color(1.0, 0.80, 0.86), 0.45], "birch": [Color(0.95, 1.02, 0.72), Color(1.12, 1.06, 0.55), 0.7],
	"pine": [Color(0.62, 0.74, 0.64), Color(0.78, 0.86, 0.66), 0.25], "bush": [Color(0.72, 0.86, 0.60), Color(0.96, 1.0, 0.62), 0.5], "hedge": [Color(0.60, 0.74, 0.50), Color(0.78, 0.86, 0.52), 0.4], "ivy": [Color(1.05, 1.18, 0.90), Color(1.25, 1.25, 0.85), 0.35]}
static var mats := {}
static var ivy: Array = []
static var boxes := {"daisy": [], "periwinkle": [], "hedge": []}

static func leafy(look: String) -> ShaderMaterial:
	if mats.has(look): return mats[look]
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/foliage.gdshader")
	m.set_shader_parameter("leaf", Scenery.tex("res://assets/plants/twigs.png"))
	m.set_shader_parameter("tint", LOOK[look][0])
	m.set_shader_parameter("young", LOOK[look][1])
	m.set_shader_parameter("glow", LOOK[look][2])
	if look == "ivy":
		m.set_shader_parameter("sway", 0.15)
	mats[look] = m
	return m

static func bark(id: String, tone: Color) -> StandardMaterial3D:
	if mats.has(id): return mats[id]
	var m := StandardMaterial3D.new()
	m.albedo_texture = Scenery.tex("res://assets/textures/%s/diffuse.jpg" % id)
	m.albedo_color = tone
	m.normal_enabled = true
	m.normal_scale = 1.4
	m.normal_texture = Scenery.tex("res://assets/textures/%s/nor_gl.jpg" % id)
	m.roughness = 0.92
	m.metallic_specular = 0.25
	mats[id] = m
	return m

static func shape(id: String, detail: int) -> ArrayMesh: # dressed once
	var key := "%s_%d" % [id, detail]
	if mats.has(key): return mats[key]
	var mesh: ArrayMesh = load("res://assets/plants/%s.res" % key)
	var kind := id.get_slice("_", 0)
	var last := mesh.get_surface_count() - 1
	mesh.surface_set_material(last, leafy({"bush": "cherry" if id == "bush_pink" else "bush"}.get(kind, kind)))
	if last > 0: mesh.surface_set_material(0, bark("bark_platanus", Color(1.25, 1.22, 1.10)) if kind in ["plane", "birch"] else bark("bark_brown_02", Color(0.80, 0.76, 0.72)))
	mats[key] = mesh
	return mesh

static func low(id: String) -> Mesh: # the scanned plants
	if mats.has("low"): return mats.low[id]
	var src: Node = (load("res://assets/plants/ground.glb") as PackedScene).instantiate()
	mats.low = {}
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
		var was := mi.mesh.surface_get_material(0) as BaseMaterial3D
		var m := ShaderMaterial.new()
		m.shader = load("res://world/shaders/foliage.gdshader")
		m.set_shader_parameter("leaf", was.albedo_texture)
		m.set_shader_parameter("tint", Color(0.92, 1.0, 0.86))
		m.set_shader_parameter("young", Color(1.0, 1.0, 0.9))
		m.set_shader_parameter("sway", 0.35)
		m.set_shader_parameter("still", 1.0)
		mi.mesh.surface_set_material(0, m)
		mats.low[String(mi.name)] = mi.mesh
	src.free()
	return mats.low[id]

static func _spread(s: Scenery, mesh: Mesh, spots: Array, from: float, to: float, cell: float, shade: int) -> void:
	var cells := {}
	for t: Transform3D in spots: cells.get_or_add(Vector2i(floori(t.origin.x / cell), floori(t.origin.z / cell)), []).append(t)
	for k in cells:
		var mid := Vector3.ZERO
		for t: Transform3D in cells[k]: mid += t.origin / cells[k].size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = cells[k].size()
		for i in cells[k].size(): mm.set_instance_transform(i, (cells[k][i] as Transform3D).translated(-mid))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = mid
		n.visibility_range_begin = from
		n.visibility_range_end = to
		n.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC # leaves would smear dark blotches into the bounced light
		n.cast_shadow = shade as GeometryInstance3D.ShadowCastingSetting
		s.add_child(n)

const NO := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
const YES := GeometryInstance3D.SHADOW_CASTING_SETTING_ON
const ONLY := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

static func stand(s: Scenery, id: String, spots: Array, q: int) -> void:
	if spots.is_empty(): return
	var near: float = [15.0, 26.0, 40.0][q]
	var mid: float = [42.0, 72.0, 120.0][q]
	_spread(s, shape(id, 0), spots, 0.0, near, 20.0, NO)
	_spread(s, shape(id, 1), spots, near, mid, 20.0, NO)
	_spread(s, shape(id, 2), spots, mid, 0.0, 40.0, NO)
	_spread(s, shape(id, 1 if q > 0 else 2), spots, 0.0, [60.0, 100.0, 140.0][q], 20.0, ONLY) # one simpler shape throws the shade at every distance

static func bushes(s: Scenery, id: String, spots: Array, q: int, far := 0.0) -> void:
	if spots.is_empty(): return
	var near: float = [12.0, 20.0, 32.0][q]
	_spread(s, shape(id, 0), spots, 0.0, near, 20.0, YES if q > 0 else NO)
	_spread(s, shape(id, 1), spots, near, far, 40.0, NO)

static func spin(r: RandomNumberGenerator, at: Vector3, size: float, tall := 1.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(size, size * tall, size)), at)

static func build(s: Scenery, q: int) -> void:
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 6
	var trees := {}
	var beds := {"daisy": [], "periwinkle": [], "fern": []}
	var tall: Array = []
	var reeds: Array = []
	var soil := Kit.shell(Color(0.15, 0.105, 0.07), 1.0, 0.0)
	var iron := Kit.shell(Color(0.035, 0.038, 0.04), 0.5, 0.5)
	for i in a.greens.size():
		var g: Array = a.greens[i]
		var at: Vector3 = g[0]
		var id: String
		var full := 10.0
		var yaw := r.randf() * TAU
		match g[2]:
			0:
				id = ["elm_a", "oak_a", "elm_a", "pine_a", "oak_a"][(i * 7) % 5] if a.height(at.x, at.z) == at.y or City.PARK.has_point(Vector2(at.x, at.z)) else "elm_a"
				full = {"elm_a": 11.0, "oak_a": 10.5, "pine_a": 9.5}[id]
			1:
				id = "cherry_a"
				full = 8.2
			2:
				id = "birch_a"
				full = 4.6
			_:
				id = [["plane_a", "plane_b"], ["locust_a", "locust_b"], ["cherry_s", "cherry_s"]][g[2] - 3][i % 2]
				full = [10.0, 9.0, 8.0][g[2] - 3]
				yaw = g[3] + r.randf_range(-0.35, 0.35)
		var k: float = g[1] / full
		trees.get_or_add(id, []).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(k * r.randf_range(0.94, 1.08), k, k * r.randf_range(0.94, 1.08))), at))
		if absf(at.y - City.Y) > 0.02 or City.PARK.has_point(Vector2(at.x, at.z)): continue
		if g[2] < 3: continue
		# a bed in the pavement: earth, a low iron rail, something planted by the neighbours
		var b := Basis(Vector3.UP, g[3])
		s.slab(soil, at + Vector3(0, 0.0, 0), Vector3(1.15, 0.07, 1.7), b)
		if r.randf() < 0.55:
			for x in [-0.6, 0.6]: for y in [0.16, 0.34]: s.slab(iron, at + b * Vector3(x, y, 0), Vector3(0.022, 0.022, 1.76), b)
			for z in [-0.88, 0.88]: for y in [0.16, 0.34]: s.slab(iron, at + b * Vector3(0, y, z), Vector3(1.22, 0.022, 0.022), b)
			for x in [-0.6, 0.6]: for z in 4: s.slab(iron, at + b * Vector3(x, 0.18, -0.88 + z * 0.587), Vector3(0.026, 0.36, 0.026), b)
		var what: String = ["periwinkle", "daisy", "fern", "grass", "daisy"][r.randi() % 5]
		if what != "none":
			for n in 9:
				var p := at + b * Vector3(r.randf_range(-0.46, 0.46), 0.03, r.randf_range(-0.74, 0.74))
				if p.distance_to(at) < 0.28: continue
				if what == "grass": tall.append(spin(r, p, r.randf_range(0.5, 0.8)))
				elif n < 7 or what != "fern": beds[what].append(spin(r, p, {"fern": 0.62, "daisy": 1.25, "periwinkle": 0.95}[what] * r.randf_range(0.8, 1.2)))
	for id in trees: stand(s, id, trees[id], q)
	# --- bushes in the park, with ferns at their feet
	var big := {"bush_a": [], "bush_b": [], "bush_pink": []}
	for g in a.bushes:
		big[["bush_a", "bush_b", "bush_pink"][g[2]]].append(spin(r, g[0] - Vector3(0, 0.06, 0), g[1], r.randf_range(0.9, 1.15)))
		for n in 2: 
			var p: Vector3 = g[0] + Vector3(r.randf_range(-1.6, 1.6), 0, r.randf_range(-1.6, 1.6))
			p.y = a.height(p.x, p.z) - 0.03
			if City.path(p.x, p.z) > 2.0: beds.fern.append(spin(r, p, r.randf_range(0.7, 1.2)))
	for id in big: bushes(s, id, big[id], q)
	# --- the walkway garden, wild and knee deep
	for t in a.things:
		if t[0] not in ["bed", "planter"]: continue
		var o: Transform3D = t[1]
		var z: Vector3 = t[2]
		var long := maxf(z.x, z.z)
		var turn := Basis(Vector3.UP, 0.0 if z.x > z.z else PI / 2)
		var die := r.randf()
		if t[0] == "bed":
			for n in int(z.x * z.z * 2.2): tall.append(spin(r, o * Vector3(r.randf_range(-0.42, 0.42) * z.x, z.y * 0.86, r.randf_range(-0.45, 0.45) * z.z), r.randf_range(0.7, 1.15)))
			for n in int(z.x * z.z * 1.3): beds[["daisy", "periwinkle", "periwinkle"][r.randi() % 3]].append(spin(r, o * Vector3(r.randf_range(-0.42, 0.42) * z.x, z.y * 0.86, r.randf_range(-0.45, 0.45) * z.z), r.randf_range(1.1, 1.6)))
			if r.randf() < 0.6: boxes.get_or_add("small", []).append(spin(r, o * Vector3(0, z.y * 0.8, r.randf_range(-0.3, 0.3) * z.z), r.randf_range(0.7, 0.95)))
		elif die < 0.5: # clipped box with flowers along the edge
			for n in maxi(1, roundi(long)): boxes.hedge.append(Transform3D(o.basis * turn * Basis.from_scale(Vector3(long / maxf(1, roundi(long)), r.randf_range(0.8, 0.95), minf(z.x, z.z) * 1.35)), o * (turn * Vector3((n + 0.5) * long / maxf(1, roundi(long)) - long / 2, 0, 0) + Vector3(0, z.y * 0.82, 0))))
		else:
			for n in int(long * 5): beds["daisy" if die < 0.75 else "periwinkle"].append(spin(r, o * (turn * Vector3(r.randf_range(-0.46, 0.46) * long, 0, r.randf_range(-0.36, 0.36) * minf(z.x, z.z)) + Vector3(0, z.y * 0.85, 0)), r.randf_range(1.0, 1.5)))
			boxes.get_or_add("small", []).append(spin(r, o * Vector3(0, z.y * 0.7, 0), 0.62))
	bushes(s, "bush_a", boxes.get("small", []), q, 150.0)
	bushes(s, "hedge", boxes.hedge, q, 170.0)
	# --- lawns, flowers along the paths, reeds round the lake
	var turf: Array = []
	for i in [16000, 42000, 80000][q]:
		var x := r.randf_range(-70, 42)
		var z := r.randf_range(-198, -94)
		if i % 9 == 0:
			x = r.randf_range(-1.5, 22.5)
			z = r.randf_range(83, 103)
		elif City.path(x, z) < 1.75: continue
		var y := a.height(x, z)
		if y > 1.4: turf.append(spin(r, Vector3(x, y - 0.02, z), r.randf_range(0.7, 1.35)))
	for i in 5200:
		var x := r.randf_range(-70, 42)
		var z := r.randf_range(-198, -94)
		var y := a.height(x, z)
		var off := City.path(x, z)
		if y < 0.9 or off < 2.0 or City.edge(x, z) > 197: continue
		if y < 2.5: reeds.append(spin(r, Vector3(x, y - 0.05, z), r.randf_range(1.3, 2.0), 1.25)) # by the water
		elif off < 3.3 and sin(x * 0.23) + sin(z * 0.19) > 0.35: beds["daisy" if sin(x * 0.11 + z * 0.07) > 0 else "periwinkle"].append(spin(r, Vector3(x, y - 0.02, z), r.randf_range(1.2, 1.8)))
		elif i % 5 == 0 and sin(x * 0.09 + 2.0) + sin(z * 0.13) > 0.7: tall.append(spin(r, Vector3(x, y - 0.03, z), r.randf_range(0.7, 1.1)))
	# weeds where nobody sweeps: along the kerb and the foot of the walls
	for i in 1500:
		var side := 1.0 if r.randf() < 0.5 else -1.0
		var p := Vector3(City.AVENUES[r.randi() % 6] + side * (4.86 if r.randf() < 0.5 else 6.9), City.Y - 0.01, r.randf_range(-190, 190))
		if i % 2:
			var k := r.randi() % City.STREETS.size()
			p = Vector3(r.randf_range(-190, 190), City.Y - 0.01, City.STREETS[k] + side * (City.WIDE[k] - 0.12))
		if City.AVENUES.any(func(v): return absf(p.x - v) < 8.0) and range(8).any(func(k): return absf(p.z - City.STREETS[k]) < City.WIDE[k] + 0.6) or absf(p.x - City.broadway(p.z)) < 8.0: continue
		if a.open(p.x, p.z) and not City.PARK.has_point(Vector2(p.x, p.z)): turf.append(spin(r, p, r.randf_range(0.7, 1.5)))
	var lawn := _blades("grass_low", Color(0.075, 0.12, 0.03), Color(0.26, 0.37, 0.10), Color(0.42, 0.44, 0.17), 0.0)
	var wild := _blades("grass_tall", Color(0.07, 0.10, 0.035), Color(0.30, 0.38, 0.15), Color(0.58, 0.50, 0.28), 1.0)
	_spread(s, lawn, turf, 0.0, [26.0, 38.0, 56.0][q], 14.0, NO)
	_spread(s, wild, tall, 0.0, [45.0, 70.0, 100.0][q], 24.0, NO)
	_spread(s, wild, reeds, 0.0, [60.0, 90.0, 130.0][q], 24.0, NO)
	for id in beds: _spread(s, low(id), beds[id] + boxes.get(id, []), 0.0, [22.0, 34.0, 50.0][q], 16.0, NO)
	_climb(s)
	print("PLANTS %d trees, %d bushes, %d flowers, %d grass, %d ivy" % [a.greens.size(), a.bushes.size(), beds.daisy.size() + beds.periwinkle.size() + beds.fern.size(), turf.size() + tall.size() + reeds.size(), ivy.size()])
	ivy.clear()
	boxes = {"daisy": [], "periwinkle": [], "hedge": []}

static func _blades(id: String, l: Color, h: Color, d: Color, seeds: float) -> ArrayMesh:
	if mats.has(id): return mats[id]
	var mesh: ArrayMesh = load("res://assets/plants/%s.res" % id)
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/blades.gdshader")
	for q in [["low", l], ["high", h], ["dry", d], ["seeds", seeds]]: m.set_shader_parameter(q[0], q[1])
	mesh.surface_set_material(0, m)
	mats[id] = mesh
	return mesh

# --- flower boxes under the windows of a house front. holes as in Grit.wall
static func sills(s: Scenery, f: Transform3D, holes: Array, r: RandomNumberGenerator) -> void:
	if r.randf() < 0.45: return
	var kind: String = ["daisy", "periwinkle"][r.randi() % 2]
	var m := Kit.shell([Color(0.16, 0.09, 0.05), Color(0.05, 0.10, 0.07), Color(0.30, 0.12, 0.07)][r.randi() % 3], 0.8, 0.0)
	for q in holes:
		var y: float = q[2] - q[4] / 2
		if y < 3.4 or q[3] > 2.4 or r.randf() < 0.3: continue
		s.slab(m, f * Vector3(q[1], y - 0.10, 0.17), Vector3(q[3] * 0.92, 0.20, 0.22), f.basis)
		for n in int(q[3] * 5.0): boxes[kind].append(spin(r, f * Vector3(q[1] + r.randf_range(-0.42, 0.42) * q[3], y - 0.03, 0.17 + r.randf_range(-0.05, 0.06)), r.randf_range(0.75, 1.05)))

# --- ivy. f: middle of the foot of a wall, Z outwards. Climbs from the ground beside x, thinning out as it goes
static func creep(f: Transform3D, x: float, wide: float, tall: float, free: Callable, r: RandomNumberGenerator) -> void:
	var y := 0.25
	var drift := 0.0
	while y < tall:
		var t := y / tall
		var w := wide * (1.0 - 0.6 * t * t) * r.randf_range(0.8, 1.2)
		drift += r.randf_range(-0.14, 0.14)
		for n in maxi(1, roundi(w / 0.42)):
			var p := Vector2(x + drift + r.randf_range(-0.5, 0.5) * w, y + r.randf_range(-0.2, 0.2))
			if not free.call(p.x, p.y): continue
			var size := r.randf_range(0.85, 1.25) * (1.0 - 0.3 * t)
			ivy.append(f * Transform3D(Basis(Vector3.RIGHT, r.randf_range(-0.10, 0.16)) * Basis(Vector3.BACK, r.randf_range(-0.5, 0.5)) * Basis.from_scale(Vector3(size, size, size)), Vector3(p.x, p.y, 0.05 + r.randf() * 0.09)))
		y += 0.40

static func _climb(s: Scenery) -> void: # on the plain sides of old buildings too
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 31
	for t in a.towers:
		var at: Vector3 = t[0]
		var z: Vector3 = t[1]
		if at.y > 5.0 or t[2] not in [City.BRICK, City.BROWN, City.STONE]: continue
		for side in 4:
			if r.randf() > (0.16 if t[2] == City.STONE else 0.34): continue
			var wide: float = z.x if side % 2 == 0 else z.z
			var out: float = (z.z if side % 2 == 0 else z.x) / 2
			var f := Transform3D(Basis(Vector3.UP, side * PI / 2), at) * Transform3D(Basis.IDENTITY, Vector3(0, 0, out))
			var c := f * Vector3(0, 0, 2.4)
			if not a.open(c.x, c.z): continue
			var e := 1.0 if r.randf() < 0.5 else -1.0
			creep(f, e * (wide / 2 - 1.6), r.randf_range(2.6, 5.0), r.randf_range(0.45, 0.9) * minf(z.y, 17.0), func(x: float, _y: float) -> bool: return absf(x) < wide / 2 - 0.35, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]]:
		st.set_normal(Vector3(v[0] * 0.5, 0.35 + v[1] * 0.4, 1).normalized())
		st.set_color(Color(0.5, 0.5, 0.85))
		st.set_uv(Vector2((2.5 + v[0] * 0.96) / 4.0, (3.5 - v[1] * 0.96) / 4.0))
		st.add_vertex(Vector3(v[0], v[1], 0))
	var mesh := st.commit()
	mesh.surface_set_material(0, leafy("ivy"))
	_spread(s, mesh, ivy, 0.0, 110.0, 40.0, NO)
