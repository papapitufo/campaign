class_name StockLook
extends RefCounted
# How the furnishings of shared/stock.gd look, and the kitchens and tables of the restaurants. Every piece: +Z is its front, X its length.
const OAK := Color(0.62, 0.44, 0.28)
const WALNUT := Color(0.36, 0.23, 0.15)
const DARK := Color(0.12, 0.12, 0.13)
const STEEL := Color(0.70, 0.72, 0.74)
const WHITE := Color(0.92, 0.91, 0.88)
const GOLD := Color(0.93, 0.78, 0.45)
const GREEN := Color(0.16, 0.36, 0.16)
const TITLES := ["HUMANS:\nAN OWNER'S\nGUIDE", "ASK YOUR\nBARISTA\nABOUT SLEEP", "STAFF ARE\nWARM TO\nTHE TOUCH", "EMPLOYEE\nOF THE MONTH:\nGREG (HUMAN)", "NO HUMANS\nWERE REBOOTED\nTODAY", "WE LOVE\nOUR HUMANS\nPLEASE TIP"]

static func piece(s: Scenery, h: Dictionary, kind: String, o: Transform3D, z: Vector3, die: int, r: RandomNumberGenerator, glass: Material) -> bool:
	var b := o.basis
	var tones := VenuesLook.tones(h)
	var c: Color = tones[0] if not tones.is_empty() else ([Color(0.10, 0.30, 0.42), Color(0.55, 0.16, 0.12), Color(0.14, 0.36, 0.26), Color(0.62, 0.40, 0.10)][h.brand % 4] as Color)
	var cloth: Color = [c.lightened(0.12), Color(0.35, 0.50, 0.55), Color(0.72, 0.44, 0.28), Color(0.46, 0.52, 0.36), Color(0.62, 0.27, 0.25)][die % 5]
	var wood: Color = OAK if h.brand % 2 else WALNUT
	var warm := Kit.glow(Color(1.0, 0.78, 0.48), 2.4)
	var pole := Kit.tube(1.0, 1.0, 1.0, 16)
	var ball := CityLook._ball()
	var box := func(col: Color, at: Vector3, size: Vector3) -> void: s.dab(col, o * at, size, b)
	var soft := func(col: Color, at: Vector3, size: Vector3) -> void: s.daub(col, o * Transform3D(Basis.IDENTITY, at), Kit.block(size, 0.07))
	var rod := func(col: Color, at: Vector3, rad: float, tall: float) -> void: s.daub(col, o * Transform3D(Basis.from_scale(Vector3(rad, tall, rad)), at), pole)
	var leafs := func(at: Vector3, wide: float, tall: float, n: int) -> void: # a fan of long leaves
		for k in n: s.daub(GREEN.lightened(0.10 * (k % 3)), o * Transform3D(Basis(Vector3.UP, k * 2.4) * Basis(Vector3.RIGHT, 0.35 + 0.12 * (k % 4)) * Basis.from_scale(Vector3(wide * 0.32, tall, 0.03)), at + Basis(Vector3.UP, k * 2.4) * Vector3(0, tall * 0.42, tall * 0.20)), ball)
	var chair := func(at: Vector3, face: float, col: Color) -> void: # looks along face on Z
		soft.call(col, at + Vector3(0, 0.45, 0), Vector3(0.42, 0.07, 0.42))
		box.call(wood, at + Vector3(0, 0.72, -face * 0.19), Vector3(0.40, 0.44, 0.035))
		for x in [-0.17, 0.17]: for q in [-0.17, 0.17]: box.call(wood, at + Vector3(x, 0.21, q), Vector3(0.035, 0.42, 0.035))
	var plate := func(at: Vector3) -> void: # what a robot eats: washers, oil and the odd battery
		rod.call(WHITE, at + Vector3(0, 0.012, 0), 0.12, 0.018)
		match r.randi() % 4:
			0: for k in 5: s.daub(STEEL, o * Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf() * 3, 0)).scaled(Vector3.ONE * 0.13), at + Vector3(r.randf_range(-0.05, 0.05), 0.035, r.randf_range(-0.05, 0.05))), Kit.hoop(0.14, 0.30))
			1: for k in 4: s.dab(Color(0.85, 0.55, 0.15), o * (at + Vector3(-0.045 + k * 0.03, 0.04, 0)), Vector3(0.022, 0.03, 0.09), b)
			2: s.daub(Color(0.20, 0.45, 0.20), o * Transform3D(Basis.from_scale(Vector3(0.14, 0.09, 0.14)), at + Vector3(0, 0.04, 0)), ball)
	match kind:
		"couch":
			soft.call(cloth, Vector3(0, 0.25, 0.02), Vector3(z.x, 0.34, z.z - 0.06))
			soft.call(cloth, Vector3(0, 0.56, -z.z / 2 + 0.13), Vector3(z.x, 0.54, 0.24))
			for x in [-1, 1]:
				soft.call(cloth.darkened(0.1), Vector3(x * (z.x / 2 - 0.10), 0.42, 0.02), Vector3(0.20, 0.44, z.z - 0.08))
				soft.call(cloth.lightened(0.10), Vector3(x * (z.x / 4 - 0.05), 0.46, 0.08), Vector3(z.x / 2 - 0.24, 0.15, 0.60))
			soft.call(GOLD if die % 2 else WHITE, Vector3(z.x * 0.28, 0.68, -0.10), Vector3(0.36, 0.34, 0.14))
		"armchair", "lounge":
			var n := [-1, 1] if kind == "lounge" else [0]
			for x in n:
				var at := Vector3(x * 0.86, 0, 0)
				var turn := Basis(Vector3.UP, -x * PI / 2)
				for q in [[Vector3(0, 0.27, 0.02), Vector3(0.72, 0.30, 0.72)], [Vector3(0, 0.60, -0.31), Vector3(0.72, 0.56, 0.17)], [Vector3(-0.33, 0.44, 0.02), Vector3(0.14, 0.34, 0.68)], [Vector3(0.33, 0.44, 0.02), Vector3(0.14, 0.34, 0.68)]]: s.daub(cloth, o * Transform3D(turn, at) * Transform3D(Basis.IDENTITY, q[0]), Kit.block(q[1], 0.06))
			if kind == "lounge":
				box.call(c.darkened(0.2), Vector3(0, 0.012, 0), Vector3(z.x + 0.3, 0.014, z.z + 0.3))
				box.call(c.lightened(0.25), Vector3(0, 0.017, 0), Vector3(z.x + 0.1, 0.014, z.z + 0.1))
				rod.call(wood, Vector3(0, 0.40, 0), 0.34, 0.04)
				rod.call(DARK, Vector3(0, 0.20, 0), 0.05, 0.38)
				for k in 2: box.call([Color(0.75, 0.25, 0.18), Color(0.20, 0.40, 0.55)][k], Vector3(0.08 - 0.16 * k, 0.43 + 0.012 * k, 0.06), Vector3(0.20, 0.014, 0.27))
		"bookcase":
			box.call(wood.darkened(0.15), Vector3(0, z.y / 2, -z.z / 2 + 0.015), Vector3(z.x, z.y, 0.03))
			for x in [-1, 1]: box.call(wood, Vector3(x * (z.x / 2 - 0.02), z.y / 2, 0), Vector3(0.04, z.y, z.z))
			for k in 6:
				var y := 0.06 + k * (z.y - 0.09) / 5
				box.call(wood, Vector3(0, y, 0), Vector3(z.x, 0.035, z.z))
				var at := -z.x / 2 + 0.06
				while k < 5 and at < z.x / 2 - 0.12:
					var w := r.randf_range(0.03, 0.09)
					var tall := r.randf_range(0.20, 0.32)
					if r.randf() < 0.9: box.call(Color.from_hsv(r.randf(), r.randf_range(0.25, 0.7), r.randf_range(0.3, 0.8)), Vector3(at + w / 2, y + 0.02 + tall / 2, 0.0), Vector3(w * 0.92, tall, 0.22))
					at += w
		"tallplant":
			s.daub([WHITE, c, Color(0.70, 0.42, 0.28), DARK][die % 4], o * Transform3D(Basis.from_scale(Vector3(0.24, 0.48, 0.24)), Vector3(0, 0.24, 0)), Kit.tube(1.0, 0.72, 1.0, 20))
			rod.call(Color(0.12, 0.08, 0.05), Vector3(0, 0.47, 0), 0.21, 0.02)
			if die % 2: leafs.call(Vector3(0, 0.45, 0), 0.5, 1.0, 11)
			else:
				rod.call(Color(0.32, 0.22, 0.14), Vector3(0, 0.85, 0), 0.022, 0.8)
				leafs.call(Vector3(0, 1.05, 0), 0.42, 0.55, 12)
		"cooler":
			box.call(WHITE, Vector3(0, 0.47, 0), Vector3(0.34, 0.94, 0.34))
			for x in [-1, 1]: box.call([Color(0.2, 0.4, 0.9), Color(0.85, 0.2, 0.15)][(x + 1) / 2], Vector3(x * 0.07, 0.80, 0.18), Vector3(0.04, 0.04, 0.05))
			s.daub(Color(0.90, 0.58, 0.12) if die % 2 else Color(0.45, 0.68, 0.80), o * Transform3D(Basis.from_scale(Vector3(0.135, 0.36, 0.135)), Vector3(0, 1.14, 0)), pole) # oil, or water for the staff
		"copier":
			soft.call(Color(0.80, 0.80, 0.78), Vector3(0, 0.46, 0), Vector3(z.x * 0.72, 0.90, z.z))
			box.call(DARK, Vector3(0, 0.94, 0), Vector3(z.x * 0.70, 0.05, z.z * 0.9))
			soft.call(Color(0.70, 0.71, 0.70), Vector3(0, 1.02, -0.03), Vector3(z.x * 0.68, 0.12, z.z * 0.8))
			for y in 3: box.call(Color(0.62, 0.62, 0.60), Vector3(0, 0.18 + y * 0.18, z.z / 2 + 0.005), Vector3(z.x * 0.62, 0.15, 0.02))
			box.call(WHITE, Vector3(z.x * 0.44, 0.72, 0), Vector3(0.22, 0.03, 0.34))
			s.slab(Kit.glow(Color(0.35, 0.80, 0.50), 1.2), o * Vector3(0.2, 0.99, z.z * 0.42), Vector3(0.14, 0.02, 0.06), b)
		"meeting":
			soft.call(wood, Vector3(0, z.y - 0.03, 0), Vector3(z.x, 0.07, 1.0))
			for x in [-1, 1]: box.call(DARK, Vector3(x * z.x * 0.3, 0.36, 0), Vector3(0.10, 0.70, 0.6))
			for x in 3: for q in [-1, 1]: chair.call(Vector3((x - 1) * 0.92, 0, q * 0.72), -q, DARK)
			for x in 3: box.call(WHITE, Vector3((x - 1) * 0.9 + 0.1, z.y + 0.012, 0.26 - 0.5 * (x % 2)), Vector3(0.21, 0.01, 0.29))
			rod.call(c, Vector3(0, z.y + 0.10, 0), 0.05, 0.18)
		"fourtop", "lowtable":
			if kind == "fourtop":
				soft.call(WHITE if h.plan == "diner" else wood, Vector3(0, z.y - 0.025, 0), Vector3(1.25, 0.05, 0.80))
				rod.call(STEEL, Vector3(0, 0.36, 0), 0.05, 0.70)
				rod.call(STEEL, Vector3(0, 0.02, 0), 0.30, 0.03)
				for x in [-0.35, 0.35]: for q in [-1, 1]: chair.call(Vector3(x, 0, q * 0.72), -q, c if h.plan == "diner" else DARK)
			else:
				box.call(Color(0.74, 0.68, 0.46), Vector3(0, 0.010, 0), Vector3(1.9, 0.014, 2.2)) # straw mats
				for x in [-1, 1]: box.call(Color(0.14, 0.24, 0.16), Vector3(x * 0.92, 0.013, 0), Vector3(0.07, 0.014, 2.2))
				soft.call(WALNUT, Vector3(0, z.y - 0.03, 0), Vector3(1.25, 0.06, 0.80))
				for x in [-1, 1]: for q in [-1, 1]: box.call(WALNUT, Vector3(x * 0.52, 0.18, q * 0.30), Vector3(0.07, 0.36, 0.07))
				for x in [-0.35, 0.35]: for q in [-1, 1]: soft.call(c.lightened(0.1) if q > 0 else Color(0.80, 0.56, 0.20), Vector3(x, 0.08, q * 0.72), Vector3(0.50, 0.12, 0.50))
			for x in [-0.32, 0.32]: for q in [-1, 1]: if r.randf() < 0.75: plate.call(Vector3(x, z.y, q * 0.22))
			for k in 3: rod.call([Color(0.80, 0.12, 0.08), Color(0.90, 0.72, 0.15), DARK][k], Vector3(-0.08 + k * 0.08, z.y + 0.07, 0), 0.026, 0.14)
		"cloth": # a table for two: white, or checked in the trattoria
			var linen: Color = Color(0.94, 0.93, 0.90)
			box.call(linen, Vector3(0, z.y - 0.01, 0), Vector3(0.86, 0.02, 0.86))
			for k in 4:
				var f := b * Basis(Vector3.UP, k * PI / 2)
				s.dab(linen.darkened(0.06), o * (Basis(Vector3.UP, k * PI / 2) * Vector3(0, z.y - 0.16, 0.43)), Vector3(0.86, 0.30, 0.012), f)
			if h.plan == "trattoria":
				for x in 4: for q in 4: if (x + q) % 2: box.call(Color(0.75, 0.12, 0.10), Vector3((x - 1.5) * 0.215, z.y + 0.002, (q - 1.5) * 0.215), Vector3(0.215, 0.004, 0.215))
			rod.call(DARK, Vector3(0, 0.36, 0), 0.05, 0.70)
			rod.call(DARK, Vector3(0, 0.02, 0), 0.26, 0.03)
			for q in [-1, 1]:
				chair.call(Vector3(0, 0, q * 0.72), -q, c)
				plate.call(Vector3(0, z.y, q * 0.24))
				for x in [-1, 1]: box.call(STEEL, Vector3(x * 0.17, z.y + 0.008, q * 0.24), Vector3(0.018, 0.008, 0.17))
				rod.call(Color(0.80, 0.86, 0.88), Vector3(0.24, z.y + 0.08, q * 0.10), 0.028, 0.15)
			rod.call(Color(0.12, 0.28, 0.12), Vector3(-0.28, z.y + 0.13, 0.0), 0.035, 0.26)
			s.slab(warm, o * Vector3(0, z.y + 0.08, 0), Vector3(0.05, 0.07, 0.05), b)
			rod.call(GOLD, Vector3(0, z.y + 0.03, 0), 0.05, 0.05)
		"kiosk": # an island with something to sell
			box.call(c, Vector3(0, 0.42, 0), Vector3(z.x, 0.84, z.z))
			box.call(WHITE, Vector3(0, 0.87, 0), Vector3(z.x + 0.08, 0.06, z.z + 0.08))
			for x in [-1, 1]: for q in [-1, 1]: box.call(GOLD, Vector3(x * (z.x / 2 - 0.05), 1.6, q * (z.z / 2 - 0.05)), Vector3(0.04, 1.5, 0.04))
			box.call(c, Vector3(0, 2.36, 0), Vector3(z.x + 0.1, 0.26, z.z + 0.1))
			for q in [-1, 1]: s._sign(o * Transform3D(Basis(Vector3.UP, 0.0 if q > 0 else PI), Vector3(0, 2.36, q * (z.z / 2 + 0.06))), ["SCENTED OILS", "ANTENNA BAR", "HUMAN TREATS", "PHONE CASES*", "POLISH & SHINE"][die % 5], GOLD * 0.6, 0.0030, false, 26.0)
			for x in 6: for q in 2: rod.call(Color.from_hsv(fmod(x * 0.13 + die * 0.07, 1.0), 0.6, 0.85), Vector3(-z.x / 2 + 0.22 + x * 0.29, 1.02 + 0.05 * (x % 2), -0.22 + q * 0.44), 0.06, 0.24 + 0.10 * (x % 2))
		"clothes":
			for x in [-1, 1]:
				box.call(STEEL, Vector3(x * (z.x / 2 - 0.04), 0.72, 0), Vector3(0.035, 1.44, 0.035))
				box.call(STEEL, Vector3(x * (z.x / 2 - 0.04), 0.03, 0), Vector3(0.05, 0.05, z.z))
			box.call(STEEL, Vector3(0, 1.43, 0), Vector3(z.x, 0.035, 0.035))
			for k in 12:
				var hue := Color.from_hsv(fmod(die * 0.13 + (k / 4) * 0.21, 1.0), 0.45, 0.55 + 0.1 * (k % 3))
				s.daub(hue, o * Transform3D(Basis.IDENTITY, Vector3(-z.x / 2 + 0.16 + k * 0.117, 1.02 - 0.06 * (k % 3), 0)), Kit.block(Vector3(0.075, 0.70 + 0.10 * (k % 3), 0.46), 0.03))
		"mannequins":
			box.call(WHITE, Vector3(0, z.y / 2, 0), z)
			box.call(c, Vector3(0, z.y + 0.004, 0), Vector3(z.x - 0.1, 0.01, z.z - 0.1))
			for k in 3: # tailor's busts for robots of three builds
				var x := (k - 1) * 0.55
				var hue := Color.from_hsv(fmod(die * 0.17 + k * 0.3, 1.0), 0.50, 0.62)
				rod.call(GOLD, Vector3(x, z.y + 0.45, 0), 0.02, 0.9)
				rod.call(GOLD, Vector3(x, z.y + 0.02, 0), 0.15, 0.03)
				s.daub(hue, o * Transform3D(Basis.IDENTITY, Vector3(x, z.y + 1.12, 0)), Kit.block(Vector3(0.36 + 0.05 * k, 0.56, 0.22), 0.08))
				s.daub(hue.darkened(0.25), o * Transform3D(Basis.from_scale(Vector3(0.17, 0.34, 0.15)), Vector3(x, z.y + 0.78, 0)), Kit.tube(0.8, 1.3, 1.0, 18))
				if k != 1: rod.call(hue.lightened(0.3), Vector3(x, z.y + 1.52, 0), 0.10, 0.12)
				else: s.daub(WHITE, o * Transform3D(Basis.from_scale(Vector3.ONE * 0.26), Vector3(x, z.y + 1.56, 0)), ball)
		"lockers":
			var n := int(z.x / 0.5)
			for k in n:
				var x := -z.x / 2 + (k + 0.5) * z.x / n
				box.call(c.lerp(STEEL, 0.55), Vector3(x, z.y / 2, 0), Vector3(z.x / n - 0.02, z.y, z.z))
				for y in 4: box.call(DARK, Vector3(x, z.y - 0.22 - y * 0.05, z.z / 2 + 0.004), Vector3(0.22, 0.015, 0.01))
				box.call(DARK, Vector3(x + 0.16, z.y * 0.52, z.z / 2 + 0.01), Vector3(0.03, 0.12, 0.03))
		"weights":
			box.call(DARK, Vector3(0, 0.02, 0), Vector3(z.x, 0.035, z.z))
			box.call(c, Vector3(0, 0.44, 0.1), Vector3(0.32, 0.09, 1.1))
			for q in [-0.35, 0.5]: box.call(STEEL, Vector3(0, 0.20, q), Vector3(0.30, 0.40, 0.05))
			for x in [-1, 1]: box.call(STEEL, Vector3(x * 0.42, 0.56, -0.42), Vector3(0.06, 1.1, 0.06))
			s.daub(STEEL, o * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.018, z.x, 0.018)), Vector3(0, 1.10, -0.40)), pole)
			for x in [-1, 1]: for k in 2: s.daub(DARK if k else c, o * Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.24 - k * 0.05, 0.05, 0.24 - k * 0.05)), Vector3(x * (0.62 + k * 0.08), 1.10, -0.40)), pole)
		"jukebox":
			soft.call(WALNUT, Vector3(0, 0.62, 0), Vector3(z.x * 0.86, 1.24, z.z * 0.9))
			s.daub(WALNUT, o * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(z.x * 0.43, z.z * 0.9, 0.36)), Vector3(0, 1.20, 0)), pole)
			for k in 3: s.slab(Kit.glow([Color(1.0, 0.45, 0.10), Color(0.95, 0.12, 0.35), Color(0.25, 0.85, 0.60)][k], 1.8), o * Vector3(0, 0.85, z.z * 0.45 + 0.01), Vector3(z.x * (0.78 - k * 0.13), 1.05 - k * 0.14, 0.012 + k * 0.006), b)
			box.call(DARK, Vector3(0, 0.98, z.z * 0.45 + 0.035), Vector3(z.x * 0.42, 0.55, 0.02))
			for k in 6: box.call(WHITE, Vector3(-0.12 + (k % 3) * 0.12, 0.90 + (k / 3) * 0.18, z.z * 0.45 + 0.05), Vector3(0.09, 0.12, 0.01))
			box.call(GOLD, Vector3(0, 0.36, z.z * 0.45 + 0.02), Vector3(z.x * 0.6, 0.26, 0.03))
		"popcorn":
			box.call(Color(0.72, 0.08, 0.06), Vector3(0, 0.40, 0), Vector3(z.x, 0.80, z.z))
			for x in [-1, 1]: for q in [-1, 1]: box.call(GOLD, Vector3(x * (z.x / 2 - 0.03), 1.18, q * (z.z / 2 - 0.03)), Vector3(0.05, 0.78, 0.05))
			s.put(glass, o * Transform3D(Basis.from_scale(Vector3(z.x - 0.08, 0.74, z.z - 0.08)), Vector3(0, 1.18, 0)))
			for k in 24: s.daub(Color(0.97, 0.90, 0.62), o * Transform3D(Basis.from_scale(Vector3.ONE * r.randf_range(0.09, 0.14)), Vector3(r.randf_range(-0.32, 0.32), 0.86 + r.randf() * 0.16, r.randf_range(-0.22, 0.22))), ball)
			box.call(Color(0.72, 0.08, 0.06), Vector3(0, 1.66, 0), Vector3(z.x + 0.08, 0.20, z.z + 0.08))
			s._sign(o * Transform3D(Basis.IDENTITY, Vector3(0, 1.66, z.z / 2 + 0.05)), "POP RIVETS", Color(0.9, 0.7, 0.3), 0.0026, false, 24.0)
		"stand": # a poster on a foot
			for x in [-1, 1]: box.call(DARK, Vector3(x * 0.30, 0.85, 0), Vector3(0.03, 1.7, 0.03))
			box.call(DARK, Vector3(0, 0.03, 0), Vector3(z.x, 0.04, z.z))
			box.call([c, Color(0.80, 0.52, 0.12), Color(0.12, 0.34, 0.40)][die % 3], Vector3(0, 1.15, 0), Vector3(0.60, 1.0, 0.02))
			s._sign(o * Transform3D(Basis.IDENTITY, Vector3(0, 1.20, 0.013)), TITLES[die % TITLES.size()], Color(0.55, 0.54, 0.50), 0.0011, false, 18.0)
		"gallerybench":
			soft.call(cloth, Vector3(0, 0.40, 0), Vector3(z.x, 0.13, z.z))
			for x in [-1, 1]: box.call(DARK, Vector3(x * z.x * 0.38, 0.17, 0), Vector3(0.06, 0.34, z.z * 0.8))
		"suitcases":
			soft.call(Color(0.42, 0.24, 0.12), Vector3(-0.1, 0.28, 0), Vector3(0.68, 0.50, 0.24))
			for x in [-0.28, 0.08]: box.call(GOLD, Vector3(x, 0.28, 0), Vector3(0.05, 0.51, 0.25))
			box.call(DARK, Vector3(-0.1, 0.56, 0), Vector3(0.18, 0.04, 0.04))
			soft.call(c, Vector3(0.30, 0.20, 0.10), Vector3(0.26, 0.38, 0.36))
		"deskpair": # a desk behind a low screen, with everything that gathers on one
			box.call(c.lerp(Color(0.5, 0.52, 0.53), 0.5), Vector3(0, z.y / 2, -z.z / 2 + 0.04), Vector3(z.x, z.y, 0.06))
			box.call(Color(0.74, 0.63, 0.50), Vector3(0, 0.74, -0.42), Vector3(z.x - 0.1, 0.045, 0.78))
			for x in [-1, 1]: box.call(DARK, Vector3(x * (z.x / 2 - 0.10), 0.37, -0.42), Vector3(0.04, 0.74, 0.68))
			box.call(Color(0.62, 0.62, 0.60), Vector3(0.58, 0.33, -0.38), Vector3(0.38, 0.62, 0.55))
			for x in ([0] if die % 3 else [-0.32, 0.32]):
				box.call(DARK, Vector3(x, 1.02, -0.60), Vector3(0.58, 0.36, 0.03))
				s.slab(Kit.glow([Color(0.42, 0.66, 0.95), Color(0.30, 0.75, 0.50), Color(0.85, 0.62, 0.30)][die % 3], 0.9), o * Vector3(x, 1.02, -0.583), Vector3(0.54, 0.32, 0.006), b)
			box.call(DARK, Vector3(0, 0.77, -0.28), Vector3(0.42, 0.02, 0.14))
			for k in 3: box.call([WHITE, Color(0.75, 0.30, 0.20), Color(0.25, 0.45, 0.60)][k], Vector3(-0.62 + 0.03 * k, 0.78 + k * 0.03, -0.42), Vector3(0.24, 0.028, 0.31))
			rod.call([c, WHITE][die % 2], Vector3(0.42, 0.82, -0.30), 0.04, 0.10)
			for k in 3: box.call([Color(0.95, 0.88, 0.35), Color(0.95, 0.55, 0.60), Color(0.55, 0.85, 0.95)][k], Vector3(0.45 + 0.12 * k, 1.08 + 0.05 * (k % 2), -z.z / 2 + 0.075), Vector3(0.08, 0.08, 0.005))
			rod.call(STEEL, Vector3(0, 0.24, 0.42), 0.03, 0.42)
			rod.call(DARK, Vector3(0, 0.04, 0.42), 0.26, 0.04)
			soft.call(DARK, Vector3(0, 0.47, 0.42), Vector3(0.46, 0.09, 0.44))
			soft.call(DARK, Vector3(0, 0.82, 0.64), Vector3(0.42, 0.50, 0.06))
		"board":
			box.call(WHITE, Vector3(0, 1.30, -0.05), Vector3(z.x, 1.1, 0.03))
			for y in [0.74, 1.86]: box.call(STEEL, Vector3(0, y, -0.05), Vector3(z.x, 0.04, 0.05))
			for x in [-1, 1]: box.call(STEEL, Vector3(x * z.x * 0.45, 0.95, -0.05), Vector3(0.04, 1.9, 0.05))
			var at := Vector3(-0.7, 1.05, -0.03)
			for k in 6: # a graph that only goes up
				box.call(Color(0.15, 0.35, 0.70), at + Vector3(k * 0.13, 0.05 + k * k * 0.008, 0), Vector3(0.09, 0.10 + k * k * 0.016, 0.006))
			for k in 4: box.call(Color(0.75, 0.20, 0.15) if k == 0 else DARK, Vector3(0.45, 1.65 - k * 0.14, -0.03), Vector3(0.55 - 0.1 * (k % 2), 0.025, 0.006))
		"tyres":
			for x in 2: for y in 5: s.daub(Color(0.05, 0.05, 0.055), o * Transform3D(Basis.IDENTITY, Vector3((x - 0.5) * 0.68 + r.randf_range(-0.03, 0.03), 0.13 + y * 0.235, 0)), Kit.hoop(0.17, 0.33))
		"dresser", "sideboard":
			box.call(wood, Vector3(0, z.y / 2, 0), z)
			var n := 3 if kind == "sideboard" else 2
			for x in n: for y in 3 if kind == "dresser" else 1:
				var q := Vector3(-z.x / 2 + (x + 0.5) * z.x / n, z.y * ((y + 0.5) / 3.0 if kind == "dresser" else 0.5), z.z / 2 + 0.008)
				box.call(wood.lightened(0.10), q, Vector3(z.x / n - 0.05, z.y / 3 - 0.05 if kind == "dresser" else z.y - 0.14, 0.02))
				box.call(GOLD, q + Vector3(0, 0.02, 0.02), Vector3(0.10, 0.02, 0.02))
			if kind == "dresser":
				box.call(GOLD, Vector3(0, z.y + 0.45, -z.z / 2 + 0.04), Vector3(0.72, 0.80, 0.03))
				s.slab(Kit.shell(Color(0.62, 0.68, 0.70), 0.05, 0.9), o * Vector3(0, z.y + 0.45, -z.z / 2 + 0.06), Vector3(0.64, 0.72, 0.01), b)
			else: for k in 9: rod.call([WHITE, STEEL, Color(0.45, 0.10, 0.10), Color(0.12, 0.28, 0.12)][k % 4], Vector3(-z.x / 2 + 0.16 + k * 0.16, z.y + 0.10 + 0.04 * (k % 3), 0.02 * (k % 2)), 0.045, 0.20 + 0.08 * (k % 3))
		"winerack":
			box.call(wood.darkened(0.2), Vector3(0, z.y / 2, -z.z / 2 + 0.02), Vector3(z.x, z.y, 0.04))
			for x in [-1, 1]: box.call(wood, Vector3(x * (z.x / 2 - 0.03), z.y / 2, 0), Vector3(0.06, z.y, z.z))
			for y in 9:
				box.call(wood, Vector3(0, 0.05 + y * 0.25, 0), Vector3(z.x, 0.03, z.z))
				if y < 8: for x in 9: if r.randf() < 0.85: s.daub([Color(0.06, 0.16, 0.07), Color(0.20, 0.05, 0.06), Color(0.45, 0.34, 0.12)][r.randi() % 3], o * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.045, 0.30, 0.045)), Vector3(-z.x / 2 + 0.15 + x * 0.15, 0.12 + y * 0.25, 0.04)), pole)
		"oven": # a brick dome with a fire in it
			var brick := s.mat("brick_wall_001", Color(1.25, 1.02, 0.92), 1.6)
			s.slab(brick, o * Vector3(0, 0.48, 0), Vector3(z.x, 0.96, z.z), b)
			s.slab(s.mat("marble_01", Color(0.9, 0.9, 0.9), 2.0), o * Vector3(0, 0.99, 0.06), Vector3(z.x + 0.1, 0.08, z.z + 0.1), b)
			s.daub(Color(0.80, 0.72, 0.60), o * Transform3D(Basis.from_scale(Vector3(z.x * 0.94, 2.0, z.z * 0.92)), Vector3(0, 1.02, -0.02)), ball)
			for side in [0.0, PI / 2]: # an opening to the front and one to the side
				var f := o * Transform3D(Basis(Vector3.UP, side), Vector3.ZERO)
				var deep := z.z * 0.44 if side == 0.0 else z.x * 0.45
				s.dab(Color(0.03, 0.02, 0.02), f * Vector3(0, 1.27, deep), Vector3(0.72, 0.42, 0.10), f.basis)
				for k in 7: s.slab(brick, f * Vector3(cos(PI * k / 6.0) * 0.42, 1.28 + sin(PI * k / 6.0) * 0.30, deep + 0.03), Vector3(0.16, 0.13, 0.16), f.basis * Basis(Vector3.BACK, PI * k / 6.0))
				for k in 5: s.slab(Kit.glow([Color(1.0, 0.35, 0.05), Color(1.0, 0.62, 0.12)][k % 2], 3.4), f * Vector3(-0.22 + k * 0.11, 1.17 + 0.05 * (k % 3), deep + 0.055), Vector3(0.09, 0.14 + 0.09 * (k % 3), 0.012), f.basis * Basis(Vector3.BACK, 0.2 * (k % 3 - 1)))
			rod.call(DARK, Vector3(0, 3.1, -0.3), 0.14, 2.4)
			s._lamp(o * Vector3(0.3, 1.5, 1.4), Color(1.0, 0.55, 0.22), 1.8, 4.5)
			s.dab(OAK, o * Vector3(z.x * 0.62, 1.1, 0.4), Vector3(0.03, 2.0, 0.03), b * Basis(Vector3.BACK, 0.12)) # the paddle
			s.dab(OAK, o * Vector3(z.x * 0.62 - 0.13, 2.18, 0.4), Vector3(0.34, 0.38, 0.02), b * Basis(Vector3.BACK, 0.12))
		"prep":
			box.call(STEEL, Vector3(0, z.y - 0.03, 0), Vector3(z.x, 0.05, z.z))
			box.call(STEEL.darkened(0.2), Vector3(0, 0.28, 0), Vector3(z.x - 0.08, 0.03, z.z - 0.08))
			for x in [-1, 1]: for q in [-1, 1]: box.call(STEEL, Vector3(x * (z.x / 2 - 0.05), 0.46, q * (z.z / 2 - 0.05)), Vector3(0.05, 0.92, 0.05))
			for k in 4: rod.call(STEEL, Vector3(-0.8 + k * 0.5, 0.40, 0), 0.15, 0.2)
			for k in 3:
				rod.call(Color(0.93, 0.84, 0.62), Vector3(-0.7 + k * 0.55, z.y + 0.01, 0.05), 0.20, 0.03)
				rod.call(Color(0.78, 0.18, 0.08), Vector3(-0.7 + k * 0.55, z.y + 0.03, 0.05), 0.165, 0.012)
				for q in 5: rod.call(STEEL if q % 2 else Color(0.95, 0.90, 0.75), Vector3(-0.7 + k * 0.55 + 0.10 * cos(q * 1.3), z.y + 0.04, 0.05 + 0.10 * sin(q * 1.3)), 0.03, 0.012) # washers on top
			for k in 7: # pans on a rail
				var x := -z.x / 2 + 0.25 + k * 0.32
				rod.call(DARK if k % 2 else Color(0.72, 0.38, 0.18), Vector3(x, 1.75 - 0.05 * (k % 3), -z.z / 2 + 0.05), 0.02, 0.26)
				s.daub(DARK if k % 2 else Color(0.72, 0.38, 0.18), o * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.12 + 0.02 * (k % 3), 0.05, 0.12 + 0.02 * (k % 3))), Vector3(x, 1.52 - 0.05 * (k % 3), -z.z / 2 + 0.06)), pole)
			box.call(STEEL, Vector3(0, 1.90, -z.z / 2 + 0.04), Vector3(z.x, 0.03, 0.03))
		"podium":
			box.call(WALNUT, Vector3(0, 0.52, 0), Vector3(z.x, 1.04, z.z * 0.8))
			s.dab(WALNUT.lightened(0.1), o * Vector3(0, 1.08, 0), Vector3(z.x + 0.08, 0.05, z.z + 0.06), b * Basis(Vector3.RIGHT, 0.25))
			s.dab(WHITE, o * Vector3(0, 1.115, 0.01), Vector3(0.40, 0.02, 0.28), b * Basis(Vector3.RIGHT, 0.25))
			s._sign(o * Transform3D(Basis.IDENTITY, Vector3(0, 0.72, z.z * 0.4 + 0.012)), "PLEASE WAIT\nTO BE\nPLUGGED IN", GOLD * 0.6, 0.0013, false, 16.0)
		"noodlebar":
			box.call(WALNUT, Vector3(0, 0.50, 0), Vector3(z.x, 1.0, z.z * 0.7))
			for k in int(z.x / 0.22): box.call(WALNUT.lightened(0.12), Vector3(-z.x / 2 + 0.11 + k * 0.22, 0.50, z.z * 0.36), Vector3(0.14, 0.94, 0.02))
			soft.call(OAK, Vector3(0, z.y - 0.03, 0.03), Vector3(z.x + 0.1, 0.08, z.z + 0.12))
			for k in int(z.x / 0.85):
				var x := -z.x / 2 + 0.5 + k * 0.85
				s.daub(c, o * Transform3D(Basis.from_scale(Vector3(0.12, 0.10, 0.12)), Vector3(x, z.y + 0.05, 0.12)), Kit.tube(1.0, 0.55, 1.0, 18))
				rod.call(Color(0.92, 0.80, 0.50), Vector3(x, z.y + 0.095, 0.12), 0.105, 0.01)
				for q in 2: s.dab(STEEL, o * Vector3(x + 0.16 + q * 0.03, z.y + 0.02, 0.12), Vector3(0.012, 0.012, 0.24), b)
				rod.call([Color(0.10, 0.06, 0.04), Color(0.75, 0.14, 0.08)][k % 2], Vector3(x - 0.24, z.y + 0.08, -0.08), 0.03, 0.15)
			for k in int(z.x / 1.0): # little curtains over the counter
				var x := -z.x / 2 + 0.5 + k * 1.0
				box.call(c, Vector3(x, 2.42, 0), Vector3(0.94, 0.46, 0.02))
				s.daub(WHITE, o * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.14, 0.03, 0.14)), Vector3(x, 2.42, 0.005)), pole)
			box.call(WALNUT, Vector3(0, 2.68, 0), Vector3(z.x + 0.2, 0.06, 0.06))
		"pots":
			box.call(STEEL, Vector3(0, z.y / 2, 0), z)
			for k in int(z.x / 0.6): box.call(DARK, Vector3(-z.x / 2 + 0.3 + k * 0.6, 0.55, z.z / 2 + 0.005), Vector3(0.44, 0.44, 0.02))
			for k in int(z.x / 0.75):
				var x := -z.x / 2 + 0.42 + k * 0.75
				rod.call(STEEL.lightened(0.1), Vector3(x, z.y + 0.20, 0), 0.24, 0.40)
				rod.call(Color(0.85, 0.62, 0.30), Vector3(x, z.y + 0.395, 0), 0.22, 0.012)
				if k % 2 == 0: s.steam(o * Vector3(x, z.y + 0.7, 0))
			box.call(STEEL, Vector3(0, 2.45, 0.0), Vector3(z.x, 0.5, 0.9))
			for k in 6: box.call([WHITE, c][k % 2], Vector3(-z.x / 2 + 0.4 + k * z.x / 6.2, 2.45, 0.46), Vector3(0.24, 0.40, 0.012)) # the day's dishes on paper
		_: return false
	return true

# ---------- fronts and rooms of the restaurants ----------
static func outside(s: Scenery, h: Dictionary, f: Transform3D, c: Color, name_: String, stone: Material) -> void:
	var b := f.basis
	var w: float = h.w
	var warm := Kit.glow(Color(1.0, 0.76, 0.44), 2.4)
	var ball := CityLook._ball()
	match h.plan:
		"trattoria":
			s.dab(c.darkened(0.2), f * Vector3(0, 3.55, 0.08), Vector3(w - 0.4, 0.80, 0.16), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.58, 0.17)), name_, Color(0.95, 0.85, 0.60), VenuesLook._fit(name_, w - 1.8, 0.0095))
			for side in [-1, 1]: # striped awnings over the windows
				var mid: float = side * (w / 2 - 0.24 + 1.1) / 2
				var wide := w / 2 - 1.7
				for k in 8: s.dab([Color(0.10, 0.40, 0.20), Color(0.93, 0.92, 0.88), Color(0.72, 0.12, 0.10), Color(0.93, 0.92, 0.88)][k % 4], f * Vector3(mid + (k - 3.5) * wide / 8, 2.92, 0.55), Vector3(wide / 8, 0.03, 1.2), b * Basis(Vector3.RIGHT, 0.42))
				CityLook.many(s, CityLook._hedge()[0], [f * Transform3D(Basis.from_scale(Vector3(1.3, 0.5, 0.4)), Vector3(mid, 0.72, 0.28))], 45.0, false)
				s.dab(StockLook.WALNUT, f * Vector3(mid, 0.42, 0.28), Vector3(wide, 0.30, 0.36), b)
			var pie := f * Transform3D(Basis(Vector3.UP, PI / 2) * Basis(Vector3.RIGHT, PI / 2), Vector3(w / 2 - 0.5, 4.3, 0.95)) # a great pizza over the pavement
			for e in [[0.72, 0.10, Color(0.85, 0.62, 0.30)], [0.60, 0.12, Color(0.80, 0.22, 0.08)], [0.55, 0.13, Color(0.96, 0.80, 0.40)]]: s.daub(e[2], pie * Transform3D(Basis.from_scale(Vector3(e[0], e[1], e[0])), Vector3.ZERO), Kit.tube(1.0, 1.0, 1.0, 32))
			for k in 7: s.daub(STEEL if k % 2 else Color(0.62, 0.10, 0.06), pie * Transform3D(Basis.from_scale(Vector3(0.10, 0.15, 0.10)), Vector3(0.33 * cos(k * 0.9), 0, 0.33 * sin(k * 0.9))), Kit.tube(1.0, 1.0, 1.0, 16))
			s.dab(DARK, f * Vector3(w / 2 - 0.5, 5.05, 0.5), Vector3(0.05, 0.05, 1.0), b)
		"noodles":
			s.dab(WALNUT, f * Vector3(0, 2.98, 0.55), Vector3(w - 0.3, 0.10, 1.2), b * Basis(Vector3.RIGHT, 0.22))
			for k in int(w / 0.5): s.dab(WALNUT.darkened(0.3), f * Vector3(-w / 2 + 0.35 + k * 0.5, 3.06, 0.56), Vector3(0.07, 0.08, 1.25), b * Basis(Vector3.RIGHT, 0.22))
			for k in 7: # red lanterns
				var x := -w / 2 + 0.8 + k * (w - 1.6) / 6.0
				if absf(x) < 0.9: continue
				s.put(Kit.glow(Color(1.0, 0.16, 0.06), 1.5), f * Transform3D(Basis.from_scale(Vector3(0.42, 0.52, 0.42)), Vector3(x, 2.48, 0.95)), ball)
				for y in [2.22, 2.74]: s.dab(DARK, f * Vector3(x, y, 0.95), Vector3(0.16, 0.05, 0.16), b)
			for k in 4: s.dab(c, f * Vector3(-0.72 + k * 0.48, 2.36, 0.10), Vector3(0.45, 0.52, 0.02), b) # split curtain
			s.dab(DARK, f * Vector3(0, 4.75, 0.10), Vector3(w * 0.78, 1.15, 0.14), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(-0.35, 4.78, 0.18)), name_, Color(1.4, 0.55, 0.20), VenuesLook._fit(name_, w * 0.52, 0.011))
			var bowl := f * Transform3D(Basis.IDENTITY, Vector3(w * 0.29, 4.72, 0.20))
			var neon := Kit.glow(Color(1.0, 0.20, 0.10), 3.0)
			for k in 7: s.slab(neon, bowl * Vector3(cos(PI + PI * k / 6.0) * 0.36, sin(PI + PI * k / 6.0) * 0.30, 0), Vector3(0.19, 0.04, 0.04), b * Basis(Vector3.BACK, PI + PI * k / 6.0 + PI / 2))
			s.slab(neon, bowl * Vector3(0, 0.02, 0), Vector3(0.86, 0.04, 0.04), b)
			for k in 3: s.slab(Kit.glow(Color(0.95, 0.95, 1.0), 2.6), bowl * Vector3(-0.2 + k * 0.2, 0.26, 0), Vector3(0.03, 0.28, 0.03), b * Basis(Vector3.BACK, 0.3 - 0.6 * (k % 2)))
			s._lamp(f * Vector3(0, 2.6, 1.6), Color(1.0, 0.40, 0.22), 2.0, 7.0)
		"grand":
			s.slab(stone, f * Vector3(0, 6.35, 0.12), Vector3(w - 0.4, 0.62, 0.24), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 6.35, 0.25)), name_, Color(0.07, 0.05, 0.03), VenuesLook._fit(name_, w - 1.6, 0.0092))
			s.dab(c.darkened(0.2), f * Vector3(0, 3.06, 1.15), Vector3(2.6, 0.30, 2.3), b) # awning to the kerb
			s.dab(GOLD, f * Vector3(0, 2.90, 1.15), Vector3(2.66, 0.05, 2.36), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.06, 2.31)), name_, GOLD * 0.62, VenuesLook._fit(name_, 2.3, 0.0050))
			for x in [-1, 1]:
				s.dab(GOLD, f * Vector3(x * 1.2, 1.45, 2.2), Vector3(0.05, 2.86, 0.05), b)
				s.daub(GOLD, f * Transform3D(Basis.from_scale(Vector3(0.26, 0.42, 0.26)), Vector3(x * 1.55, 0.21, 0.5)), Kit.tube(1.0, 0.75, 1.0, 20))
				CityLook.many(s, CityLook._hedge()[0], [f * Transform3D(Basis.from_scale(Vector3(0.42, 1.0, 0.42)), Vector3(x * 1.55, 1.0, 0.5))], 45.0, false)
				s.slab(warm, f * Vector3(x * (w / 2 - 0.42), 2.7, 0.18), Vector3(0.14, 0.46, 0.14), b)
			s.dab(c, f * Vector3(0, 0.05, 1.6), Vector3(1.6, 0.012, 3.0), b)

static func inside(s: Scenery, h: Dictionary, r: RandomNumberGenerator, q: int) -> void:
	var t: Transform3D = h.t
	var b := t.basis
	var x1: float = h.w / 2 - Places.T
	var z1: float = h.d / 2 - Places.T
	var c: Color = VenuesLook.tones(h)[0]
	var warm := Kit.glow(Color(1.0, 0.76, 0.44), 2.4)
	var ball := CityLook._ball()
	match h.plan:
		"trattoria":
			for k in 5: # beams, and bulbs strung between them
				s.dab(WALNUT, t * Vector3(0, h.tall - 0.36, -z1 + 4.4 + k * (z1 * 2 - 5.0) / 4.0), Vector3(x1 * 2, 0.22, 0.18), b)
				for x in 9:
					var u := x / 8.0
					s.slab(warm, t * Vector3(lerpf(-x1 + 0.3, x1 - 0.3, u), h.tall - 0.62 - sin(u * PI) * 0.35, -z1 + 4.4 + k * (z1 * 2 - 5.0) / 4.0), Vector3(0.06, 0.08, 0.06), b)
			for k in 4: Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-x1 + 0.02, 2.3, z1 - 1.8 - k * 1.7)), "cafe")
			for x in [-1.0, 1.5]: s.dab(Color(0.07, 0.09, 0.08), t * Vector3(x, 3.3, -z1 + 3.6), Vector3(2.2, 0.9, 0.04), b)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(-1.0, 3.3, -z1 + 3.63)), "MARGHERITA\nWASHERS & OIL\nQUATTRO BATTERIE", Color(0.5, 0.5, 0.46), 0.0024, false, 26.0)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(1.5, 3.3, -z1 + 3.63)), "PIZZAS MADE BY\nREAL HUMANS\n(HANDS WASHED)", Color(0.5, 0.5, 0.46), 0.0024, false, 26.0)
			if r.randf() < [0.0, 0.7, 1.0][q]: s._lamp(t * Vector3(0, 3.0, 1.0), Color(1.0, 0.74, 0.45), 3.2, 8.5)
		"noodles":
			for f in 2: for x in [-0.5, 0.05]: for z in [-0.12, 0.10, 0.32]: # paper lanterns
				var at := Vector3(x * x1 * 1.4, (f + 1) * 3.3 - 0.72, z * z1 * 2)
				s.put(Kit.glow([Color(1.0, 0.70, 0.36), Color(1.0, 0.22, 0.10)][int(absf(z * 100)) % 2 if f == 0 else 0], 1.5), t * Transform3D(Basis.from_scale(Vector3(0.44, 0.40, 0.44)), at), ball)
				s.dab(DARK, t * (at + Vector3(0, 0.30, 0)), Vector3(0.015, 0.30, 0.015), b)
			for z in [-0.55, 0.0, 0.55]: # paper screens upstairs
				var at := Vector3(-x1 + 0.04, 3.3 + 1.05, z * z1)
				for k in 4:
					s.dab(Color(0.94, 0.90, 0.80), t * (at + Vector3(0, 0, (k - 1.5) * 0.62)), Vector3(0.03, 2.0, 0.58), b)
					for y in 5: s.dab(WALNUT, t * (at + Vector3(0.02, -0.9 + y * 0.45, (k - 1.5) * 0.62)), Vector3(0.02, 0.025, 0.58), b)
					s.dab(WALNUT, t * (at + Vector3(0.02, 0, (k - 1.5) * 0.62 + 0.30)), Vector3(0.03, 2.05, 0.04), b)
			s._sign(t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-x1 + 0.03, 2.1, 1.0)), "SLURP LOUDLY.  THE COOKS LIKE IT.", c * 0.8, 0.0040, false, 26.0)
			if r.randf() < [0.0, 0.7, 1.0][q]: s._lamp(t * Vector3(0, 2.4, 0.4), Color(1.0, 0.62, 0.36), 2.8, 7.5)
			if r.randf() < [0.0, 0.4, 1.0][q]: s._lamp(t * Vector3(-0.6, 5.6, 0.4), Color(1.0, 0.74, 0.48), 2.6, 7.5)
		"grand":
			for x in [-1, 1]: for k in 4: # pilasters and wall lights
				var at := Vector3(x * (x1 - 0.03), 0, -z1 + 4.6 + k * (z1 * 2 - 5.4) / 3.0)
				s.dab(WHITE, t * (at + Vector3(0, 3.2, 0)), Vector3(0.10, 6.3, 0.34), b)
				s.dab(GOLD, t * (at + Vector3(-x * 0.03, 5.9, 0)), Vector3(0.12, 0.22, 0.40), b)
				s.slab(warm, t * (at + Vector3(-x * 0.12, 2.5, 0)), Vector3(0.10, 0.28, 0.16), b)
			s.dab(GOLD, t * Vector3(0, h.tall - 0.42, 0), Vector3(x1 * 2 - 0.02, 0.05, z1 * 2 - 0.02), b) if false else null
			for z in [1.6, 4.0]:
				var at := t * Vector3(0.2, h.tall - 1.5, z) # chandeliers: rings of candles
				s.dab(GOLD, at + Vector3(0, 0.75, 0), Vector3(0.03, 1.3, 0.03), b)
				for ring in [[0.62, 14, 0.0], [0.36, 8, 0.34]]:
					s.daub(GOLD, Transform3D(Basis.from_scale(Vector3(ring[0], 1.0, ring[0])), at + Vector3(0, ring[2], 0)), Kit.hoop(0.95, 1.02))
					for k in ring[1]:
						var a: float = k * TAU / ring[1]
						s.slab(warm, at + Vector3(cos(a) * ring[0], ring[2] + 0.10, sin(a) * ring[0]), Vector3(0.035, 0.13, 0.035))
			for x in [-1, 1]: for e in [-1, 1]: for k in 4: # velvet at the tall windows
				s.dab(c.darkened(0.12 * (k % 2)), t * Vector3(x * (x1 - 1.26) + e * (0.88 + k * 0.13), 2.9, z1 - 0.09), Vector3(0.14, 4.6, 0.10 + 0.05 * (k % 2)), b)
			for k in 4: Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x1 - 0.02, 3.9, -z1 + 5.6 + k * (z1 * 2 - 6.6) / 4.0)), "gallery")
			for k in 3: Homes._picture(s, r, t * Transform3D(Basis.IDENTITY, Vector3(-1.8 + k * 1.9, 5.0, -z1 + 0.02)), "gallery")
			for x in [-1.8, 0.4]: s.slab(warm, t * Vector3(x, 3.08, -z1 + 1.6), Vector3(1.2, 0.03, 0.16), b)
			if q > 0: s._lamp(t * Vector3(0.2, 4.4, 2.2), Color(1.0, 0.80, 0.55), 4.2, 10.0)
