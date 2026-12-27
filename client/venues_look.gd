class_name VenuesLook
extends RefCounted
# How the buildings of shared/venues.gd look, outside and in, and what tells one office or arcade of shops from the next.
# Called from client/places_look.gd, which does the walls, stairs and rails they have in common.
const GOLD := Color(0.93, 0.78, 0.45)
const DARK := Color(0.13, 0.13, 0.14)
const STEEL := Color(0.72, 0.74, 0.76)
const WHITE := Color(0.90, 0.89, 0.86)
const WALNUT := Color(0.36, 0.23, 0.15)
const NAMES := {
	"bank": ["CHASSIS MANHATTAN", "WELLS CARGO", "BANK OF AMPERICA", "IRON SAVINGS & LOAN", "CITY COPPER TRUST", "GOLDMAN STACKS"],
	"firehouse": ["ENGINE COMPANY 14", "LADDER COMPANY 7", "ENGINE COMPANY 54", "RESCUE 1", "ENGINE COMPANY 23"],
	"club": ["THE BLUE FUSE", "SMOKY VALVE", "BIRD & BOLT", "THE SPARK GAP", "MINTON'S MOTOR", "CAFE CAPACITOR"],
	"hotel": ["THE WALDROID", "THE PLAZMA", "HOTEL ZERO", "THE ALGONQUIRK", "THE CARBYLE", "RIVET CARLTON", "HOTEL CHELSEA COIL", "THE STANDBY"],
	"museum": ["MUSEUM OF UNNATURAL HISTORY", "THE METALOPOLITAN", "MUSEUM OF MODERN PARTS", "THE FRICTION COLLECTION"],
	"arcade": ["PIXEL PALACE", "INSERT COIN", "GAME OVER EASY", "TILT!", "HIGH SCORE", "BONUS LEVEL"],
	"trattoria": ["RAY'S ORIGINAL ROBOT PIZZA", "MAMMA MACHINA", "LITTLE ITOOLY", "JOE'S TOWER PIZZA", "LOMBARDI'S & BOLTS", "SLICE OF LIFE"],
	"noodles": ["BOWL BEARING", "RAM-EN", "WOK THIS WAY", "NOODLE.EXE", "GOLDEN GASKET", "MOMOFU-CHIP"],
	"grand": ["LE CIRCUIT", "CHEZ TORQUE", "ELEVEN MEGAWATT PARK", "DELMONI-CO2", "KEEN'S SOCKETHOUSE", "LE BERNARD-TIN"],
	"office": ["BOLT TOWER", "THE DAILY SPROCKET", "COGITO INSURANCE", "LATHE LABS", "PISTON PARTNERS", "HEXAGON HOUSE", "WRENCH & SONS", "OVERCLOCK MEDIA", "THE FLATIRON WORKS", "RADIO K-BOT", "SOLDER & SOLDER LAW", "TORQUE CAPITAL"],
	"atrium": ["THE GALLERIES", "GEAR & CO", "TOCK HOUSE", "BLOOMINGDROID'S", "SPROCKET'S FIFTH", "THE COLONNADE", "MACE'S", "BERGDORF GOODBOT"]}
const TONES := { # accent, walls, per plan; the building's number picks
	"bank": [[Color(0.10, 0.28, 0.22), Color(0.86, 0.82, 0.72)], [Color(0.42, 0.10, 0.10), Color(0.82, 0.83, 0.80)], [Color(0.11, 0.18, 0.36), Color(0.88, 0.85, 0.80)]],
	"firehouse": [[Color(0.70, 0.08, 0.06), Color(0.80, 0.78, 0.70)]],
	"club": [[Color(0.14, 0.16, 0.42), Color(0.22, 0.21, 0.38)], [Color(0.45, 0.07, 0.10), Color(0.38, 0.13, 0.14)], [Color(0.06, 0.28, 0.26), Color(0.14, 0.28, 0.27)]],
	"hotel": [[Color(0.45, 0.07, 0.10), Color(0.84, 0.74, 0.56)], [Color(0.08, 0.26, 0.24), Color(0.74, 0.82, 0.76)], [Color(0.13, 0.17, 0.36), Color(0.88, 0.82, 0.74)], [Color(0.52, 0.32, 0.10), Color(0.66, 0.46, 0.40)]],
	"museum": [[Color(0.40, 0.14, 0.10), Color(0.88, 0.86, 0.80)], [Color(0.10, 0.26, 0.34), Color(0.58, 0.66, 0.66)]],
	"arcade": [[Color(0.80, 0.12, 0.45), Color(0.13, 0.08, 0.22)], [Color(0.08, 0.55, 0.75), Color(0.07, 0.10, 0.22)], [Color(0.90, 0.45, 0.08), Color(0.20, 0.08, 0.14)]],
	"trattoria": [[Color(0.55, 0.13, 0.09), Color(0.90, 0.80, 0.62)], [Color(0.12, 0.32, 0.18), Color(0.88, 0.72, 0.54)], [Color(0.62, 0.34, 0.08), Color(0.84, 0.60, 0.46)]],
	"noodles": [[Color(0.60, 0.07, 0.05), Color(0.46, 0.33, 0.25)], [Color(0.07, 0.20, 0.34), Color(0.78, 0.70, 0.56)], [Color(0.10, 0.10, 0.11), Color(0.50, 0.16, 0.12)]],
	"grand": [[Color(0.10, 0.24, 0.20), Color(0.80, 0.76, 0.64)], [Color(0.38, 0.06, 0.09), Color(0.86, 0.78, 0.64)], [Color(0.10, 0.13, 0.28), Color(0.76, 0.77, 0.78)]],
	"office": [[Color(0.10, 0.30, 0.42), Color(0.90, 0.89, 0.86)], [Color(0.62, 0.16, 0.10), Color(0.92, 0.90, 0.84)], [Color(0.12, 0.36, 0.26), Color(0.84, 0.88, 0.84)], [Color(0.70, 0.44, 0.08), Color(0.88, 0.88, 0.90)], [Color(0.30, 0.20, 0.46), Color(0.90, 0.88, 0.92)]],
	"atrium": [[Color(0.16, 0.30, 0.26), Color(0.92, 0.88, 0.80)], [Color(0.45, 0.10, 0.16), Color(0.94, 0.91, 0.88)], [Color(0.10, 0.12, 0.16), Color(0.90, 0.90, 0.90)]]}

static func tones(h: Dictionary) -> Array: return TONES[h.plan][h.brand % TONES[h.plan].size()] if TONES.has(h.plan) else []

static func ground(h: Dictionary, up: bool) -> Material: # the floor, street level or upstairs
	var k: int = h.brand
	var c: Color = tones(h)[0] if TONES.has(h.plan) else Color(0.4, 0.3, 0.2)
	match h.plan:
		"bank": return Homes.ground(2, Color(0.30, 0.29, 0.27), Color(0.80, 0.77, 0.70)) if not up else Homes.ground(1, Color(0.36, 0.22, 0.13))
		"firehouse": return Kit.shell(Color(0.24, 0.245, 0.25), 0.45, 0.0) if not up else Homes.ground(0, Color(0.50, 0.36, 0.22))
		"club": return Homes.ground(0, Color(0.20, 0.11, 0.07)) if not up else Homes.ground(4, c.darkened(0.45), GOLD.darkened(0.45))
		"hotel": return Homes.ground(2, c.darkened(0.45), Color(0.82, 0.79, 0.72)) if not up else Homes.ground(0, Color(0.44, 0.29, 0.18))
		"museum": return Homes.ground(1, Color(0.42, 0.27, 0.15)) if k % 2 else Homes.ground(2, Color(0.55, 0.52, 0.47), Color(0.78, 0.75, 0.69))
		"trattoria": return Homes.ground(2, Color(0.52, 0.22, 0.14), Color(0.70, 0.36, 0.22)) if k % 2 else Homes.ground(0, Color(0.44, 0.27, 0.16))
		"noodles": return Homes.ground(0, Color(0.22, 0.14, 0.10)) if not up else Homes.ground(0, Color(0.52, 0.38, 0.24))
		"grand": return Homes.ground(1, Color(0.42, 0.25, 0.14)) if up or k % 2 else Homes.ground(4, c.darkened(0.25), GOLD.darkened(0.35))
		"arcade": return Homes.ground(4, Color(0.06, 0.04, 0.12), c)
		"office": return [Homes.ground(2, Color(0.20, 0.21, 0.22), Color(0.26, 0.27, 0.28)), Homes.ground(1, Color(0.50, 0.32, 0.18)), Homes.ground(2, Color(0.62, 0.60, 0.56), Color(0.70, 0.68, 0.64)), Homes.ground(0, Color(0.46, 0.34, 0.24))][k % 4] if not up else Homes.ground(4, c.lerp(Color(0.30, 0.31, 0.33), 0.72), c.lerp(Color(0.38, 0.39, 0.41), 0.72))
		"atrium": return [Homes.ground(2, Color(0.12, 0.12, 0.13), Color(0.86, 0.84, 0.79)), Homes.ground(1, Color(0.52, 0.36, 0.22)), Homes.ground(3, c, Color(0.86, 0.83, 0.77))][k % 3]
	return null

static func _fit(words: String, wide: float, most: float) -> float: return minf(most, wide / (words.length() * 40.0))

static func named(h: Dictionary) -> String: return NAMES[h.plan][h.brand % NAMES[h.plan].size()]

# ---------- outside ----------
static func outside(s: Scenery, h: Dictionary, r: RandomNumberGenerator, stone: Material) -> void:
	var f: Transform3D = h.t * Transform3D(Basis.IDENTITY, Vector3(0, 0, h.d / 2)) # foot of the front wall, +Z into the street
	var b := f.basis
	var w: float = h.w
	var c: Color = tones(h)[0]
	var name_ := named(h)
	var warm := Kit.glow(Color(1.0, 0.80, 0.52), 2.2)
	match h.plan:
		"trattoria", "noodles", "grand": StockLook.outside(s, h, f, c, name_, stone)
		"bank":
			var shaft := Kit.tube(0.86, 1.0, 1.0, 24)
			for x in [-w / 2 + 0.62, -1.72, 1.72, w / 2 - 0.62]:
				s.slab(stone, f * Vector3(x, 0.20, 0.42), Vector3(0.92, 0.42, 0.86), b)
				s.put(stone, f * Transform3D(Basis.from_scale(Vector3(0.33, 4.85, 0.33)), Vector3(x, 2.83, 0.42)), shaft)
				for y in [0.47, 5.12]: s.put(stone, f * Transform3D(Basis.from_scale(Vector3(0.40, 0.14, 0.40)), Vector3(x, y, 0.42)), Kit.tube(1.0, 1.0, 1.0, 24))
				s.slab(stone, f * Vector3(x, 5.30, 0.42), Vector3(0.94, 0.22, 0.88), b)
			s.slab(stone, f * Vector3(0, 5.78, 0.44), Vector3(w + 0.30, 0.74, 0.96), b)
			s.slab(stone, f * Vector3(0, 6.21, 0.52), Vector3(w + 0.62, 0.16, 1.24), b)
			for k in int(w / 0.42): s.slab(stone, f * Vector3(-w / 2 + 0.21 + k * 0.42, 6.07, 0.98), Vector3(0.20, 0.13, 0.14), b)
			for k in 7: s.slab(stone, f * Vector3(0, 6.38 + k * 0.17, 0.46), Vector3((w + 0.3) * (1.0 - k / 7.0), 0.18, 0.94), b) # gable
			s.daub(GOLD, f * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.36, 0.10, 0.36)), Vector3(0, 6.80, 0.95)), Kit.tube(1.0, 1.0, 1.0, 24))
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 5.78, 0.935)), name_, Color(0.10, 0.08, 0.05), _fit(name_, w - 1.0, 0.0105))
			_flags(s, f, [-w / 2 + 1.45, w / 2 - 1.45], c, 3.7)
		"firehouse":
			var gx := -w / 2 + 0.24 + 0.5 + 1.85
			for x in [-1, 1]: s.dab(c, f * Vector3(gx + x * 2.02, 1.55, 0.07), Vector3(0.34, 3.1, 0.22), b)
			s.dab(c, f * Vector3(gx, 3.12, 0.07), Vector3(4.38, 0.34, 0.24), b)
			for k in 5: s.dab(Color(0.78, 0.79, 0.80), f * Vector3(gx, 2.90 - k * 0.055, -0.02 + 0.03 * (k % 2)), Vector3(3.68, 0.05, 0.16), b) # shutter, rolled up
			s.slab(stone, f * Vector3(0, 3.62, 0.10), Vector3(w - 0.6, 0.56, 0.20), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.62, 0.21)), name_, Color(0.30, 0.02, 0.015), _fit(name_, w - 1.6, 0.0098))
			for x in [-1, 1]: # red lanterns
				s.dab(DARK, f * Vector3(gx + x * 2.02, 2.42, 0.28), Vector3(0.08, 0.08, 0.26), b)
				s.put(Kit.glow(Color(1.0, 0.10, 0.05), 2.2), f * Transform3D(Basis.from_scale(Vector3(0.11, 0.26, 0.11)), Vector3(gx + x * 2.02, 2.42, 0.42)), Kit.tube(0.7, 1.0, 1.0, 12))
			s.daub(GOLD, f * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.17, 0.10, 0.17)), Vector3(w / 2 - 0.5, 1.75, 0.08)), Kit.tube(1.0, 1.0, 1.0, 20)) # bell
			for k in 9: s.dab(Color(0.94, 0.80, 0.12) if k % 2 else DARK, f * Vector3(gx - 1.6 + k * 0.4, 0.045, 0.7), Vector3(0.4, 0.012, 0.35), b) # keep clear
			_flags(s, f, [w / 2 - 1.35], Color(0.72, 0.10, 0.08), 5.5)
		"club":
			var neon := Kit.glow([Color(0.25, 0.55, 1.0), Color(1.0, 0.18, 0.30), Color(0.10, 0.95, 0.75)][h.brand % 3], 3.4)
			var second := Kit.glow(Color(1.0, 0.62, 0.18), 3.0)
			for x in [-w / 2 + 0.9, w / 2 - 0.9]: s.dab(c.darkened(0.3), f * Vector3(x, 1.55, 0.06), Vector3(1.0, 3.1, 0.12), b)
			s.dab(c.darkened(0.35), f * Vector3(0, 3.02, 1.05), Vector3(2.7, 0.30, 2.1), b) # canopy out to the kerb
			s.dab(GOLD, f * Vector3(0, 2.86, 1.05), Vector3(2.76, 0.05, 2.16), b)
			for x in [-1, 1]: s.dab(GOLD, f * Vector3(x * 1.24, 1.44, 1.98), Vector3(0.05, 2.84, 0.05), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.02, 2.11)), name_, Color(0.9, 0.62, 0.25), _fit(name_, 2.4, 0.005))
			var sign_ := f * Transform3D(Basis.IDENTITY, Vector3(0, 4.45, 0.16)) # tubes: a frame, the name, a horn
			s.dab(Color(0.05, 0.05, 0.06), sign_ * Vector3(0, 0, -0.05), Vector3(w * 0.72, 1.5, 0.08), b)
			for y in [-0.70, 0.70]: s.slab(neon, sign_ * Vector3(0, y, 0), Vector3(w * 0.70, 0.035, 0.035), b)
			for x in [-1, 1]: s.slab(neon, sign_ * Vector3(x * w * 0.35, 0, 0), Vector3(0.035, 1.42, 0.035), b)
			s._sign(sign_ * Transform3D(Basis.IDENTITY, Vector3(0.45, 0.12, 0.02)), name_, Color(1.3, 0.95, 0.55), _fit(name_, w * 0.50, 0.0095))
			s._sign(sign_ * Transform3D(Basis.IDENTITY, Vector3(0.45, -0.42, 0.02)), "JAZZ   TILL   LATE", Color(0.35, 0.75, 1.3) if h.brand % 3 else Color(1.3, 0.35, 0.40), 0.0042)
			var horn := sign_ * Transform3D(Basis(Vector3.BACK, 0.35), Vector3(-w * 0.27, 0.0, 0.02))
			s.slab(second, horn * Vector3(0, 0.18, 0), Vector3(0.045, 0.70, 0.045), horn.basis)
			s.slab(second, horn * Vector3(-0.10, 0.54, 0), Vector3(0.24, 0.045, 0.045), horn.basis)
			for k in 7:
				var a := PI + k * PI / 6
				s.slab(second, horn * Vector3(0.15 + cos(a) * 0.15, -0.17 + sin(a) * 0.17, 0), Vector3(0.10, 0.045, 0.045), horn.basis * Basis(Vector3.BACK, a + PI / 2))
			s.slab(second, horn * Vector3(0.34, -0.02, 0), Vector3(0.045, 0.34, 0.045), horn.basis * Basis(Vector3.BACK, -0.25))
			_posters(s, r, f, [-w / 2 + 0.9, w / 2 - 0.9])
			s._lamp(f * Vector3(0, 3.6, 1.6), [Color(0.35, 0.6, 1.0), Color(1.0, 0.3, 0.35), Color(0.3, 1.0, 0.8)][h.brand % 3], 2.0, 7.0)
		"hotel":
			s.dab(c, f * Vector3(0, 3.02, 1.10), Vector3(3.3, 0.34, 2.2), b) # canopy
			s.dab(c, f * Vector3(0, 3.24, 1.10), Vector3(2.5, 0.14, 2.0), b)
			for k in 11: s.dab(GOLD, f * Vector3(-1.5 + k * 0.3, 2.81, 2.21), Vector3(0.14, 0.09, 0.02), b)
			for x in [-1, 1]:
				s.dab(GOLD, f * Vector3(x * 1.5, 1.42, 2.08), Vector3(0.06, 2.8, 0.06), b)
				for y in 2: s.daub(Color(0.90, 0.72, 0.36), f * Transform3D(Basis.from_scale(Vector3(0.22, 0.30, 0.22)), Vector3(x * 1.62, 0.17 + y * 0.01, 0.45)), Kit.tube(1.0, 0.8, 1.0, 16))
				var bush := Transform3D(Basis.from_scale(Vector3(0.45, 0.9, 0.45)), Vector3(x * 1.62, 0.85, 0.45))
				CityLook.many(s, CityLook._hedge()[0], [f * bush], 45.0, false)
			s.slab(warm, f * Vector3(0, 2.84, 1.10), Vector3(2.7, 0.02, 1.5), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.02, 2.21)), name_, GOLD * 0.62, _fit(name_, 2.9, 0.0055))
			s.dab(Color(0.45, 0.05, 0.06), f * Vector3(0, 0.05, 1.5), Vector3(1.7, 0.012, 3.0), b) # carpet
			var long := 4.4
			var blade := f * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-w / 2 + 0.7, 4.2 + long / 2, 0.75))
			s.dab(c.darkened(0.2), blade.origin, Vector3(1.05, long, 0.24), blade.basis)
			for x in [-1, 1]: for e in [-1, 1]: s.slab(Kit.glow(Color(1.0, 0.70, 0.30), 2.4), blade * Vector3(x * 0.47, 0, e * 0.13), Vector3(0.03, long - 0.15, 0.03), blade.basis)
			for e in [0.0, PI]: s._sign(blade * Transform3D(Basis(Vector3.UP, e), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.13)), "HOTEL", Color(1.1, 0.80, 0.42), 0.0082, true)
			_flags(s, f, [0.0], c, 4.35)
		"museum":
			for x in [-1.75, 1.75]:
				s.slab(stone, f * Vector3(x, 0.28, 0.36), Vector3(0.82, 0.56, 0.74), b)
				s.put(stone, f * Transform3D(Basis.from_scale(Vector3(0.29, 3.1, 0.29)), Vector3(x, 2.05, 0.36)), Kit.tube(0.86, 1.0, 1.0, 24))
			s.slab(stone, f * Vector3(0, 3.82, 0.38), Vector3(4.5, 0.46, 0.86), b)
			s.slab(stone, f * Vector3(0, 4.10, 0.42), Vector3(4.8, 0.12, 1.0), b)
			for k in 2: s.slab(stone, f * Vector3(0, 0.045 + k * 0.05, 0.75 - k * 0.22), Vector3(3.2, 0.06, 0.9 - k * 0.3), b) # steps, low enough to walk over
			s.slab(stone, f * Vector3(0, 6.42, 0.12), Vector3(w - 0.4, 0.62, 0.24), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 6.42, 0.25)), name_, Color(0.09, 0.07, 0.05), _fit(name_, w - 1.0, 0.0098))
			var shows: Array = [["GIANTS", "OF THE", "IRON AGE"], ["THE", "HUMAN", "ENIGMA"], ["RUST:", "A LOVE", "STORY"], ["LOST", "TOOLS OF", "ATLANTIS"]]
			for x in [-1, 1]: # banners over the windows' outer edge
				var q := f * Transform3D(Basis.IDENTITY, Vector3(x * (w / 2 - 0.72), 3.9, 0.20))
				var hue: Color = [c, Color(0.80, 0.52, 0.12), Color(0.12, 0.34, 0.30)][(h.brand + (x + 1) / 2) % 3]
				s.dab(hue, q.origin, Vector3(1.05, 3.9, 0.03), b)
				for y in [-1.95, 1.95]: s.dab(GOLD, q * Vector3(0, y, 0), Vector3(1.2, 0.05, 0.05), b)
				for k in 3: s._sign(q * Transform3D(Basis.IDENTITY, Vector3(0, 1.35 - k * 0.36, 0.02)), shows[(h.brand + x + 1) % 4][k], Color(0.60, 0.58, 0.52), 0.0033)
				s.daub(WHITE, q * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.34, 0.02, 0.34)), Vector3(0, -0.75, 0.02)), Kit.tube(1.0, 1.0, 1.0, 24)) # a face on a coin
				for e in [-1, 1]: s.dab(hue.darkened(0.4), q * Vector3(e * 0.12, -0.68, 0.035), Vector3(0.09, 0.09, 0.02), b)
				s.dab(hue.darkened(0.4), q * Vector3(0, -0.90, 0.035), Vector3(0.26, 0.05, 0.02), b)
		"arcade":
			var glows := [Kit.glow(Color(1.0, 0.12, 0.50), 2.6), Kit.glow(Color(0.10, 0.70, 1.0), 2.6), Kit.glow(Color(1.0, 0.72, 0.10), 2.6)]
			s.dab(Color(0.07, 0.06, 0.10), f * Vector3(0, 3.75, 0.28), Vector3(w - 0.3, 1.35, 0.60), b)
			for k in 3: # nested frames of light
				var in_ := 0.10 + k * 0.10
				for y in [-1, 1]: s.slab(glows[(k + h.brand) % 3], f * Vector3(0, 3.75 + y * (0.66 - in_), 0.60), Vector3(w - 0.4 - in_ * 2, 0.04, 0.04), b)
				for x in [-1, 1]: s.slab(glows[(k + h.brand) % 3], f * Vector3(x * (w / 2 - 0.2 - in_), 3.75, 0.60), Vector3(0.04, 1.30 - in_ * 2, 0.04), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.75, 0.62)), name_, Color(1.4, 1.2, 0.6), _fit(name_, w - 3.6, 0.0125))
			for x in [-1, 1]:
				_invader(s, f * Transform3D(Basis.IDENTITY, Vector3(x * (w / 2 - 1.15), 3.75, 0.62)), glows[(h.brand + 1) % 3], 0.068)
				for k in 6: s.slab(glows[(k + h.brand) % 3], f * Vector3(x * (w / 2 - 0.22), 0.45 + k * 0.45, 0.05), Vector3(0.34, 0.30, 0.10), b)
				for k in 6: s.slab(glows[(k + 1 + h.brand) % 3], f * Vector3(x * 1.45, 0.45 + k * 0.45, 0.05), Vector3(0.22, 0.30, 0.10), b)
			for k in int((w - 0.6) / 0.35): s.slab(warm, f * Vector3(-w / 2 + 0.45 + k * 0.35, 3.05, 0.50), Vector3(0.09, 0.05, 0.09), b)
			s._lamp(f * Vector3(0, 3.0, 1.5), Color(1.0, 0.4, 0.7) if h.brand % 3 == 0 else Color(0.4, 0.75, 1.0), 2.2, 7.0)
		"office": _office_out(s, h, f, b, w, c, name_, stone, warm)
		"atrium":
			var up: float = h.tall
			for x in [-1, 1]: # a portal two storeys high
				s.slab(stone, f * Vector3(x * 2.25, 2.75, 0.16), Vector3(0.62, 5.5, 0.34), b)
				s.dab(GOLD, f * Vector3(x * 2.25, 2.6, 0.36), Vector3(0.10, 0.75, 0.08), b)
				s.slab(warm, f * Vector3(x * 2.25, 2.6, 0.40), Vector3(0.16, 0.5, 0.12), b)
				_flags(s, f, [x * (w / 2 - 1.0)], c, 4.6)
			s.slab(stone, f * Vector3(0, 5.72, 0.20), Vector3(5.5, 0.66, 0.46), b)
			s.slab(stone, f * Vector3(0, 6.12, 0.26), Vector3(5.9, 0.14, 0.62), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 5.72, 0.44)), name_, Color(0.10, 0.08, 0.05), _fit(name_, 4.9, 0.0092))
			s.dab(c.darkened(0.2), f * Vector3(0, 3.0, 0.85), Vector3(3.8, 0.16, 1.7), b)
			s.dab(GOLD, f * Vector3(0, 2.90, 0.85), Vector3(3.86, 0.05, 1.76), b)
			for x in [-1, 1]: # scalloped blinds at street level
				for k in 6: s.dab(c if k % 2 else WHITE, f * Vector3(x * (w / 2 - 1.55) + (k - 2.5) * 0.36, 2.76, 0.42), Vector3(0.36, 0.03, 0.90), b * Basis(Vector3.RIGHT, 0.45))
			if up > 9.0: for k in 3: s.slab(stone, f * Vector3(0, up - 0.2 + k * 0.02, 0.12 + k * 0.05), Vector3(w * 0.5 - k * 0.6, 0.34, 0.2), b)

static func _office_out(s: Scenery, h: Dictionary, f: Transform3D, b: Basis, w: float, c: Color, name_: String, stone: Material, warm: Material) -> void:
	match int(h.brand) % 4:
		0: # a glass and steel canopy hung on rods, the name standing on it
			s.dab(DARK, f * Vector3(0, 2.98, 0.95), Vector3(4.6, 0.12, 1.9), b)
			s.slab(warm, f * Vector3(0, 2.91, 0.95), Vector3(3.8, 0.02, 1.2), b)
			for x in [-1, 1]: s.dab(STEEL, f * Vector3(x * 1.9, 3.75, 0.82), Vector3(0.035, 0.035, 2.25), b * Basis(Vector3.RIGHT, 0.72))
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.27, 1.88)), name_, Color(0.05, 0.05, 0.05), _fit(name_, 4.4, 0.0062))
			for k in 5: s.dab(c, f * Vector3(-w / 2 + 0.28, 1.2 + k * 1.9, 0.12), Vector3(0.24, 1.7, 0.24), b)
		1: # deco: a stepped stone portal, gilded sunburst, a clock
			for x in [-1, 1]: for k in 3: s.slab(stone, f * Vector3(x * (1.42 + k * 0.26), 1.75 + (2 - k) * 0.24, 0.22 - k * 0.06), Vector3(0.28, 3.5 + (2 - k) * 0.48, 0.44 - k * 0.12), b)
			s.slab(stone, f * Vector3(0, 3.55, 0.20), Vector3(3.0, 0.9, 0.40), b)
			for k in 9:
				var a := (k - 4) * 0.30
				s.dab(GOLD, f * Vector3(sin(a) * 0.72, 4.05 + cos(a) * 0.72, 0.16), Vector3(0.07, 0.95, 0.10), b * Basis(Vector3.BACK, -a))
			s.daub(WHITE, f * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.40, 0.14, 0.40)), Vector3(0, 4.15, 0.26)), Kit.tube(1.0, 1.0, 1.0, 28))
			s.dab(DARK, f * Vector3(0, 4.27, 0.345), Vector3(0.035, 0.26, 0.02), b)
			s.dab(DARK, f * Vector3(0.09, 4.15, 0.345), Vector3(0.20, 0.035, 0.02), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.38, 0.41)), name_, Color(0.10, 0.07, 0.03), _fit(name_, 2.8, 0.0060))
			for x in [-1, 1]: s.slab(warm, f * Vector3(x * 2.25, 2.2, 0.22), Vector3(0.16, 0.7, 0.14), b)
		2: # a coloured frame round the whole ground floor and a tall sign up the corner
			s.dab(c, f * Vector3(0, 3.16, 0.32), Vector3(w + 0.1, 0.34, 0.72), b)
			for x in [-1, 1]: s.dab(c, f * Vector3(x * (w / 2 - 0.10), 1.6, 0.32), Vector3(0.30, 3.2, 0.72), b)
			s.slab(warm, f * Vector3(0, 2.98, 0.42), Vector3(w - 0.8, 0.02, 0.16), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.16, 0.69)), name_, Color(0.62, 0.61, 0.58), _fit(name_, w - 2.0, 0.0052))
			var q := f * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w / 2 - 0.35, 6.4, 0.55))
			s.dab(c, q.origin, Vector3(0.85, 4.6, 0.16), q.basis)
			for e in [0.0, PI]: s._sign(q * Transform3D(Basis(Vector3.UP, e), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.09)), name_.split(" ")[-1].left(8), Color(0.62, 0.61, 0.58), 0.0066, true)
		3: # news in lights round the front, and a slab with the name beside the door
			s.dab(Color(0.04, 0.04, 0.045), f * Vector3(0, 3.30, 0.14), Vector3(w + 0.1, 0.62, 0.28), b)
			var news: String = ["ROBOT BITES DOG * OIL UP 3 CENTS *", "FRONT CLOSES IN: OFFICIALS SAY RUN *", "KNICKS LOSE AGAIN * RAIN OF BOLTS LATER *"][int(h.brand / 4) % 3]
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.30, 0.29)), news, Color(1.5, 0.75, 0.12), _fit(news, w - 0.3, 0.0085))
			s.slab(stone, f * Vector3(-2.35, 1.35, 0.35), Vector3(1.3, 2.7, 0.30), b) if w > 11.5 else null
			s.dab(DARK, f * Vector3(0, 2.86, 0.62), Vector3(3.4, 0.10, 1.24), b)
			s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 3.95, 0.06)), name_, Color(0.05, 0.05, 0.05), _fit(name_, w - 2.0, 0.0085))
			for x in [-1, 1]: s.dab(c, f * Vector3(x * (w / 2 - 0.3), 6.7, 0.35), Vector3(0.05, 4.8, 0.62), b)

static func _flags(s: Scenery, f: Transform3D, xs: Array, c: Color, y: float) -> void: # on poles leaning out over the pavement
	for x in xs:
		var p := f * Transform3D(Basis(Vector3.RIGHT, 0.85), Vector3(x, y, 0.05))
		s.dab(WHITE, p * Vector3(0, 0.95, 0), Vector3(0.05, 1.9, 0.05), p.basis)
		s.daub(GOLD, p * Transform3D(Basis.from_scale(Vector3.ONE * 0.07), Vector3(0, 1.93, 0)), CityLook._ball())
		for k in 4: s.dab([c, WHITE, c, GOLD][k] if k != 3 else c.lightened(0.12), f * Vector3(x + 0.02 * sin(k * 2.0), y + 0.62 - k * 0.24, 0.98 + 0.03 * sin(k * 1.7)), Vector3(0.025, 0.25, 0.92), f.basis * Basis(Vector3.UP, 0.10 * sin(k * 1.3)))

static func _posters(s: Scenery, r: RandomNumberGenerator, f: Transform3D, xs: Array) -> void:
	for x in xs:
		s.dab(GOLD, f * Vector3(x, 1.65, 0.13), Vector3(0.78, 1.16, 0.04), f.basis)
		Homes._picture(s, r, f * Transform3D(Basis.IDENTITY, Vector3(x, 1.65, 0.14)), "music")
		s._sign(f * Transform3D(Basis.IDENTITY, Vector3(x, 2.38, 0.14)), "TONIGHT", Color(0.60, 0.45, 0.20), 0.0032, false, 45.0)

const BUG := ["..X.....X..", "...X...X...", "..XXXXXXX..", ".XX.XXX.XX.", "XXXXXXXXXXX", "X.XXXXXXX.X", "X.X.....X.X", "...XX.XX..."]
static func _invader(s: Scenery, at: Transform3D, m: Material, size: float) -> void:
	for y in BUG.size(): for x in 11: if BUG[y][x] == "X": s.slab(m, at * Vector3((x - 5) * size, (3.5 - y) * size, 0), Vector3(size * 0.9, size * 0.9, 0.04), at.basis)

# ---------- inside: lights and what hangs on the walls ----------
static func inside(s: Scenery, h: Dictionary, r: RandomNumberGenerator, q: int) -> void:
	var t: Transform3D = h.t
	var b := t.basis
	var w: float = h.w
	var d: float = h.d
	var x1 := w / 2 - Places.T
	var z1 := d / 2 - Places.T
	var c: Color = tones(h)[0]
	var warm := Kit.glow(Color(1.0, 0.78, 0.48), 2.4)
	var light := Kit.glow(Color(1.0, 0.93, 0.82), 2.4)
	var glows := [Kit.glow(Color(1.0, 0.12, 0.50), 2.2), Kit.glow(Color(0.10, 0.70, 1.0), 2.2), Kit.glow(Color(1.0, 0.72, 0.10), 2.2)]
	var ball := CityLook._ball()
	var lamp := func(at: Vector3, col: Color, e: float, far: float, share: float) -> void: if r.randf() < share: s._lamp(t * at, col, e, far)
	match h.plan:
		"trattoria", "noodles", "grand": StockLook.inside(s, h, r, q)
		"bank":
			for x in [-1.9, 0.3, 2.5]: for z in [0.6, 3.6]: # globes on long stems
				s.dab(GOLD, t * Vector3(x, h.tall - 0.95, z), Vector3(0.03, 1.4, 0.03), b)
				s.put(warm, t * Transform3D(Basis.from_scale(Vector3.ONE * 0.26), Vector3(x, h.tall - 1.75, z)), ball)
			for k in int(d / 1.6): for x in [-1, 1]: s.dab(GOLD, t * Vector3(x * (x1 - 0.03), h.tall - 0.62, -z1 + 0.8 + k * 1.6), Vector3(0.06, 0.12, 0.9), b)
			for x in [-1, 1]: s.dab(c, t * Vector3(x * (x1 - 0.02), 0.62, 0.7), Vector3(0.04, 1.1, z1 * 1.3), b) # dado
			for x in [-1.6, 2.0]: s.slab(light, t * Vector3(x, 3.04, -z1 + 1.7), Vector3(1.2, 0.04, 0.16), b)
			_clock(s, t * Transform3D(Basis.IDENTITY, Vector3(1.2, 4.95, -z1 + 0.04)), 0.45)
			lamp.call(Vector3(0.3, 4.3, 2.0), Color(1.0, 0.86, 0.66), 3.6, 9.5, [0.0, 0.6, 1.0][q])
		"firehouse":
			for f in 2:
				for z in [-3.4, 0.4, 4.0]: s.slab(light, t * Vector3(-0.6, (f + 1) * 3.3 - 0.26, z), Vector3(0.16, 0.05, 1.5), b)
			for x in [-1, 1]: s.dab(c, t * Vector3(x * (x1 - 0.015), 0.65, 0), Vector3(0.03, 1.3, z1 * 2), b)
			s._sign(t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-x1 + 0.03, 2.35, 1.0)), "NEVER LATE", Color(0.40, 0.04, 0.03), 0.0075, false, 40.0)
			for k in 4: Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-x1 + 0.02, 4.95, -2.6 + k * 1.7)), "bedroom")
			lamp.call(Vector3(0.4, 2.7, 1.0), Color(1.0, 0.92, 0.80), 2.6, 8.0, [0.0, 0.5, 1.0][q])
			lamp.call(Vector3(-0.4, 5.9, 1.0), Color(1.0, 0.88, 0.70), 2.4, 8.0, [0.0, 0.3, 0.9][q])
		"club":
			for z in [-2.6, -0.6, 1.4]: # strings of bulbs from wall to wall
				for k in 13:
					var u := k / 12.0
					s.slab(warm, t * Vector3(lerpf(-x1 + 0.2, x1 - 0.2, u), 5.4 - sin(u * PI) * 0.55, z), Vector3(0.07, 0.09, 0.07), b)
			var neon: Material = [Kit.glow(Color(0.25, 0.55, 1.0), 3.0), Kit.glow(Color(1.0, 0.18, 0.30), 3.0), Kit.glow(Color(0.10, 0.95, 0.75), 3.0)][h.brand % 3]
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(-0.9, 4.05, -z1 + 0.14)), named(h), Color(1.2, 0.85, 0.45), _fit(named(h), x1 * 1.4, 0.0085), false, 40.0)
			for y in [3.55, 4.55]: s.slab(neon, t * Vector3(-0.9, y, -z1 + 0.10), Vector3(x1 * 1.5, 0.04, 0.04), b)
			for k in 11: s.dab(c.darkened(0.15 * (k % 2)), t * Vector3(-x1 + 0.35 + k * (x1 * 2 - 2.2) / 10.0, 2.0, -z1 + 0.10 + 0.05 * (k % 2)), Vector3((x1 * 2 - 2.2) / 10.0 + 0.02, 2.9, 0.07), b) # curtain
			for z in 3: Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x1 - 0.02, 5.0, z1 - 0.9 - z * 1.1)), "music")
			for k in 3: s.slab(warm, t * Vector3(-2.4 + k * 2.4, 3.0, z1 - 1.7), Vector3(0.12, 0.03, 0.12), b)
			lamp.call(Vector3(-0.9, 3.6, -z1 + 2.9), Color(1.0, 0.72, 0.45), 5.5, 8.0, [0.4, 1.0, 1.0][q])
			lamp.call(Vector3(x1 - 2.0, 2.4, 0.6), [Color(0.40, 0.60, 1.0), Color(1.0, 0.35, 0.40), Color(0.35, 1.0, 0.85)][h.brand % 3], 2.2, 6.0, [0.0, 0.7, 1.0][q])
		"hotel":
			for x in [-2.8, 2.2]: s.slab(warm, t * Vector3(x, 3.04, 3.6), Vector3(0.30, 0.04, 0.30), b)
			for f in [1, 2]:
				for z in [-2.9, 2.9]: # curtains, a picture over the bed
					for e in [-1, 1]: for k in 3: s.dab(c.darkened(0.12 * (k % 2)), t * Vector3(-x1 + 0.09, f * 3.3 + 1.62, z + e * (1.0 + k * 0.13)), Vector3(0.07 + 0.04 * (k % 2), 2.3, 0.14), b)
					s.dab(GOLD, t * Vector3(-x1 + 0.10, f * 3.3 + 2.80, z), Vector3(0.05, 0.05, 2.7), b)
				for z in [-1, 1]: Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, 0.0 if z > 0 else PI), Vector3(-x1 + 2.7, f * 3.3 + 1.7, z * 0.08)), "bedroom")
				for q2 in [Vector2(-x1 + 2.2, -2.9), Vector2(-x1 + 2.2, 2.9), Vector2(x1 - 1.3, z1 - 2.6)]:
					var y: float = (f + 1) * 3.3 - 0.24
					s.dab(GOLD, t * Vector3(q2.x, y - 0.04, q2.y), Vector3(0.30, 0.05, 0.30), b)
					s.put(warm, t * Transform3D(Basis.from_scale(Vector3(0.22, 0.13, 0.22)), Vector3(q2.x, y - 0.10, q2.y)), ball)
				Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(x1 - 0.02, f * 3.3 + 1.75, z1 - 1.1)), "bedroom")
				lamp.call(Vector3(-x1 + 2.2, f * 3.3 + 2.6, 2.9), Color(1.0, 0.80, 0.55), 2.0, 5.5, [0.0, 0.35, 0.9][q])
			lamp.call(Vector3(-0.6, 2.5, 1.2), Color(1.0, 0.82, 0.56), 3.0, 8.0, [0.0, 0.7, 1.0][q])
		"museum":
			s.slab(Kit.glow(Color(0.80, 0.90, 1.0), 1.5), t * Vector3(0.4, h.tall - 0.25, 1.3), Vector3(w * 0.42, 0.03, 5.4), b) # skylight
			for k in 7: s.dab(DARK, t * Vector3(0.4, h.tall - 0.27, -1.4 + k * 0.9), Vector3(w * 0.42, 0.04, 0.05), b)
			for k in 3: s.dab(DARK, t * Vector3(0.4 + (k - 1) * w * 0.14, h.tall - 0.27, 1.3), Vector3(0.05, 0.04, 5.4), b)
			for y in [h.tall - 0.55, 4.3]: for x in [-1, 1]: s.dab(WHITE, t * Vector3(x * (x1 - 0.04), y, 0), Vector3(0.08, 0.14, z1 * 2), b)
			for x in [-2.4, 0.0, 2.4]: s.slab(light, t * Vector3(x, 3.08, -z1 + 1.8), Vector3(0.9, 0.04, 0.10), b)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(0.6, 2.82, -z1 + 3.70)), "HALL OF ANCIENT MACHINES", Color(0.12, 0.09, 0.06), 0.0040, false, 35.0)
			lamp.call(Vector3(0.6, 5.4, 1.4), Color(0.92, 0.95, 1.0), 3.6, 9.5, [0.3, 1.0, 1.0][q])
			lamp.call(Vector3(0.0, 2.4, -z1 + 1.8), Color(1.0, 0.85, 0.62), 2.0, 5.0, [0.0, 0.4, 1.0][q])
		"arcade":
			for k in 4: # zigzag of tubes under a black ceiling
				var z := -z1 + 4.0 + k * 1.9
				for x in 4: s.slab(glows[(k + x) % 3], t * Vector3(-x1 + 1.6 + x * (x1 * 2 - 3.2) / 3.0, h.tall - 0.32, z), Vector3((x1 * 2 - 3.2) / 3.0 * 1.08, 0.05, 0.05), b * Basis(Vector3.UP, 0.5 if x % 2 else -0.5))
			for y in [2.25, 2.45]: for x in [-1, 1]: s.slab(glows[0 if y < 2.3 else 1], t * Vector3(x * (x1 - 0.03), y, 1.3), Vector3(0.04, 0.05, z1 * 1.45), b)
			for k in 3: _invader(s, t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-x1 + 0.04, 3.2, z1 - 2.0 - k * 1.8)), glows[k], 0.075)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(-0.2, 3.3, -z1 + 2.90)), "PRIZES THIS WAY >", Color(1.4, 0.9, 0.3), 0.0060, false, 35.0)
			lamp.call(Vector3(-1.4, 3.2, 2.2), Color(1.0, 0.35, 0.75), 2.6, 7.0, [0.5, 1.0, 1.0][q])
			lamp.call(Vector3(2.0, 3.2, 0.0), Color(0.35, 0.70, 1.0), 2.6, 7.0, [0.0, 0.8, 1.0][q])
		"office": # the entrance hall gets a feature wall, a board of names, gates, a rug; upstairs whiteboards and coloured walls
			for k in 15: s.dab(WALNUT if h.brand % 2 else c, t * Vector3(-0.6 + (k - 7) * 0.24, 1.52, -1.95), Vector3(0.10, 3.0, 0.09), b) # slats behind the desk
			s.dab(DARK, t * Vector3(-0.6, 1.52, -2.02), Vector3(3.6, 3.02, 0.03), b)
			s.dab(DARK, t * Vector3(-0.6, 1.52, -2.06), Vector3(3.6, 3.02, 0.03), b)
			s._sign(t * Transform3D(Basis.IDENTITY, Vector3(-0.6, 2.25, -1.88)), named(h), Color(1.1, 0.95, 0.70), _fit(named(h), 3.1, 0.0052), false, 40.0)
			s.dab(c.darkened(0.2), t * Vector3(-x1 + 1.9, 0.078, z1 - 2.2), Vector3(2.4, 0.012, 2.8), b)
			s.dab(c.lightened(0.25), t * Vector3(-x1 + 1.9, 0.082, z1 - 2.2), Vector3(2.0, 0.012, 2.4), b)
			for x in [-1, 1]: for z in [1.4, 3.4]: # pendant drums
				s.dab(DARK, t * Vector3(x * 1.7 - 0.5, 2.85, z), Vector3(0.02, 0.45, 0.02), b)
				s.daub(WHITE if h.brand % 3 else GOLD, t * Transform3D(Basis.from_scale(Vector3(0.34, 0.22, 0.34)), Vector3(x * 1.7 - 0.5, 2.55, z)), Kit.tube(1.0, 1.0, 1.0, 24))
				s.slab(warm, t * Vector3(x * 1.7 - 0.5, 2.43, z), Vector3(0.38, 0.02, 0.38), b)
			for f in [1, 2]:
				var y: float = f * 3.3
				var wb := t * Transform3D(Basis.IDENTITY, Vector3(-x1 + 3.6, y + 1.55, -z1 + 0.05)) # scribbles
				s.dab(STEEL, wb.origin, Vector3(1.0, 1.1, 0.03), b) if w > 11.5 else null
				var col := t * Transform3D(Basis.IDENTITY, Vector3(1.3, y, 0.6)) # a column with papers pinned round it
				s.dab(c, col * Vector3(0, 1.54, 0), Vector3(0.42, 3.08, 0.42), b)
				for k in 5: s.dab(Color.from_hsv(r.randf(), 0.25, 0.92), col * Vector3(r.randf_range(-0.12, 0.12), r.randf_range(1.2, 1.9), 0.216), Vector3(0.12, 0.16, 0.006), b)
			lamp.call(Vector3(-0.4, 2.3, 2.2), Color(1.0, 0.84, 0.62), 2.4, 7.0, [0.0, 0.3, 0.8][q])
		"atrium": # long banners and a cascade of lamps down the open middle, shop names round the galleries
			for k in 9:
				var a := k * 2.4
				var y := 4.0 + k * 0.55
				var p := Vector3(cos(a) * 0.55, y, sin(a) * 0.55)
				s.dab(GOLD, t * Vector3(p.x, (y + h.tall) / 2, p.z), Vector3(0.012, h.tall - y - 0.3, 0.012), b)
				s.put(warm, t * Transform3D(Basis.from_scale(Vector3.ONE * (0.11 + 0.02 * (k % 3))), p), ball)
			for f in [1, 2]:
				var words: Array = [["HATS", "SPARE LIMBS", "PERFUME & OILS"], ["TOYS", "FINE PAINT", "WATCHES"], ["GLOVES", "RECORDS", "LAMPS"]][(h.brand + f) % 3]
				for z in [-1, 1]:
					var o := t * Transform3D(Basis(Vector3.UP, PI if z < 0 else 0.0), Vector3(0, f * 3.3 - 0.11, z * (d * 0.19) - z * 0.02))
					s.dab(c, o * Vector3(0, 0, -0.03), Vector3(w * 0.32, 0.30, 0.03), o.basis)
					s.dab(c, o * Vector3(0, 0, -0.05), Vector3(w * 0.32, 0.30, 0.03), o.basis)
					s._sign(o * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.07)), words[(z + 1) / 2], GOLD * 0.6, _fit(words[(z + 1) / 2], w * 0.28, 0.0040), false, 35.0)
				for k in 3: Homes._picture(s, r, t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-x1 + 0.02, f * 3.3 + 1.8, -3.6 + k * 3.4)), "gallery")
			for x in [-1, 1]: # racks of clothes upstairs, in colour
				for f in [1, 2]:
					var o := t * Transform3D(Basis.IDENTITY, Vector3(x * (x1 - 2.6), f * 3.3, z1 - 1.0))
					s.dab(GOLD, o * Vector3(0, 1.45, 0), Vector3(1.4, 0.03, 0.03), b)
					for e in [-0.7, 0.7]: s.dab(GOLD, o * Vector3(e, 0.73, 0), Vector3(0.03, 1.46, 0.03), b)
					for k in 9: s.dab(Color.from_hsv(fmod(h.brand * 0.17 + f * 0.3 + k * 0.03, 1.0), 0.45, 0.35 + 0.06 * (k % 4)), o * Vector3(-0.56 + k * 0.14, 1.05, 0), Vector3(0.07, 0.72, 0.42), b)
			lamp.call(Vector3(0, 5.6, 0), Color(1.0, 0.86, 0.64), 3.0, 9.0, [0.0, 0.7, 1.0][q])

static func _clock(s: Scenery, o: Transform3D, r: float) -> void:
	var face := Kit.tube(1.0, 1.0, 1.0, 28)
	s.daub(GOLD, o * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(r * 1.12, 0.05, r * 1.12)), Vector3.ZERO), face)
	s.daub(WHITE, o * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(r, 0.06, r)), Vector3.ZERO), face)
	s.dab(DARK, o * Vector3(0, r * 0.35, 0.04), Vector3(0.03, r * 0.7, 0.01), o.basis)
	s.dab(DARK, o * Vector3(r * 0.22, 0, 0.04), Vector3(r * 0.45, 0.035, 0.01), o.basis)

# ---------- inside: things ----------
# o: on the floor, facing +Z. z: its size. Returns false for what it does not know.
static func piece(s: Scenery, h: Dictionary, kind: String, o: Transform3D, z: Vector3, die: int, r: RandomNumberGenerator, glass: Material) -> bool:
	if StockLook.piece(s, h, kind, o, z, die, r, glass): return true
	var b := o.basis
	var c: Color = tones(h)[0] if TONES.has(h.plan) else Color(0.3, 0.3, 0.3)
	var warm := Kit.glow(Color(1.0, 0.78, 0.48), 2.4)
	var pole := Kit.tube(1.0, 1.0, 1.0, 16)
	var ball := CityLook._ball()
	var box := func(col: Color, at: Vector3, size: Vector3) -> void: s.dab(col, o * at, size, b)
	var rod := func(col: Color, at: Vector3, rad: float, tall: float, turn := Basis.IDENTITY) -> void: s.daub(col, o * Transform3D(turn * Basis.from_scale(Vector3(rad, tall, rad)), at), pole)
	var flat := Basis(Vector3.RIGHT, PI / 2) # a disc facing +Z
	match kind:
		"teller": # panelled counter, brass grilles between posts, a lamp and a number over each window
			box.call(WALNUT, Vector3(0, 0.52, 0), Vector3(z.x, 1.04, z.z * 0.8))
			box.call(WHITE, Vector3(0, 1.07, 0), Vector3(z.x + 0.08, 0.06, z.z + 0.08))
			var n := maxi(2, int(z.x / 1.35))
			for k in n:
				var x: float = -z.x / 2 + (k + 0.5) * z.x / n
				box.call(WALNUT.lightened(0.10), Vector3(x, 0.55, z.z * 0.4 + 0.01), Vector3(z.x / n - 0.24, 0.74, 0.03))
				for q in 7: box.call(GOLD, Vector3(x - 0.42 + q * 0.14, 1.62, 0.05), Vector3(0.018, 0.72, 0.018))
				box.call(GOLD, Vector3(x, 1.98, 0.05), Vector3(z.x / n - 0.12, 0.05, 0.05))
				box.call(GOLD, Vector3(x, 1.30, 0.05), Vector3(z.x / n - 0.12, 0.03, 0.03))
				s.slab(warm, o * Vector3(x, 2.10, 0.05), Vector3(0.34, 0.12, 0.10), b)
			for k in n + 1: box.call(WALNUT, Vector3(-z.x / 2 + k * z.x / n, 1.62, 0.05), Vector3(0.11, 1.06, 0.13))
			box.call(WALNUT, Vector3(0, 2.18, 0.05), Vector3(z.x + 0.1, 0.09, 0.20))
		"marble", "post":
			var m := Kit.shell(Color(0.16, 0.30, 0.24) if h.brand % 2 else Color(0.62, 0.58, 0.51), 0.18, 0.0)
			if kind == "post": rod.call(GOLD, Vector3(0, z.y / 2, 0), 0.07, z.y)
			else:
				s.put(m, o * Transform3D(Basis.from_scale(Vector3(0.25, z.y, 0.25)), Vector3(0, z.y / 2, 0)), Kit.tube(0.9, 1.0, 1.0, 24))
				for y in [0.16, z.y - 0.16]: s.slab(m, o * Vector3(0, y, 0), Vector3(0.66, 0.32, 0.66), b)
				for y in [0.38, z.y - 0.40]: rod.call(GOLD, Vector3(0, y, 0), 0.29, 0.08)
		"ropes":
			for x in [-1, 0, 1]: for q in [-1, 1]:
				var p := Vector3(x * z.x / 2, 0, q * z.z / 2)
				rod.call(GOLD, p + Vector3(0, 0.48, 0), 0.025, 0.96)
				rod.call(GOLD, p + Vector3(0, 0.02, 0), 0.15, 0.04)
				s.daub(GOLD, o * Transform3D(Basis.from_scale(Vector3.ONE * 0.05), p + Vector3(0, 0.98, 0)), ball)
				if x < 1: for k in 6:
					var u := (k + 0.5) / 6.0
					box.call(c, p + Vector3(u * z.x / 2, 0.88 - sin(u * PI) * 0.18, 0), Vector3(z.x / 12 + 0.02, 0.045, 0.045))
		"writing":
			box.call(WALNUT, Vector3(0, z.y * 0.48, 0), Vector3(z.x * 0.8, z.y * 0.94, z.z * 0.94))
			box.call(WHITE, Vector3(0, z.y, 0), Vector3(z.x + 0.05, 0.05, z.z + 0.05))
			for k in 3: box.call(Color(0.95, 0.94, 0.90), Vector3(0.05, z.y + 0.035, -0.5 + k * 0.5), Vector3(0.21, 0.015, 0.28))
			rod.call(GOLD, Vector3(-0.15, z.y + 0.18, 0), 0.018, 0.34)
			s.daub(Color(0.08, 0.36, 0.20), o * Transform3D(Basis.from_scale(Vector3(0.10, 0.08, 0.22)), Vector3(-0.10, z.y + 0.36, 0)), ball)
		"vaultdoor": # stands open beside its hole: hinge on the left, thick, with bolts and a wheel
			for x in [-1, 1]: box.call(STEEL, Vector3(-0.95 + x * 0.90, 1.22, 0), Vector3(0.22, 2.46, 0.34))
			box.call(STEEL, Vector3(-0.95, 2.42, 0), Vector3(2.0, 0.24, 0.34))
			var leaf := o * Transform3D(Basis(Vector3.UP, -1.35), Vector3(0.05, 1.25, 0.18)) * Transform3D(flat, Vector3(0.80, 0, 0))
			s.daub(STEEL, leaf * Transform3D(Basis.from_scale(Vector3(0.82, 0.26, 0.82)), Vector3.ZERO), Kit.tube(1.0, 1.0, 1.0, 36))
			s.daub(Color(0.52, 0.54, 0.57), leaf * Transform3D(Basis.from_scale(Vector3(0.66, 0.34, 0.66)), Vector3.ZERO), Kit.tube(1.0, 1.0, 1.0, 36))
			for k in 12: s.daub(GOLD, leaf * Transform3D(Basis(Vector3.UP, k * TAU / 12) * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(0.045, 0.24, 0.045)), Vector3(0.80, 0, 0).rotated(Vector3.UP, k * TAU / 12)), pole)
			for side in [-1, 1]:
				s.daub(GOLD, leaf * Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(0, side * 0.24, 0)), Kit.hoop(0.24, 0.30))
				for k in 3: s.dab(GOLD, leaf * Vector3(0, side * 0.24, 0), Vector3(0.52, 0.04, 0.05), leaf.basis * Basis(Vector3.UP, k * TAU / 6))
		"boxwall": # deposit boxes
			box.call(Color(0.46, 0.44, 0.40), Vector3(0, z.y / 2, 0), z)
			var nx := int(z.x / 0.36)
			for x in nx: for y in 10:
				var open_ := r.randf() < 0.06
				var p := Vector3(-z.x / 2 + (x + 0.5) * z.x / nx, 0.13 + y * z.y / 10, z.z / 2 + 0.01)
				box.call(Color(0.10, 0.10, 0.11) if open_ else Color(0.74, 0.66, 0.48), p, Vector3(z.x / nx - 0.03, z.y / 10 - 0.03, 0.02))
				if not open_: box.call(DARK, p + Vector3(0.09, 0, 0.012), Vector3(0.03, 0.05, 0.01))
		"bullion":
			box.call(WALNUT.lightened(0.2), Vector3(0, 0.07, 0), Vector3(z.x, 0.14, z.z))
			for y in 4: for x in 4 - y / 2: for k in 3 if y % 2 == 0 else 2: s.daub(Color(1.0, 0.76, 0.22), o * Transform3D(Basis.IDENTITY, Vector3((x - (3 - y / 2) / 2.0) * 0.21, 0.19 + y * 0.115, (k - (2 if y % 2 == 0 else 1) / 2.0) * 0.38)), Kit.block(Vector3(0.18, 0.10, 0.34), 0.02))
		"engine": _engine(s, o, z, c, h, glass)
		"turnout": # coats and helmets on hooks
			box.call(WALNUT, Vector3(0, z.y - 0.1, -z.z / 2 + 0.05), Vector3(z.x, 0.12, 0.06))
			box.call(WALNUT, Vector3(0, 0.25, 0), Vector3(z.x, 0.06, z.z * 0.8))
			for x in 5:
				var p := Vector3(-z.x / 2 + 0.28 + x * 0.51, 0, -0.02)
				s.daub(Color(0.16, 0.15, 0.13), o * Transform3D(Basis.IDENTITY, p + Vector3(0, 1.20, 0)), Kit.block(Vector3(0.36, 0.86, 0.22), 0.07))
				for y in [0.92, 1.12]: box.call(Color(0.94, 0.86, 0.20), p + Vector3(0, y, 0), Vector3(0.375, 0.05, 0.235))
				s.daub(c, o * Transform3D(Basis.from_scale(Vector3(0.16, 0.12, 0.19)), p + Vector3(0, 1.84, 0)), ball)
				rod.call(c, p + Vector3(0, 1.80, 0.02), 0.20, 0.02)
				for q in [-0.09, 0.09]: s.daub(DARK, o * Transform3D(Basis.IDENTITY, p + Vector3(q, 0.40, 0.03)), Kit.block(Vector3(0.12, 0.26, 0.26), 0.04))
		"bench":
			box.call(WALNUT.lightened(0.15), Vector3(0, z.y - 0.04, 0), Vector3(z.x, 0.08, z.z))
			for x in [-1, 1]: box.call(DARK, Vector3(x * (z.x / 2 - 0.1), z.y / 2, 0), Vector3(0.08, z.y - 0.06, z.z * 0.8))
			box.call(c, Vector3(-0.5, z.y + 0.16, 0), Vector3(0.6, 0.32, 0.34))
			box.call(Color(0.30, 0.42, 0.44), Vector3(0, 1.75, -z.z / 2), Vector3(z.x, 1.1, 0.04))
			for k in 8: box.call(STEEL if k % 2 else c, Vector3(-z.x / 2 + 0.25 + k * 0.28, 1.75 + 0.08 * (k % 3), -z.z / 2 + 0.05), Vector3(0.05 + 0.04 * (k % 3), 0.42 + 0.06 * (k % 4), 0.04))
		"hose":
			for k in 3: s.daub(Color(0.86, 0.80, 0.62) if k % 2 == 0 else c, o * Transform3D(flat, Vector3(0, 0, 0.08 + k * 0.05)), Kit.hoop(0.24, 0.36 - k * 0.03))
			rod.call(GOLD, Vector3(0.30, -0.42, 0.12), 0.035, 0.34)
		"pole": rod.call(GOLD, Vector3(0, z.y / 2, 0), 0.045, z.y)
		"bed": # head at -X
			var cloth: Color = [Color(0.86, 0.84, 0.78), c.lightened(0.15), Color(0.52, 0.60, 0.62), Color(0.72, 0.58, 0.42)][die % 4] if h.plan == "hotel" else Color(0.40, 0.42, 0.38)
			box.call(WALNUT, Vector3(0, z.y * 0.34, 0), Vector3(z.x, z.y * 0.36, z.z))
			s.daub(WHITE, o * Transform3D(Basis.IDENTITY, Vector3(0.02, z.y * 0.68, 0)), Kit.block(Vector3(z.x - 0.06, z.y * 0.42, z.z - 0.05), 0.06))
			s.daub(cloth, o * Transform3D(Basis.IDENTITY, Vector3(z.x * 0.16, z.y * 0.74, 0)), Kit.block(Vector3(z.x * 0.66, z.y * 0.40, z.z + 0.03), 0.06))
			for q in ([-1, 1] if z.z > 1.2 else [0]): s.daub(Color(0.95, 0.94, 0.91), o * Transform3D(Basis(Vector3.BACK, 0.12), Vector3(-z.x * 0.36, z.y * 0.98, q * z.z * 0.24)), Kit.block(Vector3(0.36, 0.14, minf(z.z * 0.44, 0.62)), 0.06))
			box.call(c.darkened(0.2) if h.plan == "hotel" else WALNUT, Vector3(-z.x / 2 + 0.03, z.y * 0.9, 0), Vector3(0.08, z.y * 1.1, z.z + 0.06))
		"bedside":
			box.call(WALNUT, Vector3(0, z.y / 2, 0), z)
			rod.call(GOLD, Vector3(0, z.y + 0.12, 0), 0.03, 0.24)
			s.put(warm, o * Transform3D(Basis.from_scale(Vector3(0.14, 0.19, 0.14)), Vector3(0, z.y + 0.32, 0)), Kit.tube(0.7, 1.0, 1.0, 16))
		"wardrobe":
			box.call(WALNUT, Vector3(0, z.y / 2, 0), z)
			box.call(WALNUT.lightened(0.05), Vector3(0, z.y + 0.03, 0.02), Vector3(z.x + 0.08, 0.07, z.z + 0.06))
			for x in [-1, 1]:
				box.call(WALNUT.lightened(0.10), Vector3(x * z.x * 0.245, z.y * 0.5, z.z / 2 + 0.01), Vector3(z.x * 0.44, z.y * 0.88, 0.03))
				box.call(GOLD, Vector3(x * 0.05, z.y * 0.5, z.z / 2 + 0.04), Vector3(0.02, 0.16, 0.03))
		"tele":
			box.call(DARK, Vector3.ZERO, z)
			s.slab(Kit.glow([Color(0.30, 0.55, 0.85), Color(0.80, 0.50, 0.25), Color(0.12, 0.13, 0.16)][die % 3], 0.9), o * Vector3(0, 0, z.z / 2 + 0.004), Vector3(z.x - 0.06, z.y - 0.06, 0.006), b)
		"rug", "runner":
			box.call(c.darkened(0.15), Vector3.ZERO, Vector3(z.x, 0.012, z.z))
			box.call(GOLD.darkened(0.15), Vector3(0, 0.004, 0), Vector3(z.x - 0.14, 0.012, z.z - 0.14))
			box.call(c, Vector3(0, 0.008, 0), Vector3(z.x - 0.22, 0.012, z.z - 0.22))
			for k in int(z.z / 0.9): s.dab(GOLD.darkened(0.2), o * Vector3(0, 0.0095, -z.z / 2 + 0.45 + k * 0.9), Vector3(z.x * 0.22, 0.012, z.x * 0.22), b * Basis(Vector3.UP, PI / 4))
		"sconces":
			for x in [-1, 1]: for k in 3:
				var p := Vector3(x * (z.x / 2), 0, (k - 1) * z.z * 0.36 + 0.2)
				if x > 0 and p.z < 0.4: continue
				box.call(GOLD, p, Vector3(0.10, 0.16, 0.08))
				s.put(warm, o * Transform3D(Basis.from_scale(Vector3(0.07, 0.17, 0.07)), p + Vector3(-x * 0.05, 0.15, 0)), Kit.tube(1.0, 0.6, 1.0, 12))
		"keys": # pigeonholes with a key in most
			box.call(WALNUT, Vector3(0, z.y / 2, 0.06), Vector3(z.x, z.y, 0.12))
			for x in 10: for y in 5:
				var p := Vector3(-z.x / 2 + (x + 0.5) * z.x / 10, (y + 0.5) * z.y / 5, 0.125)
				box.call(DARK, p, Vector3(z.x / 10 - 0.04, z.y / 5 - 0.04, 0.01))
				if r.randf() < 0.7: box.call(GOLD, p + Vector3(0, -0.02, 0.01), Vector3(0.03, 0.11, 0.015))
		"lift":
			box.call(GOLD, Vector3(0, z.y / 2 + 0.05, 0.02), Vector3(z.x + 0.24, z.y + 0.12, 0.06))
			for x in [-1, 1]: box.call(Color(0.60, 0.50, 0.32), Vector3(x * z.x / 4, z.y / 2, 0.055), Vector3(z.x / 2 - 0.02, z.y - 0.04, 0.03))
			for x in [-1, 1]: for k in 4: box.call(GOLD, Vector3(x * (0.10 + k * 0.14), z.y / 2, 0.075), Vector3(0.02, z.y - 0.5 - k * 0.3, 0.015))
			rod.call(WHITE, Vector3(0, z.y + 0.28, 0.05), 0.20, 0.04, flat)
			box.call(DARK, Vector3(0.05, z.y + 0.33, 0.08), Vector3(0.02, 0.15, 0.01))
		"luggage":
			for y in [0.16, 1.45]: box.call(GOLD, Vector3(0, y, 0), Vector3(z.x, 0.05, z.z))
			for x in [-1, 1]: for q in [-1, 1]: rod.call(GOLD, Vector3(x * z.x * 0.46, 0.8, q * z.z * 0.46), 0.022, 1.3)
			for k in 5: s.daub([Color(0.45, 0.26, 0.14), c, Color(0.18, 0.30, 0.32), Color(0.62, 0.50, 0.32), Color(0.20, 0.20, 0.22)][k], o * Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)), Vector3(0, [0.36, 0.36, 0.70, 0.66, 0.96][k], [-0.28, 0.28, -0.22, 0.30, -0.1][k])), Kit.block(Vector3(0.52, [0.34, 0.34, 0.30, 0.24, 0.22][k], 0.46), 0.05))
		"chandelier":
			rod.call(GOLD, Vector3(0, -0.2, 0), 0.02, 0.5)
			for k in 2:
				s.daub(GOLD, o * Transform3D(Basis.IDENTITY, Vector3(0, -0.40 - k * 0.22, 0)), Kit.hoop(0.46 - k * 0.18, 0.50 - k * 0.18))
				for q in 10 - k * 4:
					var a := q * TAU / (10 - k * 4)
					s.put(warm, o * Transform3D(Basis.from_scale(Vector3(0.035, 0.11, 0.035)), Vector3(cos(a) * (0.48 - k * 0.18), -0.33 - k * 0.22, sin(a) * (0.48 - k * 0.18))), pole)
		"round": # small table: a lamp in the club, papers in a hotel
			rod.call(WALNUT.darkened(0.2) if h.plan != "club" else Color(0.90, 0.88, 0.82), Vector3(0, z.y, 0), z.x / 2, 0.05)
			rod.call(DARK, Vector3(0, z.y / 2, 0), 0.04, z.y)
			rod.call(DARK, Vector3(0, 0.02, 0), 0.22, 0.04)
			if h.plan == "club":
				s.put(Kit.glow(Color(1.0, 0.40, 0.18), 2.0), o * Transform3D(Basis.from_scale(Vector3(0.07, 0.12, 0.07)), Vector3(0, z.y + 0.08, 0)), Kit.tube(0.7, 1.0, 1.0, 12))
				for x in [-1, 1]:
					rod.call(Color(0.80, 0.55, 0.20), Vector3(x * 0.20, z.y + 0.08, 0.08), 0.035, 0.11)
					var seat := Vector3(x * 0.72, 0, 0)
					rod.call(c, seat + Vector3(0, 0.45, 0), 0.20, 0.06)
					box.call(c, seat + Vector3(x * 0.19, 0.74, 0), Vector3(0.05, 0.42, 0.34))
					for q in [-1, 1]: for e in [-1, 1]: box.call(DARK, seat + Vector3(q * 0.14, 0.22, e * 0.14), Vector3(0.03, 0.44, 0.03))
			else: for k in 2: box.call([c, WHITE][k], Vector3(0.05 * k - 0.05, z.y + 0.035 + k * 0.012, 0.08 * k), Vector3(0.20, 0.012, 0.27))
		"bandstand":
			box.call(DARK, Vector3(0, z.y / 2, 0), Vector3(z.x, z.y - 0.02, z.z))
			s.slab(Homes.ground(0, Color(0.42, 0.24, 0.13)), o * Vector3(0, z.y, 0), Vector3(z.x, 0.03, z.z), b)
			for k in int(z.x / 0.7): s.slab(warm, o * Vector3(-z.x / 2 + 0.35 + k * 0.7, z.y - 0.10, z.z / 2 + 0.01), Vector3(0.10, 0.06, 0.03), b)
		"piano": # upright, keys towards +Z
			box.call(Color(0.07, 0.06, 0.06), Vector3(0, z.y / 2, -z.z * 0.18), Vector3(z.x, z.y, z.z * 0.60))
			box.call(Color(0.07, 0.06, 0.06), Vector3(0, 0.66, z.z * 0.24), Vector3(z.x, 0.10, z.z * 0.52))
			box.call(WHITE, Vector3(0, 0.72, z.z * 0.30), Vector3(z.x - 0.14, 0.025, 0.16))
			for k in 24: if k % 7 not in [2, 6]: box.call(DARK, Vector3(-z.x / 2 + 0.11 + k * (z.x - 0.2) / 24, 0.74, z.z * 0.24), Vector3(0.025, 0.02, 0.09))
			for x in [-1, 1]: box.call(Color(0.07, 0.06, 0.06), Vector3(x * (z.x / 2 - 0.05), 0.33, z.z * 0.42), Vector3(0.07, 0.64, 0.07))
			box.call(WHITE, Vector3(0, 0.98, z.z * 0.14), Vector3(0.42, 0.30, 0.01))
			box.call(DARK, Vector3(0, 0.46, 1.02), Vector3(0.62, 0.07, 0.34))
		"bass":
			s.daub(Color(0.55, 0.26, 0.10), o * Transform3D(Basis.IDENTITY, Vector3(0, 0.46, 0)), Kit.block(Vector3(0.60, 0.52, 0.20), 0.099))
			s.daub(Color(0.55, 0.26, 0.10), o * Transform3D(Basis.IDENTITY, Vector3(0, 0.84, 0)), Kit.block(Vector3(0.44, 0.46, 0.18), 0.089))
			box.call(DARK, Vector3(0, 1.30, 0.07), Vector3(0.055, 1.05, 0.05))
			for x in 4: box.call(GOLD, Vector3(-0.022 + x * 0.015, 1.15, 0.115), Vector3(0.004, 1.35, 0.004))
			box.call(GOLD, Vector3(0, 0.62, 0.12), Vector3(0.14, 0.10, 0.02))
		"drums":
			rod.call(c, Vector3(0, 0.30, 0.10), 0.29, 0.40, flat)
			rod.call(WHITE, Vector3(0, 0.30, 0.305), 0.27, 0.015, flat)
			for q in [[-0.42, 0.55, 0.0, 0.17], [0.42, 0.42, 0.0, 0.20], [-0.17, 0.74, 0.10, 0.14], [0.17, 0.74, 0.10, 0.14]]:
				rod.call(c, Vector3(q[0], q[1], q[2]), q[3], 0.20)
				rod.call(WHITE, Vector3(q[0], q[1] + 0.105, q[2]), q[3] - 0.01, 0.012)
			for q in [[-0.60, 1.02, 0.1], [0.62, 1.10, 0.05]]:
				rod.call(STEEL, Vector3(q[0], q[1] / 2, q[2]), 0.012, q[1])
				rod.call(GOLD, Vector3(q[0], q[1], q[2]), 0.24, 0.012, Basis(Vector3.RIGHT, 0.2))
		"mic":
			rod.call(STEEL, Vector3(0, 0.70, 0), 0.014, 1.4)
			rod.call(DARK, Vector3(0, 0.02, 0), 0.15, 0.03)
			s.daub(STEEL, o * Transform3D(Basis.from_scale(Vector3(0.05, 0.07, 0.05)), Vector3(0, 1.44, 0)), ball)
		"bottles", "prizes":
			box.call(WALNUT.darkened(0.3) if kind == "bottles" else c, Vector3(0, z.y / 2, 0), Vector3(z.x, z.y, 0.05))
			for y in 3 if kind == "bottles" else 5:
				var high := 1.15 + y * 0.42 if kind == "bottles" else 0.35 + y * 0.46
				box.call(WALNUT if kind == "bottles" else WHITE, Vector3(0, high, 0.14), Vector3(z.x, 0.035, 0.26))
				if kind == "bottles": s.slab(warm, o * Vector3(0, high - 0.03, 0.06), Vector3(z.x - 0.1, 0.015, 0.03), b)
				var x := -z.x / 2 + 0.10
				while x < z.x / 2 - 0.08:
					var hue := Color.from_hsv(r.randf(), 0.65, 0.75)
					if kind == "bottles":
						var tall := r.randf_range(0.16, 0.24)
						rod.call([Color(0.10, 0.30, 0.14), Color(0.55, 0.28, 0.06), Color(0.75, 0.72, 0.62), Color(0.35, 0.06, 0.05)][r.randi() % 4], Vector3(x, high + 0.02 + tall / 2, 0.14), 0.036, tall)
						rod.call(DARK, Vector3(x, high + 0.05 + tall, 0.14), 0.013, 0.08)
						x += r.randf_range(0.09, 0.14)
					else: # soft robots and boxes
						s.daub(hue, o * Transform3D(Basis.IDENTITY, Vector3(x, high + 0.12, 0.14)), Kit.block(Vector3(0.18, 0.20, 0.15), 0.06))
						s.daub(hue.lightened(0.2), o * Transform3D(Basis.IDENTITY, Vector3(x, high + 0.27, 0.14)), Kit.block(Vector3(0.14, 0.12, 0.12), 0.04))
						for e in [-1, 1]: box.call(DARK, Vector3(x + e * 0.03, high + 0.28, 0.205), Vector3(0.022, 0.022, 0.01))
						x += 0.24
		"plinth":
			box.call(DARK, Vector3(0, z.y / 2, 0), z)
			box.call(GOLD, Vector3(0, z.y * 0.7, 0), Vector3(z.x + 0.02, 0.05, z.z + 0.02))
			box.call(GOLD, Vector3(0, z.y * 0.45, z.z / 2 + 0.01), Vector3(0.7, 0.20, 0.02))
			for x in [-1, 1]: for q in [-1, 0, 1]:
				rod.call(GOLD, Vector3(x * (z.x / 2 + 0.38), 0.45, q * (z.z / 2 + 0.2)), 0.022, 0.9)
				if q < 1: box.call(c, Vector3(x * (z.x / 2 + 0.38), 0.82, (q + 0.5) * (z.z / 2 + 0.2)), Vector3(0.035, 0.035, z.z / 2))
		"skeleton": _skeleton(s, o)
		"case": # glass on a dark foot, something old and lit inside
			box.call(DARK, Vector3(0, 0.35, 0), Vector3(z.x, 0.70, z.z))
			box.call(GOLD, Vector3(0, 0.71, 0), Vector3(z.x + 0.02, 0.03, z.z + 0.02))
			box.call(DARK, Vector3(0, z.y, 0), Vector3(z.x + 0.02, 0.05, z.z + 0.02))
			s.put(glass, o * Transform3D(Basis.from_scale(Vector3(z.x - 0.02, z.y - 0.74, z.z - 0.02)), Vector3(0, 0.72 + (z.y - 0.74) / 2, 0)))
			s.slab(warm, o * Vector3(0, z.y - 0.035, 0), Vector3(z.x * 0.7, 0.012, z.z * 0.5), b)
			var bronze := Color(0.52, 0.34, 0.16)
			match die % 4:
				0: # a crowned mask
					s.daub(GOLD, o * Transform3D(Basis.IDENTITY, Vector3(0, 1.02, 0)), Kit.block(Vector3(0.34, 0.46, 0.24), 0.10))
					for k in 5: box.call(GOLD, Vector3((k - 2) * 0.09, 1.36 - absf(k - 2) * 0.04, 0), Vector3(0.05, 0.24, 0.05))
					for e in [-1, 1]: s.slab(Kit.glow(Color(0.10, 0.75, 0.85), 1.4), o * Vector3(e * 0.08, 1.06, 0.125), Vector3(0.07, 0.03, 0.01), b)
				1: # a great cog
					s.daub(bronze, o * Transform3D(flat, Vector3(0, 1.08, 0)), Kit.hoop(0.16, 0.28))
					for k in 10: s.dab(bronze, o * Vector3(cos(k * TAU / 10) * 0.29, 1.08 + sin(k * TAU / 10) * 0.29, 0), Vector3(0.09, 0.09, 0.10), b * Basis(Vector3.BACK, k * TAU / 10))
				2: # jars
					for x in [-0.26, 0.0, 0.26]:
						s.daub(Color(0.60, 0.30, 0.16), o * Transform3D(Basis.from_scale(Vector3(0.11, 0.18, 0.11)), Vector3(x, 0.92, 0)), ball)
						rod.call(DARK, Vector3(x, 1.10, 0), 0.05, 0.12)
				3: # a hand, reaching up
					box.call(bronze, Vector3(0, 0.92, 0), Vector3(0.22, 0.26, 0.09))
					for k in 4: box.call(bronze, Vector3(-0.09 + k * 0.06, 1.17 + 0.03 * (k % 3), 0), Vector3(0.045, 0.28, 0.06))
					s.dab(bronze, o * Vector3(0.16, 1.0, 0), Vector3(0.05, 0.20, 0.06), b * Basis(Vector3.BACK, -0.7))
		"painting":
			box.call(GOLD, Vector3(0, 0, 0.02), Vector3(z.x + 0.16, z.y + 0.16, 0.06))
			box.call(Color.from_hsv(r.randf(), 0.35, 0.55), Vector3(0, 0, 0.055), Vector3(z.x, z.y, 0.01))
			match die % 3:
				0: # hills under a sun
					rod.call(Color(0.95, 0.75, 0.35), Vector3(z.x * 0.2, z.y * 0.22, 0.062), z.y * 0.12, 0.004, flat)
					for k in 3: box.call(Color(0.18 + k * 0.08, 0.30 - k * 0.04, 0.28 - k * 0.05), Vector3(0, -z.y * (0.18 + k * 0.10), 0.064 + k * 0.003), Vector3(z.x, z.y * (0.64 - k * 0.2) * 0.5, 0.004))
				1: # a stern robot in a ruff
					box.call(DARK, Vector3(0, -z.y * 0.30, 0.064), Vector3(z.x * 0.62, z.y * 0.38, 0.004))
					box.call(WHITE, Vector3(0, -z.y * 0.10, 0.068), Vector3(z.x * 0.44, z.y * 0.07, 0.004))
					box.call(Color(0.55, 0.50, 0.42), Vector3(0, z.y * 0.10, 0.068), Vector3(z.x * 0.28, z.y * 0.30, 0.004))
					for e in [-1, 1]: box.call(DARK, Vector3(e * z.x * 0.06, z.y * 0.14, 0.072), Vector3(0.05, 0.03, 0.004))
				2: for k in 9: box.call(Color.from_hsv(r.randf(), 0.7, 0.85), Vector3(r.randf_range(-0.35, 0.35) * z.x, r.randf_range(-0.35, 0.35) * z.y, 0.062 + k * 0.001), Vector3(z.x * r.randf_range(0.08, 0.3), z.y * r.randf_range(0.08, 0.3), 0.004))
			s.slab(warm, o * Vector3(0, z.y / 2 + 0.18, 0.16), Vector3(z.x * 0.5, 0.03, 0.05), b)
		"cab": # an arcade machine, screen towards +Z
			var hue := Color.from_hsv(fmod(die % 97 / 97.0, 1.0), 0.75, 0.75)
			var lit := Kit.glow(Color.from_hsv([0.55, 0.9, 0.33, 0.12, 0.75][die % 5], 0.65, 1.0), 1.5)
			var body := Color(0.09, 0.09, 0.11)
			box.call(body, Vector3(0, 0.45, 0.02), Vector3(z.x * 0.88, 0.90, z.z * 0.86))
			box.call(body, Vector3(0, 1.30, -z.z * 0.16), Vector3(z.x * 0.88, 0.95, z.z * 0.54))
			box.call(body, Vector3(0, z.y - 0.12, 0.02), Vector3(z.x * 0.88, 0.26, z.z * 0.80))
			for x in [-1, 1]:
				box.call(hue, Vector3(x * z.x * 0.46, 0.46, 0.02), Vector3(0.05, 0.92, z.z * 0.92))
				box.call(hue, Vector3(x * z.x * 0.46, 1.34, -z.z * 0.08), Vector3(0.05, 0.94, z.z * 0.74))
			s.slab(lit, o * Vector3(0, 1.30, z.z * 0.13), Vector3(z.x * 0.70, 0.50, 0.012), b * Basis(Vector3.RIGHT, -0.22))
			for k in 6: s.dab([Color(0.95, 0.95, 0.95), hue, DARK][k % 3], o * Vector3(r.randf_range(-0.24, 0.24), 1.30 + r.randf_range(-0.18, 0.18), z.z * 0.13 + 0.055), Vector3(0.05, 0.05, 0.01), b * Basis(Vector3.RIGHT, -0.22))
			s.slab(Kit.glow(hue, 1.9), o * Vector3(0, z.y - 0.12, z.z * 0.43), Vector3(z.x * 0.80, 0.19, 0.012), b)
			s.dab(hue.darkened(0.4), o * Vector3(0, 0.95, z.z * 0.34), Vector3(z.x * 0.86, 0.05, 0.34), b * Basis(Vector3.RIGHT, 0.18))
			rod.call(STEEL, Vector3(-0.17, 1.03, z.z * 0.34), 0.012, 0.13)
			s.daub(Color(0.90, 0.10, 0.10), o * Transform3D(Basis.from_scale(Vector3.ONE * 0.035), Vector3(-0.17, 1.11, z.z * 0.34)), ball)
			for k in 3: rod.call([Color(0.95, 0.80, 0.1), Color(0.1, 0.6, 0.95), Color(0.95, 0.2, 0.3)][k], Vector3(0.04 + k * 0.085, 0.99, z.z * 0.34), 0.026, 0.03)
			for x in [-1, 1]: s.slab(warm, o * Vector3(x * 0.09, 0.55, z.z * 0.455), Vector3(0.07, 0.10, 0.012), b)
		"airtable":
			box.call(c, Vector3(0, z.y * 0.72, 0), Vector3(z.x, z.y * 0.36, z.z))
			box.call(Color(0.92, 0.95, 0.98), Vector3(0, z.y * 0.91, 0), Vector3(z.x - 0.14, 0.02, z.z - 0.14))
			for q in [-1, 0, 1]: box.call(Color(0.80, 0.12, 0.15), Vector3(0, z.y * 0.925, q * z.z * 0.28), Vector3(z.x - 0.16, 0.006, 0.03))
			for x in [-1, 1]:
				for q in [-1, 1]: box.call(DARK, Vector3(x * (z.x / 2 - 0.15), z.y * 0.27, q * (z.z / 2 - 0.2)), Vector3(0.12, z.y * 0.55, 0.12))
				box.call(STEEL, Vector3(x * (z.x / 2 - 0.03), z.y * 0.95, 0), Vector3(0.06, 0.07, z.z))
			for q in [-1, 1]: rod.call([Color(0.95, 0.75, 0.1), Color(0.1, 0.65, 0.35)][(q + 1) / 2], Vector3(q * 0.15, z.y * 0.96, q * 0.7), 0.055, 0.07)
			for x in [-1, 1]: box.call(DARK, Vector3(x * z.x * 0.47, 1.35, 0), Vector3(0.05, 1.1, 0.05))
			box.call(DARK, Vector3(0, 1.88, 0), Vector3(z.x, 0.26, 0.10))
			for e in [-1, 1]: s.slab(Kit.glow(Color(1.0, 0.25, 0.15), 2.0), o * Vector3(e * 0.24, 1.88, 0), Vector3(0.20, 0.15, 0.115), b)
		"claw":
			var hue := Color.from_hsv(0.92 if die % 2 else 0.14, 0.7, 0.85)
			box.call(hue, Vector3(0, 0.38, 0), Vector3(z.x, 0.76, z.z))
			box.call(hue, Vector3(0, z.y - 0.12, 0), Vector3(z.x, 0.26, z.z))
			s.slab(Kit.glow(Color(1.0, 0.85, 0.5), 1.8), o * Vector3(0, z.y - 0.12, z.z / 2 + 0.006), Vector3(z.x * 0.8, 0.17, 0.01), b)
			for x in [-1, 1]: for q in [-1, 1]: box.call(STEEL, Vector3(x * (z.x / 2 - 0.02), 1.25, q * (z.z / 2 - 0.02)), Vector3(0.05, 1.0, 0.05))
			s.put(glass, o * Transform3D(Basis.from_scale(Vector3(z.x - 0.05, z.y - 1.02, z.z - 0.05)), Vector3(0, 0.77 + (z.y - 1.02) / 2, 0)))
			for k in 16: s.daub(Color.from_hsv(r.randf(), 0.6, 0.9), o * Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf() * 6, 0)), Vector3(r.randf_range(-0.34, 0.34), 0.85 + r.randf() * 0.12, r.randf_range(-0.32, 0.32))), Kit.block(Vector3(0.16, 0.16, 0.14), 0.055))
			rod.call(STEEL, Vector3(0.1, 1.55, 0), 0.012, 0.35)
			for k in 3: s.dab(STEEL, o * (Vector3(0.1, 1.33, 0) + Vector3(cos(k * TAU / 3), 0, sin(k * TAU / 3)) * 0.05), Vector3(0.02, 0.17, 0.02), b * Basis(Vector3(-sin(k * TAU / 3), 0, cos(k * TAU / 3)), 0.45))
		_: return false
	return true

# A fire engine, cab towards the street (+Z)
static func _engine(s: Scenery, o: Transform3D, z: Vector3, c: Color, h: Dictionary, glass: Material) -> void:
	var b := o.basis
	var red := Kit.shell(Color(0.52, 0.018, 0.014), 0.22, 0.2)
	var wheel := Kit.tube(1.0, 1.0, 1.0, 24)
	var side := Basis(Vector3.BACK, PI / 2)
	s.put(red, o * Transform3D(Basis.IDENTITY, Vector3(0, 1.30, z.z / 2 - 0.95)), Kit.block(Vector3(z.x, 1.75, 1.9), 0.12)) # cab
	s.put(red, o * Transform3D(Basis.IDENTITY, Vector3(0, 1.22, -0.98)), Kit.block(Vector3(z.x, 1.55, z.z - 2.0), 0.05))
	s.dab(WHITE, o * Vector3(0, 2.20, z.z / 2 - 0.95), Vector3(z.x - 0.10, 0.10, 1.8), b)
	s.dab(DARK, o * Vector3(0, 0.48, 0), Vector3(z.x * 0.8, 0.26, z.z - 0.3), b)
	s.dab(STEEL, o * Vector3(0, 0.50, z.z / 2 + 0.06), Vector3(z.x + 0.04, 0.34, 0.26), b)
	s.dab(DARK, o * Vector3(0, 1.68, z.z / 2 - 0.005), Vector3(z.x - 0.30, 0.62, 0.03), b) # windscreen
	s.dab(STEEL, o * Vector3(0, 1.05, z.z / 2 + 0.01), Vector3(1.0, 0.36, 0.04), b)
	for k in 5: s.dab(DARK, o * Vector3(0, 0.92 + k * 0.065, z.z / 2 + 0.035), Vector3(0.9, 0.025, 0.01), b)
	for x in [-1, 1]:
		s.slab(Kit.glow(Color(1.0, 0.94, 0.80), 1.8), o * Vector3(x * 0.84, 1.02, z.z / 2 + 0.02), Vector3(0.28, 0.20, 0.04), b)
		s.slab(Kit.glow(Color(1.0, 0.10, 0.05), 2.0), o * Vector3(x * 0.55, 2.34, z.z / 2 - 0.6), Vector3(0.7, 0.16, 0.26), b)
		s.dab(DARK, o * Vector3(x * (z.x / 2 + 0.004), 1.68, z.z / 2 - 0.80), Vector3(0.02, 0.58, 0.95), b)
		s.dab(WHITE, o * Vector3(x * (z.x / 2 + 0.006), 1.12, -0.1), Vector3(0.012, 0.16, z.z - 0.3), b) # stripe
		for k in 3: # lockers with roller fronts
			s.dab(STEEL, o * Vector3(x * (z.x / 2 + 0.006), 1.60, -0.30 - k * 1.0), Vector3(0.02, 0.62, 0.86), b)
			for y in 6: s.dab(Color(0.55, 0.57, 0.60), o * Vector3(x * (z.x / 2 + 0.02), 1.36 + y * 0.10, -0.30 - k * 1.0), Vector3(0.006, 0.012, 0.86), b)
		for q in [z.z / 2 - 1.0, -z.z / 2 + 1.25]:
			s.daub(Color(0.05, 0.05, 0.055), o * Transform3D(side * Basis.from_scale(Vector3(0.48, 0.32, 0.48)), Vector3(x * (z.x / 2 - 0.17), 0.48, q)), wheel)
			s.daub(STEEL, o * Transform3D(side * Basis.from_scale(Vector3(0.25, 0.335, 0.25)), Vector3(x * (z.x / 2 - 0.17), 0.48, q)), wheel)
		s.dab(STEEL, o * Vector3(x * 0.34, 2.22, -0.7), Vector3(0.07, 0.09, z.z - 1.4), b) # ladder
	for k in 13: s.dab(STEEL, o * Vector3(0, 2.22, 1.4 - k * 0.35), Vector3(0.66, 0.05, 0.05), b)
	s._sign(o * Transform3D(Basis.IDENTITY, Vector3(0, 1.37, z.z / 2 + 0.03)), str([14, 7, 54, 1, 23][h.brand % 5]), Color(0.95, 0.75, 0.30), 0.0040, false, 45.0)

# Something with a long neck, a longer tail and very old joints. Head towards +Z.
static func _skeleton(s: Scenery, o: Transform3D) -> void:
	var bone := Color(0.80, 0.74, 0.60)
	var iron := Color(0.38, 0.27, 0.18)
	var bar := func(a: Vector3, e: Vector3, thick: float, c: Color) -> void:
		var d := e - a
		var turn := Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		s.dab(c, o * ((a + e) / 2), Vector3(thick, thick, d.length() + thick * 0.4), o.basis * turn)
	var spine: Array[Vector3] = [Vector3(0, 0.75, -2.75), Vector3(0, 1.05, -2.35), Vector3(0, 1.45, -1.85), Vector3(0, 1.80, -1.35), Vector3(0, 2.02, -0.8), Vector3(0, 2.12, -0.2), Vector3(0, 2.10, 0.45), Vector3(0, 2.28, 1.0), Vector3(0, 2.68, 1.4), Vector3(0, 3.05, 1.7), Vector3(0, 3.25, 2.05)]
	for i in spine.size() - 1:
		bar.call(spine[i], spine[i + 1], 0.09, iron)
		for k in 3:
			var p := spine[i].lerp(spine[i + 1], (k + 0.5) / 3.0)
			s.daub(bone, o * Transform3D(Basis.IDENTITY, p), Kit.block(Vector3(0.17, 0.17, 0.11), 0.03))
			s.dab(bone, o * (p + Vector3(0, 0.14, -0.03)), Vector3(0.035, 0.18, 0.06), o.basis * Basis(Vector3.RIGHT, -0.3))
	for i in 8: # ribs, in two bends each
		var z := -0.85 + i * 0.20
		var big := 1.0 - absf(i - 3.5) * 0.09
		for x in [-1, 1]:
			var a := Vector3(0, 2.05, z)
			var m := Vector3(x * 0.44 * big, 1.72, z + 0.05)
			var e := Vector3(x * 0.34 * big, 1.72 - 0.52 * big, z + 0.12)
			bar.call(a, m, 0.05, bone)
			bar.call(m, e, 0.045, bone)
			bar.call(e, Vector3(x * 0.08, 1.72 - 0.64 * big, z + 0.14), 0.035, bone)
	for x in [-1, 1]: # legs: joint, shin, broad foot
		for q in [[-0.95, 1.92, -0.60, -1.05], [0.75, 1.85, 0.98, 0.70]]:
			var hip := Vector3(x * 0.26, q[1], q[0])
			var knee := Vector3(x * 0.40, 0.98, q[2])
			var foot := Vector3(x * 0.38, 0.12, q[3])
			bar.call(hip, knee, 0.13, bone)
			bar.call(knee, foot, 0.10, bone)
			for j in [hip, knee]: s.daub(iron, o * Transform3D(Basis.from_scale(Vector3.ONE * 0.11), j), CityLook._ball())
			for k in 3: s.daub(bone, o * Transform3D(Basis.IDENTITY, foot + Vector3((k - 1) * 0.09, -0.05, 0.10)), Kit.block(Vector3(0.07, 0.10, 0.28), 0.03))
	var head := o * Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 3.24, 2.28)) # skull and jaw
	s.daub(bone, head * Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), Kit.block(Vector3(0.34, 0.26, 0.40), 0.07))
	s.daub(bone, head * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.34)), Kit.block(Vector3(0.24, 0.15, 0.40), 0.05))
	s.daub(bone, head * Transform3D(Basis(Vector3.RIGHT, 0.28), Vector3(0, -0.17, 0.24)), Kit.block(Vector3(0.22, 0.07, 0.56), 0.03))
	for x in [-1, 1]:
		s.slab(Kit.glow(Color(1.0, 0.45, 0.10), 2.0), head * Vector3(x * 0.165, 0.09, 0.08), Vector3(0.02, 0.07, 0.07), head.basis)
		for k in 5: s.dab(WHITE, head * Vector3(x * 0.10, -0.09, 0.18 + k * 0.075), Vector3(0.022, 0.07, 0.03), head.basis)
	for x in [-0.45, 0.62]: s.dab(DARK, o * Vector3(0, 1.0, x), Vector3(0.04, 2.0, 0.04), o.basis) # stands
