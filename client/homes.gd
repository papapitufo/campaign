class_name Homes
extends RefCounted
# Insides of the smaller buildings of Meridian: papered walls, floors, ceilings, curtains, pictures, lamps and furniture,
# different on every storey. What stands where is decided in shared/buildings.gd (_rooms).
const PAPERS := [ # wall above, wall below, woodwork
	[Color(0.87, 0.82, 0.70), Color(0.42, 0.50, 0.44), Color(0.93, 0.91, 0.86)], [Color(0.70, 0.78, 0.82), Color(0.92, 0.91, 0.87), Color(0.95, 0.94, 0.90)], [Color(0.80, 0.52, 0.40), Color(0.80, 0.52, 0.40), Color(0.38, 0.25, 0.16)],
	[Color(0.90, 0.88, 0.84), Color(0.90, 0.88, 0.84), Color(0.55, 0.40, 0.27)], [Color(0.42, 0.52, 0.50), Color(0.30, 0.38, 0.37), Color(0.86, 0.80, 0.68)], [Color(0.86, 0.74, 0.44), Color(0.93, 0.90, 0.82), Color(0.94, 0.92, 0.86)],
	[Color(0.62, 0.42, 0.42), Color(0.36, 0.22, 0.20), Color(0.44, 0.29, 0.18)], [Color(0.92, 0.92, 0.91), Color(0.92, 0.92, 0.91), Color(0.20, 0.20, 0.21)]]
const SHOP_LOOK := {"cafe": [0, 2], "books": [4, 0], "laundry": [1, 2], "gallery": [7, 0], "barber": [1, 2], "bar": [6, 1], "grocer": [5, 3], "workshop": [3, 0]} # wallpaper, floor
const CLOTHS := [Color(0.35, 0.50, 0.55), Color(0.72, 0.44, 0.28), Color(0.46, 0.52, 0.36), Color(0.62, 0.27, 0.25), Color(0.80, 0.70, 0.48), Color(0.40, 0.36, 0.54)]
const OAK := Color(0.62, 0.44, 0.28)
const WALNUT := Color(0.40, 0.26, 0.17)
static var floors := {}

static func ground(kind: int, tone: Color, other := Color(0.85, 0.83, 0.78)) -> ShaderMaterial:
	var k := "%d%s%s" % [kind, tone, other]
	if not floors.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://world/shaders/boards.gdshader")
		m.set_shader_parameter("noise_tex", Scenery.noise())
		m.set_shader_parameter("kind", kind)
		m.set_shader_parameter("tone", tone)
		m.set_shader_parameter("other", other)
		floors[k] = m
	return floors[k]

static func build(s: Scenery) -> void:
	var r := RandomNumberGenerator.new()
	var woods := [ground(0, Color(0.60, 0.46, 0.33)), ground(1, Color(0.50, 0.36, 0.24)), ground(2, Color(0.12, 0.13, 0.14)), ground(3, Color(0.16, 0.30, 0.34)), ground(0, Color(0.42, 0.31, 0.23)), ground(1, Color(0.68, 0.55, 0.40))]
	var warm := Kit.glow(Color(1.0, 0.80, 0.52), 2.4)
	var cold := Kit.glow(Color(0.95, 0.97, 1.0), 2.4)
	var n := 0
	for h in s.arena.houses:
		if h.has("plan") or not h.has("life"): continue
		n += 1
		r.seed = n * 77 + 5
		var t: Transform3D = h.t
		var b := t.basis
		var looks: Array = [] # per storey: [wallpaper, floor]
		for f in h.floors: looks.append(SHOP_LOOK[h.life[0]] if f == 0 else [[0, 1, 3, 4, 5, 2][(n * 5 + f * 3) % 6], [0, 1, 4, 5][(n + f * 3) % 4]])
		var inner := t.affine_inverse()
		for q in h.lining + h.walls:
			var o: Transform3D = q[0]
			var size: Vector3 = q[1]
			var ob := o.basis
			if size == Vector3.ZERO: # doorway in an inner wall
				var c: Color = PAPERS[looks[clampi(int(((inner * o.origin).y + 0.3) / Buildings.H), 0, h.floors - 1)][0]][2]
				for x in [-0.56, 0.56]: s.dab(c, o * Vector3(x, 1.13, 0), Vector3(0.10, 2.26, 0.20), ob)
				s.dab(c, o * Vector3(0, 2.24, 0), Vector3(1.22, 0.11, 0.20), ob)
				continue
			var mid: float = (inner * o.origin).y
			var f := clampi(int(mid / Buildings.H), 0, h.floors - 1)
			var p: Array = PAPERS[looks[f][0]]
			var lo := mid - size.y / 2 - f * Buildings.H
			var hi := lo + size.y
			for face in [-1.0] if size.z > 0.2 else [-1.0, 1.0]: # outer walls have one inside, inner walls two
				var z: float = face * (size.z / 2 + 0.008)
				var strip := func(y0: float, y1: float, c: Color, deep: float) -> void:
					var a := maxf(y0, lo)
					var e := minf(y1, hi)
					if e - a > 0.01: s.dab(c, o * Vector3(0, (a + e) / 2 - (lo + hi) / 2, z + face * deep / 2), Vector3(size.x, e - a, 0.012 + deep), ob)
				strip.call(0.0, 0.96, p[1], 0.0)
				strip.call(0.96, 3.1, p[0], 0.0)
				strip.call(0.03, 0.17, p[2], 0.016)
				if p[0] != p[1]: strip.call(0.94, 1.01, p[2], 0.02)
				strip.call(2.98, 3.08, p[2], 0.03)
				if size.x > 0.95 and size.x < 5.0 and lo < 1.3 and hi > 2.2 and r.randf() < (0.22 if h.life[f] in ["laundry", "grocer", "workshop"] else 0.6): _picture(s, r, o * Transform3D(Basis(Vector3.UP, 0.0 if face > 0 else PI), Vector3(r.randf_range(-0.1, 0.1), 1.68 - (lo + hi) / 2, z)), h.life[f])
		var x0: float = -h.w / 2 + Buildings.T
		var xs := x0 + Buildings.LANE
		var xe: float = h.w / 2 - Buildings.T
		var ze: float = h.d / 2 - Buildings.T
		for f in h.floors:
			var y: float = f * Buildings.H
			var wood: Material = woods[looks[f][1]]
			s.slab(wood, t * Vector3((xs + xe) / 2, y + 0.022 + (0.03 if f == 0 else 0.0), 0), Vector3(xe - xs, 0.03, ze * 2), b)
			if f == 0: s.slab(wood, t * Vector3((x0 + xs) / 2, y + 0.052, 0), Vector3(xs - x0, 0.03, ze * 2), b)
			else:
				s.slab(wood, t * Vector3((x0 + xs) / 2, y + 0.022, (-ze - 1.5) / 2), Vector3(xs - x0, 0.03, ze - 1.5), b)
				s.slab(wood, t * Vector3((x0 + xs) / 2, y + 0.022, (Buildings.RUN + ze) / 2), Vector3(xs - x0, 0.03, ze - Buildings.RUN), b)
			var top := y + Buildings.H - 0.232
			s.dab(Color(0.95, 0.94, 0.91), t * Vector3((xs + xe) / 2, top, 0), Vector3(xe - xs, 0.012, ze * 2), b)
			s.dab(Color(0.95, 0.94, 0.91), t * Vector3((x0 + xs) / 2, top, (-ze - 1.5) / 2), Vector3(xs - x0, 0.012, ze - 1.5), b)
			s.dab(Color(0.95, 0.94, 0.91), t * Vector3((x0 + xs) / 2, top, (Buildings.RUN + ze) / 2), Vector3(xs - x0, 0.012, ze - Buildings.RUN), b)
			for z in [-0.26, 0.24]: # lamps, and a rug under one of them
				var at := Vector3((xs + xe) / 2, top, z * h.d)
				if h.life[f] in ["laundry", "gallery", "grocer", "workshop"]:
					s.dab(Color(0.85, 0.85, 0.84), t * (at - Vector3(0, 0.05, 0)), Vector3(2.4, 0.08, 0.24), b)
					s.slab(cold, t * (at - Vector3(0, 0.095, 0)), Vector3(2.3, 0.02, 0.16), b)
				else:
					var shade: Color = CLOTHS[(n + f) % CLOTHS.size()]
					s.dab(Color(0.15, 0.15, 0.15), t * (at - Vector3(0, 0.25, 0)), Vector3(0.015, 0.5, 0.015), b)
					s.daub(shade, t * Transform3D(Basis.from_scale(Vector3(0.24, 0.20, 0.24)), at - Vector3(0, 0.56, 0)), Kit.tube(0.45, 1.0, 1.0, 18))
					s.slab(warm, t * (at - Vector3(0, 0.64, 0)), Vector3(0.18, 0.05, 0.18), b)
				if h.life[f] in ["living", "bedroom", "studio", "music", "books", "gallery"] and z > 0:
					var c: Color = CLOTHS[(n * 3 + f) % CLOTHS.size()]
					for k in 3: s.dab([c, c.lightened(0.35), c.darkened(0.25)][k], t * Vector3(at.x, y + 0.044 + k * 0.003, z * h.d), Vector3(2.6 - k * 0.35, 0.012, 1.8 - k * 0.35), b)
		for i in range(h.openings[0], h.openings[1]): # curtains
			var o: Transform3D = s.arena.windows[i][0]
			var f := clampi(int((inner * o.origin).y / Buildings.H), 0, h.floors - 1)
			if f == 0 or h.life[f] == "studio": continue
			var c: Color = CLOTHS[(n + f * 2) % CLOTHS.size()].lightened(0.15)
			s.dab(WALNUT, o * Vector3(0, 0.80, -0.20), Vector3(1.9, 0.035, 0.035), o.basis)
			for x in [-1, 1]: for k in 4: s.dab(c.darkened(0.12 * (k % 2)), o * Vector3(x * (0.62 + k * 0.075), -0.12, -0.19 - 0.02 * (k % 2)), Vector3(0.075, 1.82, 0.05), o.basis)

static func _picture(s: Scenery, r: RandomNumberGenerator, o: Transform3D, life: String) -> void: # +Z into the room
	var b := o.basis
	var w := r.randf_range(0.42, 0.78)
	var h := r.randf_range(0.42, 0.72)
	if life == "gallery":
		w = r.randf_range(0.7, 0.85)
		h = r.randf_range(0.8, 1.1)
	s.dab([OAK, WALNUT, Color(0.12, 0.12, 0.12), Color(0.78, 0.62, 0.32)][r.randi() % 4], o * Vector3(0, 0, 0.018), Vector3(w + 0.07, h + 0.07, 0.03), b)
	var base := Color.from_hsv(r.randf(), r.randf_range(0.15, 0.5), r.randf_range(0.6, 0.92))
	s.dab(base, o * Vector3(0, 0, 0.032), Vector3(w, h, 0.012), b)
	for k in r.randi_range(2, 4):
		var q := Vector3(w * r.randf_range(0.2, 0.55), h * r.randf_range(0.15, 0.5), 0.01)
		s.dab(Color.from_hsv(r.randf(), r.randf_range(0.3, 0.75), r.randf_range(0.25, 0.9)), o * Vector3(r.randf_range(-1, 1) * (w - q.x) / 2, r.randf_range(-1, 1) * (h - q.y) / 2, 0.037 + k * 0.002), q, b)

# One piece of furniture. t: on the floor, +X out of the wall behind it, Z along it.
static func piece(s: Scenery, t: Transform3D, z: Vector3, kind: int, r: RandomNumberGenerator) -> void:
	var b := t.basis
	var cloth: Color = CLOTHS[r.randi() % CLOTHS.size()]
	var wood: Color = [OAK, WALNUT, Color(0.88, 0.86, 0.81)][r.randi() % 3]
	var white := Color(0.93, 0.92, 0.90)
	var dark := Color(0.17, 0.17, 0.18)
	var steel := Color(0.70, 0.72, 0.74)
	var back := -z.x / 2
	var box := func(c: Color, at: Vector3, size: Vector3) -> void: s.dab(c, t * at, size, b)
	var soft := func(c: Color, at: Vector3, size: Vector3) -> void: s.daub(c, t * Transform3D(Basis.IDENTITY, at), Kit.block(size, 0.07))
	var pole := func(c: Color, at: Vector3, rad: float, tall: float) -> void: s.daub(c, t * Transform3D(Basis.from_scale(Vector3(rad, tall, rad)), at), Kit.tube(1.0, 1.0, 1.0, 14))
	var seat := func(at: Vector3, face: float) -> void: # a chair looking along `face` on X
		box.call(wood, at + Vector3(0, 0.45, 0), Vector3(0.40, 0.04, 0.40))
		box.call(wood, at + Vector3(-face * 0.18, 0.70, 0), Vector3(0.03, 0.46, 0.38))
		for x in [-0.17, 0.17]: for q in [-0.17, 0.17]: box.call(wood, at + Vector3(x, 0.22, q), Vector3(0.035, 0.44, 0.035))
	match kind:
		Buildings.SOFA:
			soft.call(cloth, Vector3(0.0, 0.24, 0), Vector3(z.x, 0.34, z.z))
			soft.call(cloth, Vector3(back + 0.13, 0.55, 0), Vector3(0.26, 0.56, z.z))
			for q in [-1, 1]: soft.call(cloth.darkened(0.08), Vector3(0.03, 0.42, q * (z.z / 2 - 0.10)), Vector3(z.x - 0.08, 0.42, 0.20))
			for q in [-1, 1]: soft.call(cloth.lightened(0.12), Vector3(0.10, 0.46, q * (z.z / 4 - 0.05)), Vector3(0.62, 0.16, z.z / 2 - 0.24))
			soft.call(CLOTHS[r.randi() % 6].lightened(0.2), Vector3(back + 0.34, 0.68, z.z * 0.27), Vector3(0.14, 0.34, 0.36))
		Buildings.BED:
			box.call(wood, Vector3(0, 0.20, 0), Vector3(z.x, 0.24, z.z))
			box.call(wood, Vector3(back + 0.03, 0.62, 0), Vector3(0.06, 1.0, z.z + 0.06))
			soft.call(white, Vector3(0.02, 0.41, 0), Vector3(z.x - 0.10, 0.22, z.z - 0.06))
			soft.call(cloth, Vector3(0.32, 0.45, 0), Vector3(z.x - 0.68, 0.22, z.z + 0.05))
			for q in [-1, 1]: soft.call(white.darkened(0.04), Vector3(back + 0.36, 0.57, q * 0.34), Vector3(0.36, 0.14, 0.56))
		Buildings.WARDROBE:
			box.call(wood, Vector3(0, z.y / 2, 0), z)
			for q in [-1, 1]:
				box.call(wood.lightened(0.10), Vector3(z.x / 2 + 0.008, z.y / 2 + 0.05, q * z.z * 0.245), Vector3(0.02, z.y - 0.26, z.z * 0.46))
				box.call(Color(0.75, 0.58, 0.30), Vector3(z.x / 2 + 0.03, 1.05, q * 0.05), Vector3(0.025, 0.16, 0.02))
		Buildings.BOOKS, Buildings.BOTTLES:
			box.call(wood.darkened(0.15), Vector3(back + 0.015, z.y / 2, 0), Vector3(0.03, z.y, z.z))
			for q in [-1, 1]: box.call(wood, Vector3(0, z.y / 2, q * (z.z / 2 - 0.02)), Vector3(z.x, z.y, 0.04))
			for k in 6:
				var y := 0.06 + k * (z.y - 0.09) / 5
				box.call(wood, Vector3(0, y, 0), Vector3(z.x, 0.035, z.z))
				if k == 5: continue
				var at := -z.z / 2 + 0.06
				while at < z.z / 2 - 0.10:
					if kind == Buildings.BOOKS:
						var w := r.randf_range(0.025, 0.065)
						var tall := r.randf_range(0.20, 0.32)
						if r.randf() < 0.93: box.call(Color.from_hsv(r.randf(), r.randf_range(0.25, 0.7), r.randf_range(0.25, 0.8)), Vector3(-0.02 + r.randf() * 0.03, y + 0.02 + tall / 2, at + w / 2), Vector3(0.21, tall, w * 0.92))
						at += w
					else:
						pole.call([Color(0.10, 0.30, 0.14), Color(0.55, 0.30, 0.08), Color(0.70, 0.75, 0.72), Color(0.45, 0.08, 0.08), Color(0.85, 0.65, 0.25)][r.randi() % 5], Vector3(0.0, y + 0.13, at + 0.05), 0.036, 0.22)
						at += 0.115
		Buildings.KITCHEN:
			box.call(wood, Vector3(0, 0.45, 0), Vector3(z.x - 0.04, 0.86, z.z))
			box.call(Color(0.30, 0.31, 0.32), Vector3(0.01, 0.91, 0), Vector3(z.x + 0.02, 0.045, z.z + 0.02))
			for k in 4: box.call(wood.lightened(0.10), Vector3(z.x / 2 - 0.01, 0.48, -z.z / 2 + (k + 0.5) * z.z / 4), Vector3(0.03, 0.72, z.z / 4 - 0.03))
			box.call(dark, Vector3(z.x / 2, 0.42, z.z * 0.125), Vector3(0.03, 0.46, z.z / 4 - 0.06))
			for k in 4: pole.call(dark, Vector3(-0.12 + 0.26 * (k % 2), 0.94, z.z * 0.125 - 0.13 + 0.26 * (k / 2)), 0.09, 0.012)
			box.call(steel, Vector3(0, 0.935, -z.z * 0.28), Vector3(0.40, 0.012, 0.52))
			pole.call(steel, Vector3(-0.22, 1.06, -z.z * 0.28), 0.014, 0.26)
			box.call(wood.lightened(0.05), Vector3(back + 0.17, 1.86, -z.z * 0.2), Vector3(0.34, 0.62, z.z * 0.58))
			pole.call(Color(0.80, 0.25, 0.18), Vector3(0.02, 1.02, z.z * 0.18), 0.10, 0.15)
		Buildings.TABLE, Buildings.ROUND:
			var flat: bool = kind == Buildings.TABLE
			if flat:
				box.call(wood, Vector3(0, 0.74, 0), Vector3(0.80, 0.045, z.z))
				for x in [-0.34, 0.34]: for q in [-1, 1]: box.call(wood, Vector3(x, 0.36, q * (z.z / 2 - 0.08)), Vector3(0.06, 0.72, 0.06))
			else:
				pole.call(white, Vector3(0, 0.74, 0), 0.36, 0.035)
				pole.call(dark, Vector3(0, 0.37, 0), 0.03, 0.72)
				pole.call(dark, Vector3(0, 0.02, 0), 0.22, 0.03)
			for x in [-1, 1]: for q in ([-1, 1] if flat else [0]): seat.call(Vector3(x * (0.62 if flat else 0.46), 0, q * z.z * 0.24), -x)
			pole.call(white, Vector3(0.08, 0.80, 0.10), 0.04, 0.09)
			pole.call(cloth, Vector3(-0.05, 0.84, -0.12), 0.05, 0.18)
		Buildings.TV:
			box.call(wood, Vector3(0, 0.24, 0), Vector3(z.x, 0.42, z.z))
			box.call(dark, Vector3(-0.05, 0.86, 0), Vector3(0.05, 0.68, 1.16))
			s.slab(Kit.glow(Color(0.30, 0.45, 0.62), 0.7) if r.randf() < 0.5 else Kit.shell(Color(0.01, 0.012, 0.015), 0.12, 0.2), t * Vector3(-0.022, 0.86, 0), Vector3(0.01, 0.62, 1.10), b)
		Buildings.WASHERS:
			for k in 3:
				var q := (k - 1) * z.z / 3
				box.call(white, Vector3(0, z.y / 2, q), Vector3(z.x, z.y, z.z / 3 - 0.03))
				s.daub(steel, t * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.23, 0.05, 0.23)), Vector3(z.x / 2, 0.46, q)), Kit.tube(1.0, 1.0, 1.0, 22))
				s.daub(Color(0.16, 0.24, 0.30), t * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.18, 0.07, 0.18)), Vector3(z.x / 2, 0.46, q)), Kit.tube(1.0, 1.0, 1.0, 22))
				box.call(Color(0.30, 0.45, 0.60), Vector3(z.x / 2 + 0.005, 0.83, q), Vector3(0.015, 0.10, 0.44))
				box.call(steel, Vector3(back + 0.33, z.y + 0.42, q), Vector3(z.x - 0.05, 0.80, z.z / 3 - 0.03))
		Buildings.FOLDING:
			box.call(white, Vector3(0, 0.87, 0), Vector3(z.x, 0.05, z.z))
			for x in [-1, 1]: for q in [-1, 1]: box.call(steel, Vector3(x * (z.x / 2 - 0.05), 0.43, q * (z.z / 2 - 0.05)), Vector3(0.04, 0.86, 0.04))
			for k in 5: box.call(CLOTHS[r.randi() % 6].lightened(r.randf() * 0.3), Vector3(r.randf_range(-0.15, 0.15), 0.95 + 0.03 * (k % 2), -z.z / 2 + 0.25 + k * 0.30), Vector3(0.34, 0.12 + 0.06 * (k % 2), 0.24))
		Buildings.TILL:
			box.call(wood, Vector3(0, 0.50, 0), Vector3(z.x * 0.86, 1.0, z.z))
			for k in 4: box.call(wood.lightened(0.08), Vector3(z.x * 0.43 + 0.012, 0.52, -z.z / 2 + (k + 0.5) * z.z / 4), Vector3(0.02, 0.74, z.z / 4 - 0.08))
			box.call(Color(0.86, 0.83, 0.77), Vector3(0, 1.05, 0), Vector3(z.x + 0.06, 0.06, z.z + 0.08))
			box.call(dark, Vector3(-0.05, 1.20, z.z * 0.30), Vector3(0.30, 0.24, 0.34))
			box.call(steel, Vector3(-0.04, 1.27, -z.z * 0.24), Vector3(0.42, 0.40, 0.58))
			for k in 3: pole.call(white, Vector3(-0.08 + k * 0.08, 1.51, -z.z * 0.24 + 0.12 * (k - 1)), 0.035, 0.08)
		Buildings.PLINTH:
			box.call(white, Vector3(0, 0.50, 0), Vector3(0.52, 1.0, 0.52))
			var bronze := Color.from_hsv(r.randf(), 0.45, 0.65)
			match r.randi() % 3:
				0: for k in 4: s.daub(bronze, t * Transform3D(Basis.from_euler(Vector3(k * 0.8, k * 1.3, 0)), Vector3(0, 1.14 + k * 0.13, 0)), Kit.hoop(0.10, 0.17))
				1: for k in 4: s.dab(bronze.lightened(k * 0.1), t * Vector3(0, 1.08 + k * 0.15, 0), Vector3(0.30 - k * 0.05, 0.13, 0.30 - k * 0.05), b * Basis(Vector3.UP, k * 0.45))
				2:
					s.daub(bronze, t * Transform3D(Basis.from_scale(Vector3.ONE * 0.42), Vector3(0, 1.22, 0)), CityLook._ball())
					s.daub(bronze.darkened(0.3), t * Transform3D(Basis.from_scale(Vector3.ONE * 0.24), Vector3(0.05, 1.50, 0)), CityLook._ball())
		Buildings.CHAIR:
			pole.call(steel, Vector3(0, 0.03, 0), 0.30, 0.05)
			pole.call(steel, Vector3(0, 0.26, 0), 0.05, 0.44)
			soft.call(cloth, Vector3(0, 0.54, 0), Vector3(0.56, 0.16, 0.56))
			soft.call(cloth, Vector3(-0.27, 0.90, 0), Vector3(0.13, 0.62, 0.50))
			for q in [-1, 1]: box.call(steel, Vector3(0.02, 0.76, q * 0.31), Vector3(0.42, 0.05, 0.07))
			box.call(steel, Vector3(0.40, 0.20, 0), Vector3(0.10, 0.04, 0.40))
		Buildings.POOL:
			box.call(WALNUT, Vector3(0, 0.70, 0), Vector3(z.x, 0.24, z.z))
			box.call(Color(0.06, 0.34, 0.22), Vector3(0, 0.825, 0), Vector3(z.x - 0.20, 0.02, z.z - 0.20))
			for x in [-1, 1]: for q in [-1, 1]: box.call(WALNUT.darkened(0.2), Vector3(x * (z.x / 2 - 0.16), 0.29, q * (z.z / 2 - 0.18)), Vector3(0.14, 0.58, 0.14))
			for k in 9: s.daub(Color.from_hsv(k / 9.0, 0.8, 0.85) if k else white, t * Transform3D(Basis.from_scale(Vector3.ONE * 0.06), Vector3(r.randf_range(-0.45, 0.45), 0.865, r.randf_range(-0.9, 0.9))), CityLook._ball())
			s.dab(OAK, t * Vector3(0.1, 0.86, 0.3), Vector3(0.02, 0.02, 1.4), b * Basis(Vector3.UP, 0.5))
		Buildings.EASEL:
			for q in [-1, 1]: s.dab(OAK, t * Vector3(0.05, 0.78, q * 0.22), Vector3(0.035, 1.6, 0.035), b * Basis.from_euler(Vector3(q * -0.09, 0, 0.12)))
			s.dab(OAK, t * Vector3(-0.20, 0.72, 0), Vector3(0.035, 1.5, 0.035), b * Basis(Vector3.BACK, -0.24))
			box.call(OAK, Vector3(0.13, 0.72, 0), Vector3(0.08, 0.04, 0.62))
			_picture(s, r, t * Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, -0.12), Vector3(0.12, 1.12, 0)), "gallery")
		Buildings.PIANO:
			box.call(Color(0.10, 0.07, 0.055), Vector3(back + 0.17, z.y / 2, 0), Vector3(0.34, z.y, z.z))
			box.call(Color(0.10, 0.07, 0.055), Vector3(0.10, 0.62, 0), Vector3(z.x - 0.22, 0.16, z.z))
			box.call(white, Vector3(0.17, 0.71, 0), Vector3(0.16, 0.02, z.z - 0.12))
			for k in 20: if k % 7 not in [2, 6]: box.call(dark, Vector3(0.13, 0.725, -z.z / 2 + 0.12 + k * (z.z - 0.24) / 19), Vector3(0.09, 0.015, 0.022))
			box.call(white.darkened(0.05), Vector3(back + 0.37, 1.02, 0), Vector3(0.02, 0.26, 0.40))
			for q in [-1, 1]: box.call(Color(0.10, 0.07, 0.055), Vector3(0.24, 0.27, q * (z.z / 2 - 0.05)), Vector3(0.07, 0.54, 0.07))
		Buildings.CRATES: # slanted trays of fruit
			for q in 3:
				var hue := [Color(0.85, 0.28, 0.15), Color(0.92, 0.68, 0.18), Color(0.42, 0.62, 0.20), Color(0.55, 0.20, 0.38), Color(0.90, 0.48, 0.14)][r.randi() % 5] as Color
				var c := (q - 1) * z.z / 3
				box.call(OAK, Vector3(0, 0.32, c), Vector3(z.x - 0.06, 0.62, z.z / 3 - 0.03))
				box.call(OAK.lightened(0.2), Vector3(0, 0.70, c), Vector3(z.x, 0.16, z.z / 3 - 0.02))
				for k in 20: s.daub(hue.lightened(r.randf() * 0.15), t * Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(0.11, 0.14)), Vector3(-z.x / 2 + 0.11 + (k % 5) * 0.17, 0.79 + r.randf() * 0.03, c - 0.17 + (k / 5) * 0.115)), CityLook._ball())
