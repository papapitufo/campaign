class_name Fronts
extends RefCounted
# The outsides of the buildings of Meridian that can be entered. The skin number (shared/city.gd) decides the style: what goes
# round the windows, at the corners, between floors and along the roof. The ground floor wears the shop that is in it.
const STYLES := {
	30: {"trim": ["sandstone_blocks_08", Color(1.12, 1.20, 1.34), 5.0], "round": "keystone", "corner": "quoins", "band": 0.24, "top": "dentils", "frame": Color(0.05, 0.055, 0.06)},
	31: {"trim": ["sandstone_blocks_08", Color(1.05, 1.08, 1.15), 5.0], "round": "arch", "corner": "piers", "band": 0.14, "top": "corbels", "frame": Color(0.03, 0.07, 0.055)},
	32: {"trim": ["white_plaster_02", Color(0.56, 0.40, 0.32), 3.0], "round": "hood", "corner": "none", "band": 0.18, "top": "brackets", "frame": Color(0.06, 0.035, 0.025)},
	33: {"trim": ["white_plaster_02", Color(1.42, 1.42, 1.38), 3.0], "round": "plain", "corner": "columns", "band": 0.42, "top": "brackets", "frame": Color(0.045, 0.05, 0.055)},
	34: {"trim": ["white_plaster_02", Color(1.20, 1.17, 1.08), 3.0], "round": "shutters", "corner": "none", "band": 0.12, "top": "plain", "frame": Color(0.60, 0.58, 0.52)},
	35: {"trim": ["white_plaster_02", Color(1.22, 1.06, 0.80), 3.0], "round": "deco", "corner": "fins", "band": 0.0, "top": "steps", "frame": Color(0.14, 0.09, 0.03)},
	36: {"trim": ["white_plaster_02", Color(1.20, 1.18, 1.10), 3.0], "round": "balconet", "corner": "quoins", "band": 0.16, "top": "tiles", "frame": Color(0.62, 0.60, 0.54)},
	37: {"trim": ["white_plaster_02", Color(1.22, 1.12, 1.04), 3.0], "round": "arch", "corner": "none", "band": 0.20, "top": "dentils", "frame": Color(0.05, 0.05, 0.05)},
	38: {"trim": ["metal_plate_02", Color(0.22, 0.23, 0.25), 2.5], "round": "slim", "corner": "timber", "band": 0.0, "top": "blade", "frame": Color(0.012, 0.012, 0.014)}}
const SKINS := [[34, "brick_wall_006", Color(1.22, 1.72, 2.05), 2.4], [35, "white_plaster_02", Color(1.30, 1.02, 0.62), 4.0], [36, "white_plaster_02", Color(0.80, 0.98, 0.84), 4.0], [37, "white_plaster_02", Color(1.18, 0.74, 0.62), 4.0], [38, "white_plaster_02", Color(0.30, 0.31, 0.33), 4.0]]
const TRADES := {"cafe": [["CORNER CAFE", "THE DAILY GRIND", "HOT OIL COFFEE", "CUP & COG", "MORNING CHARGE"], Color(0.035, 0.11, 0.075)], "books": [["SPINE & CO BOOKS", "THE LONG READ", "SECOND CHAPTER", "PAGE ONE"], Color(0.035, 0.05, 0.13)], "laundry": [["SPIN CYCLE", "BUBBLE LAUNDRY", "RINSE & REPEAT", "SOAP OPERA"], Color(0.05, 0.24, 0.34)],
	"gallery": [["GALLERY NINE", "WHITE CUBE & SONS", "STILL LIFE", "THE EMPTY FRAME", "ROOM 12"], Color(0.025, 0.025, 0.028)], "barber": [["SHARP'S BARBERS", "POLISH & BUFF", "A CLOSE SHAVE", "CHROME DOME"], Color(0.26, 0.03, 0.03)], "bar": [["THE RUSTY BOLT", "LAST ORDERS", "OIL BAR", "THE TIN CUP", "FLANAGAN'S"], Color(0.07, 0.03, 0.018)],
	"grocer": [["FRESH & DAILY", "MARTHA'S GROCERY", "GREEN ACRE", "CORNER MARKET"], Color(0.05, 0.16, 0.03)], "workshop": [["ROBOT REPAIR", "NUTS & BOLTS", "MENDED WHILE YOU WAIT", "SPARE PARTS"], Color(0.30, 0.13, 0.015)]}
const CLOTHS := [Color(0.24, 0.028, 0.022), Color(0.02, 0.10, 0.06), Color(0.03, 0.055, 0.15), Color(0.42, 0.22, 0.03)]
const SHUTTERS := [Color(0.03, 0.10, 0.12), Color(0.035, 0.10, 0.05), Color(0.17, 0.03, 0.03), Color(0.04, 0.06, 0.14)]

static func build(s: Scenery) -> void:
	var a := s.arena
	var n := 0
	for h in a.houses:
		n += 1
		var st: Dictionary = STYLES.get(h.skin, STYLES[30])
		var trim := s.mat(st.trim[0], st.trim[1], st.trim[2])
		var r := RandomNumberGenerator.new()
		r.seed = n * 131 + int(h.skin)
		var t: Transform3D = h.t
		var plan: String = h.get("plan", "")
		var storey := Buildings.H if plan != "garage" else Places.DECK_H
		var tall: float = h.tall if plan != "" else h.floors * Buildings.H
		var roof: bool = h.get("roof", true)
		# every opening: [side, x along that side, middle height, width, height]
		var holes: Array = []
		var back := t.affine_inverse()
		if plan == "":
			for i in range(h.openings[0], h.openings[1]): _note(holes, back * (a.windows[i][0] as Transform3D), 1.36, Buildings.LINTEL - Buildings.SILL)
			for o: Transform3D in h.doors: _note(holes, back * o * Transform3D(Basis.IDENTITY, Vector3(0, Buildings.LINTEL / 2, 0)), 1.6, Buildings.LINTEL)
		else:
			for e in h.bits: if e[0] == "hole" and e[6] > 0.2: _note(holes, back * (e[1] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0, (e[3] + e[4]) / 2, 0)), e[2], e[4] - e[3])
		for side in 4:
			var turn := side * PI / 2 # front, right, back, left
			var out: float = (h.d if side % 2 == 0 else h.w) / 2
			var wide: float = h.w if side % 2 == 0 else h.d
			var f := t * Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, out))
			var mine := holes.filter(func(q): return q[0] == side)
			mine.sort_custom(func(p, q): return p[1] < q[1])
			var show := side == 0
			for q in mine:
				if q[4] > 0.0 and (plan != "garage"): _surround(s, st, trim, f, q, r, n)
			_corners(s, st, trim, f, wide, tall, mine, storey, plan)
			var from := 1
			for k in range(from, int(roundf(tall / storey))): if st.band > 0 and (plan not in Venues.GRAND or k > 1): s.slab(trim, f * Vector3(0, k * storey - 0.03, 0.05), Vector3(wide + 0.12, st.band, 0.17), f.basis)
			if st.band > 0.2: for k in range(from, int(roundf(tall / storey))): if plan not in Venues.GRAND: s.slab(trim, f * Vector3(0, k * storey - 0.03 + st.band / 2, 0.08), Vector3(wide + 0.2, 0.06, 0.26), f.basis)
			if roof: _crown(s, st, trim, f, wide, tall, r, show)
			if show and plan == "": _shop(s, h, f, wide, mine, r, n)
		if plan == "": _side_ad(s, h, r, n)

static func _note(holes: Array, o: Transform3D, w: float, tall: float) -> void: # which side it faces, in the building's own frame
	var z := o.basis.z.normalized()
	var side := 0 if z.z > 0.7 else (1 if z.x > 0.7 else (2 if z.z < -0.7 else 3))
	var x: float = [o.origin.x, -o.origin.z, -o.origin.x, o.origin.z][side]
	holes.append([side, x, o.origin.y, w, tall])

static func _surround(s: Scenery, st: Dictionary, trim: Material, f: Transform3D, q: Array, r: RandomNumberGenerator, n: int) -> void:
	var o := f * Transform3D(Basis.IDENTITY, Vector3(q[1], q[2], 0))
	var b := o.basis
	var w: float = q[3]
	var h: float = q[4]
	var door: bool = q[2] - h / 2 < 0.2
	var ground: bool = q[2] < 2.6
	if not door: # sill, frame and glazing bars set into the wall
		s.slab(trim, o * Vector3(0, -h / 2 - 0.05, 0.05), Vector3(w + 0.26, 0.11, 0.20), b)
	for x in [-1, 1]: s.dab(st.frame.linear_to_srgb(), o * Vector3(x * (w / 2 - 0.025), 0, -0.05), Vector3(0.06, h, 0.10), b)
	s.dab(st.frame.linear_to_srgb(), o * Vector3(0, h / 2 - 0.025, -0.05), Vector3(w, 0.06, 0.10), b)
	if ground and f.basis.z.dot(b.z) > 0.9 and q[0] == 0: return # the shopfront takes over
	match st.round:
		"keystone":
			for x in [-1, 1]: s.slab(trim, o * Vector3(x * (w / 2 + 0.09), 0, 0.03), Vector3(0.18, h + 0.02, 0.09), b)
			s.slab(trim, o * Vector3(0, h / 2 + 0.13, 0.04), Vector3(w + 0.46, 0.26, 0.12), b)
			s.slab(trim, o * Vector3(0, h / 2 + 0.15, 0.08), Vector3(0.20, 0.36, 0.14), b)
		"arch": # a fan of voussoirs
			var k := 7
			for i in k:
				var a := lerpf(-0.62, 0.62, i / float(k - 1))
				s.slab(trim, o * Vector3(sin(a) * w * 0.86, h / 2 - w * 0.60 + cos(a) * w * 0.80, 0.03), Vector3(w * 0.155 + 0.04, 0.27, 0.10 if i != 3 else 0.15), b * Basis(Vector3.BACK, -a))
		"hood":
			for x in [-1, 1]:
				s.slab(trim, o * Vector3(x * (w / 2 + 0.07), 0, 0.03), Vector3(0.14, h, 0.10), b)
				s.slab(trim, o * Vector3(x * (w / 2 + 0.07), h / 2 + 0.10, 0.10), Vector3(0.13, 0.26, 0.22), b)
			s.slab(trim, o * Vector3(0, h / 2 + 0.08, 0.03), Vector3(w + 0.2, 0.16, 0.08), b)
			s.slab(trim, o * Vector3(0, h / 2 + 0.27, 0.13), Vector3(w + 0.44, 0.09, 0.32), b)
			s.slab(trim, o * Vector3(0, h / 2 + 0.34, 0.09), Vector3(w + 0.30, 0.06, 0.22), b)
		"plain":
			s.slab(trim, o * Vector3(0, h / 2 + 0.09, 0.04), Vector3(w + 0.16, 0.18, 0.10), b)
		"shutters":
			s.slab(trim, o * Vector3(0, h / 2 + 0.10, 0.04), Vector3(w + 0.20, 0.20, 0.10), b)
			if not door and w < 1.6:
				var c: Color = SHUTTERS[n % SHUTTERS.size()].linear_to_srgb()
				for x in [-1, 1]:
					var at := Vector3(x * (w / 2 + 0.26), 0, 0.03)
					for e in [-1, 1]: s.dab(c, o * (at + Vector3(e * 0.18, 0, 0)), Vector3(0.05, h, 0.05), b)
					for y in 13: s.dab(c, o * (at + Vector3(0, -h / 2 + 0.06 + y * (h - 0.12) / 12, 0)), Vector3(0.36, 0.075, 0.03), b * Basis(Vector3.RIGHT, 0.5))
				if r.randf() < 0.55: # window box
					s.dab(Color(0.36, 0.24, 0.16), o * Vector3(0, -h / 2 - 0.02, 0.20), Vector3(w - 0.1, 0.18, 0.20), b)
					for k in 7: s.dab([Color(0.80, 0.22, 0.25), Color(0.92, 0.80, 0.35), Color(0.30, 0.48, 0.20), Color(0.86, 0.45, 0.62)][r.randi() % 4], o * Vector3((k - 3) * (w - 0.3) / 7, -h / 2 + 0.12 + r.randf() * 0.05, 0.20 + r.randf_range(-0.04, 0.04)), Vector3(0.13, 0.13, 0.13), b * Basis(Vector3(1, 1, 0).normalized(), r.randf() * 3))
		"deco":
			for x in [-1, 1]: s.slab(trim, o * Vector3(x * (w / 2 + 0.08), 0.1, 0.05), Vector3(0.10, h + 0.55, 0.14), b)
			if not door: for k in 3: for x in [-1, 1]: s.slab(trim, o * Vector3(x * w * 0.125, -h / 2 - 0.30 - k * 0.15, 0.03), Vector3(w * 0.29, 0.05, 0.07), b * Basis(Vector3.BACK, x * -0.55))
		"balconet":
			s.slab(trim, o * Vector3(0, h / 2 + 0.11, 0.05), Vector3(w + 0.34, 0.22, 0.12), b)
			for x in [-1, 1]: s.slab(trim, o * Vector3(x * (w / 2 + 0.07), 0, 0.02), Vector3(0.14, h, 0.07), b)
			if not door and w < 2.2:
				var iron := Color(0.12, 0.13, 0.13)
				for y in [0.02, 0.62]: s.dab(iron, o * Vector3(0, -h / 2 + y, 0.30), Vector3(w + 0.2, 0.035, 0.035), b)
				for k in 11: s.dab(iron, o * Vector3(-(w + 0.16) / 2 + k * (w + 0.16) / 10, -h / 2 + 0.32, 0.30), Vector3(0.018, 0.60, 0.018), b)
				for x in [-1, 1]: for y in [0.02, 0.62]: s.dab(iron, o * Vector3(x * (w / 2 + 0.09), -h / 2 + y, 0.17), Vector3(0.03, 0.03, 0.28), b)
		"slim":
			s.slab(trim, o * Vector3(0, h / 2 + 0.03, 0.10), Vector3(w + 0.10, 0.05, 0.28), b)
			for x in [-1, 1]: s.slab(trim, o * Vector3(x * (w / 2 + 0.03), 0, 0.10), Vector3(0.05, h + 0.1, 0.28), b)

static func _corners(s: Scenery, st: Dictionary, trim: Material, f: Transform3D, wide: float, tall: float, mine: Array, storey: float, plan: String) -> void:
	var b := f.basis
	match st.corner:
		"quoins":
			for x in [-1, 1]: for k in int(tall / 0.42): s.slab(trim, f * Vector3(x * (wide / 2 - (0.24 if k % 2 else 0.17)), 0.21 + k * 0.42, 0.02), Vector3(0.52 if k % 2 else 0.38, 0.38, 0.08), b)
		"piers":
			for x in [-1, 1]: s.slab(trim, f * Vector3(x * (wide / 2 - 0.10), 0.35, 0.04), Vector3(0.5, 0.7, 0.14), b)
		"columns", "fins", "timber": # uprights between the windows
			var xs: Array = [-wide / 2 + 0.16, wide / 2 - 0.16]
			var ups := mine.filter(func(q): return q[2] > storey)
			for i in ups.size():
				for j in ups.size():
					var gap: float = ups[j][1] - ups[i][1]
					if gap > 0.5 and gap < 4.2 and not ups.any(func(q): return q[1] > ups[i][1] + 0.1 and q[1] < ups[j][1] - 0.1):
						var x: float = (ups[i][1] + ups[i][3] / 2 + ups[j][1] - ups[j][3] / 2) / 2
						if xs.all(func(q): return absf(q - x) > 0.3): xs.append(x)
			var y0 := storey if plan in ["", "garage", "firehouse", "hotel", "office", "atrium"] or plan in Venues.GRAND else 0.0
			if tall - y0 < 0.5: return
			for x in xs:
				if st.corner == "columns":
					for k in int(roundf((tall - y0) / storey)):
						var y := y0 + k * storey + 0.16
						s.put(trim, f * Transform3D(Basis.from_scale(Vector3(0.18, storey - 0.40, 0.18)), Vector3(x, y + (storey - 0.40) / 2, 0.08)), Kit.tube(0.85, 1.0, 1.0, 14))
						for e in [0.05, storey - 0.42]: s.slab(trim, f * Vector3(x, y + e, 0.09), Vector3(0.36, 0.12, 0.26), b)
				elif st.corner == "fins": s.slab(trim, f * Vector3(x, (y0 + tall + 1.1) / 2, 0.08), Vector3(0.22, tall + 1.1 - y0, 0.20), b)
				else: for k in 3: s.dab(Color(0.50, 0.33, 0.20), f * Vector3(x + (k - 1) * 0.12, (y0 + tall) / 2, 0.06), Vector3(0.05, tall - y0, 0.14), b)

static func _crown(s: Scenery, st: Dictionary, trim: Material, f: Transform3D, wide: float, tall: float, r: RandomNumberGenerator, show: bool) -> void:
	var b := f.basis
	var y := tall + 0.9 # top of the parapet
	s.slab(trim, f * Vector3(0, y + 0.03, -0.10), Vector3(wide + 0.10, 0.10, 0.42), b)
	match st.top:
		"dentils":
			s.slab(trim, f * Vector3(0, y - 0.22, 0.16), Vector3(wide + 0.40, 0.14, 0.40), b)
			s.slab(trim, f * Vector3(0, y - 0.50, 0.05), Vector3(wide + 0.14, 0.12, 0.16), b)
			for k in int(wide / 0.34): s.slab(trim, f * Vector3(-wide / 2 + 0.17 + k * 0.34, y - 0.36, 0.11), Vector3(0.17, 0.15, 0.20), b)
		"corbels":
			for k in 3: s.slab(trim, f * Vector3(0, y - 0.14 - k * 0.12, 0.13 - k * 0.04), Vector3(wide + 0.3 - k * 0.08, 0.08, 0.26 - k * 0.08), b)
			for k in int(wide / 0.62): s.slab(trim, f * Vector3(-wide / 2 + 0.31 + k * 0.62, y - 0.62, 0.05), Vector3(0.24, 0.36, 0.12), b)
		"brackets":
			s.slab(trim, f * Vector3(0, y - 0.05, 0.26), Vector3(wide + 0.62, 0.16, 0.62), b)
			s.slab(trim, f * Vector3(0, y - 0.18, 0.18), Vector3(wide + 0.44, 0.10, 0.44), b)
			s.slab(trim, f * Vector3(0, y - 0.86, 0.05), Vector3(wide + 0.14, 0.14, 0.16), b)
			var n := maxi(3, int(wide / 1.3))
			for k in n + 1:
				var x := -wide / 2 + 0.16 + k * (wide - 0.32) / n
				s.slab(trim, f * Vector3(x, y - 0.42, 0.18), Vector3(0.17, 0.42, 0.34), b)
				s.slab(trim, f * Vector3(x, y - 0.68, 0.10), Vector3(0.14, 0.22, 0.18), b)
		"plain": s.slab(trim, f * Vector3(0, y - 0.14, 0.10), Vector3(wide + 0.24, 0.20, 0.26), b)
		"steps":
			for k in 3: s.slab(trim, f * Vector3(0, y + 0.22 + k * 0.28, -0.12), Vector3(wide * (0.62 - k * 0.18), 0.30, 0.34 - k * 0.04), b)
			if show: for k in 5: s.slab(trim, f * Vector3((k - 2) * 0.26, y + 0.45 + 0.12 * (2 - absi(k - 2)), 0.02), Vector3(0.10, 0.9 + 0.25 * (2 - absi(k - 2)), 0.14), b)
		"tiles":
			s.slab(trim, f * Vector3(0, y - 0.16, 0.14), Vector3(wide + 0.30, 0.12, 0.34), b)
			var clay := s.mat("white_plaster_02", Color(1.05, 0.50, 0.34), 2.0)
			for k in int((wide + 0.4) / 0.24): s.put(clay, f * Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.5) * Basis.from_scale(Vector3(0.12, 0.62, 0.12)), Vector3(-wide / 2 - 0.08 + k * 0.24, y + 0.12, 0.08)), Kit.tube(1.0, 1.0, 1.0, 10))
		"blade": s.slab(trim, f * Vector3(0, y + 0.10, 0.30), Vector3(wide + 0.9, 0.08, 1.0), b)

# Painted timber front, name board, lamps and awnings of the shop on the ground floor
static func _shop(s: Scenery, h: Dictionary, f: Transform3D, wide: float, mine: Array, r: RandomNumberGenerator, n: int) -> void:
	var b := f.basis
	var trade: Array = TRADES[h.life[0]]
	var c: Color = (trade[1] as Color).linear_to_srgb().darkened(0.30)
	var pale := c.lightened(0.07)
	var gold := Color(0.93, 0.74, 0.38)
	var low := mine.filter(func(q): return q[2] < 2.6)
	var at := -wide / 2 + 0.05
	for i in low.size() + 1: # piers between openings, panelled risers under the windows
		var to: float = low[i][1] - low[i][3] / 2 if i < low.size() else wide / 2 - 0.05
		if to - at > 0.05:
			s.dab(c, f * Vector3((at + to) / 2, 1.28, 0.05), Vector3(to - at, 2.56, 0.13), b)
			if to - at > 0.3:
				for y in [[0.55, 0.62], [1.65, 1.25]]: s.dab(pale, f * Vector3((at + to) / 2, y[0], 0.12), Vector3(to - at - 0.18, y[1], 0.03), b)
			s.dab(c, f * Vector3((at + to) / 2, 0.10, 0.08), Vector3(to - at + 0.05, 0.20, 0.17), b)
		if i < low.size():
			at = low[i][1] + low[i][3] / 2
			if low[i][2] - low[i][4] / 2 > 0.3:
				s.dab(c, f * Vector3(low[i][1], 0.46, 0.05), Vector3(low[i][3], 0.92, 0.12), b)
				for x in [-1, 1]: s.dab(pale, f * Vector3(low[i][1] + x * low[i][3] * 0.24, 0.52, 0.12), Vector3(low[i][3] * 0.40, 0.58, 0.03), b)
	s.dab(c, f * Vector3(0, 2.86, 0.10), Vector3(wide - 0.1, 0.62, 0.22), b)
	s.dab(pale, f * Vector3(0, 3.19, 0.16), Vector3(wide, 0.07, 0.36), b)
	s.dab(pale, f * Vector3(0, 2.54, 0.13), Vector3(wide - 0.06, 0.05, 0.28), b)
	var words: String = trade[0][r.randi() % trade[0].size()]
	s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, 2.86, 0.215)), words, gold * 0.62, 0.0062, false, 80.0)
	var warm := Kit.glow(Color(1.0, 0.78, 0.48), 2.0)
	for k in 3: # swan-neck lamps
		var x := (k - 1) * wide * 0.30
		s.dab(Color(0.12, 0.12, 0.12), f * Vector3(x, 3.30, 0.34), Vector3(0.03, 0.03, 0.40), b)
		s.dab(Color(0.12, 0.12, 0.12), f * Vector3(x, 3.24, 0.54), Vector3(0.20, 0.08, 0.20), b)
		s.slab(warm, f * Vector3(x, 3.195, 0.54), Vector3(0.13, 0.02, 0.13), b)
	if h.life[0] in ["cafe", "grocer", "books", "barber"]:
		var cloth: Color = CLOTHS[n % CLOTHS.size()].linear_to_srgb()
		for q in low:
			if q[2] - q[4] / 2 < 0.3: continue
			for k in 7:
				var x: float = q[1] - 0.86 + (k + 0.5) * 1.72 / 7
				var tone := cloth if k % 2 else Color(0.90, 0.88, 0.82)
				s.dab(tone, f * Vector3(x, 2.36, 0.56), Vector3(1.72 / 7, 0.03, 0.98), b * Basis(Vector3.RIGHT, 0.36))
				s.dab(tone, f * Vector3(x, 2.10, 1.01), Vector3(1.72 / 7, 0.18, 0.02), b)
	if h.life[0] == "barber": # the pole
		for k in 9: s.daub([Color(0.75, 0.10, 0.10), Color(0.92, 0.92, 0.90), Color(0.12, 0.22, 0.60)][k % 3], f * Transform3D(Basis.from_scale(Vector3(0.09, 0.10, 0.09)), Vector3(wide / 2 - 0.22, 1.5 + k * 0.10, 0.24)), Kit.tube(1.0, 1.0, 1.0, 14))
	# a small board hung over the pavement
	var hang := f * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-wide / 2 + 0.3, 3.75, 0.62))
	s.dab(Color(0.12, 0.12, 0.12), f * Vector3(-wide / 2 + 0.3, 4.12, 0.55), Vector3(0.04, 0.04, 1.1), b)
	s.dab(c, hang.origin, Vector3(0.95, 0.62, 0.06), hang.basis)
	for e in [0.0, PI]: s._sign(hang * Transform3D(Basis(Vector3.UP, e), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.034)), String(h.life[0]).to_upper(), gold * 0.62, 0.0030, false, 45.0)

# An old advertisement fading on a bare side wall
static func _side_ad(s: Scenery, h: Dictionary, r: RandomNumberGenerator, n: int) -> void:
	if h.floors < 3 or n % 3 != 0 or not h.skin in [31, 32, 34]: return
	var f: Transform3D = h.t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-h.w / 2 - 0.012, 0, 0))
	var words: Array = ["TOCK'S\nTONIC", "BOLT\nBRAND\nOIL", "GEAR & CO\nEST 1911", "HOTEL ZERO\nROOMS"][n % 4].split("\n")
	for i in words.size(): s._sign(f * Transform3D(Basis.IDENTITY, Vector3(0, h.floors * Buildings.H - 0.7 - i * 0.95, 0.02)), words[i], Color(0.34, 0.32, 0.27), 0.013, false, 90.0)
