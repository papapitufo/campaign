class_name Stock
extends RefCounted
# Fills the rooms of shared/places.gd and venues.gd: looks for wall and floor that is still free and puts something there that
# suits the place, leaving doors, stairs, windows, finds, people and room to walk alone. Looks in client/stock_look.gd.
# Every piece: +Z is its front, X its length. [size, how many at most on a floor]
const SIZES := {"couch": Vector3(2.0, 0.82, 0.9), "lounge": Vector3(2.5, 0.45, 1.5), "bookcase": Vector3(1.2, 2.1, 0.36), "tallplant": Vector3(0.55, 1.5, 0.55), "cooler": Vector3(0.4, 1.35, 0.4), "copier": Vector3(1.0, 1.05, 0.65), "meeting": Vector3(2.9, 0.76, 1.9),
	"fourtop": Vector3(1.5, 0.76, 1.9), "cloth": Vector3(0.95, 0.78, 1.95), "kiosk": Vector3(1.9, 1.35, 1.1), "clothes": Vector3(1.6, 1.45, 0.6), "mannequins": Vector3(1.7, 0.18, 0.8), "lockers": Vector3(1.5, 1.95, 0.45), "weights": Vector3(1.7, 1.15, 1.3),
	"jukebox": Vector3(0.95, 1.55, 0.6), "popcorn": Vector3(0.85, 1.75, 0.65), "stand": Vector3(0.7, 1.7, 0.45), "gallerybench": Vector3(1.8, 0.46, 0.55), "suitcases": Vector3(0.9, 0.7, 0.45), "armchair": Vector3(0.85, 0.95, 0.85), "deskpair": Vector3(1.8, 1.25, 1.75),
	"board": Vector3(1.8, 1.9, 0.4), "tyres": Vector3(1.4, 1.3, 0.7), "dresser": Vector3(1.2, 0.95, 0.5), "lowtable": Vector3(1.5, 0.42, 1.9), "winerack": Vector3(1.5, 2.1, 0.4), "sideboard": Vector3(1.6, 0.95, 0.5),
	"cabinet": Vector3(1.8, 1.9, 0.5), "racking": Vector3(2.0, 2.0, 0.6), "boxes": Vector3(1.1, 1.1, 1.0), "wallshelf": Vector3(2.0, 2.0, 0.42), "gondola": Vector3(0.8, 1.5, 2.2), "cab": Vector3(0.78, 1.8, 0.82), "airtable": Vector3(1.15, 0.82, 2.2), "case": Vector3(1.5, 1.7, 0.8), "art": Vector3(0.7, 1.1, 0.7), "round": Vector3(0.75, 0.74, 0.75), "table": Vector3(1.6, 0.76, 0.9)}
# plan: per storey, what stands against walls and what stands free, most wanted first
const LISTS := {
	"store": [[["wallshelf", 6], ["mannequins", 2], ["stand", 2]], [["clothes", 4], ["gondola", 3], ["kiosk", 1]], [["racking", 3], ["boxes", 2], ["bookcase", 1], ["cooler", 1]], [["boxes", 2]]],
	"diner": [[["jukebox", 1], ["tallplant", 3], ["stand", 1], ["cooler", 1]], [["fourtop", 7]], [], []],
	"office": [[["couch", 3], ["tallplant", 4], ["stand", 2], ["bookcase", 2], ["cooler", 1]], [["lounge", 3], ["art", 1]], [["bookcase", 3], ["copier", 1], ["cooler", 1], ["tallplant", 3], ["board", 1], ["cabinet", 2]], [["deskpair", 7], ["meeting", 1]]],
	"atrium": [[["wallshelf", 3], ["mannequins", 3], ["tallplant", 3], ["stand", 2]], [["kiosk", 3], ["gallerybench", 2], ["clothes", 1]], [["mannequins", 3], ["wallshelf", 4], ["clothes", 2], ["tallplant", 2]], [["clothes", 3], ["kiosk", 1], ["gallerybench", 1]]],
	"theatre": [[["popcorn", 1], ["stand", 3], ["tallplant", 2], ["jukebox", 1]], [["gallerybench", 1]], [["couch", 1], ["stand", 1], ["tallplant", 1]], [["gallerybench", 1]]],
	"garage": [[["tyres", 2], ["racking", 1], ["lockers", 1]], [["boxes", 1]], [["tyres", 1], ["boxes", 1]], []],
	"bank": [[["couch", 2], ["tallplant", 3], ["stand", 2], ["gallerybench", 1]], [["gallerybench", 1]], [["bookcase", 2], ["cabinet", 1], ["tallplant", 1]], [["lounge", 1]]],
	"firehouse": [[["lockers", 2], ["racking", 1], ["tyres", 1]], [["boxes", 1]], [["lockers", 2], ["bookcase", 1], ["couch", 1], ["cooler", 1], ["jukebox", 1]], [["weights", 1], ["lounge", 1], ["table", 1]]],
	"club": [[["couch", 2], ["tallplant", 1], ["stand", 1]], [["round", 3]], [["couch", 2], ["tallplant", 1]], [["round", 3]]],
	"hotel": [[["couch", 2], ["tallplant", 4], ["suitcases", 2], ["bookcase", 1], ["stand", 1]], [["lounge", 3]], [["dresser", 3], ["armchair", 3], ["suitcases", 3], ["tallplant", 2]], []],
	"museum": [[["case", 3], ["gallerybench", 1], ["stand", 2], ["tallplant", 1]], [["case", 2], ["art", 3], ["gallerybench", 2]], [["case", 2], ["gallerybench", 1]], [["art", 1]]],
	"arcade": [[["cab", 5], ["jukebox", 1], ["stand", 1]], [["cab", 5], ["airtable", 1]], [], []],
	"trattoria": [[["winerack", 2], ["sideboard", 1], ["tallplant", 3], ["stand", 1]], [["cloth", 6]], [], []],
	"noodles": [[["tallplant", 1], ["sideboard", 1], ["stand", 1], ["cooler", 1]], [["fourtop", 4]], [["tallplant", 2], ["sideboard", 1], ["dresser", 1]], [["lowtable", 7]]],
	"grand": [[["winerack", 2], ["sideboard", 2], ["tallplant", 3], ["couch", 1]], [["cloth", 8]], [["winerack", 1], ["sideboard", 1], ["tallplant", 2]], [["cloth", 4]]]}
const THIN := ["lining", "hole", "deck", "stairs", "ramp", "rug", "runner", "ropes", "sconces", "chandelier", "painting", "tele", "keys", "cinema", "bay", "stool"]
const DINING := ["cloth", "fourtop", "lowtable"]

static func fill(a: Arena, h: Dictionary) -> void:
	if not LISTS.has(h.plan): return
	var inv: Transform3D = (h.t as Transform3D).affine_inverse()
	var levels := {0.04: []} # height of a floor -> the rectangles it is made of
	var x1: float = h.w / 2 - Places.T
	var z1: float = h.d / 2 - Places.T
	levels[0.04].append(Rect2(-x1, -z1, x1 * 2, z1 * 2))
	for e in h.bits.duplicate():
		if e[0] != "deck": continue
		var c := inv * (e[1] as Transform3D).origin
		var key := snappedf(c.y, 0.05)
		if key < 2.0 or h.plan in ["office", "hotel"] and absf(key / Places.H - roundf(key / Places.H)) > 0.1: continue # not a landing
		levels.get_or_add(key, []).append(Rect2(c.x - e[2].x / 2, c.z - e[2].z / 2, e[2].x, e[2].z))
	for y: float in levels: _floor(a, h, inv, y, levels[y])

static func _rect(inv: Transform3D, t: Transform3D, size: Vector3) -> Rect2:
	var o := inv * t
	var across := absf(o.basis.x.normalized().x) < 0.7
	var s := Vector2(size.z, size.x) if across else Vector2(size.x, size.z)
	return Rect2(Vector2(o.origin.x, o.origin.z) - s / 2, s)

static func _floor(a: Arena, h: Dictionary, inv: Transform3D, y: float, rects: Array) -> void:
	var r := a.rng
	var solid: Array[Rect2] = [] # stands there already
	var clear: Array = [] # [point, how far to stay away]
	var glazed: Array = [] # windows: [rect along the wall, sill]
	var walls: Array = [] # [frame at the foot of the wall's inside, +Z into the room; length]
	for e in h.bits:
		var o: Transform3D = inv * (e[1] as Transform3D)
		var size: Vector3 = e[2] if e[2] is Vector3 else Vector3.ZERO
		match e[0]:
			"lining":
				var foot := o.origin.y - size.y / 2
				if foot > y + 0.1 or foot + size.y < y + 0.6: continue
				solid.append(_rect(inv, e[1], size))
				if size.x < 0.5: continue
				for face in [-1.0] if size.z > 0.2 else [-1.0, 1.0]:
					walls.append([Transform3D(o.basis * Basis(Vector3.UP, PI if face < 0 else 0.0), Vector3(o.origin.x, y, o.origin.z) + o.basis.z * face * size.z / 2), size.x])
			"hole":
				var lo: float = o.origin.y + e[3]
				var hi: float = o.origin.y + e[4]
				if hi < y + 0.3 or lo > y + 2.2: continue
				if lo < y + 0.3: clear.append([Vector2(o.origin.x, o.origin.z), 1.15 + e[2] / 2])
				else: glazed.append([_rect(inv, e[1], Vector3(e[2], 1, 1.0)), lo - y])
			"stairs", "ramp":
				var mid := o * Vector3(0, 0, -size.z / 2)
				if o.origin.y > y + 1.2 or o.origin.y + size.y < y - 0.3: continue
				solid.append(_rect(inv, h.t * Transform3D(o.basis, mid), Vector3(size.x, 1, size.z)))
				for at in [o * Vector3(0, 0, 0.7), o * Vector3(0, 0, -size.z - 0.7)]: clear.append([Vector2(at.x, at.z), 1.35])
			"rail": if absf(o.origin.y - y) < 0.3: solid.append(_rect(inv, e[1], size))
			_:
				if e[0] in THIN or o.origin.y > y + 1.9 or o.origin.y + size.y < y + 0.05 or size.y < 0.05 or o.origin.y < y - 0.6: continue
				solid.append(_rect(inv, e[1], size))
	for q in a.inside: if q[1] == a.houses.size() - 1:
		var p: Vector3 = inv * q[0]
		if absf(p.y - y) < 0.8: clear.append([Vector2(p.x, p.z), 0.75])
	for q in a.folk:
		var p: Vector3 = inv * (q[0] as Transform3D).origin
		if absf(p.y - y) < 1.0 and absf(p.x) < h.w / 2 and absf(p.z) < h.d / 2: clear.append([Vector2(p.x, p.z), 0.85])
	for q in a.rides:
		var p: Vector3 = inv * (q[0] as Transform3D).origin
		if absf(p.y - y) < 1.0 and absf(p.x) < h.w / 2 and absf(p.z) < h.d / 2: solid.append(Rect2(p.x - 1.1, p.z - 2.5, 2.2, 5.0))
	var held := func(b: Rect2) -> bool: # the floor carries it: every corner on some slab
		for c in [b.position, b.end, Vector2(b.position.x, b.end.y), Vector2(b.end.x, b.position.y), b.get_center()]:
			if not rects.any(func(q: Rect2): return q.grow(0.02).has_point(c)): return false
		return true
	var ok := func(b: Rect2, room: Rect2, tall: float) -> bool: # b itself, and with the space needed round it
		for q in solid: if q.intersects(room): return false
		if not held.call(b): return false
		for q in clear: if Vector2(clampf(q[0].x, b.position.x, b.end.x), clampf(q[0].y, b.position.y, b.end.y)).distance_to(q[0]) < q[1]: return false
		for q in glazed: if tall > q[1] + 0.12 and q[0].intersects(b): return false
		return true
	var set_ := func(kind: String, t: Transform3D, b: Rect2) -> void:
		var size: Vector3 = SIZES[kind]
		solid.append(b)
		h.bits.append([kind, h.t * t, size, r.randi()])
		a.solids.append(h.t * t * Transform3D(Basis.from_scale(size), Vector3(0, size.y / 2, 0)))
		if kind in DINING:
			for k in [-1, 1]: if r.randf() < 0.30: # guests
				var seat := t * Transform3D(Basis(Vector3.UP, 0.0 if k > 0 else PI), Vector3((r.randi() % 2 - 0.5) * 0.7 if size.x > 1.2 else 0.0, 0, k * 0.70))
				a.folk.append([h.t * seat, "Sitting_Idle", "shopper" if r.randf() < 0.5 else "commuter", r.randi()])
		elif kind == "deskpair" and r.randf() < 0.45: a.folk.append([h.t * t * Transform3D(Basis.IDENTITY, Vector3(0.0, 0, 0.50)), "Type", "typist", r.randi()])
	var lists: Array = LISTS[h.plan]
	var up := 2 if y > 1.0 else 0
	var area := 0.0
	for q in rects: area += q.get_area()
	# along the walls
	var used := {}
	for n in int(clampf(area / 2.2, 10, 60)):
		if walls.is_empty() or lists[up].is_empty(): break
		var pick: Array = lists[up][n % lists[up].size()]
		if used.get(pick[0], 0) >= pick[1]: continue
		var size: Vector3 = SIZES[pick[0]]
		for t in 7:
			var w: Array = walls[r.randi() % walls.size()]
			var spare: float = w[1] - size.x if size.y > 0.95 else w[1] + 0.8 # low things may run on under a window
			if spare < 0.02: continue
			var at: Transform3D = w[0] * Transform3D(Basis.IDENTITY, Vector3(r.randf_range(-spare, spare) / 2, 0, size.z / 2 + 0.05))
			var b := _rect(Transform3D.IDENTITY, at, size)
			var front := _rect(Transform3D.IDENTITY, at * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.44)), size + Vector3(0.12, 0, 0.86))
			if not ok.call(b, front, size.y): continue
			set_.call(pick[0], at, b)
			used[pick[0]] = used.get(pick[0], 0) + 1
			break
	# and in the room
	for pick in lists[up + 1]: # tables in rows, as many as fit
		if pick[0] not in DINING: continue
		var size: Vector3 = SIZES[pick[0]]
		for q: Rect2 in rects:
			var z := q.position.y + size.z / 2 + 0.3
			while z < q.end.y - size.z / 2 - 0.2:
				var x := q.position.x + size.x / 2 + 0.3
				while x < q.end.x - size.x / 2 - 0.2 and used.get("m" + pick[0], 0) < pick[1] * 2:
					var at := Transform3D(Basis.IDENTITY, Vector3(x, y, z))
					var b := _rect(Transform3D.IDENTITY, at, size)
					if ok.call(b, b.grow(0.78), size.y):
						set_.call(pick[0], at, b)
						used["m" + pick[0]] = used.get("m" + pick[0], 0) + 1
						x += size.x + 0.8
					else: x += 0.45
				z += 0.55
	for n in int(clampf(area / 2.4, 10, 44)):
		if lists[up + 1].is_empty(): break
		var pick: Array = lists[up + 1][n % lists[up + 1].size()]
		if used.get("m" + pick[0], 0) >= pick[1] or pick[0] in DINING: continue
		var size: Vector3 = SIZES[pick[0]]
		for t in 34:
			var q: Rect2 = rects[r.randi() % rects.size()]
			if q.size.x < 1.2 or q.size.y < 1.2: continue
			var turn: float = [0.0, PI / 2, PI, -PI / 2][r.randi() % 4]
			if pick[0] in DINING or pick[0] in ["gondola", "deskpair", "cab"]: turn = [0.0, PI][r.randi() % 2] # in rows
			var at := Transform3D(Basis(Vector3.UP, turn), Vector3(snappedf(r.randf_range(q.position.x + 0.6, q.end.x - 0.6), 0.25), y, snappedf(r.randf_range(q.position.y + 0.6, q.end.y - 0.6), 0.25)))
			var b := _rect(Transform3D.IDENTITY, at, size)
			if not ok.call(b, b.grow(0.78), size.y): continue
			set_.call(pick[0], at, b)
			used["m" + pick[0]] = used.get("m" + pick[0], 0) + 1
			break
