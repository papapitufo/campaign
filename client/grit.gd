class_name Grit
extends RefCounted
# What years of use leave on Meridian: painted adverts and sprayed names on blank walls, bricked-up windows, pipes, rubbish at
# the kerb and litter along the gutters. Only for the eye; the bigger things on the pavement are solid, see City._clutter.
static var paint: Array = [] # [transform, corner and size in the picture, colour]
static var litter: Array = []
const TINTS := [Color(0.86, 0.84, 0.78), Color(0.86, 0.84, 0.78), Color(0.62, 0.48, 0.32), Color(0.72, 0.20, 0.14), Color(0.20, 0.38, 0.55), Color(0.85, 0.66, 0.24), Color(0.35, 0.36, 0.36), Color(0.52, 0.42, 0.30)]

static func _stick(f: Transform3D, x: float, y: float, w: float, h: float, cut: Vector4, worn: float, paper: bool, r: RandomNumberGenerator, tilt := 0.0) -> void:
	paint.append([f * Transform3D(Basis(Vector3.BACK, tilt) * Basis.from_scale(Vector3(w, h, 1)), Vector3(x, y, 0.014 if not paper else 0.020 + r.randf() * 0.006)), cut, Color(r.randf(), worn, 1.0 if paper else 0.0)])

# f: middle of the foot of a wall, Z outwards. holes: [side, x, middle height, width, height]
static func wall(s: Scenery, f: Transform3D, wide: float, tall: float, holes: Array, side: int, plan: String, r: RandomNumberGenerator) -> void:
	var out: Vector3 = f * Vector3(0, 0, 2.2)
	if side == 0 and s.arena.map == 1: Plants.sills(s, f, holes, r)
	if side == 0 or wide < 4.0: return
	var a := s.arena
	var used: Array[Rect2] = []
	for q in holes: used.append(Rect2(q[1] - q[3] / 2 - 0.28, q[2] - q[4] / 2 - 0.3, q[3] + 0.56, q[4] + 0.8))
	if plan == "store": used.append(Rect2(-wide / 2, 1.9, wide, 2.0)) # its name goes there
	for l in a.ladders: # keep off the ladder
		var q: Vector3 = f.affine_inverse() * (l[0] as Transform3D).origin
		if absf(q.z) < 0.8 and absf(q.x) < wide / 2 + 0.5: used.append(Rect2(q.x - 0.4, 0, 0.8, tall))
	var free := func(x: float, y: float, w: float, h: float) -> bool:
		var box := Rect2(x - w / 2, y - h / 2, w, h)
		if box.position.x < -wide / 2 + 0.35 or box.end.x > wide / 2 - 0.35 or box.position.y < 0.12 or box.end.y > tall - 0.35: return false
		for u in used: if u.intersects(box): return false
		used.append(box.grow(0.12))
		return true
	var seen := a.open(out.x, out.z)
	if seen and a.map == 1 and r.randf() < 0.42: # ivy up one corner; whatever comes later keeps clear of it
		var x := (wide / 2 - r.randf_range(1.2, 2.2)) * (1 if r.randf() < 0.5 else -1)
		var w := r.randf_range(2.2, 4.6)
		Plants.creep(f, x, w, tall * r.randf_range(0.55, 1.05), func(px: float, py: float) -> bool: return absf(px) < wide / 2 - 0.3 and py < tall - 0.3 and not used.any(func(u): return u.grow(0.05).has_point(Vector2(px, py))), r)
		used.append(Rect2(x - w / 2, 0, w, tall))
	if seen: # a big advert first, high up
		for t in 26:
			var k := r.randf_range(3.6, 7.4)
			if t > 10: k = r.randf_range(2.6, 4.0)
			var x := r.randf_range(-0.5, 0.5) * maxf(0.0, wide - k - 0.8)
			var y := r.randf_range(2.9 + k / 2, maxf(3.0 + k / 2, tall - 0.5 - k / 2))
			if not free.call(x, y, k, k): continue
			var n := r.randi() % 8
			_stick(f, x, y, k, k, Vector4((n % 4) / 4.0, (n / 4) / 4.0, 0.25, 0.25), r.randf_range(0.05, 0.62) if n != 6 else 0.05, false, r)
			break
	# what used to be windows
	var brick := s.mat(["brick_wall_006", "brick_wall_001", "brick_wall_09"][r.randi() % 3], [Color(0.95, 0.90, 0.85), Color(0.92, 0.72, 0.62), Color(0.85, 0.72, 0.62)][r.randi() % 3], 2.2)
	var stone := s.mat("concrete_layers_02", Color(0.62, 0.62, 0.60), 3.5)
	var storey := Buildings.H
	for fl in range(1 if plan == "store" else 0, int(tall / storey)):
		var n := int((wide - 1.4) / 2.9)
		for i in n:
			if r.randf() > (0.55 if fl > 0 else 0.30): continue
			var x := (i - (n - 1) / 2.0) * 2.9
			var y := fl * storey + 1.72
			if not free.call(x, y, 1.5, 2.0): continue
			s.slab(brick, f * Vector3(x, y, -0.02), Vector3(1.24, 1.5, 0.07), f.basis)
			s.slab(stone, f * Vector3(x, y - 0.82, 0.05), Vector3(1.5, 0.14, 0.20), f.basis)
			s.slab(stone, f * Vector3(x, y + 0.86, 0.02), Vector3(1.5, 0.22, 0.08), f.basis)
			for e in [-1, 1]: s.dab(Color(0.10, 0.10, 0.10), f * Vector3(x + e * 0.63, y, 0.012), Vector3(0.04, 1.5, 0.012), f.basis)
	if not seen: return
	# pipes down the wall, a meter box, vents
	var iron := s.mat("rusty_painted_metal", Color(0.46, 0.44, 0.40), 2.0) if r.randf() < 0.5 else s.mat("metal_plate_02", Color(0.36, 0.38, 0.42), 2.0)
	for k in r.randi_range(1, 3):
		var x := r.randf_range(-0.47, 0.47) * wide
		if used.any(func(u): return x > u.position.x - 0.05 and x < u.end.x + 0.05): continue
		used.append(Rect2(x - 0.1, 0, 0.2, tall))
		s.slab(iron, f * Vector3(x, tall / 2, 0.09), Vector3(0.10, tall, 0.10), f.basis)
		for y in int(tall / 1.6): s.dab(Color(0.22, 0.22, 0.22), f * Vector3(x, 0.8 + y * 1.6, 0.06), Vector3(0.18, 0.06, 0.12), f.basis)
		if free.call(x + 0.42, 1.35, 0.5, 0.7):
			s.dab(Color(0.45, 0.46, 0.44), f * Vector3(x + 0.42, 1.35, 0.09), Vector3(0.40, 0.56, 0.18), f.basis)
			s.dab(Color(0.12, 0.13, 0.13), f * Vector3(x + 0.42, 1.42, 0.185), Vector3(0.18, 0.14, 0.01), f.basis)
			s.dab(Color(0.30, 0.31, 0.30), f * Vector3(x + 0.18, 1.25, 0.07), Vector3(0.24, 0.04, 0.04), f.basis)
	for k in 2:
		var x := r.randf_range(-0.45, 0.45) * wide
		if not free.call(x, 2.55, 0.8, 0.55): continue
		s.dab(Color(0.34, 0.35, 0.35), f * Vector3(x, 2.55, 0.04), Vector3(0.70, 0.46, 0.08), f.basis)
		for y in 5: s.dab(Color(0.09, 0.09, 0.09), f * Vector3(x, 2.39 + y * 0.08, 0.085), Vector3(0.60, 0.035, 0.01), f.basis)
	# names, then bills
	for k in 3:
		if r.randf() > 0.62: continue
		var w := r.randf_range(1.7, 3.3)
		var x := r.randf_range(-0.45, 0.45) * wide
		var y := r.randf_range(1.0, 1.7)
		if not free.call(x, y, w, w * 0.5): continue
		var n := r.randi() % 8
		_stick(f, x, y, w, w * 0.5, Vector4((n % 4) / 4.0, 0.5 + (n / 4) / 8.0, 0.25, 0.125), r.randf_range(0.0, 0.5), false, r, r.randf_range(-0.05, 0.07))
	if r.randf() < 0.6:
		var x := r.randf_range(-0.4, 0.2) * wide
		var n := r.randi() % 8
		for k in r.randi_range(3, 7):
			if r.randf() < 0.5: n = r.randi() % 8
			if free.call(x + k * 0.76, 1.55, 0.6, 1.2): _stick(f, x + k * 0.76, 1.55 + r.randf_range(-0.05, 0.05), 0.66, 1.32, Vector4(n / 8.0, 0.75, 0.125, 0.25), r.randf_range(0.0, 1.0), true, r, r.randf_range(-0.04, 0.04))

static func finish(s: Scenery) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/wall_paint.gdshader")
	m.set_shader_parameter("art", Scenery.tex("res://assets/city/grit.png"))
	m.set_shader_parameter("noise_tex", Scenery.noise())
	var quad := QuadMesh.new()
	quad.material = m
	var cells := {}
	for p in paint: cells.get_or_add(Vector2i(floori(p[0].origin.x / 96.0), floori(p[0].origin.z / 96.0)), []).append(p)
	for k in cells:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = cells[k].size()
		for i in cells[k].size():
			mm.set_instance_transform(i, cells[k][i][0])
			mm.set_instance_color(i, cells[k][i][2])
			var c: Vector4 = cells[k][i][1]
			mm.set_instance_custom_data(i, Color(c.x, c.y, c.z, c.w))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visibility_range_end = 150.0
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		s.add_child(n)
	print("GRIT %d painted, %d things on the pavement" % [paint.size(), s.arena.things.filter(func(q): return q[0] in ["bags", "skip", "press", "basket", "works"]).size()])
	paint.clear()

# Scraps blown against the kerbs and into corners
static func scraps(s: Scenery, q: int) -> void:
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var spots: Array = []
	for t in a.things: if t[0] in ["bags", "skip", "basket", "press", "cart", "stand", "bench"]: spots.append([(t[1] as Transform3D).origin, 1.5, 9 if t[0] in ["bags", "skip"] else 4])
	for i in 260: # the gutters
		var way := r.randf() < 0.55
		var e := 1.0 if r.randf() < 0.5 else -1.0
		if way: spots.append([Vector3(City.AVENUES[r.randi() % 6] + e * 4.55, City.Y, r.randf_range(-190, 190)), 0.3, 5, true])
		else:
			var k := r.randi() % 8
			spots.append([Vector3(r.randf_range(-190, 190), City.Y, City.STREETS[k] + e * (City.WIDE[k] - 2.5)), 0.3, 5, false])
	for q2 in spots:
		for k in ceili(q2[2] * [0.5, 0.8, 1.0][q]):
			var p: Vector3 = q2[0] + Vector3(r.randfn(), 0, r.randfn()) * q2[1]
			if q2.size() > 3: p += (Vector3(0, 0, 1) if q2[3] else Vector3(1, 0, 0)) * r.randfn() * 2.2
			if absf(a.height(p.x, p.z) - City.Y) > 0.02 or City.edge(p.x, p.z) > 198.0 or City.PARK.has_point(Vector2(p.x, p.z)): continue
			var turn := Basis(Vector3.UP, r.randf() * TAU)
			match r.randi() % 6:
				0, 1: s.dab(TINTS[r.randi() % 3], p + Vector3(0, 0.012, 0), Vector3(r.randf_range(0.12, 0.30), 0.006, r.randf_range(0.14, 0.24)), turn * Basis(Vector3.RIGHT, r.randf_range(-0.07, 0.07))) # paper, card
				2: s.daub(TINTS[r.randi() % TINTS.size()], Transform3D(turn * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.033, 0.12, 0.033)), p + Vector3(0, 0.033, 0)), Kit.tube(1.0, 1.0, 1.0, 8)) # can
				3: s.daub(Color(0.86, 0.85, 0.80), Transform3D(turn * Basis(Vector3.BACK, 1.45) * Basis.from_scale(Vector3(0.045, 0.11, 0.045)), p + Vector3(0, 0.045, 0)), Kit.tube(1.0, 0.7, 1.0, 8)) # cup
				_: s.dab([Color(0.42, 0.30, 0.13), Color(0.55, 0.36, 0.12), Color(0.30, 0.27, 0.12)][r.randi() % 3], p + Vector3(0, 0.010, 0), Vector3(0.07, 0.004, 0.05), turn) # leaf

static func _bag() -> ArrayMesh: # a tied sack: a ball pulled out of shape
	if CityLook.made.has("sack"): return CityLook.made["sack"]
	var ball := SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 8
	var arr := ball.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var p := v[i] * 2.0
		var a := atan2(p.z, p.x)
		var fold := 1.0 + 0.10 * sin(a * 5.0 + p.y * 2.0) + 0.06 * sin(a * 9.0 - p.y * 5.0)
		p.x *= fold
		p.z *= fold
		p.y = maxf(p.y, -0.62) + (0.45 * smoothstep(0.80, 1.0, p.y))
		if p.y > 0.95: p *= Vector3(0.8, 1.0, 0.8)
		v[i] = p + Vector3(0, 0.62, 0)
	arr[Mesh.ARRAY_VERTEX] = v
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var st := SurfaceTool.new()
	st.create_from(raw, 0)
	st.generate_normals()
	CityLook.made["sack"] = st.commit()
	return CityLook.made["sack"]

# The solid clutter of City._clutter
static func piece(s: Scenery, kind: String, t: Transform3D, z: Vector3, r: RandomNumberGenerator) -> void:
	var b := t.basis
	var black := Kit.shell(Color(0.018, 0.019, 0.022), 0.26, 0.0)
	var card := Kit.shell(Color(0.40, 0.27, 0.15), 0.9, 0.0)
	match kind:
		"bags":
			for k in 9:
				var low := k < 6
				var g := r.randf_range(0.30, 0.44)
				var at := Vector3(r.randf_range(-0.5, 0.5) * (z.x - 0.6), 0.0 if low else 0.38, ((k % 6) / 5.0 - 0.5) * (z.z - 0.5) if low else r.randf_range(-0.3, 0.3) * z.z)
				var m: Material = black if r.randf() < 0.8 else Kit.shell(Color(0.62, 0.64, 0.66), 0.35, 0.0)
				s.put(m, t * Transform3D(Basis.from_euler(Vector3(r.randf_range(-0.25, 0.25), r.randf() * TAU, r.randf_range(-0.25, 0.25))) * Basis.from_scale(Vector3(g, g * r.randf_range(0.75, 1.0), g)), at), _bag())
			for k in 3: s.slab(card, t * Vector3(r.randf_range(-0.2, 0.2), 0.18, r.randf_range(-0.5, 0.5) * z.z), Vector3(0.42, 0.36, 0.5) * r.randf_range(0.7, 1.1), b * Basis(Vector3.UP, r.randf_range(-0.5, 0.5)))
		"skip": # a dumpster
			var c := s.mat("rusty_painted_metal", [Color(0.10, 0.30, 0.20), Color(0.14, 0.24, 0.40), Color(0.45, 0.20, 0.10)][r.randi() % 3], 1.6)
			s.slab(c, t * Vector3(0, 0.62, 0), Vector3(z.x, 0.95, z.z), b)
			for k in 5: s.slab(c, t * Vector3(0, 0.62, (k / 4.0 - 0.5) * (z.z - 0.1)), Vector3(z.x + 0.08, 0.90, 0.07), b)
			for k in [-1, 1]: s.slab(black, t * Vector3(-0.03, 1.15, k * z.z * 0.25), Vector3(z.x * 1.02, 0.05, z.z * 0.48), b * Basis(Vector3.BACK, 0.10 + (0.5 if k == 1 and r.randf() < 0.5 else 0.0)))
			for x in [-1, 1]: for k in [-1, 1]: s.slab(black, t * Vector3(x * 0.35, 0.08, k * z.z * 0.4), Vector3(0.08, 0.16, 0.16), b)
			s.put(black, t * Transform3D(Basis.from_scale(Vector3(0.36, 0.34, 0.36)), Vector3(0.1, 0, z.z / 2 + 0.35)), _bag())
		"press": # newspaper boxes in a row
			for k in 3:
				var c := Kit.shell([Color(0.55, 0.05, 0.03), Color(0.03, 0.14, 0.42), Color(0.75, 0.42, 0.03), Color(0.04, 0.28, 0.14), Color(0.70, 0.69, 0.64)][(r.randi() + k) % 5], 0.45, 0.2)
				var at := Vector3(0, 0, (k - 1) * 0.56)
				s.slab(c, t * (at + Vector3(0, 0.78, 0)), Vector3(0.44, 0.66, 0.46), b)
				s.slab(c, t * (at + Vector3(0, 0.22, 0)), Vector3(0.18, 0.44, 0.20), b)
				s.slab(black, t * (at + Vector3(-0.225, 0.86, 0)), Vector3(0.012, 0.34, 0.36), b)
				s.dab(Color(0.85, 0.84, 0.78), t * (at + Vector3(-0.234, 0.84, 0)), Vector3(0.01, 0.24, 0.28), b)
		"basket": # wire basket, too full
			var wire := Kit.shell(Color(0.05, 0.10, 0.07), 0.5, 0.4)
			for k in 14:
				var g := k * TAU / 14
				s.slab(wire, t * Vector3(cos(g) * 0.29, 0.42, sin(g) * 0.29), Vector3(0.025, 0.84, 0.045), b * Basis(Vector3.UP, -g))
			for y in [0.05, 0.42, 0.84]: s.put(wire, t * Transform3D(Basis.from_scale(Vector3.ONE * 0.31), Vector3(0, y, 0)), Kit.hoop(0.90, 1.0))
			s.put(black, t * Transform3D(Basis.from_scale(Vector3(0.27, 0.62, 0.27)), Vector3(0, 0.02, 0)), _bag())
			for k in 5: s.dab(TINTS[r.randi() % TINTS.size()], t * Vector3(r.randf_range(-0.18, 0.18), 0.86 + r.randf() * 0.08, r.randf_range(-0.18, 0.18)), Vector3(0.14, 0.10, 0.12), Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * 2.0))
		"works": # a hole in the road, fenced off, and nobody working on it
			var pale := Kit.shell(Color(0.80, 0.79, 0.74), 0.7, 0.0)
			var hot := Kit.shell(Color(0.85, 0.20, 0.03), 0.6, 0.0)
			for x in [-1, 1]:
				for y in [0.55, 0.90]:
					for k in 8: s.slab(hot if (k + int(y * 3)) % 2 else pale, t * Vector3(x * z.x / 2, y, (k / 7.0 - 0.5) * (z.z - 0.25)), Vector3(0.05, 0.20, z.z / 8), b)
				for k in [-0.42, 0.42]: s.slab(pale, t * Vector3(x * z.x / 2, 0.52, k * z.z), Vector3(0.08, 1.04, 0.08), b)
				s.slab(Kit.glow(Color(1.0, 0.45, 0.05), 2.5), t * Vector3(x * z.x / 2, 1.10, -0.42 * z.z), Vector3(0.12, 0.14, 0.12), b)
			var dirt := s.mat("concrete_layers_02", Color(0.62, 0.62, 0.60), 3.5)
			for k in 9: s.slab(dirt, t * Vector3(r.randf_range(-0.4, 0.4) * z.x, 0.10, r.randf_range(-0.35, 0.35) * z.z), Vector3(r.randf_range(0.2, 0.6), r.randf_range(0.10, 0.34), r.randf_range(0.2, 0.6)), b * Basis.from_euler(Vector3(r.randf_range(-0.4, 0.4), r.randf() * 3.0, r.randf_range(-0.4, 0.4))))
			for k in 3: cone(s, t * Vector3(r.randf_range(-0.3, 0.3) * z.x, 0, (0.5 if k % 2 else -0.5) * (z.z + 0.5)))

static func cone(s: Scenery, at: Vector3) -> void:
	var hot := Kit.shell(Color(0.85, 0.20, 0.03), 0.6, 0.0)
	s.slab(hot, at + Vector3(0, 0.02, 0), Vector3(0.36, 0.04, 0.36))
	s.put(hot, Transform3D(Basis.from_scale(Vector3(0.13, 0.62, 0.13)), at + Vector3(0, 0.33, 0)), Kit.tube(0.18, 1.0, 1.0, 14))
	s.put(Kit.shell(Color(0.85, 0.85, 0.82), 0.5, 0.0), Transform3D(Basis.from_scale(Vector3(0.095, 0.13, 0.095)), at + Vector3(0, 0.38, 0)), Kit.tube(0.82, 1.0, 1.0, 14))
