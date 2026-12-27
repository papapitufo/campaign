class_name Venues
extends RefCounted
# More kinds of building with a plan of their own: bank, firehouse, jazz club, hotel, museum, amusement arcade, and three restaurants.
# Same rules as shared/places.gd, whose tools they are built with. Looks in client/venues_look.gd.
const T := 0.24
const H := 3.3
const TALL := {"bank": H * 2, "firehouse": H * 2, "club": H * 2, "hotel": H * 3, "museum": 7.4, "arcade": 4.4, "trattoria": 4.4, "noodles": H * 2, "grand": H * 2 + 0.4}
const GRAND := ["store", "diner", "theatre", "bank", "club", "museum", "arcade", "trattoria", "noodles", "grand"] # one high room behind the front: no bands between storeys on it
const STOREYS := {"bank": 2, "firehouse": 2, "club": 2, "hotel": 3, "museum": 2, "arcade": 1, "trattoria": 1, "noodles": 2, "grand": 2}

static func build(a: Arena, h: Dictionary) -> void:
	match h.plan:
		"bank": _bank(a, h)
		"firehouse": _firehouse(a, h)
		"club": _club(a, h)
		"hotel": _hotel(a, h)
		"museum": _museum(a, h)
		"arcade": _arcade(a, h)
		"trattoria": _trattoria(a, h)
		"noodles": _noodles(a, h)
		"grand": _grand(a, h)

# An inner wall: at is the middle of its foot, its outside (local +Z) looks where turn points
static func _inner(a: Arena, h: Dictionary, at: Vector3, turn: float, long: float, tall: float, holes: Array) -> void:
	Places._wall(a, h, h.t * Transform3D(Basis(Vector3.UP, turn), at), long, tall, holes, 33, 0.14)

# For the eye only, nothing solid
static func _show(a: Arena, h: Dictionary, kind: String, at: Vector3, size: Vector3, turn := 0.0) -> void:
	h.bits.append([kind, h.t * Transform3D(Basis(Vector3.UP, turn), at), size, a.rng.randi()])

# Teller windows across a marble hall; behind them the strongroom and an office, the manager's gallery above
static func _bank(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.bank
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	var back := -z1 + 3.5
	var lift := 3.3
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.1, 1.1, 0.0, 2.8, "door"], [-3.5, -2.2, 1.0, 4.9, "glass"], [2.2, 3.5, 1.0, 4.9, "glass"]], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[x1 - 1.9, x1 - 0.6, 0.0, 2.45, "door"], [-3.0, -1.6, lift + 1.0, lift + 2.5, "open"]], h.skin) # staff door, on the building's left
	Places._wall(a, h, s[2][0], s[2][1], tall, [[-3.4, -2.2, 1.2, 4.9, "glass"]], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [], h.skin)
	_inner(a, h, Vector3(0, 0, back), 0.0, x1 * 2, lift - 0.22, [[-x1 + 1.9, -x1 + 3.1, 0.0, 2.3, "way"], [x1 - 2.9, x1 - 1.3, 0.0, 2.4, "vault"]])
	_inner(a, h, Vector3(0.15, 0, (back - z1) / 2), PI / 2, z1 + back, lift - 0.22, [])
	Places._slab(a, h, lift, -x1, x1, -z1, back + 0.07)
	Places._rail(a, h, lift, Vector2(-x1 + 1.5, back), Vector2(x1, back))
	Places._flight(a, h, Vector3(-x1 + 0.72, 0.03, back + 4.75), Vector3(-x1 + 0.72, lift, back + 0.05), 1.3)
	var desk := back + 2.5
	var from := -x1 + 2.5
	var to := x1 - 1.4
	Places._put(a, h, "teller", Vector3((from + to) / 2, 0.04, desk), Vector3(to - from, 2.15, 0.65))
	Places._folk(a, h, Vector3(from + 0.9, 0.04, desk - 0.85), PI, "Idle", "clerk")
	if x1 > 5.2: Places._folk(a, h, Vector3(to - 0.9, 0.04, desk - 0.85), PI, "Idle", "clerk")
	Places._folk(a, h, Vector3(from + 1.0, 0.04, desk + 1.15), 0.0, "Idle_Talking", "shopper")
	for x in [-1, 1]: Places._put(a, h, "marble", Vector3(x * 2.75, 0.04, z1 - 2.1), Vector3(0.55, tall - 0.3, 0.55))
	_show(a, h, "ropes", Vector3(0.6, 0.04, desk + 1.6), Vector3(2.6, 1.0, 1.4))
	Places._put(a, h, "writing", Vector3(x1 - 0.45, 0.04, z1 - 3.0), Vector3(0.55, 1.1, 1.7))
	Places._put(a, h, "planter", Vector3(x1 - 0.6, 0.04, z1 - 0.7), Vector3(0.6, 0.6, 0.6))
	_show(a, h, "vaultdoor", Vector3(x1 - 1.15, 0.04, back + 0.10), Vector3(2.0, 2.3, 0.3))
	Places._put(a, h, "boxwall", Vector3(x1 - 2.0, 0.04, -z1 + 0.2), Vector3(minf(x1 * 2, 3.6), 2.5, 0.36))
	Places._put(a, h, "bullion", Vector3(1.0, 0.04, -z1 + 1.6), Vector3(0.9, 0.7, 1.2))
	Places._put(a, h, "cabinet", Vector3(-0.35, 0.04, -z1 + 1.6), Vector3(1.6, 1.9, 0.45), -PI / 2)
	Places._put(a, h, "desk", Vector3(1.6, lift, -z1 + 1.1), Vector3(2.0, 0.76, 0.85))
	Places._put(a, h, "sofa", Vector3(x1 - 0.55, lift, -z1 + 1.7), Vector3(0.85, 0.8, 1.7))
	Places._loot(a, h, Vector3(x1 - 1.6, 0.04, -z1 + 1.5))
	Places._loot(a, h, Vector3(-0.6, lift, -z1 + 1.7))
	Places._loot(a, h, Vector3(1.6, 0.04, desk - 1.2))

# The engine in its bay, kit along the wall; upstairs the crew's bunks and kitchen, and a pole down through the floor
static func _firehouse(a: Arena, h: Dictionary) -> void:
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	var bay := -x1 + 0.5
	Places._wall(a, h, s[0][0], s[0][1], H, [[bay, bay + 3.7, 0.0, 2.95, "gate"], [x1 - 2.0, x1 - 0.7, 0.0, 2.45, "door"]], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], H, [[x1 - 2.6, x1 - 1.3, 0.0, 2.45, "door"]], h.skin)
	Places._wall(a, h, s[2][0], s[2][1], H, [], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], H, [], h.skin)
	for q in s: q[0] = (q[0] as Transform3D).translated(Vector3(0, H, 0))
	Places._ribbon(a, h, s[0][0], s[0][1], H, [], h.skin, 0.5)
	Places._ribbon(a, h, s[1][0], s[1][1], H, [], h.skin, 0.3)
	Places._wall(a, h, s[2][0], s[2][1], H, [], h.skin)
	Places._ribbon(a, h, s[3][0], s[3][1], H, [], h.skin, 0.0)
	var edge := x1 - 1.45
	var foot := 1.7
	var head := -3.2
	Places._flight(a, h, Vector3(x1 - 0.72, 0.03, foot), Vector3(x1 - 0.72, H, head), 1.34)
	var px := edge - 1.5 # the hole for the pole
	var pz := -z1 + 2.0
	var r := 0.75
	Places._slab(a, h, H, -x1, px - r, -z1, z1)
	Places._slab(a, h, H, px + r, edge, -z1, z1)
	Places._slab(a, h, H, px - r, px + r, -z1, pz - r)
	Places._slab(a, h, H, px - r, px + r, pz + r, z1)
	Places._slab(a, h, H, edge, x1, foot, z1)
	Places._slab(a, h, H, edge, x1, -z1, head)
	Places._rail(a, h, H, Vector2(edge, head + 0.1), Vector2(edge, foot))
	Places._rail(a, h, H, Vector2(edge, foot), Vector2(x1, foot))
	Places._rail(a, h, H, Vector2(px - r, pz - r), Vector2(px - r, pz + r))
	Places._rail(a, h, H, Vector2(px + r, pz - r), Vector2(px + r, pz + r))
	Places._rail(a, h, H, Vector2(px - r, pz - r), Vector2(px + r, pz - r))
	_show(a, h, "pole", Vector3(px, 0.04, pz), Vector3(0.1, H + 2.6, 0.1))
	Places._put(a, h, "engine", Vector3(bay + 1.75, 0.04, z1 - 5.1), Vector3(2.25, 2.55, 6.0))
	Places._put(a, h, "turnout", Vector3(edge - 0.35, 0.04, z1 - 3.4), Vector3(2.6, 1.9, 0.5), -PI / 2)
	Places._put(a, h, "bench", Vector3(px, 0.04, -z1 + 0.42), Vector3(2.4, 0.92, 0.7))
	_show(a, h, "hose", Vector3(-x1 + 0.04, 1.5, z1 - 9.2), Vector3(0.9, 0.9, 0.2), PI / 2)
	Places._folk(a, h, Vector3(px + 0.3, 0.04, 0.2), PI * 0.6, "Sweep", "cleaner")
	for k in 3: Places._put(a, h, "bed", Vector3(-x1 + 1.05, H, z1 - 1.0 - k * 1.9), Vector3(2.0, 0.55, 0.95))
	Places._put(a, h, "table", Vector3(0.9, H, z1 - 2.4), Vector3(1.6, 0.76, 0.9))
	Places._put(a, h, "stove", Vector3(1.2, H, z1 - 0.42), Vector3(3.2, 0.95, 0.72), PI)
	Places._put(a, h, "cabinet", Vector3(-x1 + 1.3, H, -z1 + 0.32), Vector3(1.8, 1.9, 0.5))
	Places._put(a, h, "sofa", Vector3(-x1 + 0.6, H, -z1 + 2.3), Vector3(0.85, 0.8, 1.7))
	Places._loot(a, h, Vector3(-x1 + 2.6, 0.04, -z1 + 1.5))
	Places._loot(a, h, Vector3(0.3, H, 0.6))
	Places._loot(a, h, Vector3(-x1 + 2.6, H, -z1 + 1.6))

# A band on a low stage, tables with lamps, a long bar, and a gallery to look down from
static func _club(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.club
	var r := a.rng
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	var up := 3.25
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.0, 1.0, 0.0, 2.6, "door"], [-3.6, -2.0, 1.3, 2.4, "glass"], [2.0, 3.6, 1.3, 2.4, "glass"], [-3.0, -1.6, up + 1.0, up + 2.5, "open"], [1.6, 3.0, up + 1.0, up + 2.5, "glass"]].filter(func(q): return q[2] < 2.0), h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[-x1 + 0.35, -x1 + 1.65, 0.0, 2.45, "door"]], h.skin)
	Places._wall(a, h, s[2][0], s[2][1], tall, [[-z1 + 0.8, -z1 + 2.2, up + 1.0, up + 2.5, "open"]], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [], h.skin)
	var zi := z1 - 3.5
	Places._slab(a, h, up, -x1, x1, zi, z1)
	Places._rail(a, h, up, Vector2(-x1 + 1.5, zi), Vector2(x1, zi))
	Places._flight(a, h, Vector3(-x1 + 0.72, 0.03, zi - 4.7), Vector3(-x1 + 0.72, up, zi + 0.02), 1.3)
	for x in [-1.9, 1.9]: Places._put(a, h, "post", Vector3(x, 0.04, zi + 0.15), Vector3(0.2, up - 0.26, 0.2))
	Places._put(a, h, "bandstand", Vector3(-0.9, 0.04, -z1 + 1.2), Vector3(x1 * 2 - 1.8, 0.5, 2.4))
	Places._put(a, h, "piano", Vector3(-2.3, 0.54, -z1 + 0.9), Vector3(1.5, 1.2, 0.65))
	Places._folk(a, h, Vector3(-2.3, 0.54, -z1 + 1.75), 0.0, "Sitting_Idle", "waiter")
	_show(a, h, "bass", Vector3(-0.5, 0.54, -z1 + 1.35), Vector3(0.5, 1.8, 0.3), -0.3)
	Places._folk(a, h, Vector3(-0.45, 0.54, -z1 + 0.8), PI, "Idle", "waiter")
	_show(a, h, "drums", Vector3(1.0, 0.54, -z1 + 1.1), Vector3(1.4, 1.1, 1.0))
	_show(a, h, "mic", Vector3(-1.2, 0.54, -z1 + 2.05), Vector3(0.1, 1.5, 0.1))
	Places._put(a, h, "bar", Vector3(x1 - 1.5, 0.04, 0.0), Vector3(3.4, 1.08, 0.6), PI / 2)
	_show(a, h, "bottles", Vector3(x1 - 0.18, 0.04, 0.0), Vector3(3.2, 2.5, 0.3), -PI / 2)
	Places._folk(a, h, Vector3(x1 - 0.72, 0.04, 0.3), PI / 2, "Wipe", "waiter")
	for k in 3: _show(a, h, "stool", Vector3(x1 - 2.2, 0.04, -1.1 + k * 1.1), Vector3.ONE)
	for q in [Vector2(-1.7, -1.75), Vector2(0.5, -1.75), Vector2(-1.7, 0.45), Vector2(0.5, 0.45)]:
		if q.x > x1 - 3.4: continue
		Places._put(a, h, "round", Vector3(q.x, 0.04, q.y), Vector3(0.75, 0.74, 0.75))
		if r.randf() < 0.45: Places._folk(a, h, Vector3(q.x, 0.04, q.y + 0.78), 0.0, "Sitting_Idle", "shopper")
	for x in [-0.6, 2.2]: Places._put(a, h, "round", Vector3(x, up, zi + 1.4), Vector3(0.75, 0.74, 0.75))
	Places._put(a, h, "sofa", Vector3(x1 - 0.55, up, z1 - 1.5), Vector3(0.85, 0.8, 1.8))
	Places._put(a, h, "sofa", Vector3(-x1 + 0.55, 0.04, z1 - 1.3), Vector3(0.85, 0.8, 1.6))
	Places._loot(a, h, Vector3(-1.3, 0.54, -z1 + 1.9))
	Places._loot(a, h, Vector3(1.2, up, z1 - 1.0))
	Places._loot(a, h, Vector3(x1 - 0.75, 0.04, -1.2))

# Lobby below; two floors of guest rooms off a corridor, every one behind a door of its own
static func _hotel(a: Arena, h: Dictionary) -> void:
	var r := a.rng
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	var lane := 1.22
	var sx := x1 - lane * 2 - 0.12
	var sz := -z1 + 4.3
	var wx := sx - 1.65 # wall between the rooms on the left and the corridor
	var cz := sz + 1.55 # wall behind which the corner room lies
	for f in 3:
		var y := f * H
		var s := Places._sides(h)
		for q in s: q[0] = (q[0] as Transform3D).translated(Vector3(0, y, 0))
		var mid := (-x1 + wx) / 2 # window of the left rooms
		var corner := (sx + x1) / 2
		if f == 0:
			Places._wall(a, h, s[0][0], s[0][1], H, [[-1.2, 1.2, 0.0, 2.7, "door"], [-x1 + 0.5, -1.8, 0.7, 2.6, "glass"], [1.8, x1 - 0.5, 0.7, 2.6, "glass"]], h.skin)
			Places._wall(a, h, s[1][0], s[1][1], H, [[x1 - 2.4, x1 - 1.1, 0.0, 2.45, "door"]], h.skin)
			Places._wall(a, h, s[2][0], s[2][1], H, [[-z1 + 1.4, -z1 + 3.2, 0.95, 2.55, "glass"]], h.skin)
			Places._wall(a, h, s[3][0], s[3][1], H, [[1.8, 3.8, 0.95, 2.55, "glass"]], h.skin)
		else:
			Places._wall(a, h, s[0][0], s[0][1], H, [[mid - 0.9, mid + 0.9, 0.95, 2.55, "open" if r.randf() < 0.4 else "glass"], [corner - 0.8, corner + 0.8, 0.95, 2.55, "open" if r.randf() < 0.4 else "glass"]], h.skin)
			Places._wall(a, h, s[1][0], s[1][1], H, [[-mid - 0.9, -mid + 0.9, 0.95, 2.55, "glass"], [-(wx + sx) / 2 - 0.5, -(wx + sx) / 2 + 0.5, 0.95, 2.55, "glass"]], h.skin)
			Places._wall(a, h, s[2][0], s[2][1], H, [[-z1 + 1.2, -z1 + 3.0, 0.95, 2.55, "open" if r.randf() < 0.4 else "glass"]], h.skin)
			Places._wall(a, h, s[3][0], s[3][1], H, [[-3.8, -2.0, 0.95, 2.55, "open" if r.randf() < 0.3 else "glass"], [2.0, 3.8, 0.95, 2.55, "open" if r.randf() < 0.3 else "glass"]], h.skin)
		if f < 2:
			var half := y + H / 2
			Places._flight(a, h, Vector3(sx + lane * 0.5, y + 0.03, sz - 0.1), Vector3(sx + lane * 0.5, half, sz - 2.75), lane - 0.06)
			Places._flight(a, h, Vector3(sx + lane * 1.5 + 0.12, half, sz - 2.75), Vector3(sx + lane * 1.5 + 0.12, y + H, sz - 0.1), lane - 0.06)
			Places._slab(a, h, half, sx, x1, -z1, sz - 2.72)
			Places._slab(a, h, y + H, -x1, x1, sz - 0.05, z1)
			Places._slab(a, h, y + H, -x1, sx - 0.02, -z1, sz - 0.05)
			Places._rail(a, h, y + H, Vector2(sx - 0.05, -z1), Vector2(sx - 0.05, sz - 0.1))
			if f == 1: Places._rail(a, h, y + H, Vector2(sx, sz - 0.02), Vector2(sx + lane - 0.05, sz - 0.02))
		if f == 0:
			Places._put(a, h, "reception", Vector3(-x1 + 2.3, 0.04, -z1 + 2.0), Vector3(2.9, 1.08, 0.7))
			_show(a, h, "keys", Vector3(-x1 + 2.3, 1.2, -z1 + 0.05), Vector3(2.6, 1.3, 0.2))
			Places._folk(a, h, Vector3(-x1 + 2.3, 0.04, -z1 + 1.15), PI, "Idle", "porter")
			_show(a, h, "lift", Vector3(sx - 1.0, 0.04, -z1 + 0.02), Vector3(1.3, 2.3, 0.1))
			Places._put(a, h, "sofa", Vector3(-x1 + 0.6, 0.04, z1 - 2.0), Vector3(0.85, 0.8, 2.0))
			Places._put(a, h, "round", Vector3(-x1 + 1.75, 0.04, z1 - 2.0), Vector3(0.7, 0.45, 0.7))
			Places._put(a, h, "luggage", Vector3(x1 - 0.8, 0.04, z1 - 1.4), Vector3(0.75, 1.5, 1.2))
			Places._put(a, h, "planter", Vector3(-x1 + 0.6, 0.04, z1 - 0.6), Vector3(0.55, 0.6, 0.55))
			_show(a, h, "rug", Vector3(0, 0.075, 1.0), Vector3(2.6, 0.02, 5.0))
			_show(a, h, "chandelier", Vector3(-0.6, H - 0.25, 1.2), Vector3(1.0, 0.8, 1.0))
			Places._folk(a, h, Vector3(1.5, 0.04, 1.6), r.randf() * TAU, "Idle_Talking", "shopper")
			Places._folk(a, h, Vector3(-x1 + 2.6, 0.04, 2.6), 0.8, "Sweep", "cleaner")
			Places._loot(a, h, Vector3(-x1 + 2.0, 0.04, 0.4))
			continue
		var wall := H - 0.22
		_inner(a, h, Vector3(wx, y, 0), PI / 2, z1 * 2, wall, [[-2.2, -1.2, 0.0, 2.2, "room"], [1.2, 2.2, 0.0, 2.2, "room"]])
		_inner(a, h, Vector3((-x1 + wx) / 2 - 0.035, y, 0), 0.0, wx + x1 - 0.07, wall, [])
		_inner(a, h, Vector3(sx, y, (cz + z1) / 2), -PI / 2, z1 - cz, wall, [[-(z1 - cz) / 2 + 0.5, -(z1 - cz) / 2 + 1.5, 0.0, 2.2, "room"]])
		_inner(a, h, Vector3((sx + x1) / 2 + 0.035, y, cz), PI, x1 - sx - 0.07, wall, [])
		for q in [-1.0, 1.0]: # two rooms on the left, mirrored
			Places._put(a, h, "bed", Vector3(-x1 + 1.05, y, q * 2.9), Vector3(2.0, 0.6, 1.5))
			_show(a, h, "bedside", Vector3(-x1 + 0.3, y, q * 1.85), Vector3(0.45, 0.55, 0.45))
			Places._put(a, h, "wardrobe", Vector3(-x1 + 1.3 if q < 0 else wx - 0.75, y, q * 0.38), Vector3(1.1, 2.0, 0.55), 0.0 if q > 0 else PI)
			_show(a, h, "tele", Vector3(wx - 0.10, y + 1.45, q * 3.3), Vector3(1.0, 0.6, 0.06), -PI / 2)
			_show(a, h, "rug", Vector3(-x1 + 2.6, y + 0.015, q * 3.0), Vector3(1.0, 0.02, 1.9))
			Places._loot(a, h, Vector3(wx - 0.85, y, q * 4.4))
		Places._put(a, h, "bed", Vector3(x1 - 0.85, y, z1 - 1.1), Vector3(2.0, 0.6, 1.4), PI / 2)
		Places._put(a, h, "round", Vector3(sx + 0.6, y, z1 - 0.6), Vector3(0.6, 0.74, 0.6))
		Places._loot(a, h, Vector3((sx + x1) / 2, y, cz + 1.0))
		_show(a, h, "runner", Vector3((wx + sx) / 2, y + 0.012, 0), Vector3(1.0, 0.02, z1 * 2 - 0.3))
		_show(a, h, "sconces", Vector3((wx + sx) / 2, y + 2.0, 1.0), Vector3(1.5, 0.3, z1 * 2 - 4.0))

# A great skeleton under a skylight, cases of old machines, pictures, a gallery at the far end
static func _museum(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.museum
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	var up := 3.35
	var zi := -z1 + 3.6
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.2, 1.2, 0.0, 3.0, "door"], [-3.6, -2.3, 1.2, 5.6, "glass"], [2.3, 3.6, 1.2, 5.6, "glass"]], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[-0.7, 0.7, 0.0, 2.45, "door"], [-3.2, -1.8, up + 1.1, up + 2.6, "open"]], h.skin)
	Places._wall(a, h, s[2][0], s[2][1], tall, [], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [], h.skin)
	_inner(a, h, Vector3(0, 0, zi), 0.0, x1 * 2, up - 0.22, [[-0.9, 0.9, 0.0, 2.5, "way"]])
	Places._slab(a, h, up, -x1, x1, -z1, zi + 0.07)
	Places._rail(a, h, up, Vector2(-x1 + 1.5, zi), Vector2(x1, zi))
	Places._flight(a, h, Vector3(-x1 + 0.72, 0.03, zi + 4.75), Vector3(-x1 + 0.72, up, zi + 0.05), 1.3)
	Places._put(a, h, "plinth", Vector3(0.45, 0.04, 1.35), Vector3(1.7, 0.45, 5.2))
	h.bits.append(["skeleton", h.t * Transform3D(Basis.IDENTITY, Vector3(0.45, 0.49, 1.35)), Vector3(1.6, 3.4, 5.6), a.rng.randi()])
	for z in [-0.95, 0.75]: a.solids.append(h.t * Transform3D(Basis.from_scale(Vector3(0.7, 2.0, 0.35)), Vector3(0.45, 1.4, 1.35 + z)))
	a.solids.append(h.t * Transform3D(Basis.from_scale(Vector3(0.7, 0.8, 2.6)), Vector3(0.45, 2.45, 1.35)))
	for z in [z1 - 1.6, zi + 1.6]: Places._put(a, h, "case", Vector3(x1 - 0.55, 0.04, z), Vector3(0.8, 1.7, 1.5))
	Places._put(a, h, "writing", Vector3(-x1 + 1.3, 0.04, z1 - 1.3), Vector3(0.7, 1.05, 1.5))
	Places._folk(a, h, Vector3(-x1 + 0.6, 0.04, z1 - 1.3), -PI / 2, "Idle", "porter")
	Places._folk(a, h, Vector3(2.1, 0.04, z1 - 3.6), PI / 2, "Idle_Talking", "shopper")
	Places._folk(a, h, Vector3(-1.6, up, -z1 + 2.4), 0.3, "Sweep", "cleaner")
	for q in [-1, 1]: Places._put(a, h, "case", Vector3(q * (x1 - 1.2), 0.04, -z1 + 0.6), Vector3(1.6, 1.9, 0.8))
	for z in [-1, 1]: _show(a, h, "painting", Vector3(x1 - 0.02, 2.0 + 0.1, 1.2 + z * 0.0 + z * 0.75), Vector3(1.1, 1.3, 0.06), -PI / 2)
	for x in [-2.6, 0.0, 2.6]: _show(a, h, "painting", Vector3(x, up + 1.65, -z1 + 0.02), Vector3(1.3, 1.1, 0.06)) if absf(x) < x1 - 1.0 and absf(x - 2.5) > 0.9 else null
	Places._put(a, h, "art", Vector3(-0.6, up, -z1 + 1.6), Vector3(0.8, 1.1, 0.8))
	Places._put(a, h, "art", Vector3(x1 - 0.9, up, -z1 + 1.0), Vector3(0.7, 1.1, 0.7))
	Places._loot(a, h, Vector3(1.0, 0.04, -z1 + 1.7))
	Places._loot(a, h, Vector3(1.4, up, -z1 + 1.8))
	Places._loot(a, h, Vector3(-1.6, 0.04, z1 - 3.4))

# Rows of machines glowing in the dark, an air table, a prize counter
static func _arcade(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.arcade
	var r := a.rng
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.2, 1.2, 0.0, 2.7, "door"], [-x1 + 0.5, -1.7, 0.4, 2.8, "glass"], [1.7, x1 - 0.5, 0.4, 2.8, "open" if r.randf() < 0.4 else "glass"]], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[x1 - 2.4, x1 - 1.1, 0.0, 2.45, "door"]], h.skin)
	Places._wall(a, h, s[2][0], s[2][1], tall, [], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [], h.skin)
	var back := -z1 + 2.8
	_inner(a, h, Vector3(0, 0, back), 0.0, x1 * 2, tall - 0.22, [[-x1 + 0.9, -x1 + 2.2, 0.0, 2.3, "way"]])
	for k in 5: # along both walls
		var z := z1 - 1.9 - k * 0.98
		Places._put(a, h, "cab", Vector3(-x1 + 0.45, 0.04, z), Vector3(0.78, 1.8, 0.82), PI / 2)
		if k < 3: Places._put(a, h, "cab", Vector3(x1 - 0.45, 0.04, z), Vector3(0.78, 1.8, 0.82), -PI / 2)
	for k in 3: for q in [-1.0, 1.0]: Places._put(a, h, "cab", Vector3(-1.3 + q * 0.43, 0.04, z1 - 3.0 - k * 0.98), Vector3(0.78, 1.8, 0.82), q * PI / 2) # two rows back to back
	Places._put(a, h, "airtable", Vector3(1.65, 0.04, z1 - 3.7), Vector3(1.15, 0.82, 2.2))
	Places._put(a, h, "claw", Vector3(x1 - 0.65, 0.04, z1 - 0.75), Vector3(0.95, 1.95, 0.9), PI)
	Places._put(a, h, "claw", Vector3(-x1 + 0.65, 0.04, z1 - 0.75), Vector3(0.95, 1.95, 0.9), PI)
	Places._put(a, h, "counter", Vector3(x1 - 1.75, 0.04, back + 1.35), Vector3(0.65, 1.05, 2.2))
	_show(a, h, "prizes", Vector3(x1 - 0.18, 0.04, back + 1.35), Vector3(2.2, 2.5, 0.3), -PI / 2)
	Places._folk(a, h, Vector3(x1 - 0.95, 0.04, back + 1.35), PI / 2, "Idle", "clerk")
	Places._folk(a, h, Vector3(-x1 + 1.35, 0.04, z1 - 2.9), PI / 2, "Interact", "shopper")
	Places._put(a, h, "racking", Vector3(0.6, 0.04, -z1 + 0.45), Vector3(2.0, 2.0, 0.6))
	Places._put(a, h, "boxes", Vector3(x1 - 0.8, 0.04, -z1 + 0.8), Vector3(1.1, 1.1, 1.0))
	Places._loot(a, h, Vector3(0.0, 0.04, -z1 + 1.8))
	Places._loot(a, h, Vector3(0.2, 0.04, z1 - 1.6))
	Places._loot(a, h, Vector3(0.4, 0.04, back + 0.9))

# A wood-fired oven behind a wide hatch, tables with checked cloths, wine along the wall
static func _trattoria(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.trattoria
	var r := a.rng
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.0, 1.0, 0.0, 2.6, "door"], [-x1 + 0.6, -1.5, 0.6, 2.8, "open" if r.randf() < 0.5 else "glass"], [1.5, x1 - 0.6, 0.6, 2.8, "open" if r.randf() < 0.5 else "glass"]], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[-x1 + 0.6, -x1 + 1.9, 0.0, 2.45, "door"]], h.skin) # kitchen door, on the building's right
	Places._wall(a, h, s[2][0], s[2][1], tall, [[-z1 + 1.2, -z1 + 2.8, 1.0, 2.6, "glass"]], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [], h.skin)
	var back := -z1 + 3.5
	_inner(a, h, Vector3(0, 0, back), 0.0, x1 * 2, tall - 0.22, [[-x1 + 0.4, x1 - 2.6, 1.12, 2.5, "way"], [x1 - 1.9, x1 - 0.6, 0.0, 2.35, "way"]])
	Places._put(a, h, "oven", Vector3(-x1 + 1.25, 0.04, -z1 + 0.95), Vector3(2.0, 2.1, 1.7))
	Places._put(a, h, "prep", Vector3(0.9, 0.04, -z1 + 0.42), Vector3(2.4, 0.95, 0.75))
	Places._put(a, h, "fridge", Vector3(x1 - 0.5, 0.04, back - 0.75), Vector3(0.8, 2.0, 0.9))
	Places._folk(a, h, Vector3(-x1 + 2.7, 0.04, -z1 + 1.7), 0.9, "Interact", "cook")
	Places._folk(a, h, Vector3(0.6, 0.04, back - 0.55), PI, "Wipe", "cook")
	Places._put(a, h, "podium", Vector3(1.75, 0.04, z1 - 1.5), Vector3(0.6, 1.1, 0.45), -0.5)
	Places._folk(a, h, Vector3(-1.2, 0.04, 0.2), 2.4, "Tray", "waiter")
	Places._loot(a, h, Vector3(-0.2, 0.04, back - 1.2))
	Places._loot(a, h, Vector3(0.0, 0.04, back + 1.3))
	Places._loot(a, h, Vector3(-x1 + 1.0, 0.04, z1 - 1.2))

# A long counter round steaming pots, lanterns; upstairs low tables on mats behind paper screens
static func _noodles(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.noodles
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.0, 1.0, 0.0, 2.55, "door"], [-x1 + 0.6, -1.5, 0.9, 2.6, "open"], [1.5, x1 - 0.6, 0.9, 2.6, "glass"], ], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[-x1 + 0.5, -x1 + 1.8, 0.0, 2.4, "door"], [-1.0, 0.6, H + 0.9, H + 2.4, "open"]], h.skin)
	Places._wall(a, h, s[2][0], s[2][1], tall, [[z1 - 3.0, z1 - 1.6, H + 0.9, H + 2.4, "glass"]], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [[1.6, 3.0, H + 0.9, H + 2.4, "open"]], h.skin)
	var edge := x1 - 1.45
	var foot := 2.6
	var head := -2.4
	Places._flight(a, h, Vector3(x1 - 0.72, 0.03, foot), Vector3(x1 - 0.72, H, head), 1.34)
	Places._slab(a, h, H, -x1, edge, -z1, z1)
	Places._slab(a, h, H, edge, x1, foot, z1)
	Places._slab(a, h, H, edge, x1, -z1, head)
	Places._rail(a, h, H, Vector2(edge, head + 0.1), Vector2(edge, foot))
	Places._rail(a, h, H, Vector2(edge, foot), Vector2(x1, foot))
	var bar := -z1 + 3.1
	var long := minf(x1 * 2 - 4.4, 6.0)
	var mid := -x1 + 0.5 + long / 2
	Places._put(a, h, "noodlebar", Vector3(mid, 0.04, bar), Vector3(long, 1.08, 0.62))
	for k in int(long / 0.85): _show(a, h, "stool", Vector3(mid - long / 2 + 0.5 + k * 0.85, 0.04, bar + 0.72), Vector3.ONE)
	Places._put(a, h, "pots", Vector3(mid, 0.04, -z1 + 0.45), Vector3(long, 0.95, 0.75))
	Places._folk(a, h, Vector3(mid - 1.0, 0.04, -z1 + 1.5), PI, "Wipe", "cook")
	Places._folk(a, h, Vector3(mid + 1.1, 0.04, -z1 + 1.25), 0.0, "Interact", "cook")
	Places._folk(a, h, Vector3(-0.4, H, 0.4), 2.0, "Tray", "waiter")
	Places._loot(a, h, Vector3(mid, 0.04, bar + 1.9))
	Places._loot(a, h, Vector3(0.0, H, -z1 + 1.2))
	Places._loot(a, h, Vector3(-x1 + 1.2, H, z1 - 1.1))

# White cloths under chandeliers, somebody at the piano, a balcony over the kitchen
static func _grand(a: Arena, h: Dictionary) -> void:
	var tall: float = TALL.grand
	var s := Places._sides(h)
	var x1: float = h.w / 2 - T
	var z1: float = h.d / 2 - T
	var up := 3.35
	var zi := -z1 + 3.7
	Places._wall(a, h, s[0][0], s[0][1], tall, [[-1.1, 1.1, 0.0, 2.8, "door"], [-x1 + 0.7, -x1 + 2.3, 0.9, 4.9, "glass"], [x1 - 2.3, x1 - 0.7, 0.9, 4.9, "glass"]], h.skin)
	Places._wall(a, h, s[1][0], s[1][1], tall, [[-0.7, 0.7, 0.0, 2.45, "door"], [-x1 + 0.8, -x1 + 2.2, up + 1.0, up + 2.5, "open"]], h.skin)
	Places._wall(a, h, s[2][0], s[2][1], tall, [[-z1 + 0.9, -z1 + 2.4, 0.9, 4.9, "glass"]], h.skin)
	Places._wall(a, h, s[3][0], s[3][1], tall, [], h.skin)
	_inner(a, h, Vector3(0, 0, zi), 0.0, x1 * 2, up - 0.22, [[x1 - 2.2, x1 - 0.9, 0.0, 2.4, "way"]])
	Places._slab(a, h, up, -x1, x1, -z1, zi + 0.07)
	Places._rail(a, h, up, Vector2(-x1 + 1.5, zi), Vector2(x1, zi))
	Places._flight(a, h, Vector3(-x1 + 0.72, 0.03, zi + 4.75), Vector3(-x1 + 0.72, up, zi + 0.05), 1.3)
	Places._put(a, h, "prep", Vector3(1.9, 0.04, -z1 + 0.42), Vector3(2.4, 0.95, 0.75))
	Places._put(a, h, "stove", Vector3(-x1 + 2.2, 0.04, -z1 + 0.42), Vector3(3.2, 0.95, 0.75))
	Places._folk(a, h, Vector3(-x1 + 2.4, 0.04, -z1 + 1.4), 0.0, "Interact", "cook")
	Places._put(a, h, "piano", Vector3(x1 - 1.0, 0.04, zi + 1.2), Vector3(1.5, 1.2, 0.65), -PI / 2)
	Places._folk(a, h, Vector3(x1 - 1.9, 0.04, zi + 1.2), -PI / 2, "Type", "waiter")
	Places._put(a, h, "podium", Vector3(-1.6, 0.04, z1 - 1.5), Vector3(0.6, 1.1, 0.45), 0.4)
	Places._folk(a, h, Vector3(-2.0, 0.04, z1 - 2.2), 0.4 + PI, "Idle", "porter")
	Places._folk(a, h, Vector3(0.6, 0.04, 0.3), 2.6, "Tray", "waiter")
	_show(a, h, "chandelier", Vector3(0.2, tall - 0.4, 1.6), Vector3(2.0, 1.4, 2.0))
	Places._loot(a, h, Vector3(0.8, 0.04, -z1 + 1.9))
	Places._loot(a, h, Vector3(1.2, up, -z1 + 1.5))
	Places._loot(a, h, Vector3(0.4, 0.04, z1 - 2.6))
