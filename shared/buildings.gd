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
	var h := {"t": base, "w": w, "d": d, "floors": floors, "skin": skin, "doors": [], "decks": decks}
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
		_furnish(a, base, w, d, y, ways, [Vector2(w / 2, east), Vector2(south, d / 2), Vector2(north, -d / 2)] if ground else [])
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

static func _wall(a: Arena, h: Dictionary, f: Transform3D, long: float, doors: Array, skin: int, stair := 0.0) -> void:
	var r := a.rng
	var holes := [] # [from, to, kind] kind 0 door, 1 open window, 2 closed window
	for x in doors:
		holes.append([x - 0.8, x + 0.8, 0])
		h.doors.append(f * Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
	var n := int((long - 1.2) / 2.5)
	for i in n:
		var x := (i - (n - 1) / 2.0) * 2.5
		var ok := true
		for q in doors: ok = ok and absf(q - x) > 1.75
		if ok: holes.append([x - 0.68, x + 0.68, 1 if r.randf() < 0.6 and absf(x) > stair else 2]) # panes over the stairs do not open
	holes.sort_custom(func(p, q): return p[0] < q[0])
	a._box(f, Vector3(0, (LINTEL + H) / 2, 0), Vector3(long, H - LINTEL, T), skin)
	var at := -long / 2
	var low := -long / 2
	for q in holes:
		if q[0] - at > 0.05: a._box(f, Vector3((at + q[0]) / 2, (SILL + LINTEL) / 2, 0), Vector3(q[0] - at, LINTEL - SILL, T), skin)
		at = q[1]
		if q[2] == 0:
			a._box(f, Vector3((low + q[0]) / 2, SILL / 2, 0), Vector3(q[0] - low, SILL, T), skin)
			low = q[1]
		else:
			var w := f * Transform3D(Basis.IDENTITY, Vector3((q[0] + q[1]) / 2, (SILL + LINTEL) / 2, 0))
			a.windows.append([w, q[2] == 2])
			if q[2] == 2: a.solids.append(w * Transform3D(Basis.from_scale(Vector3(1.36, LINTEL - SILL, T * 0.8)), Vector3.ZERO))
	a._box(f, Vector3((at + long / 2) / 2, (SILL + LINTEL) / 2, 0), Vector3(long / 2 - at, LINTEL - SILL, T), skin)
	a._box(f, Vector3((low + long / 2) / 2, SILL / 2, 0), Vector3(long / 2 - low, SILL, T), skin)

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
