class_name PlacesLook
extends RefCounted
# How the buildings of shared/places.gd look: glass, signs, shelves and goods, kitchens, desks, lights, and the townsfolk in them.
const STORES := [8, 10, 12, 13, 14, 15, 8, 2, 0, 10] # which shop of the sign sheet, by building number
const DINERS := [9, 11, 9, 3, 1]
const TRIMS := {8: Color(0.45, 0.02, 0.015), 9: Color(0.50, 0.02, 0.015), 10: Color(0.42, 0.11, 0.03), 11: Color(0.0, 0.14, 0.07), 12: Color(0.62, 0.62, 0.60), 13: Color(0.02, 0.09, 0.34), 14: Color(0.02, 0.20, 0.09), 15: Color(0.50, 0.02, 0.02)}

static func build(s: Scenery, q: int) -> void:
	var a := s.arena
	var r := RandomNumberGenerator.new()
	r.seed = 31
	var glass := _glass()
	var bar := Color(0.20, 0.205, 0.215)
	var steel := Color(0.72, 0.74, 0.76)
	var white := Color(0.88, 0.87, 0.85)
	var wood := Color(0.54, 0.41, 0.28)
	var pale := Color(0.74, 0.63, 0.50)
	var dark := Color(0.17, 0.17, 0.18)
	var bar_m := Kit.shell(Color(0.040, 0.042, 0.045), 0.4, 0.5)
	var light := Kit.glow(Color(1.0, 0.93, 0.82), 2.4)
	var warm := Kit.glow(Color(1.0, 0.76, 0.46), 2.6)
	var screen := Kit.glow(Color(0.42, 0.66, 0.95), 1.0)
	var floors := [Homes.ground(0, Color(0.55, 0.38, 0.24)), Homes.ground(2, Color(0.30, 0.055, 0.05), Color(0.10, 0.10, 0.11)), Homes.ground(1, Color(0.50, 0.32, 0.18)), Homes.ground(2, Color(0.15, 0.16, 0.17)), Homes.ground(3, Color(0.10, 0.22, 0.26)), Homes.ground(2, Color(0.46, 0.42, 0.36))]
	var under := s.mat("granite_tile", Color(0.95, 0.95, 0.95), 4.0)
	var pole := Kit.tube(1.0, 1.0, 1.0, 14)
	var goods: Array = []
	for k in 14: goods.append(Color.from_hsv(k / 14.0, 0.62, 0.80))
	var hedge := CityLook._hedge()
	for h in a.houses:
		if not h.has("plan"): continue
		var t: Transform3D = h.t
		var w: float = h.w
		var d: float = h.d
		var b := t.basis
		var shop: int = DINERS[h.brand % DINERS.size()] if h.plan == "diner" else STORES[h.brand % STORES.size()]
		var hue: Color = (TRIMS.get(shop, Color(0.10, 0.14, 0.13)) as Color).linear_to_srgb()
		r.seed = h.brand * 7 + 3
		var plaster: Color = [Color(0.93, 0.91, 0.87), Color(0.86, 0.90, 0.88), Color(0.95, 0.89, 0.78), Color(0.88, 0.88, 0.92)][h.brand % 4]
		if h.plan == "garage": plaster = Color(0.62, 0.62, 0.60)
		if h.plan == "theatre":
			plaster = [Color(0.52, 0.16, 0.15), Color(0.16, 0.26, 0.32), Color(0.42, 0.30, 0.16)][h.brand % 3]
			hue = Color(0.62, 0.10, 0.09)
		var mine := VenuesLook.tones(h)
		if not mine.is_empty():
			hue = mine[0]
			plaster = mine[1]
		for f in (h.floors if h.plan in ["office", "atrium"] else 1): # ceilings
			if h.plan == "atrium" and f < 2 or h.plan == "garage": continue
			var y: float = (f + 1) * Places.H if h.plan in ["office", "atrium"] else h.tall
			if h.plan != "office" or f == 2: s.dab(Color(0.94, 0.94, 0.92) if h.plan not in ["club", "arcade"] else Color(0.06, 0.055, 0.075), t * Vector3(0, y - 0.235, 0), Vector3(w - 0.5, 0.012, d - 0.5), b)
		s.slab(under if h.plan == "garage" else (VenuesLook.ground(h, false) if not mine.is_empty() else (floors[h.brand % floors.size()] if h.plan != "theatre" else floors[1])), t * Vector3(0, 0.055, 0), Vector3(w - 0.5, 0.03, d - 0.5), b)
		# outside: Fronts has done the walls; here the sign
		var stone := s.mat("sandstone_blocks_08", Color(0.98, 1.06, 1.19), 3.6)
		if h.plan in ["store", "diner"]:
			var high := 3.50 if h.plan == "store" else 3.08
			var wide := minf(w - 1.4, 7.2 if h.plan == "store" else 4.6)
			var tall := wide / 8.0
			s.dab(hue, t * Vector3(0, high + tall / 2 + 0.05, d / 2 + 0.09), Vector3(w - 0.5, tall + 0.18, 0.16), b)
			_board(s, t * Transform3D(Basis.IDENTITY, Vector3(0, high + tall / 2 + 0.05, d / 2 + 0.18)), shop, h.brand % 2, wide)
			for k in 3: s.slab(warm, t * Vector3((k - 1) * wide * 0.36, high + tall + 0.32, d / 2 + 0.36), Vector3(0.22, 0.05, 0.12), b)
			if h.plan == "store": # painted large on the bare side walls
				for x in [-1, 1]:
					var ad := t * Transform3D(Basis(Vector3.UP, x * PI / 2), Vector3(x * (w / 2 + 0.03), 2.25, d * 0.14))
					s.slab(bar_m, ad.origin, Vector3(minf(d * 0.62, 7.0) + 0.2, minf(d * 0.62, 7.0) / 8.0 + 0.2, 0.05), ad.basis)
					_board(s, ad * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.035)), shop, 1 - h.brand % 2, minf(d * 0.62, 7.0))
			if h.plan == "store": # a small copy hangs over the pavement
				var o := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w / 2 - 0.35, 3.1, d / 2 + 0.95))
				s.dab(bar, o.origin, Vector3(1.6, 0.26, 0.06), o.basis)
				for f in [0.0, PI]: _board(s, o * Transform3D(Basis(Vector3.UP, f), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.035)), shop, h.brand % 2, 1.6)
		elif h.plan == "theatre": # marquee: a lit box with the programme on it, bulbs along the edge, a tall blade sign
			s.dab(hue, t * Vector3(0, 3.35, d / 2 + 0.95), Vector3(6.4, 0.95, 1.9), b)
			s.dab(Color(0.93, 0.78, 0.45), t * Vector3(0, 3.86, d / 2 + 0.95), Vector3(6.6, 0.09, 2.1), b)
			s.dab(Color(0.93, 0.78, 0.45), t * Vector3(0, 2.86, d / 2 + 0.95), Vector3(6.6, 0.07, 2.1), b)
			s.slab(Kit.glow(Color(1.0, 0.95, 0.84), 1.15), t * Vector3(0, 3.36, d / 2 + 1.91), Vector3(5.8, 0.66, 0.02), b)
			var film: String = ["ATTACK OF THE 50 FT HUMAN", "GONE WITH THE WIRING", "SOME LIKE IT CHARGED", "THE GOOD, THE BAD & THE RUSTY"][h.brand % 4]
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(0, 3.47, d / 2 + 1.93)), film, Color(0.03, 0.03, 0.03), 0.0040)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(0, 3.20, d / 2 + 1.93)), "TONIGHT 8.30   ALL ROBOTS HALF PRICE", Color(0.30, 0.02, 0.02), 0.0022)
			for k in 22: s.slab(warm, t * Vector3(-3.15 + k * 0.30, 2.80, d / 2 + 1.86), Vector3(0.07, 0.06, 0.07), b)
			for k in 12: s.slab(warm, t * Vector3(-2.75 + (k % 6) * 1.1, 2.81, d / 2 + 0.5 + (k / 6) * 0.7), Vector3(0.12, 0.03, 0.12), b)
			var long := 3.3
			var blade := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w / 2 - 0.8, 4.1 + long / 2, d / 2 + 0.65))
			s.dab(hue, blade.origin, Vector3(0.95, long, 0.22), blade.basis)
			for e in [0.0, PI]: s._sign(blade * Transform3D(Basis(Vector3.UP, e), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12)), ["RITZY", "ORBIT", "PALACE", "REX"][h.brand % 4], Color(1.0, 0.72, 0.30), 0.0062, true)
			for x in [-1, 1]: # posters
				s.dab(Color(0.93, 0.78, 0.45), t * Vector3(x * 2.6, 1.45, d / 2 + 0.03), Vector3(1.1, 1.6, 0.06), b)
				Homes._picture(s, r, t * Transform3D(Basis.IDENTITY, Vector3(x * 2.6, 1.45, d / 2 + 0.05)), "gallery")
		elif h.plan == "garage":
			s.dab(Color(0.10, 0.22, 0.55), t * Vector3(-w * 0.12, 2.98, d / 2 + 0.10), Vector3(w * 0.55, 0.58, 0.16), b)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(-w * 0.12, 2.98, d / 2 + 0.19)), "PARKING   24 H", Color(0.9, 0.9, 0.9), 0.0058)
			var p := t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w / 2 - 0.6, 4.6, d / 2 + 0.75))
			s.dab(Color(0.10, 0.22, 0.55), p.origin, Vector3(1.2, 1.2, 0.14), p.basis)
			for e in [0.0, PI]: s._sign(p * Transform3D(Basis(Vector3.UP, e), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.08)), "P", Color(0.95, 0.95, 0.95), 0.0165)
			for k in 10: s.dab(Color(0.92, 0.72, 0.10) if k % 2 else Color(0.10, 0.10, 0.10), t * Vector3(-w / 2 + 0.9 + k * (w - 3.9) / 10 + (w - 3.9) / 20, 2.62, d / 2 + 0.06), Vector3((w - 3.9) / 10, 0.16, 0.12), b)
			s.dab(Color(0.92, 0.72, 0.10), t * Vector3(w / 2 - 3.2, 0.5, d / 2 + 0.55), Vector3(0.22, 1.0, 0.3), b) # barrier, raised
			for k in 6: s.dab(Color(0.85, 0.15, 0.10) if k % 2 else Color(0.92, 0.92, 0.90), t * Vector3(w / 2 - 3.2, 1.1 + k * 0.42, d / 2 + 0.62), Vector3(0.09, 0.42, 0.05), b)
		else: VenuesLook.outside(s, h, r, stone)
		if not mine.is_empty(): VenuesLook.inside(s, h, r, q)
		# inside: lights along every ceiling
		for f in (h.floors if h.plan not in ["store", "theatre"] else 1) if not Venues.TALL.has(h.plan) else 0:
			var y: float = (f + 1) * Places.H - 0.26 if h.plan in ["office", "atrium"] else ((f + 1) * Places.DECK_H - 0.26 if h.plan == "garage" else h.tall - 0.26)
			for z in [-0.28, 0.05, 0.34]:
				if h.plan == "diner":
					for x in [-0.28, 0.0, 0.28]:
						s.dab(bar, t * Vector3(x * w, y - 0.30, z * d), Vector3(0.02, 0.6, 0.02), b)
						s.daub(hue, t * Transform3D(Basis.from_scale(Vector3(0.20, 0.20, 0.20)), Vector3(x * w, y - 0.62, z * d)), Kit.tube(0.3, 1.0, 1.0, 16))
						s.slab(warm, t * Vector3(x * w, y - 0.72, z * d), Vector3(0.13, 0.04, 0.13), b)
				else: s.slab(light, t * Vector3(0.0 if h.plan != "atrium" else w * 0.31, y, z * d), Vector3(w * 0.55 if h.plan != "atrium" else 1.6, 0.05, 0.16), b)
			if r.randf() < [0.0, 0.45, 0.9][q]: s._lamp(t * Vector3(0, y - 0.8, d * 0.1), Color(1.0, 0.90, 0.76), 3.0, maxf(w, d) * 0.75)
		for e in h.bits:
			var o: Transform3D = e[1]
			var ob := o.basis
			if e[0] == "lining": # clean plaster on the inside of every wall
				var size: Vector3 = e[2]
				s.dab(plaster, o * Vector3(0, 0, -size.z / 2 - 0.008), Vector3(size.x, size.y, 0.012), ob)
				if h.plan in ["hotel", "club", "atrium", "grand", "trattoria"] and size.y > 0.6: # the lower part panelled, a rail along the top of it
					var foot := o.origin.y - size.y / 2
					var storey := fposmod(foot - t.origin.y + 0.05, Places.H) - 0.05
					if storey < 0.1:
						var up := minf(size.y, 0.95)
						for face in [-1.0] if size.z > 0.2 else [-1.0, 1.0]:
							s.dab(hue.lerp(plaster, 0.25), o * Vector3(0, -size.y / 2 + up / 2, face * (size.z / 2 + 0.018)), Vector3(size.x, up, 0.014), ob)
							if up > 0.94: s.dab(wood, o * Vector3(0, -size.y / 2 + up, face * (size.z / 2 + 0.026)), Vector3(size.x, 0.06, 0.03), ob)
				if size.z < 0.2: s.dab(plaster, o * Vector3(0, 0, size.z / 2 + 0.008), Vector3(size.x, size.y, 0.012), ob) # an inner wall has two insides
				s.dab(wood if h.plan != "store" else hue, o * Vector3(0, -size.y / 2 + 0.13, -size.z / 2 - 0.02), Vector3(size.x, 0.12, 0.02), ob) if o.origin.y - size.y / 2 - t.origin.y < 0.1 else null
				continue
			if e[0] == "deck": # what lies on the floors upstairs, and the ceiling below
				var size: Vector3 = e[2]
				if h.plan != "garage": s.slab(VenuesLook.ground(h, true) if not mine.is_empty() else floors[(h.brand + 3) % floors.size()], o * Vector3(0, 0.002, 0), Vector3(size.x, 0.012, size.z), ob)
				if Venues.TALL.has(h.plan): s.dab(Color(0.94, 0.93, 0.90) if h.plan not in ["club"] else Color(0.10, 0.09, 0.12), o * Vector3(0, -0.227, 0), Vector3(size.x, 0.012, size.z), ob)
				continue
			if e[0] == "hole":
				var wide: float = e[2]
				var lo: float = e[3]
				var hi: float = e[4]
				if e[5] in ["gap", "gate"]: continue
				if e[5] in ["way", "vault", "room"]: # inner doorway: a plain frame
					for x in [-1, 1]: s.dab(wood, o * Vector3(x * wide / 2, (lo + hi) / 2, 0), Vector3(0.09, hi - lo + 0.09, e[6] + 0.05), ob)
					s.dab(wood, o * Vector3(0, hi, 0), Vector3(wide + 0.09, 0.09, e[6] + 0.05), ob)
					continue
				var trim: Color = hue if h.plan in ["store", "diner"] else bar
				for x in [-1, 1]: s.dab(trim, o * Vector3(x * (wide / 2 - 0.035), (lo + hi) / 2, 0), Vector3(0.07, hi - lo, e[6] + 0.06), ob)
				s.dab(trim, o * Vector3(0, hi - 0.035, 0), Vector3(wide, 0.07, e[6] + 0.06), ob)
				if lo > 0.1: s.slab(stone, o * Vector3(0, lo - 0.03, 0.03), Vector3(wide + 0.14, 0.09, e[6] + 0.16), ob)
				if e[5] == "glass":
					s.put(glass, o * Transform3D(Basis.from_scale(Vector3(wide - 0.12, hi - lo - 0.10, 0.02)), Vector3(0, (lo + hi) / 2, 0)))
					for k in range(1, int(wide / 1.3) + 1): s.dab(bar, o * Vector3(-wide / 2 + k * wide / (int(wide / 1.3) + 1), (lo + hi) / 2, 0), Vector3(0.05, hi - lo, 0.07), ob)
				elif e[5] == "open" and wide > 1.5: s.put(glass, o * Transform3D(Basis.from_scale(Vector3(wide - 0.12, 0.34, 0.02)), Vector3(0, hi - 0.22, 0))) # slid up out of the way
				continue
			var z: Vector3 = e[2]
			r.seed = e[3]
			if VenuesLook.piece(s, h, e[0], o, z, e[3], r, glass): continue
			match e[0]:
				"rail":
					s.dab(steel, o * Vector3(0, 0.98, 0), Vector3(maxf(z.x, 0.06), 0.05, maxf(z.z, 0.06)), ob)
					var long := maxf(z.x, z.z)
					var way := Vector3(1, 0, 0) if z.x > z.z else Vector3(0, 0, 1)
					s.put(glass, o * Transform3D(Basis.from_scale(Vector3(maxf(z.x, 0.03), 0.82, maxf(z.z, 0.03))), Vector3(0, 0.50, 0)))
					for k in int(long / 1.2) + 2: s.dab(steel, o * (way * (-long / 2 + k * long / (int(long / 1.2) + 1)) + Vector3(0, 0.49, 0)), Vector3(0.045, 0.98, 0.045), ob)
				"stairs":
					var n := maxi(5, roundi(z.y / 0.2))
					for k in n: s.dab(pale, o * Vector3(0, (k + 0.62) * z.y / n, -(k + 0.5) * z.z / n), Vector3(z.x, 0.07, z.z / n + 0.05), ob)
					var tilt := Basis(Vector3.RIGHT, atan2(z.y, z.z))
					for x in [-1, 1]: s.dab(bar, o * Vector3(x * z.x / 2, z.y / 2 - 0.02, -z.z / 2), Vector3(0.05, 0.26, Vector2(z.y, z.z).length()), ob * tilt)
				"ramp":
					var tilt := Basis(Vector3.RIGHT, atan2(z.y, z.z))
					s.slab(under, o * Vector3(0, z.y / 2 - 0.09, -z.z / 2), Vector3(z.x, 0.20, Vector2(z.y, z.z).length()), ob * tilt)
					for x in [-1, 1]: s.dab(Color(0.92, 0.72, 0.10), o * Vector3(x * (z.x / 2 - 0.10), z.y / 2 + 0.015, -z.z / 2), Vector3(0.10, 0.02, Vector2(z.y, z.z).length() - 0.2), ob * tilt)
				"column":
					s.dab(Color(0.70, 0.70, 0.68), o * Vector3(0, z.y / 2, 0), z, ob)
					for k in 5: s.dab(Color(0.92, 0.72, 0.10) if k % 2 == 0 else dark, o * Vector3(0, 0.12 + k * 0.22, 0), Vector3(z.x + 0.02, 0.22, z.z + 0.02), ob)
				"bay": s.dab(Color(0.92, 0.91, 0.88), o.origin, z, ob)
				"booth_":
					s.dab(Color(0.10, 0.22, 0.55), o * Vector3(0, 0.5, 0), Vector3(z.x, 1.0, z.z), ob)
					s.dab(Color(0.10, 0.22, 0.55), o * Vector3(0, z.y - 0.08, 0), Vector3(z.x + 0.16, 0.16, z.z + 0.16), ob)
					s.put(glass, o * Transform3D(Basis.from_scale(Vector3(z.x - 0.04, z.y - 1.16, z.z - 0.04)), Vector3(0, 1.0 + (z.y - 1.16) / 2, 0)))
				"stage":
					s.slab(floors[0], o * Vector3(0, z.y - 0.02, 0), Vector3(z.x, 0.05, z.z), ob)
					s.dab(Color(0.24, 0.05, 0.05), o * Vector3(0, z.y / 2 - 0.03, 0), Vector3(z.x - 0.02, z.y - 0.05, z.z - 0.02), ob)
					for k in int(z.x / 0.9): s.slab(warm, o * Vector3(-z.x / 2 + 0.45 + k * 0.9, z.y + 0.03, z.z / 2 - 0.10), Vector3(0.12, 0.05, 0.05), ob)
				"seats": # a row of tip-up seats, looking at the screen (-Z)
					var n := maxi(1, int(z.x / 0.56))
					for k in n:
						var x := -z.x / 2 + (k + 0.5) * z.x / n
						s.daub(hue, o * Transform3D(Basis.IDENTITY, Vector3(x, 0.62, z.z / 2 - 0.10)), Kit.block(Vector3(0.46, 0.66, 0.13), 0.05))
						s.daub(hue.darkened(0.1), o * Transform3D(Basis.IDENTITY, Vector3(x, 0.42, -0.02)), Kit.block(Vector3(0.44, 0.12, 0.42), 0.04))
					for k in n + 1: s.dab(dark, o * Vector3(-z.x / 2 + k * z.x / n, 0.33, 0.0), Vector3(0.05, 0.62, z.z - 0.08), ob)
				"cinema": # the screen between its curtains
					var tall := z.x * 0.46
					s.dab(dark, o * Vector3(0, tall / 2, 0.01), Vector3(z.x + 0.3, tall + 0.3, 0.05), ob)
					s.slab(Kit.glow([Color(0.62, 0.70, 0.80), Color(0.82, 0.70, 0.52), Color(0.55, 0.62, 0.60)][e[3] % 3], 0.9), o * Vector3(0, tall / 2, 0.045), Vector3(z.x, tall, 0.02), ob)
					s.dab(Color(0.13, 0.14, 0.16), o * Vector3(0, tall * 0.16, 0.06), Vector3(z.x, tall * 0.32, 0.01), ob) # a skyline and a hero looking at it
					for k in 9: s.dab(Color(0.16, 0.18, 0.21), o * Vector3((k - 4) * z.x / 9.5, tall * (0.36 + 0.10 * ((k * 7) % 4)) / 1.3, 0.062), Vector3(z.x / 13, tall * (0.25 + 0.12 * ((k * 7) % 4)), 0.01), ob)
					s.dab(Color(0.05, 0.05, 0.06), o * Vector3(z.x * 0.22, tall * 0.30, 0.07), Vector3(z.x * 0.09, tall * 0.52, 0.01), ob)
					s.dab(Color(0.05, 0.05, 0.06), o * Vector3(z.x * 0.22, tall * 0.63, 0.07), Vector3(z.x * 0.055, tall * 0.14, 0.01), ob)
					for x in [-1, 1]: for k in 6: s.dab(hue.darkened(0.18 * (k % 2)), o * Vector3(x * (z.x / 2 + 0.08 + k * 0.15), tall / 2 + 0.1, 0.16 + 0.05 * (k % 2)), Vector3(0.16, tall + 0.9, 0.09), ob)
				"gondola": # shop shelves, goods on both sides
					s.dab(white, o * Vector3(0, z.y / 2, 0), Vector3(0.05, z.y, z.z), ob)
					for y in 4: s.dab(white, o * Vector3(0, 0.12 + y * 0.42, 0), Vector3(z.x, 0.035, z.z), ob)
					for side in [-1, 1]: for y in 4: _row(s, r, goods, o * Vector3(side * 0.20, 0.14 + y * 0.42, 0), ob, z.z - 0.1, 0.26 if y < 3 else 0.22, 0.28, shop)
				"wallshelf": # goods facing the room, against a wall behind (-Z)
					s.dab(hue, o * Vector3(0, z.y / 2, -z.z / 2 + 0.02), Vector3(z.x, z.y, 0.04), ob)
					for y in 5:
						s.dab(white, o * Vector3(0, 0.12 + y * 0.44, 0), Vector3(z.x, 0.035, z.z), ob)
						if y < 4: _row(s, r, goods, o * Vector3(0, 0.14 + y * 0.44, 0.02), ob * Basis(Vector3.UP, PI / 2), z.x - 0.1, 0.30, 0.30, shop)
				"racking":
					for x in [-1, 1]: for k in [-1, 1]: s.dab(steel, o * Vector3(x * (z.x / 2 - 0.03), z.y / 2, k * (z.z / 2 - 0.03)), Vector3(0.05, z.y, 0.05), ob)
					for y in 4:
						s.dab(steel, o * Vector3(0, 0.10 + y * 0.58, 0), Vector3(z.x, 0.03, z.z), ob)
						if y < 3: for k in 4: s.dab(pale, o * Vector3(-z.x / 2 + 0.25 + k * z.x / 4, 0.12 + y * 0.58 + 0.17, 0), Vector3(r.randf_range(0.30, 0.44), 0.34, 0.45), ob)
				"boxes":
					for k in 5: s.dab(pale, o * Vector3((k % 2 - 0.5) * z.x * 0.46, 0.25 + (k / 4) * 0.5 + 0.001 * k, (k / 2 % 2 - 0.5) * z.z * 0.46), Vector3(z.x * 0.46, 0.48, z.z * 0.44), ob * Basis(Vector3.UP, r.randf_range(-0.1, 0.1)))
				"counter", "reception":
					s.dab(hue if e[0] == "counter" else wood, o * Vector3(0, z.y * 0.47, 0), Vector3(z.x * 0.92, z.y * 0.94, z.z * 0.98), ob)
					s.dab(white, o * Vector3(0, z.y - 0.02, 0), Vector3(z.x + 0.06, 0.05, z.z + 0.06), ob)
					var long := z.z > z.x
					var at := Vector3(0, z.y + 0.17, 0.6) if long else Vector3(0.7, z.y + 0.17, 0)
					s.dab(dark, o * at, Vector3(0.05, 0.28, 0.38) if long else Vector3(0.42, 0.28, 0.05), ob)
					s.slab(screen, o * (at + (Vector3(0.03, 0, 0) if long else Vector3(0, 0, -0.03))), Vector3(0.01, 0.24, 0.34) if long else Vector3(0.38, 0.24, 0.01), ob)
					if e[0] == "counter": _row(s, r, goods, o * Vector3(0, z.y + 0.01, -0.55), ob, 0.9, 0.16, 0.2, shop)
				"display": # in the window: a plinth with the best things on it
					s.dab(white, o * Vector3(0, z.y / 2, 0), z, ob)
					for k in int(z.x / 0.75):
						var p := Vector3(-z.x / 2 + 0.4 + k * 0.75, z.y, 0)
						s.dab(hue, o * (p + Vector3(0, 0.10 + 0.08 * (k % 2), 0)), Vector3(0.42, 0.20 + 0.16 * (k % 2), 0.42), ob)
						_thing(s, r, goods, o * (p + Vector3(0, 0.20 + 0.16 * (k % 2), 0)), ob, shop)
				"stove":
					s.dab(steel, o * Vector3(0, z.y / 2, 0), z, ob)
					for k in 5: s.daub(dark, o * Transform3D(Basis.from_scale(Vector3(0.17, 0.02, 0.17)), Vector3(-1.2 + k * 0.6, z.y + 0.01, 0)), pole)
					for k in 3: s.daub(steel, o * Transform3D(Basis.from_scale(Vector3(0.16, 0.18, 0.16)), Vector3(-1.2 + k * 1.2, z.y + 0.10, 0)), pole)
					s.dab(steel, o * Vector3(0, 2.35, 0.0), Vector3(z.x, 0.55, 0.8), ob)
				"fridge":
					s.dab(steel, o * Vector3(0, z.y / 2, 0), z, ob)
					s.dab(dark, o * Vector3(z.x / 2 + 0.02, z.y * 0.55, 0.25), Vector3(0.03, 0.6, 0.04), ob)
				"bar":
					s.dab(hue, o * Vector3(0, z.y * 0.47, 0), Vector3(z.x, z.y * 0.94, z.z * 0.8), ob)
					s.dab(steel, o * Vector3(0, z.y - 0.02, 0), Vector3(z.x + 0.1, 0.06, z.z + 0.12), ob)
					for k in int(z.x / 1.2):
						s.daub(white, o * Transform3D(Basis.from_scale(Vector3(0.05, 0.10, 0.05)), Vector3(-z.x / 2 + 0.6 + k * 1.2, z.y + 0.06, 0.12)), pole)
						s.daub(goods[(k * 5 + 1) % 14], o * Transform3D(Basis.from_scale(Vector3(0.035, 0.18, 0.035)), Vector3(-z.x / 2 + 0.8 + k * 1.2, z.y + 0.10, -0.05)), pole)
				"stool":
					s.daub(steel, o * Transform3D(Basis.from_scale(Vector3(0.035, 0.70, 0.035)), Vector3(0, 0.35, 0)), pole)
					s.daub(steel, o * Transform3D(Basis.from_scale(Vector3(0.20, 0.03, 0.20)), Vector3(0, 0.02, 0)), pole)
					s.daub(hue, o * Transform3D(Basis.from_scale(Vector3(0.19, 0.09, 0.19)), Vector3(0, 0.72, 0)), pole)
				"booth":
					s.dab(hue, o * Vector3(0, z.y / 2 + 0.05, 0), Vector3(z.x, z.y - 0.1, 0.16), ob)
					for k in [-1, 1]: s.dab(hue, o * Vector3(0, 0.27, k * 0.30), Vector3(z.x, 0.46, 0.46), ob)
				"table":
					s.dab(white if h.plan == "diner" else wood, o * Vector3(0, z.y - 0.02, 0), Vector3(z.x, 0.05, z.z), ob)
					s.daub(steel, o * Transform3D(Basis.from_scale(Vector3(0.05, z.y, 0.05)), Vector3(0, z.y / 2, 0)), pole)
					if h.plan == "diner": for k in [-1, 1]: s.daub(goods[(e[3] % 7 + k + 7) % 14], o * Transform3D(Basis.from_scale(Vector3(0.10, 0.05, 0.10)), Vector3(k * 0.32, z.y + 0.03, 0)), pole)
				"desk":
					s.dab(pale, o * Vector3(0, z.y - 0.02, 0), Vector3(z.x, 0.045, z.z), ob)
					for x in [-1, 1]: s.dab(bar, o * Vector3(x * (z.x / 2 - 0.03), z.y / 2, 0), Vector3(0.04, z.y, z.z * 0.86), ob)
					s.dab(dark, o * Vector3(0, z.y + 0.26, -0.16), Vector3(0.62, 0.36, 0.03), ob)
					s.slab(screen, o * Vector3(0, z.y + 0.26, -0.143), Vector3(0.57, 0.31, 0.008), ob)
					s.dab(dark, o * Vector3(0, z.y + 0.01, 0.12), Vector3(0.42, 0.02, 0.14), ob)
					s.dab(goods[e[3] % 14], o * Vector3(0.55, z.y + 0.05, 0.05), Vector3(0.22, 0.09, 0.29), ob)
					s.dab(dark, o * Vector3(0.05, 0.46, 0.72), Vector3(0.44, 0.07, 0.42), ob) # chair
					s.dab(dark, o * Vector3(0.05, 0.78, 0.92), Vector3(0.42, 0.48, 0.05), ob)
					s.daub(steel, o * Transform3D(Basis.from_scale(Vector3(0.03, 0.42, 0.03)), Vector3(0.05, 0.22, 0.72)), pole)
				"screen": s.dab(Color(0.42, 0.55, 0.57), o * Vector3(0, z.y / 2, 0), z, ob)
				"cabinet":
					s.dab(white, o * Vector3(0, z.y / 2, 0), z, ob)
					for x in 3: for y in 4: s.dab(steel, o * Vector3((x - 1) * z.x / 3, 0.3 + y * z.y / 4, z.z / 2 + 0.01), Vector3(0.16, 0.025, 0.03), ob)
				"sofa":
					var cloth: Color = [Color(0.32, 0.46, 0.52), Color(0.62, 0.40, 0.28), Color(0.44, 0.48, 0.34)][e[3] % 3]
					s.daub(cloth, o * Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.25, 0)), Kit.block(Vector3(z.x, 0.42, z.z), 0.07))
					s.daub(cloth, o * Transform3D(Basis.IDENTITY, Vector3(z.x / 2 * (1 if o.origin.distance_to(h.t * Vector3(100, 0, 0)) < o.origin.distance_to(h.t * Vector3(-100, 0, 0)) else -1) * 0.75, 0.55, 0)), Kit.block(Vector3(0.2, 0.55, z.z), 0.07))
				"planter":
					s.dab(white, o * Vector3(0, z.y / 2, 0), z, ob)
					for k in 3: hedge[1].append(o * Transform3D(Basis(Vector3.UP, k * 2.0).scaled(Vector3(0.36, 0.55, 0.5)), Vector3(0, z.y + 0.12 + k * 0.20, 0)))
				"fountain":
					s.put(stone, o * Transform3D(Basis.from_scale(Vector3(1.25, 0.6, 1.25)), Vector3(0, 0.3, 0)), Kit.tube(1.0, 1.0, 1.0, 32))
					s.daub(Color(0.35, 0.60, 0.65), o * Transform3D(Basis.from_scale(Vector3(1.08, 0.02, 1.08)), Vector3(0, 0.62, 0)), Kit.tube(1.0, 1.0, 1.0, 32))
					s.daub(Color(0.93, 0.78, 0.45), o * Transform3D(Basis.from_scale(Vector3(0.12, 1.5, 0.12)), Vector3(0, 1.2, 0)), Kit.tube(0.5, 1.0, 1.0, 16))
					s.daub(Color(0.93, 0.78, 0.45), o * Transform3D(Basis.from_scale(Vector3.ONE * 0.7), Vector3(0, 2.15, 0)), CityLook._ball())
				"art":
					s.dab(white, o * Vector3(0, 0.45, 0), Vector3(z.x, 0.9, z.z), ob)
					s.daub(goods[e[3] % 14], o * Transform3D(Basis.from_euler(Vector3(0.6, 0.4, 0.3)), Vector3(0, 1.30, 0)), Kit.hoop(0.14, 0.30))
	CityLook.many(s, hedge[0], hedge[1], 40.0, false)

static func _glass() -> ShaderMaterial:
	CarView.prepare()
	return CarView.pane

# One row of goods along Z
static func _row(s: Scenery, r: RandomNumberGenerator, goods: Array, at: Vector3, b: Basis, long: float, tall: float, deep: float, shop: int) -> void:
	var z := -long / 2
	while z < long / 2 - 0.12:
		var w := r.randf_range(0.14, 0.34)
		if z + w > long / 2: break
		if r.randf() < 0.88: s.dab(goods[(r.randi() % 5 + shop * 3) % 14], at + b * Vector3(0, tall * 0.5 * 0.9, z + w / 2), Vector3(deep * r.randf_range(0.7, 0.95), tall * r.randf_range(0.6, 0.95), w * 0.92), b)
		z += w

# Something on show, to suit the shop
static func _thing(s: Scenery, r: RandomNumberGenerator, goods: Array, at: Vector3, b: Basis, shop: int) -> void:
	var c: Color = goods[r.randi() % 14]
	var white := Color(0.90, 0.89, 0.87)
	match shop:
		8: # a shoe
			s.dab(white, at + b * Vector3(0, 0.03, 0), Vector3(0.13, 0.05, 0.34), b)
			s.daub(c, Transform3D(b, at + b * Vector3(0, 0.10, 0.02)), Kit.block(Vector3(0.115, 0.10, 0.27), 0.03))
			s.daub(c, Transform3D(b, at + b * Vector3(0, 0.17, -0.09)), Kit.block(Vector3(0.11, 0.14, 0.12), 0.03))
		10: # a rocket
			s.daub(c, Transform3D(b, at + b * Vector3(0, 0.30, 0)), Kit.tube(0.09, 0.09, 0.44, 16))
			s.daub(white, Transform3D(b, at + b * Vector3(0, 0.60, 0)), Kit.tube(0.005, 0.09, 0.18, 16))
			for k in 3: s.dab(white, at + b * (Basis(Vector3.UP, k * TAU / 3) * Vector3(0.11, 0.10, 0)), Vector3(0.10, 0.18, 0.015), b * Basis(Vector3.UP, k * TAU / 3))
		12: # a tablet on a stand
			s.dab(Color(0.17, 0.17, 0.18), at + b * Vector3(0, 0.17, 0), Vector3(0.30, 0.22, 0.015), b * Basis(Vector3.RIGHT, -0.3))
			s.slab(Kit.glow(Color.from_hsv(r.randf(), 0.6, 0.9), 1.1), at + b * Vector3(0, 0.172, 0.010), Vector3(0.27, 0.19, 0.008), b * Basis(Vector3.RIGHT, -0.3))
		15: # a leg
			s.daub(c, Transform3D(b, at + b * Vector3(0, 0.45, 0)), Kit.tube(0.075, 0.055, 0.30, 14))
			s.daub(c, Transform3D(b, at + b * Vector3(0, 0.18, 0)), Kit.tube(0.055, 0.04, 0.24, 14))
			s.dab(Color(0.17, 0.17, 0.18), at + b * Vector3(0, 0.035, 0.05), Vector3(0.09, 0.07, 0.22), b)
		_:
			s.daub(c, Transform3D(b, at + b * Vector3(0, 0.11, 0)), Kit.block(Vector3(0.22, 0.22, 0.22), 0.03))
			s.daub(goods[r.randi() % 14], Transform3D(b * Basis(Vector3.UP, 0.4), at + b * Vector3(0, 0.29, 0)), Kit.block(Vector3(0.15, 0.15, 0.15), 0.02))

static var boards := {}
static func _board(s: Scenery, at: Transform3D, shop: int, second: int, wide: float) -> void: # one sign off the sheet
	var k := "%d %d" % [shop, second]
	if not boards.has(k):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [[-1, 1], [1, 1], [1, -1], [-1, 1], [1, -1], [-1, -1]]:
			st.set_normal(Vector3(0, 0, 1))
			st.set_uv(Vector2((second + 0.5 + v[0] * 0.494) / 2.0, (shop + 0.5 - v[1] * 0.485) / 16.0))
			st.add_vertex(Vector3(v[0] * 0.5, v[1] * 0.0625, 0))
		boards[k] = st.commit()
	if not boards.has("mat"):
		var m := StandardMaterial3D.new()
		m.albedo_texture = Scenery.tex("res://assets/city/signs.png")
		m.roughness = 0.4
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.22
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		boards["mat"] = m
	s.put(boards["mat"], at * Transform3D(Basis.from_scale(Vector3(wide, wide, 1.0)), Vector3.ZERO), boards[k])
