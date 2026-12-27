class_name Buildings
extends RefCounted
# Enterable buildings: walls with real openings, floors, stairs to a flat roof, furniture. Fills an Arena's lists.
# Local frame: X = width, Z = depth, floor 0 at y = 0. Stairs run along the -X wall, always climbing towards +Z.
const H := 3.3 # floor to floor
const T := 0.24 # wall thickness
const SILL := 1.0
const LINTEL := 2.45
const LANE := 1.75 # stair width including the gap
const RUN := 2.4 # half the length of a flight

# decks: roof gaps, [side (-1 west / +1 east), z] each 2.3 m wide
static func house(a: Arena, base: Transform3D, w: float, d: float, floors: int, skin: int, decks := []) -> void:
	var r := a.rng
	var id := a.houses.size()
	var h := {"t": base, "w": w, "d": d, "floors": floors, "skin": skin, "doors": [], "decks": decks, "lining": [], "walls": [], "openings": [a.windows.size(), 0]}
	if a.map == 1: # what it is used for, storey by storey
		h["life"] = [SHOPS[(id * 3 + id / 8) % SHOPS.size()]]
		for f in range(1, floors): h.life.append(HOMES[(id * 2 + id / 5 + f * 2) % HOMES.size()])
	a.houses.append(h)
	var east := r.randf_range(-d / 2 + 2.6, d / 2 - 2.6)
	var south := r.randf_range(-w / 2 + LANE + 2.2, w / 2 - 1.8)
	var north := r.randf_range(-w / 2 + LANE + 2.2, w / 2 - 1.8)
	a._box(base, Vector3(0, -0.72, 0), Vector3(w + 0.3, 1.54, d + 0.3), 20) # plinth and ground floor
	for f in floors:
		var y := f * H
		var ground := f == 0
		var seen := a.windows.size()
		# frames: local X along the wall, Z pointing outwards
		_wall(a, h, base * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w / 2 - T / 2, y, 0)), d, [-east] if ground else [], skin)
		_wall(a, h, base * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-w / 2 + T / 2, y, 0)), d, [], skin, RUN + 0.9)
		_wall(a, h, base * Transform3D(Basis.IDENTITY, Vector3(0, y, d / 2 - T / 2)), w - T * 2, [south] if ground else [], skin)
		_wall(a, h, base * Transform3D(Basis(Vector3.UP, PI), Vector3(0, y, -d / 2 + T / 2)), w - T * 2, [-north] if ground and r.randf() < 0.5 else [], skin)
		_flight(a, base, w, d, y)
		var ways: Array[Vector2] = [] # open windows stay clear so they can be climbed through
		for k in range(seen, a.windows.size()):
			if a.windows[k][1]: continue
			var q: Vector3 = base.affine_inverse() * (a.windows[k][0] as Transform3D) * Vector3(0, 0, -0.75)
			ways.append(Vector2(q.x, q.z))
		var ends: Array = [Vector2(w / 2, east), Vector2(south, d / 2), Vector2(north, -d / 2)] if ground else []
		if a.map == 1: _rooms(a, h, f, ways, ends)
		else: _furnish(a, base, w, d, y, ways, ends)
	h.openings[1] = a.windows.size()
	# parapet, open where a walkway arrives
	var top := floors * H
	for s in [-1.0, 1.0]:
		a._box(base, Vector3(0, top + 0.45, s * (d / 2 - T / 2)), Vector3(w, 0.9, T), skin)
		var from := -d / 2 + T
		for g in decks:
			if g[0] != s: continue
			_strip(a, base, s * (w / 2 - T / 2), top, from, g[1] - 1.15, skin)
			from = g[1] + 1.15
		_strip(a, base, s * (w / 2 - T / 2), top, from, d / 2 - T, skin)
	if r.randf() < 0.7: # something to hide behind on the roof
		a._box(base, Vector3(w * 0.22, top + 0.6, -d * 0.24), Vector3(2.0, 1.2, 1.4), 21)
	a.indoor(base * Vector3(w * 0.2, top + 0.05, d * 0.12), id)
	a.ladders.append([base * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-w / 2 - 0.10, 0, -d / 2 + 0.72)), top + 0.9])
	if a.map == 1: _escape(a, h, south)
	h.canopies = h.doors if a.map == 0 else h.doors.slice(1) # in the city the side door opens on an alley
	for o: Transform3D in h.canopies: a.solids.append(o * Transform3D(Basis.from_scale(Vector3(2.4, 0.12, 1.2)), Vector3(0, 2.95, 0.65))) # canopy, a step up to the next floor

static func _strip(a: Arena, base: Transform3D, x: float, y: float, z0: float, z1: float, skin: int) -> void:
	if z1 - z0 > 0.1: a._box(base, Vector3(x, y + 0.45, (z0 + z1) / 2), Vector3(T, 0.9, z1 - z0), skin)

static func _piece(a: Arena, h: Dictionary, f: Transform3D, at: Vector3, size: Vector3, skin: int) -> void: # a bit of outside wall, and its inner face
	a._box(f, at, size, skin)
	if a.map == 1 and minf(size.x, size.y) > 0.02: h.lining.append([f * Transform3D(Basis.IDENTITY, at), size])

static func _wall(a: Arena, h: Dictionary, f: Transform3D, long: float, doors: Array, skin: int, stair := 0.0) -> void:
	var r := a.rng
	var holes := [] # [from, to, kind] kind 0 door, 1 open window, 2 closed window
	for x in doors:
		holes.append([x - 0.8, x + 0.8, 0])
		h.doors.append(f * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
		a.doorways.append([h.doors[-1], 1.6, LINTEL, "wood" if a.map == 1 else "steel"])
	var n := int((long - 1.2) / 2.5)
	for i in n:
		var x := (i - (n - 1) / 2.0) * 2.5
		var ok := true
		for q in doors: ok = ok and absf(q - x) > 1.75
		if ok: holes.append([x - 0.68, x + 0.68, 1 if r.randf() < 0.6 and absf(x) > stair else 2]) # panes over the stairs do not open
	holes.sort_custom(func(p, q): return p[0] < q[0])
	_piece(a, h, f, Vector3(0, (LINTEL + H) / 2, 0), Vector3(long, H - LINTEL, T), skin)
	var at := -long / 2
	var low := -long / 2
	for q in holes:
		if q[0] - at > 0.05: _piece(a, h, f, Vector3((at + q[0]) / 2, (SILL + LINTEL) / 2, 0), Vector3(q[0] - at, LINTEL - SILL, T), skin)
		at = q[1]
		if q[2] == 0:
			_piece(a, h, f, Vector3((low + q[0]) / 2, SILL / 2, 0), Vector3(q[0] - low, SILL, T), skin)
			low = q[1]
		else:
			var w := f * Transform3D(Basis.IDENTITY, Vector3((q[0] + q[1]) / 2, (SILL + LINTEL) / 2, 0))
			a.windows.append([w, q[2] == 2])
			if q[2] == 2: a.solids.append(w * Transform3D(Basis.from_scale(Vector3(1.36, LINTEL - SILL, T * 0.8)), Vector3.ZERO))
	_piece(a, h, f, Vector3((at + long / 2) / 2, (SILL + LINTEL) / 2, 0), Vector3(long / 2 - at, LINTEL - SILL, T), skin)
	_piece(a, h, f, Vector3((low + long / 2) / 2, SILL / 2, 0), Vector3(long / 2 - low, SILL, T), skin)

# ---------- lived-in rooms, in the city ----------
const SHOPS := ["cafe", "books", "laundry", "gallery", "barber", "bar", "grocer", "workshop"]
const HOMES := ["living", "studio", "kitchen", "bedroom", "music"]
enum { SOFA = 10, BED, WARDROBE, BOOKS, KITCHEN, TABLE, TV, WASHERS, FOLDING, ROUND, TILL, PLINTH, CHAIR, POOL, BOTTLES, EASEL, PIANO, CRATES }
# depth out of the wall, height, length along it; and whether it stands against a wall
const THINGS := {SOFA: [Vector3(0.9, 0.82, 2.0), true], BED: [Vector3(2.05, 0.62, 1.5), true], WARDROBE: [Vector3(0.6, 2.1, 1.1), true], BOOKS: [Vector3(0.36, 2.1, 1.1), true], KITCHEN: [Vector3(0.65, 0.94, 2.4), true],
	TABLE: [Vector3(1.7, 0.76, 1.5), false], TV: [Vector3(0.45, 1.25, 1.4), true], WASHERS: [Vector3(0.7, 0.95, 2.1), true], FOLDING: [Vector3(0.85, 0.9, 1.7), false], ROUND: [Vector3(1.3, 0.76, 0.8), false], TILL: [Vector3(0.7, 1.08, 2.1), false],
	PLINTH: [Vector3(0.7, 1.6, 0.7), false], CHAIR: [Vector3(0.8, 1.2, 0.8), false], POOL: [Vector3(1.4, 0.85, 2.4), false], BOTTLES: [Vector3(0.4, 2.1, 1.1), true], EASEL: [Vector3(0.7, 1.6, 0.7), false], PIANO: [Vector3(0.65, 1.3, 1.5), true], CRATES: [Vector3(0.9, 0.85, 1.6), false],
	0: [Vector3(0.5, 2.0, 1.7), true], 1: [Vector3(0.8, 0.8, 1.7), true], 2: [Vector3(1.0, 1.0, 1.0), false], 3: [Vector3(0.6, 1.3, 1.1), true]}
const ROOMS := {"cafe": [TILL, BOTTLES, ROUND, ROUND, ROUND, ROUND, SOFA, ROUND, ROUND], "books": [BOOKS, BOOKS, FOLDING, BOOKS, SOFA, BOOKS, TILL, BOOKS, BOOKS, ROUND], "laundry": [WASHERS, WASHERS, FOLDING, WASHERS, WASHERS, SOFA, FOLDING, WASHERS],
	"gallery": [PLINTH, PLINTH, SOFA, PLINTH, PLINTH, PLINTH, TILL, PLINTH], "barber": [CHAIR, CHAIR, SOFA, WARDROBE, CHAIR, TILL, BOTTLES, CHAIR], "bar": [TILL, BOTTLES, POOL, ROUND, BOTTLES, ROUND, SOFA, ROUND, PIANO],
	"grocer": [TILL, CRATES, CRATES, BOTTLES, CRATES, BOOKS, CRATES, BOTTLES, CRATES], "workshop": [1, 0, 2, 3, 1, 2, FOLDING, 0, 2],
	"living": [SOFA, TV, BOOKS, TABLE, SOFA, BOOKS], "studio": [EASEL, EASEL, SOFA, 1, EASEL, BOOKS, PLINTH], "kitchen": [KITCHEN, TABLE, WARDROBE, BOTTLES], "bedroom": [BED, WARDROBE, BOOKS, BED, SOFA], "music": [PIANO, SOFA, PLINTH, BOOKS, ROUND, BOOKS]}
const KEEPERS := {"cafe": "waiter", "books": "clerk", "gallery": "porter", "barber": "clerk", "bar": "waiter", "grocer": "clerk"}

static func _rooms(a: Arena, h: Dictionary, f: int, ways: Array[Vector2], doors: Array) -> void:
	var r := a.rng
	var base: Transform3D = h.t
	var w: float = h.w
	var d: float = h.d
	var y := f * H
	var x0 := -w / 2 + T + LANE + 0.75 # clear of the stairs
	var x1 := w / 2 - T - 0.03
	var z1 := d / 2 - T - 0.03
	var parts: Array = [[-z1, z1, h.life[f]]]
	var keep: Array = doors.duplicate()
	if f > 0 or r.randf() < 0.5: # a wall across the floor, between two windows, with a doorway by the stairs
		var z := 0.0 if int((d - 1.2) / 2.5) % 2 == 0 else 1.25
		if f > 0 or absf(doors[0].y - z) > 1.5:
			var gap := x0 + 0.05
			var long := w / 2 - T - gap - 1.15
			var walls := [[Vector3(gap + 1.15 + long / 2, y + (H - 0.22) / 2, z), Vector3(long, H - 0.22, 0.12)], [Vector3(gap + 0.55, y + (2.2 + H - 0.22) / 2, z), Vector3(1.2, H - 0.22 - 2.2, 0.12)]]
			for q in walls:
				a.solids.append(base * Transform3D(Basis.from_scale(q[1]), q[0]))
				h.walls.append([base * Transform3D(Basis.IDENTITY, q[0]), q[1]])
			h.walls.append([base * Transform3D(Basis.IDENTITY, Vector3(gap + 0.55, y, z)), Vector3.ZERO]) # the doorway itself
			keep.append(Vector2(gap + 0.55, z))
			var back: String = h.life[f] if f == 0 else ["bedroom", "kitchen", "bedroom", "living"][(f + a.houses.size()) % 4]
			if back == h.life[f] and f > 0: back = "living" if back != "living" else "bedroom"
			parts = [[z + 0.10, z1, h.life[f]], [-z1, z - 0.10, back]]
	var put: Array[Rect2] = []
	var sides: Array[int] = [] # which wall each stands against: neighbours along one wall may touch
	var free := func(p: Vector2, room: float) -> bool: return put.all(func(q: Rect2): return not q.grow(room).has_point(p))
	for part in parts:
		var list: Array = (ROOMS[part[2]] as Array)
		var many := clampi(int((x1 - x0) * (part[1] - part[0]) / 3.0), mini(list.size(), 6), list.size() * 2) # as much as the room holds
		for i in many:
			var kind: int = list[i % list.size()]
			if i >= list.size() and kind in [TILL, POOL, PIANO, BED, TV, KITCHEN]: continue # one of those is enough
			var size: Vector3 = THINGS[kind][0]
			for t in 30:
				var side := r.randi() % 3 if THINGS[kind][1] else 3 + r.randi() % 2 # east, the far end, the near end; or standing free
				if side == 1 and part[0] > -z1 + 0.1 and parts.size() > 1: side = 2 # the inner wall counts as an end too
				var turn: float = [PI, -PI / 2, PI / 2, 0.0, PI / 2][side]
				var along := side in [1, 2, 4]
				var half := Vector2(size.z if along else size.x, size.x if along else size.z) / 2
				if x1 - x0 < half.x * 2 or part[1] - part[0] < half.y * 2: continue
				var p := Vector2(r.randf_range(x0 + half.x, x1 - half.x), r.randf_range(part[0] + half.y, part[1] - half.y))
				if side == 0: p.x = x1 - half.x
				elif side == 1: p.y = part[0] + half.y
				elif side == 2: p.y = part[1] - half.y
				var box := Rect2(p - half, half * 2)
				var ok := put.all(func(q: Rect2): return not q.grow(0.74 if side >= 3 or sides[put.find(q)] != side else 0.10).intersects(box))
				for q: Vector2 in keep: ok = ok and not box.grow(1.45).has_point(q)
				for q in ways: ok = ok and not box.grow(0.40).has_point(q)
				if side >= 3: ok = ok and p.x - half.x > x0 + 0.5 and x1 - p.x - half.x > 0.75
				var behind := p + Vector2(-cos(turn), sin(turn)) * 0.72 # where a shopkeeper would stand
				if kind == TILL: ok = ok and keep.all(func(q: Vector2): return q.distance_to(behind) > 1.8) and put.all(func(q: Rect2): return not q.grow(0.35).has_point(behind))
				if not ok: continue
				put.append(box)
				sides.append(side)
				var at := base * Transform3D(Basis(Vector3.UP, turn), Vector3(p.x, y + 0.04, p.y))
				a.furniture.append([at, size, kind, r.randi()])
				a.solids.append(at * Transform3D(Basis.from_scale(size), Vector3(0, size.y / 2, 0)))
				if kind == TILL and KEEPERS.has(part[2]): # somebody behind it
					var who := at * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-0.72, 0, 0.1))
					a.folk.append([who, "Idle", KEEPERS[part[2]], r.randi()])
					a.rounds_.append([who.origin, 0.26, 1.45])
					put[-1] = box.merge(Rect2(behind - Vector2(0.3, 0.3), Vector2(0.6, 0.6)))
				break
	if f == 0 and r.randf() < 0.6: # a customer
		for t in 10:
			var p := Vector2(r.randf_range(x0 + 0.8, x1 - 0.8), r.randf_range(-z1 + 0.8, z1 - 0.8))
			if not free.call(p, 0.5) or not keep.all(func(q: Vector2): return q.distance_to(p) > 1.9) or parts.size() > 1 and absf(p.y - parts[0][0]) < 0.6: continue
			var o := base * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(p.x, 0.07, p.y))
			a.folk.append([o, "Idle_Talking" if r.randf() < 0.5 else "Idle", "shopper", r.randi()])
			a.rounds_.append([o.origin, 0.26, 1.45])
			put.append(Rect2(p - Vector2(0.3, 0.3), Vector2(0.6, 0.6)))
			break
	for t in 30:
		var p := Vector2(r.randf_range(x0 + 0.4, x1 - 0.7), r.randf_range(-d / 2 + 1.0, d / 2 - 1.0))
		if not free.call(p, 0.55) or parts.size() > 1 and absf(p.y - parts[0][0]) < 0.7: continue
		a.indoor(base * Vector3(p.x, y + 0.08, p.y), a.houses.size() - 1)
		return

# One flight up from height y, and the slab above it with the stairwell cut out.
static func _flight(a: Arena, base: Transform3D, w: float, d: float, y: float) -> void:
	var x0 := -w / 2 + T
	var x1 := x0 + LANE
	var len := Vector2(RUN * 2, H).length()
	var up := atan(H / (RUN * 2))
	var tilt := Basis(Vector3.RIGHT, -up)
	var mid := Vector3(x0 + LANE / 2 - 0.05, y + H / 2, 0) - tilt * Vector3(0, 0.1, 0)
	a.solids.append(base * Transform3D(tilt * Basis.from_scale(Vector3(LANE - 0.15, 0.2, len)), mid))
	a.stairs.append(base * Transform3D(Basis.IDENTITY, Vector3(mid.x, y, 0)))
	var top := y + H - 0.11
	var z0 := -1.5
	var z1 := RUN - 0.02
	a._box(base, Vector3((x1 + w / 2 - T) / 2, top, 0), Vector3(w / 2 - T - x1, 0.22, d - T * 2), 20)
	a._box(base, Vector3((x0 + x1) / 2, top, (-d / 2 + T + z0) / 2), Vector3(LANE, 0.22, z0 + d / 2 - T), 20)
	a._box(base, Vector3((x0 + x1) / 2, top, (z1 + d / 2 - T) / 2), Vector3(LANE, 0.22, d / 2 - T - z1), 20)
	a._box(base, Vector3(x1, y + H + 0.5, (z0 + z1) / 2), Vector3(0.07, 1.0, z1 - z0), 21)

static func _furnish(a: Arena, base: Transform3D, w: float, d: float, y: float, ways: Array[Vector2], doors: Array) -> void:
	var r := a.rng
	var x0 := -w / 2 + T + LANE + 0.9
	var x1 := w / 2 - T - 0.1
	var spots: Array[Vector2] = []
	for i in r.randi_range(2, 4):
		var kind := r.randi() % 4
		var size: Vector3 = [Vector3(0.5, 2.0, 1.7), Vector3(1.7, 0.8, 0.8), Vector3(1.0, 1.0, 1.0), Vector3(0.6, 1.3, 1.1)][kind]
		if r.randf() < 0.5: size = Vector3(size.z, size.y, size.x)
		var p := Vector2(r.randf_range(x0 + size.x / 2, x1 - size.x / 2), r.randf_range(-d / 2 + T + size.z / 2, d / 2 - T - size.z / 2))
		if kind == 0 or kind == 3: # stands against a wall
			if size.z > size.x: p.x = x1 - size.x / 2
			else: p.y = (d / 2 - T - 0.03 - size.z / 2) * (1 if r.randf() < 0.5 else -1)
		var ok := true
		for q in doors: ok = ok and p.distance_to(q) > 2.3
		for q in spots: ok = ok and p.distance_to(q) > 2.4
		for q in ways: ok = ok and (absf(p.x - q.x) > size.x / 2 + 0.38 or absf(p.y - q.y) > size.z / 2 + 0.38)
		if not ok: continue
		spots.append(p)
		var turn := size.x > size.z # long side along X
		var at := base * Transform3D(Basis(Vector3.UP, PI / 2) if turn else Basis.IDENTITY, Vector3(p.x, y + 0.04, p.y))
		var true_size := Vector3(size.z, size.y, size.x) if turn else size
		a.furniture.append([at, true_size, kind, r.randi()])
		a.solids.append(at * Transform3D(Basis.from_scale(true_size), Vector3(0, size.y / 2, 0)))
	for t in 12:
		var p := Vector2(r.randf_range(x0 + 0.4, x1 - 0.7), r.randf_range(-d / 2 + 1.0, d / 2 - 1.0))
		var ok := true
		for q in spots: ok = ok and p.distance_to(q) > 1.6
		if ok:
			a.indoor(base * Vector3(p.x, y + 0.08, p.y), a.houses.size() - 1)
			return

# A big shed, open at both ends, with a catwalk along one side.
static func hangar(a: Arena, base: Transform3D) -> void:
	var w := 17.0
	var d := 27.0
	var h := 8.0
	a.sheds.append([base, w, d, h])
	a._box(base, Vector3(0, -0.72, 0), Vector3(w + 1, 1.54, d + 1), 20)
	for s in [-1.0, 1.0]:
		a._box(base, Vector3(s * w / 2, 1.2, 0), Vector3(0.3, 2.4, d), 10)
		for k in 5: a._box(base, Vector3(s * w / 2, 3.2, -d / 2 + 0.9 + k * (d - 1.8) / 4), Vector3(0.3, 1.8, 1.8), 10)
		a._box(base, Vector3(s * w / 2, 6.0, 0), Vector3(0.3, 4.0, d), 12)
		for q in [-1.0, 1.0]: a._box(base, Vector3(q * 6.25, 2.6, s * d / 2), Vector3(4.5, 5.2, 0.3), 12)
		a._box(base, Vector3(0, 6.6, s * d / 2), Vector3(w, 2.8, 0.3), 12)
	a._box(base, Vector3(0, h + 0.1, 0), Vector3(w + 0.8, 0.25, d + 0.8), 21)
	a._box(base, Vector3(-w / 2 + 1.4, 3.3, 2.2), Vector3(2.4, 0.2, d - 5.0), 21) # catwalk
	a._box(base, Vector3(-w / 2 + 2.6, 3.9, 3.6), Vector3(0.07, 1.0, d - 7.8), 21)
	var up := atan(3.4 / 5.4)
	a.solids.append(base * Transform3D(Basis(Vector3.RIGHT, up) * Basis.from_scale(Vector3(1.6, 0.2, Vector2(3.4, 5.4).length())), Vector3(-w / 2 + 3.6, 1.62, 5.4)))
	a.ramps.append(base * Transform3D(Basis(Vector3.RIGHT, up) * Basis.from_scale(Vector3(1.6, 0.2, Vector2(3.4, 5.4).length())), Vector3(-w / 2 + 3.6, 1.62, 5.4)))
	for q in [Vector3(4.5, 0, -7), Vector3(4.8, 0, 6.5), Vector3(0.2, 0, -1.5)]:
		a._box(base * Transform3D(Basis(Vector3.UP, a.rng.randf_range(-0.2, 0.2)), q), Vector3(0, 1.27, 0), Vector3(2.45, 2.5, 6.2), 2)
	for q in [Vector3(1.5, 0.06, 7.5), Vector3(2.0, 0.06, -9.5), Vector3(-w / 2 + 1.3, 3.45, 9.0), Vector3(-w / 2 + 1.3, 3.45, -6.0)]: a.indoor(base * q, -1)

# An iron fire escape on the street front: landings outside the windows, then a ladder to the roof. All of it can be climbed.
static func _escape(a: Arena, h: Dictionary, door: float) -> void:
	if h.floors < 2: return
	var n := int((h.w - T * 2 - 1.2) / 2.5)
	var x := 0.0
	for i in n: # the window furthest from the door
		var q := (i - (n - 1) / 2.0) * 2.5
		if absf(q - door) > absf(x - door) and absf(q) < h.w / 2 - 1.7: x = q
	if absf(x - door) < 2.9: return
	h["escape"] = x
	var base: Transform3D = h.t
	for f in range(1, h.floors): a.solids.append(base * Transform3D(Basis.from_scale(Vector3(3.6, 0.12, 1.2)), Vector3(x, f * H - 0.02, h.d / 2 + 0.6)))
	a.ladders.append([base * Transform3D(Basis.IDENTITY, Vector3(x + 1.25, (h.floors - 1) * H + 0.05, h.d / 2 + 0.10)), H + 0.85])
