class_name Places
extends RefCounted
# More buildings of Meridian that can be entered, each kind with its own plan: big store, diner, office, atrium.
# Solid parts here, looks in client/places_look.gd. Local frame: X = width, front door towards +Z, street level at y = 0.
const T := 0.24
const H := 3.3
const STORE_H := 5.6
const DINER_H := 3.7
const MEZZ := 2.95
const HALL_H := 7.4
const DECK_H := 3.0

static func height_of(plan: String) -> float: return Venues.TALL[plan] if Venues.TALL.has(plan) else {"store": STORE_H, "diner": DINER_H, "office": H * 3, "atrium": H * 3, "theatre": HALL_H, "garage": DECK_H * 3}[plan]

static func build(a: Arena, plan: String, base: Transform3D, w: float, d: float, skin: int, roof: bool, brand: int) -> void:
	var h := {"t": base, "w": w, "d": d, "floors": Venues.STOREYS[plan] if Venues.STOREYS.has(plan) else 3 if plan in ["office", "atrium", "garage"] else (2 if plan in ["store", "theatre"] else 1), "skin": skin, "doors": [], "decks": [], "canopies": [], "plan": plan, "brand": brand, "tall": height_of(plan), "flights": [], "roof": roof, "bits": []}
	a.houses.append(h)
	a._box(base, Vector3(0, -0.72, 0), Vector3(w + 0.3, 1.54, d + 0.3), 20)
	match plan:
		"store": _store(a, h)
		"diner": _diner(a, h)
		"office": _office(a, h)
		"atrium": _atrium(a, h)
		"theatre": _theatre(a, h)
		"garage": _garage(a, h)
		_: Venues.build(a, h)
	Stock.fill(a, h)
	var top: float = h.tall
	a._box(base, Vector3(0, top - 0.11, 0), Vector3(w - T * 2, 0.22, d - T * 2), 20)
	if roof: # nothing above: the roof is there to be climbed
		for s in [-1, 1]:
			a._box(base, Vector3(0, top + 0.45, s * (d / 2 - T / 2)), Vector3(w, 0.9, T), skin)
			a._box(base, Vector3(s * (w / 2 - T / 2), top + 0.45, 0), Vector3(T, 0.9, d - T * 2), skin)
		a.indoor(base * Vector3(w * 0.2, top + 0.05, d * 0.12), a.houses.size() - 1)
		a.ladders.append([base * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-w / 2 - 0.10, 0, -d / 2 + 0.72)), top + 0.9])

# A wall with holes: [from, to, bottom, top, kind], kind "door", "open" or "glass". f: middle of the wall's foot, Z outwards.
static func _wall(a: Arena, h: Dictionary, f: Transform3D, long: float, tall: float, holes: Array, skin: int, thick := T) -> void:
	holes.sort_custom(func(p, q): return p[0] < q[0])
	var at := -long / 2
	var piece := func(mid: Vector3, size: Vector3) -> void:
		a._box(f, mid, size, skin)
		h.bits.append(["lining", f * Transform3D(Basis.IDENTITY, mid), size, 0])
	for q in holes:
		if q[0] - at > 0.02: piece.call(Vector3((at + q[0]) / 2, tall / 2, 0), Vector3(q[0] - at, tall, thick))
		var mid: float = (q[0] + q[1]) / 2
		var wide: float = q[1] - q[0]
		if q[2] > 0.02: piece.call(Vector3(mid, q[2] / 2, 0), Vector3(wide, q[2], thick))
		if tall - q[3] > 0.02: piece.call(Vector3(mid, (q[3] + tall) / 2, 0), Vector3(wide, tall - q[3], thick))
		var o := f * Transform3D(Basis.IDENTITY, Vector3(mid, 0, 0))
		match q[4]:
			"door":
				h.doors.append(o)
				a.doorways.append([o, wide, q[3], ("slide" if h.plan == "store" else "glass") if wide > 1.7 else "steel"])
			"gate": h.doors.append(o)
			"room": # inside a building: one leaf
				a.doorways.append([o, wide, q[3], "room"])
				h.get_or_add("inner", []).append(o)
			"glass": a.solids.append(o * Transform3D(Basis.from_scale(Vector3(wide, q[3] - q[2], 0.06)), Vector3(0, (q[2] + q[3]) / 2, 0)))
		h.bits.append(["hole", o, wide, q[2], q[3], q[4], thick])
		at = q[1]
	if long / 2 - at > 0.02: piece.call(Vector3((at + long / 2) / 2, tall / 2, 0), Vector3(long / 2 - at, tall, thick))

static func _sides(h: Dictionary) -> Array: # frames for the front, back, right and left walls, and their lengths
	var t: Transform3D = h.t
	return [[t * Transform3D(Basis.IDENTITY, Vector3(0, 0, h.d / 2 - T / 2)), h.w], [t * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -h.d / 2 + T / 2)), h.w],
		[t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(h.w / 2 - T / 2, 0, 0)), h.d - T * 2], [t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(-h.w / 2 + T / 2, 0, 0)), h.d - T * 2]]

# Something solid that stands on a floor
static func _put(a: Arena, h: Dictionary, kind: String, at: Vector3, size: Vector3, turn := 0.0) -> void:
	var t: Transform3D = h.t * Transform3D(Basis(Vector3.UP, turn), at)
	h.bits.append([kind, t, size, a.rng.randi()])
	a.solids.append(t * Transform3D(Basis.from_scale(size), Vector3(0, size.y / 2, 0)))

static func _folk(a: Arena, h: Dictionary, at: Vector3, turn: float, act: String, trade: String) -> void: # townsfolk
	a.folk.append([h.t * Transform3D(Basis(Vector3.UP, turn), at), act, trade, a.rng.randi()])
	a.rounds_.append([h.t * at, 0.26, 1.45 if not act.begins_with("Sit") else 1.15])

static func _loot(a: Arena, h: Dictionary, at: Vector3) -> void: a.indoor(h.t * (at + Vector3(0, 0.06, 0)), a.houses.size() - 1)

# A straight flight between two points of the building, foot and head in the middle of its width
static func _flight(a: Arena, h: Dictionary, foot: Vector3, head: Vector3, wide: float) -> void:
	var run := head - foot
	var flat := Vector3(run.x, 0, run.z)
	var turn := Basis(Vector3.UP, atan2(-flat.x, -flat.z))
	var tilt := turn * Basis(Vector3.RIGHT, atan2(run.y, flat.length()))
	var t: Transform3D = h.t * Transform3D(tilt, (foot + head) / 2 - tilt.y * 0.1)
	a.solids.append(t * Transform3D(Basis.from_scale(Vector3(wide, 0.2, run.length())), Vector3.ZERO))
	h.flights.append([h.t * foot, h.t * head])
	h.bits.append(["stairs", h.t * Transform3D(turn, foot), Vector3(wide, run.y, flat.length()), 0])

static func _slab(a: Arena, h: Dictionary, y: float, x0: float, x1: float, z0: float, z1: float) -> void:
	if x1 - x0 < 0.05 or z1 - z0 < 0.05: return
	a._box(h.t, Vector3((x0 + x1) / 2, y - 0.11, (z0 + z1) / 2), Vector3(x1 - x0, 0.22, z1 - z0), 20)
	h.bits.append(["deck", h.t * Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2, y, (z0 + z1) / 2)), Vector3(x1 - x0, 0.22, z1 - z0), 0])

static func _rail(a: Arena, h: Dictionary, y: float, from: Vector2, to: Vector2) -> void:
	var mid := (from + to) / 2
	var size := Vector3(maxf(absf(to.x - from.x), 0.07), 1.0, maxf(absf(to.y - from.y), 0.07))
	a.solids.append(h.t * Transform3D(Basis.from_scale(size), Vector3(mid.x, y + 0.5, mid.y)))
	h.bits.append(["rail", h.t * Transform3D(Basis.IDENTITY, Vector3(mid.x, y, mid.y)), size, 0])

# ---------- plans ----------
static func _store(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var w: float = h.w
	var d: float = h.d
	var s := _sides(h)
	var x1 := w / 2 - T
	var z1 := d / 2 - T
	var show := minf((w - 3.0) / 2 - 0.5, 4.2) # display windows either side of a wide doorway
	var way_in := r.randi() % 3 # one window may be missing its glass
	_wall(a, h, s[0][0], s[0][1], STORE_H, [[-1.2, 1.2, 0.0, 2.75, "door"], [-1.6 - show, -1.6, 0.5, 3.0, "open" if way_in == 1 else "glass"], [1.6, 1.6 + show, 0.5, 3.0, "open" if way_in == 2 else "glass"]], h.skin)
	_wall(a, h, s[1][0], s[1][1], STORE_H, [[w / 2 - 3.4, w / 2 - 2.0, 0.0, 2.45, "door"]], h.skin) # stockroom door, on the building's left
	_wall(a, h, s[2][0], s[2][1], STORE_H, [[-0.6, 0.8, MEZZ + 0.95, MEZZ + 2.2, "open"], [d / 2 - 3.6, d / 2 - 2.2, MEZZ + 0.95, MEZZ + 2.2, "glass"]], h.skin)
	_wall(a, h, s[3][0], s[3][1], STORE_H, [], h.skin)
	# stockroom at the back, a floor of its own above it
	var back := -d / 2 + 4.1
	_wall(a, h, h.t * Transform3D(Basis.IDENTITY, Vector3(0, 0, back)), w - T * 2, MEZZ - 0.22, [[x1 - 2.2, x1 - 0.7, 0.0, 2.35, "way"]], 33, 0.14)
	_slab(a, h, MEZZ, -x1, x1, -z1, back + 0.07)
	_rail(a, h, MEZZ, Vector2(-x1 + 1.5, back), Vector2(x1, back))
	_flight(a, h, Vector3(-x1 + 0.72, 0.03, back + 4.35), Vector3(-x1 + 0.72, MEZZ, back + 0.05), 1.3)
	# aisles, counter, clerk
	var room := z1 - back
	var n := 2 if w > 10.5 else 1
	for i in n:
		var x: float = -x1 + 3.1 + i * 2.25
		if x > x1 - 3.3: continue
		_put(a, h, "gondola", Vector3(x, 0.04, back + 1.6 + (room - 4.6) * 0.5 + 0.35), Vector3(0.8, 1.5, clampf(room - 4.4, 1.6, 4.2)))
	var shelf := x1 - 3.0 - (-x1 + 1.9)
	if shelf > 1.4: _put(a, h, "wallshelf", Vector3(-x1 + 1.9 + shelf / 2, 0.04, back + 0.30), Vector3(shelf, 2.0, 0.42))
	if room > 6.6: _put(a, h, "wallshelf", Vector3(x1 - 0.24, 0.04, back + 5.6), Vector3(2.0, 2.0, 0.42), -PI / 2)
	_put(a, h, "wallshelf", Vector3(-x1 + 0.24, 0.04, z1 - 2.3), Vector3(1.6, 2.0, 0.42), PI / 2) if room > 7.2 else null
	_put(a, h, "counter", Vector3(x1 - 1.55, 0.04, back + 2.9), Vector3(0.7, 1.05, 2.6))
	_folk(a, h, Vector3(x1 - 0.65, 0.04, back + 2.9), PI / 2, "Wipe", "clerk")
	if r.randf() < 0.6: _folk(a, h, Vector3(-0.3 if n == 1 else x1 - 3.9, 0.04, z1 - 1.5), r.randf() * TAU, "Idle_Talking", "shopper")
	_put(a, h, "display", Vector3(-1.6 - show / 2, 0.04, z1 - 0.75), Vector3(minf(show, 2.6), 0.5, 0.9))
	_put(a, h, "display", Vector3(1.6 + show / 2, 0.04, z1 - 0.75), Vector3(minf(show, 2.6), 0.5, 0.9))
	for x in [-x1 + 4.7, -x1 + 6.9]: if x < x1 - 2.6: _put(a, h, "racking", Vector3(x, 0.04, -z1 + 0.45), Vector3(2.0, 2.0, 0.6))
	_put(a, h, "boxes", Vector3(x1 - 0.8, 0.04, -z1 + 0.75), Vector3(1.1, 1.1, 1.0))
	_put(a, h, "desk", Vector3(-x1 + 3.2, MEZZ, -z1 + 0.55), Vector3(1.6, 0.76, 0.75))
	_put(a, h, "boxes", Vector3(x1 - 0.8, MEZZ, back - 0.8), Vector3(1.0, 0.9, 1.0))
	_loot(a, h, Vector3(0.2, 0.04, -z1 + 1.9))
	_loot(a, h, Vector3(x1 - 2.2, MEZZ, -z1 + 1.6))
	_loot(a, h, Vector3(0.4, 0.04, z1 - 1.9))

static func _diner(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var w: float = h.w
	var d: float = h.d
	var s := _sides(h)
	var x1 := w / 2 - T
	var z1 := d / 2 - T
	var front := [[-0.95, 0.95, 0.0, 2.6, "door"]]
	var n := int((w / 2 - 1.5) / 2.2)
	for k in n: # a row of big windows, some slid open
		for q in [-1, 1]:
			var x: float = q * (1.35 + (k + 0.5) * (w / 2 - 1.75) / n)
			front.append([x - 0.92, x + 0.92, 1.0, 2.6, "open" if r.randf() < 0.45 else "glass"])
	_wall(a, h, s[0][0], s[0][1], DINER_H, front, h.skin)
	_wall(a, h, s[1][0], s[1][1], DINER_H, [[-w / 2 + 1.6, -w / 2 + 2.9, 0.0, 2.4, "door"]], h.skin)
	_wall(a, h, s[2][0], s[2][1], DINER_H, [[-z1 + 1.0, -z1 + 2.9, 1.0, 2.6, "glass"], [-z1 + 3.5, -z1 + 5.4, 1.0, 2.6, "open"]], h.skin)
	_wall(a, h, s[3][0], s[3][1], DINER_H, [[z1 - 2.9, z1 - 1.0, 1.0, 2.6, "open"], [z1 - 5.4, z1 - 3.5, 1.0, 2.6, "glass"]], h.skin)
	# kitchen behind a wall with a hatch
	var back := -d / 2 + 3.7
	_wall(a, h, h.t * Transform3D(Basis.IDENTITY, Vector3(0, 0, back)), w - T * 2, DINER_H - 0.22, [[-1.6, 1.6, 1.1, 2.2, "way"], [x1 - 1.9, x1 - 0.5, 0.0, 2.35, "way"]], 33, 0.14)
	_put(a, h, "stove", Vector3(-0.6, 0.04, -z1 + 0.42), Vector3(3.2, 0.95, 0.75))
	_put(a, h, "fridge", Vector3(-x1 + 0.5, 0.04, back - 0.9), Vector3(0.8, 2.0, 0.9))
	_folk(a, h, Vector3(0.0, 0.04, back - 0.75), PI, "Interact", "cook")
	_put(a, h, "bar", Vector3(-0.7, 0.04, back + 1.75), Vector3(minf(w - 5.0, 5.6), 1.08, 0.65))
	_folk(a, h, Vector3(-1.4, 0.04, back + 0.85), PI, "Wipe", "waiter")
	for k in 4: h.bits.append(["stool", h.t * Transform3D(Basis.IDENTITY, Vector3(-2.6 + k * 1.15, 0.04, back + 2.45)), Vector3.ONE, 0])
	# booths down both sides
	for q in [-1, 1]:
		for k in int((z1 - back - 3.0) / 2.05):
			var z := z1 - 1.05 - k * 2.05
			if z < back + 3.4: continue
			_put(a, h, "booth", Vector3(q * (x1 - 0.95), 0.04, z), Vector3(1.7, 1.15, 0.5), 0.0)
			_put(a, h, "table", Vector3(q * (x1 - 0.95), 0.04, z - 0.98), Vector3(1.3, 0.76, 0.6))
	if r.randf() < 0.7: _folk(a, h, Vector3(1.9, 0.04, z1 - 1.2), r.randf_range(2.0, 4.0), "Idle_Talking", "shopper")
	_loot(a, h, Vector3(0.3, 0.04, z1 - 2.6))
	_loot(a, h, Vector3(1.6, 0.04, back - 1.6))

static func _ribbon(a: Arena, h: Dictionary, f: Transform3D, long: float, tall: float, doors: Array, skin: int, open_share: float) -> void: # a floor of wide windows
	var holes := doors.duplicate()
	var n := maxi(1, int((long - 0.6) / 2.6))
	for k in n:
		var x := (k - (n - 1) / 2.0) * (long - 0.4) / n
		if doors.all(func(q): return absf((q[0] + q[1]) / 2 - x) > 1.05 + (q[1] - q[0]) / 2): holes.append([x - 1.0, x + 1.0, 0.95, 2.55, "open" if a.rng.randf() < open_share else "glass"])
	_wall(a, h, f, long, tall, holes, skin)

static func _office(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var w: float = h.w
	var d: float = h.d
	var x1 := w / 2 - T
	var z1 := d / 2 - T
	# stairwell in the back right corner: up, turn on a landing, up again
	var lane := 1.22
	var sx := x1 - lane * 2 - 0.12
	var sz := -z1 + 4.3
	for f in 3:
		var y := f * H
		var s := _sides(h)
		for q in s: q[0] = (q[0] as Transform3D).translated(Vector3(0, y, 0))
		_ribbon(a, h, s[0][0], s[0][1], H, [[-1.2, 1.2, 0.0, 2.7, "door"]] if f == 0 else [], h.skin, 0.0 if f == 0 else 0.25)
		_ribbon(a, h, s[1][0], s[1][1], H, [[w / 2 - 2.8, w / 2 - 1.4, 0.0, 2.45, "door"]] if f == 0 else [], h.skin, 0.2)
		_ribbon(a, h, s[2][0], s[2][1], H, [], h.skin, 0.0)
		_ribbon(a, h, s[3][0], s[3][1], H, [], h.skin, 0.25)
		if f < 2:
			var half := y + H / 2
			_flight(a, h, Vector3(sx + lane * 0.5, y + 0.03, sz - 0.1), Vector3(sx + lane * 0.5, half, sz - 2.75), lane - 0.06)
			_flight(a, h, Vector3(sx + lane * 1.5 + 0.12, half, sz - 2.75), Vector3(sx + lane * 1.5 + 0.12, y + H, sz - 0.1), lane - 0.06)
			_slab(a, h, half, sx, x1, -z1, sz - 2.72)
			_slab(a, h, y + H, -x1, x1, sz - 0.05, z1)
			_slab(a, h, y + H, -x1, sx - 0.02, -z1, sz - 0.05)
			_rail(a, h, y + H, Vector2(sx - 0.05, -z1), Vector2(sx - 0.05, sz - 0.1))
			_rail(a, h, y + H, Vector2(sx, sz - 0.02), Vector2(sx + lane - 0.05, sz - 0.02)) if f == 1 else null
		if f == 0:
			_put(a, h, "reception", Vector3(-0.6, 0.04, -0.4), Vector3(3.0, 1.08, 0.75))
			_folk(a, h, Vector3(-0.6, 0.04, -1.25), PI, "Idle", "clerk")
			_put(a, h, "sofa", Vector3(-x1 + 0.6, 0.04, z1 - 2.2), Vector3(0.85, 0.8, 2.2))
			_put(a, h, "planter", Vector3(x1 - 0.6, 0.04, z1 - 0.8), Vector3(0.7, 0.6, 0.7))
			_put(a, h, "planter", Vector3(-x1 + 0.6, 0.04, z1 - 4.2), Vector3(0.7, 0.6, 0.7))
			_loot(a, h, Vector3(1.8, 0.04, 1.6))
			continue
		# desks in pairs with low screens between them, and a glass meeting room or lockers
		for i in 2:
			var x := -x1 + 1.75 + i * 3.1
			for z in [z1 - 1.6, z1 - 4.4]:
				if z < sz + 1.2 and x > sx - 1.6 or r.randf() < 0.12: continue
				_put(a, h, "screen", Vector3(x, y, z), Vector3(2.0, 1.25, 0.08))
				for q in [-1, 1]: _put(a, h, "desk", Vector3(x, y, z + q * 0.46), Vector3(1.7, 0.76, 0.72), 0.0 if q > 0 else PI)
				if f == 1 and i == 0 and z > z1 - 2: _folk(a, h, Vector3(x + 0.1, y, z + 1.15), 0.0, "Type", "typist")
		_put(a, h, "cabinet", Vector3(-x1 + 1.3, y, -z1 + 0.32), Vector3(1.8, 1.9, 0.5))
		_loot(a, h, Vector3(-x1 + 1.6, y, -z1 + 1.9))
		_loot(a, h, Vector3(x1 - 1.6, y, z1 - 1.5))
		if f == 2: _put(a, h, "table", Vector3(-x1 + 3.8, y, -z1 + 2.2), Vector3(1.2, 0.76, 1.8))

static func _atrium(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var w: float = h.w
	var d: float = h.d
	var x1 := w / 2 - T
	var z1 := d / 2 - T
	var vx := w * 0.17 # half the open middle
	var vz := d * 0.19
	var run := 5.0
	for f in 3:
		var y := f * H
		var s := _sides(h)
		for q in s: q[0] = (q[0] as Transform3D).translated(Vector3(0, y, 0))
		_ribbon(a, h, s[0][0], s[0][1], H, [[-1.5, 1.5, 0.0, 2.75, "door"]] if f == 0 else [], h.skin, 0.3)
		_ribbon(a, h, s[1][0], s[1][1], H, [[-0.8, 0.8, 0.0, 2.5, "door"]] if f == 0 else [], h.skin, 0.2)
		_ribbon(a, h, s[2][0], s[2][1], H, [], h.skin, 0.2)
		_wall(a, h, s[3][0], s[3][1], H, [], h.skin)
		if f < 2: # first flight along the left wall, the next along the right one
			var side := -1.0 if f == 0 else 1.0
			var up := 1.0 if f == 0 else -1.0
			var lane := side * (x1 - 0.72)
			_flight(a, h, Vector3(lane, y + 0.03, -up * run / 2), Vector3(lane, y + H, up * run / 2), 1.34)
			var edge := x1 - 1.45
			_slab(a, h, y + H, -edge, -vx, -z1, z1)
			_slab(a, h, y + H, vx, edge, -z1, z1)
			_slab(a, h, y + H, -vx, vx, vz, z1)
			_slab(a, h, y + H, -vx, vx, -z1, -vz)
			for q in [-1.0, 1.0]:
				var m0: float = edge if q > 0 else -x1
				var m1: float = x1 if q > 0 else -edge
				if q != side: _slab(a, h, y + H, m0, m1, -z1, z1)
				else:
					_slab(a, h, y + H, m0, m1, run / 2, z1)
					_slab(a, h, y + H, m0, m1, -z1, -run / 2)
			_rail(a, h, y + H, Vector2(side * edge, -run / 2 + 0.1), Vector2(side * edge, run / 2 - 0.1))
			_rail(a, h, y + H, Vector2(side * edge, -up * (run / 2 - 0.05)), Vector2(side * x1, -up * (run / 2 - 0.05)))
			for q in [-1, 1]:
				_rail(a, h, y + H, Vector2(q * vx, -vz), Vector2(q * vx, vz))
				_rail(a, h, y + H, Vector2(-vx, q * vz), Vector2(vx, q * vz))
		if f == 0:
			_put(a, h, "fountain", Vector3(0, 0.04, 0), Vector3(2.0, 0.7, 2.0))
			_put(a, h, "reception", Vector3(x1 - 2.2, 0.04, -z1 + 2.2), Vector3(2.6, 1.08, 0.7))
			_folk(a, h, Vector3(x1 - 2.2, 0.04, -z1 + 1.35), PI, "Idle_Talking", "porter")
			_folk(a, h, Vector3(-x1 + 2.6, 0.04, z1 - 3.0), 0.5, "Sweep", "cleaner")
			_put(a, h, "sofa", Vector3(x1 - 0.6, 0.04, z1 - 2.4), Vector3(0.85, 0.8, 2.2))
			_folk(a, h, Vector3(1.9, 0.04, z1 - 2.6), 2.2, "Idle_Talking", "shopper")
			_folk(a, h, Vector3(2.7, 0.04, z1 - 3.3), 2.2 + PI + 0.5, "Idle_Talking", "office")
			_loot(a, h, Vector3(x1 - 1.6, 0.04, 0.6))
			continue
		if f == 2: _put(a, h, "sofa", Vector3(-x1 + 0.6, y, r.randf_range(-1.0, 1.5)), Vector3(0.85, 0.8, 2.0))
		_put(a, h, "art", Vector3(-vx - 0.4, y, -z1 + 0.5), Vector3(0.7, 1.1, 0.7))
		_put(a, h, "planter", Vector3(-vx - 0.1, y, z1 - 0.6), Vector3(0.7, 0.6, 0.7))
		_put(a, h, "cabinet", Vector3(0.0, y, -z1 + 0.32), Vector3(1.8, 1.9, 0.5))
		_loot(a, h, Vector3(vx + 1.0, y, z1 - 1.3))
		_loot(a, h, Vector3(vx + 1.0, y, -z1 + 1.9))

# A picture house: foyer, stalls either side of an aisle, a stage under the screen, and a balcony over the foyer
static func _theatre(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var w: float = h.w
	var d: float = h.d
	var s := _sides(h)
	var x1 := w / 2 - T
	var z1 := d / 2 - T
	var up := 3.25
	_wall(a, h, s[0][0], s[0][1], HALL_H, [[-1.3, 1.3, 0.0, 2.7, "door"], [-3.7, -2.1, up + 1.0, up + 2.6, "open"], [2.1, 3.7, up + 1.0, up + 2.6, "glass"]], h.skin)
	_wall(a, h, s[1][0], s[1][1], HALL_H, [[-x1 + 0.35, -x1 + 1.65, 0.0, 2.45, "door"]], h.skin) # stage door, on the building's right
	_wall(a, h, s[2][0], s[2][1], HALL_H, [], h.skin)
	_wall(a, h, s[3][0], s[3][1], HALL_H, [], h.skin)
	var zi := z1 - 3.7 # wall between foyer and stalls
	_wall(a, h, h.t * Transform3D(Basis.IDENTITY, Vector3(0, 0, zi)), w - T * 2, up - 0.22, [[-0.85, 0.85, 0.0, 2.3, "way"], [x1 - 2.0, x1 - 0.7, 0.0, 2.3, "way"]], 33, 0.14)
	_slab(a, h, up, -x1, x1, zi - 0.07, z1)
	_rail(a, h, up, Vector2(-x1 + 1.5, zi), Vector2(x1, zi))
	_flight(a, h, Vector3(-x1 + 0.72, 0.03, zi - 4.7), Vector3(-x1 + 0.72, up, zi - 0.05), 1.3)
	var stage := 2.4
	_put(a, h, "stage", Vector3(-0.9, 0.04, -z1 + stage / 2), Vector3(x1 * 2 - 1.8, 0.85, stage))
	h.bits.append(["cinema", h.t * Transform3D(Basis.IDENTITY, Vector3(-0.9, 1.7, -z1 + 0.06)), Vector3(minf(x1 * 2 - 3.0, 7.6), 0, 0), r.randi()])
	var z := -z1 + stage + 1.75
	while z < zi - 1.5:
		for q in [[-x1 + 1.75, -0.8], [0.8, x1 - 1.0]]:
			if q[1] - q[0] > 1.0: _put(a, h, "seats", Vector3((q[0] + q[1]) / 2, 0.04, z), Vector3(q[1] - q[0], 0.95, 0.55))
		z += 1.45
	_put(a, h, "counter", Vector3(-x1 + 1.3, 0.04, z1 - 1.8), Vector3(0.7, 1.05, 1.9))
	_folk(a, h, Vector3(-x1 + 0.55, 0.04, z1 - 1.8), -PI / 2, "Idle", "clerk")
	_put(a, h, "sofa", Vector3(x1 - 0.6, 0.04, z1 - 1.5), Vector3(0.85, 0.8, 1.7))
	for q in [-1, 1]: _put(a, h, "seats", Vector3(q * 1.7 + 0.5, up, zi + 1.0), Vector3(2.4, 0.95, 0.55))
	_loot(a, h, Vector3(-1.5, 0.89, -z1 + 1.2))
	_loot(a, h, Vector3(0.0, up, z1 - 1.3))
	_loot(a, h, Vector3(x1 - 1.6, 0.04, z1 - 2.9))

# Three parking decks behind open sides, joined by ramps wide enough to run up side by side
static func _garage(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var w: float = h.w
	var d: float = h.d
	var x1 := w / 2 - T
	var z1 := d / 2 - T
	var lane := 2.5
	var run := minf(d - T * 2 - 3.6, 8.4) # leaves a landing at each end
	for f in 3:
		var y := f * DECK_H
		var s := _sides(h)
		for q in s: q[0] = (q[0] as Transform3D).translated(Vector3(0, y, 0))
		for k in 4:
			var long: float = s[k][1]
			var holes: Array = []
			var n := maxi(2, int(long / 3.4))
			if f == 0 and k == 0: holes = [[-x1 + 0.5, x1 - lane - 0.5, 0.0, 2.6, "gate"]]
			elif f == 0 and k == 1: holes = [[x1 - 1.9, x1 - 0.6, 0.0, 2.4, "door"]]
			elif f > 0 or k == 2:
				for i in n: holes.append([-long / 2 + 0.25 + i * (long - 0.5) / n + 0.2, -long / 2 + 0.25 + (i + 1) * (long - 0.5) / n - 0.2, 1.05, 2.45, "gap"])
			_wall(a, h, s[k][0], long, DECK_H, holes, h.skin)
		if f == 2: break
		var side := 1.0 if f == 0 else -1.0
		var mid := side * (x1 - lane / 2)
		var edge := x1 - lane
		_flight(a, h, Vector3(mid, y + 0.03, run / 2), Vector3(mid, y + DECK_H, -run / 2), lane - 0.05)
		(h.bits[-1] as Array)[0] = "ramp"
		_slab(a, h, y + DECK_H, minf(-side * x1, side * edge), maxf(-side * x1, side * edge), -z1, z1)
		_slab(a, h, y + DECK_H, minf(side * x1, side * edge), maxf(side * x1, side * edge), run / 2, z1)
		_slab(a, h, y + DECK_H, minf(side * x1, side * edge), maxf(side * x1, side * edge), -z1, -run / 2)
		_rail(a, h, y + DECK_H, Vector2(side * edge, -run / 2 + 0.05), Vector2(side * edge, run / 2 - 0.05))
		_rail(a, h, y + DECK_H, Vector2(minf(side * edge, side * x1), run / 2), Vector2(maxf(side * edge, side * x1), run / 2))
	for f in 3:
		var y := f * DECK_H + 0.04
		_put(a, h, "column", Vector3(0.0, y, -z1 * 0.45), Vector3(0.42, DECK_H - 0.26, 0.42))
		_put(a, h, "column", Vector3(0.0, y, z1 * 0.45), Vector3(0.42, DECK_H - 0.26, 0.42))
		for x in 3: h.bits.append(["bay", h.t * Transform3D(Basis.IDENTITY, Vector3(-1.6 + x * 1.6, y + 0.02, -z1 + 2.3)), Vector3(0.10, 0.01, 4.2), 0])
	_put(a, h, "booth_", Vector3(x1 - lane - 1.0, 0.04, z1 - 1.4), Vector3(1.1, 2.2, 1.3))
	_put(a, h, "boxes", Vector3(1.2, DECK_H, -z1 + 0.9), Vector3(1.1, 1.0, 1.0))
	a.rides.append([h.t * Transform3D(Basis(Vector3.UP, PI), Vector3(-x1 + 2.3, 0.04, -0.6)), [Cars.SEDAN, Cars.COUPE][r.randi() % 2], r.randi()])
	_loot(a, h, Vector3(1.6, 0.04, 0.2))
	_loot(a, h, Vector3(1.4, DECK_H, 1.0))
	_loot(a, h, Vector3(-1.4, DECK_H * 2, -1.2))
	_loot(a, h, Vector3(1.4, DECK_H * 2, z1 - 1.2))
