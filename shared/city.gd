class_name City
extends RefCounted
# Meridian: Midtown Manhattan from Central Park South to 34th Street, squeezed to match size. North is -Z.
# The street plan and buildings are fixed (shared/midtown.gd); the seed decides interiors, loot, traffic and street furniture.
const Y := 3.0 # street level
const AVENUES := [-138.0, -78.0, -10.0, 50.0, 104.0, 156.0]
const AVENUE_NAMES := ["10 AV", "8 AV", "6 AV", "5 AV", "PARK AV", "2 AV"]
const STREETS := [-130.0, -88.0, -48.0, -8.0, 32.0, 72.0, 112.0, 152.0]
const STREET_NAMES := ["66 ST", "59 ST", "55 ST", "50 ST", "46 ST", "42 ST", "38 ST", "34 ST"]
const WIDE := [5.0, 7.0, 5.0, 5.0, 5.0, 7.0, 5.0, 7.0] # half widths, wall to wall
const AVE := 7.0
const BROADWAY := [Vector2(-80, -96), Vector2(-78, -88), Vector2(-44, 38), Vector2(-10, 152), Vector2(2, 194)]
const PARK := Rect2(-71, -200, 114, 107) # x, z, width, depth
const LAKE := Vector2(-22, -146)
const RINK := Vector2(35, 9)
const HIGHLINE := -149.5
const DECK := 5.4 # height of the garden walkway above the street
enum { STONE, BRICK, GLASS, BRONZE, GRID, GREEN, BROWN, STEEL } # facade styles

static func edge(x: float, z: float) -> float: # distance measure for the rounded-square island
	return pow(pow(x, 4) + pow(z, 4), 0.25)

static func broadway(z: float) -> float:
	for i in BROADWAY.size() - 1:
		if z <= BROADWAY[i + 1].y: return lerpf(BROADWAY[i].x, BROADWAY[i + 1].x, (z - BROADWAY[i].y) / (BROADWAY[i + 1].y - BROADWAY[i].y))
	return BROADWAY[-1].x

static func build(a: Arena) -> void:
	var r := a.rng
	a.drop = 165.0
	var noise := FastNoiseLite.new()
	noise.seed = 4
	noise.frequency = 0.022
	a.heights.resize(Arena.N * Arena.N)
	for j in Arena.N:
		for i in Arena.N:
			var x := i * Arena.STEP - Rules.HALF
			var z := j * Arena.STEP - Rules.HALF
			var h := Y
			var inner := minf(minf(x - PARK.position.x, PARK.end.x - x), PARK.end.y - z)
			if inner > 0:
				h += maxf(0.0, noise.get_noise_2d(x, z) + 0.18) * 7.0 * smoothstep(3.0, 20.0, inner)
				var l := Vector2((x - LAKE.x) / 1.55, z - LAKE.y).length() + noise.get_noise_2d(x * 2.0, z * 2.0) * 7.0
				h = lerpf(-1.1, h, smoothstep(9.0, 21.0, l))
				h = lerpf(Y + 0.6, h, smoothstep(10.0, 17.0, Vector2(x - 25, z + 140).length()))
			h -= 1.0 * (1.0 - smoothstep(4.2, 6.4, maxf(absf(x - RINK.x) * 1.0, absf(z - RINK.y) * 0.8)))
			h = lerpf(h, -4.0, smoothstep(202.0, 212.0, edge(x, z)))
			h = lerpf(h, -16.0, smoothstep(210.0, 236.0, edge(x, z)))
			a.heights[j * Arena.N + i] = h
	for p in [Vector2(-22, -118), Vector2(8, 94), Vector2(-40, 36), Vector2(35, 9), Vector2(104, 72), Vector2(-120, -8), Vector2(156, 32), Vector2(70, 112)]: a.hills.append(Vector4(p.x, p.y, 0, 12))
	_lots(a)
	_landmarks(a)
	_highline(a)
	a.rail = Rail.new()
	a.rail.build(a)
	_park(a)
	_streets(a)
	# keep the amount of loot sensible for 16 players
	var gone := {}
	var keep := minf(0.62, 390.0 / a.inside.size())
	for q in a.inside:
		if r.randf() > keep: gone[q[0]] = true
	a.inside = a.inside.filter(func(q): return not gone.has(q[0]))
	var kept: Array[Vector3] = []
	for s in a.loot_spots: if not gone.has(s): kept.append(s)
	a.loot_spots = kept

static func tower(a: Arena, x: float, z: float, w: float, d: float, y0: float, h: float, style: int, top := true) -> void:
	a.towers.append([Vector3(x, Y + y0, z), Vector3(w, h, d), style, top])
	a.solids.append(Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, Y + y0 + h / 2, z)))
	if y0 < 2.0: a.block(x, z, w, d)

const PLANS_A_BLOCK := 5
const SHARE := {"store": 1.2, "hotel": 0.9, "office": 1.1, "bank": 0.7, "diner": 0.9, "club": 0.8, "museum": 0.5, "garage": 0.6, "arcade": 0.7, "theatre": 0.7, "firehouse": 0.5, "atrium": 0.7, "trattoria": 0.9, "noodles": 0.8, "grand": 0.7}
const WEARS := {"bank": [30, 33], "firehouse": [31], "club": [38, 31, 32], "hotel": [36, 35, 37, 34], "museum": [30, 33], "arcade": [38, 35, 33], "trattoria": [31, 37, 34, 36], "noodles": [38, 32, 35], "grand": [30, 33, 37]} # the style of their walls, see client/fronts.gd

static func _lots(a: Arena) -> void:
	var tally := {}
	var r := a.rng
	var blocks := {}
	for i in Midtown.LOTS.size():
		var l: Array = Midtown.LOTS[i]
		var cx: float = (l[0] + l[2]) / 2
		var cz: float = (l[1] + l[3]) / 2
		var key := Vector2i(AVENUES.filter(func(q): return q < cx).size(), STREETS.filter(func(q): return q < cz).size())
		blocks.get_or_add(key, []).append(i)
	for key in blocks:
		var ids: Array = blocks[key]
		ids.sort_custom(func(p, q): return Midtown.LOTS[p][4] < Midtown.LOTS[q][4])
		var open := 0
		var extra := {} # buildings with a plan of their own, see shared/places.gd and venues.gd: several in every block, never two alike
		for i in ids:
			var l: Array = Midtown.LOTS[i]
			var w: float = l[2] - l[0]
			var d: float = l[3] - l[1]
			var x: float = (l[0] + l[2]) / 2
			var z: float = (l[1] + l[3]) / 2
			var h: float = l[4]
			var north: float = STREETS[key.y - 1] if key.y > 0 else -200.0
			var south: float = STREETS[key.y] if key.y < STREETS.size() else 196.0
			var up := z - north < south - z # faces the street it is nearer to
			if w > 10.5 and d > 12.0 and (open == 0 or (open == 1 and h < 14.0 and ids.size() > 4)): # one you can go into
				open += 1
				var hw := w - 3.0
				var hd := d - 2.0
				Buildings.house(a, Transform3D(Basis(Vector3.UP, PI if up else 0.0), Vector3(x, Y, z + (-1.0 if up else 1.0))), hw, hd, clampi(roundi(h / 3.3), 2, 4), 30 + (i * 7) % 9)
				a.block(x, z, hw, hd)
				continue
			var old: bool = l[5] < 1950
			if extra.size() < PLANS_A_BLOCK and w > 12.0 and d > 12.0:
				var plan := ""
				var least := INF
				for k in SHARE.size(): # the kind there is least of so far, for what it should be
					var name_: String = SHARE.keys()[(k + i) % SHARE.size()]
					var have: float = (tally.get(name_, 0) + 0.5) / SHARE[name_]
					if have < least and not extra.has(name_) and Places.height_of(name_) < h + 1.5:
						least = have
						plan = name_
				if plan != "":
					extra[plan] = true
					tally[plan] = tally.get(plan, 0) + 1
					var hw := w - 2.6
					var hd := d - 2.0
					var tall := Places.height_of(plan)
					var under: bool = h < tall + 6.0 # nothing left to build on top
					var skin: int = [30, 32, 31, 35, 34, 36][(i * 5) % 6] if old or h < 19.0 else [38, 33, 30][i % 3]
					if WEARS.has(plan): skin = WEARS[plan][tally[plan] % WEARS[plan].size()]
					Places.build(a, plan, Transform3D(Basis(Vector3.UP, PI if up else 0.0), Vector3(x, Y, z + (-1.0 if up else 1.0))), hw, hd, skin, under, tally[plan] - 1)
					a.block(x, z, hw, hd)
					if not under:
						var style: int = ([STONE, BRICK, BROWN][i % 3] if old else [GLASS, BRONZE, GLASS, GREEN, STEEL][i % 5])
						var wide := Vector2(hw + 0.5, hd + 0.5) if h < 60.0 or old else Vector2(hw * 0.86, hd * 0.86)
						var mid := z + (-1.0 if up else 1.0)
						if wide.x < hw: tower(a, x, mid, hw + 0.4, hd + 0.4, tall, 1.2, style, false)
						tower(a, x, mid, wide.x, wide.y, tall + (1.2 if wide.x < hw else 0.0), h - tall, style)
					continue
			if h < 19.0: tower(a, x, z, w - 0.1, d - 0.1, 0, h, BROWN if i % 3 else BRICK)
			elif old:
				var style := STONE if i % 5 < 3 else BRICK
				var wall := clampf(h * 0.5, 12.0, 27.0)
				tower(a, x, z, w - 0.1, d - 0.1, 0, wall, style, false)
				if h > wall + 6.0:
					var k := 0.80
					var y := wall
					while y < h - 1.0: # stepped back as it rises, like the 1916 zoning law asked
						var up_to := minf(h, y + maxf(9.0, (h - wall) * 0.45))
						tower(a, x, z, w * k, d * k, y, up_to - y, style, up_to >= h)
						k *= 0.78
						y = up_to
			else:
				var style: int = [GLASS, BRONZE, GLASS, GREEN, STEEL][i % 5]
				var thin := h > 95.0
				if h > 40.0:
					tower(a, x, z, w - 0.1, d - 0.1, 0, 9.0, style, false)
					tower(a, x, z, w * (0.62 if thin else 0.86), d * (0.66 if thin else 0.86), 9.0, h - 9.0, style)
				else: tower(a, x, z, w - 0.1, d - 0.1, 0, h, style)

# A great stone hall with arches: how many on the south, north, east and west sides
static func hall(a: Arena, base: Transform3D, w: float, d: float, h: float, arches: Array, skin: int) -> void:
	a._box(base, Vector3(0, -0.72, 0), Vector3(w, 1.5, d), 20)
	a._box(base, Vector3(0, h + 0.2, 0), Vector3(w + 0.8, 0.5, d + 0.8), skin)
	var sides := [[Vector3(0, 0, d / 2), 0.0, w, arches[0]], [Vector3(0, 0, -d / 2), PI, w, arches[1]], [Vector3(w / 2, 0, 0), PI / 2, d, arches[2]], [Vector3(-w / 2, 0, 0), -PI / 2, d, arches[3]]]
	var doors: Array = []
	for s in sides:
		var f := base * Transform3D(Basis(Vector3.UP, s[1]), s[0])
		var n: int = s[3]
		var long: float = s[2]
		if n == 0:
			a._box(f, Vector3(0, h / 2, 0), Vector3(long, h, 0.7), skin)
		else:
			var gap := 3.4
			var tall := minf(h - 2.2, 7.0)
			var pier := (long - n * gap) / (n + 1)
			for i in n + 1: a._box(f, Vector3(-long / 2 + pier / 2 + i * (pier + gap), tall / 2, 0), Vector3(pier, tall, 0.8), skin)
			a._box(f, Vector3(0, (tall + h) / 2, 0), Vector3(long, h - tall, 0.7), skin)
			for i in n:
				var o := f * Transform3D(Basis.IDENTITY, Vector3(-long / 2 + pier + gap / 2 + i * (pier + gap), 0, 0))
				doors.append(o)
				a.arches.append([o, gap, tall])
	a.halls.append([base, w, d, h, skin, doors])
	var solid := Vector2(w, d) # its walls block, the arches do not
	for i in int(solid.x / 1.0) + 1:
		for s in [-1, 1]: _wall_cell(a, base * Vector3(-w / 2 + i, 0, s * d / 2), doors)
	for i in int(solid.y / 1.0) + 1:
		for s in [-1, 1]: _wall_cell(a, base * Vector3(s * w / 2, 0, -d / 2 + i), doors)
	a.ladders.append([base * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(w / 2 + 0.36, 0, -d / 2 + 0.8)), h + 0.45])

static func _wall_cell(a: Arena, p: Vector3, doors: Array) -> void:
	for o: Transform3D in doors: if p.distance_to(o.origin) < 1.9: return
	a.block(p.x, p.z, 0.7, 0.7)

static func _landmarks(a: Arena) -> void:
	var r := a.rng
	# the tall one at 34th and 5th
	for q in [[27, 25, 0, 9], [22, 18, 9, 27], [17, 14, 36, 38], [13, 11, 74, 30], [8, 8, 104, 12]]: tower(a, 29.5, 173.5, q[0], q[1], q[2], q[3], STONE, q[2] > 100)
	a.crowns.append(["beacon", Vector3(29.5, Y + 116, 173.5)])
	# the sunburst tower on 42nd
	for q in [[23, 22, 0, 24], [16, 15, 24, 20], [11, 11, 44, 38]]: tower(a, 124, 51, q[0], q[1], q[2], q[3], STONE if q[2] < 40 else GRID, false)
	a.crowns.append(["sunburst", Vector3(124, Y + 82, 51)])
	# the terminal across Park Avenue, and the slab standing over the road behind it
	hall(a, Transform3D(Basis.IDENTITY, Vector3(100, Y, 51)), 21.0, 24.0, 13.0, [3, 3, 1, 1], 30)
	a.crowns.append(["terminal", Vector3(100, Y + 13.4, 63.5)])
	for q in [Vector3(-6, 0, -5), Vector3(6, 0, -5), Vector3(-6, 0, 6), Vector3(6, 0, 6)]:
		thing(a, "booth", Transform3D(Basis.IDENTITY, Vector3(100, Y, 51) + q), Vector3(2.6, 1.3, 1.2))
		a.loot_spots.append(Vector3(100, Y, 51) + q + Vector3(0, 0, 1.6))
	thing(a, "clock", Transform3D(Basis.IDENTITY, Vector3(100, Y, 51)), Vector3(1.6, 2.6, 1.6))
	for q in [Vector3(-8.6, 0, 0.5), Vector3(8.6, 0, -3.5)]: thing(a, "stand", Transform3D(Basis(Vector3.UP, 0.0 if q.x > 0 else PI), Vector3(100, Y, 51) + q), Vector3(1.5, 2.4, 2.6)) # inside the terminal
	for q in [Vector3(-2.6, 0, -8.2), Vector3(2.6, 0, -8.2), Vector3(-8.7, 0, 5.5), Vector3(8.7, 0, 4.5), Vector3(-2.8, 0, 3.6), Vector3(2.8, 0, 3.6)]: thing(a, "bench", Transform3D(Basis.IDENTITY, Vector3(100, Y, 51) + q), Vector3(0.6, 0.5, 1.9))
	for q in [Vector3(-9.4, 0, -10.6), Vector3(9.4, 0, -10.6), Vector3(-9.4, 0, 10.6), Vector3(9.4, 0, 10.6)]: thing(a, "planter", Transform3D(Basis.IDENTITY, Vector3(100, Y, 51) + q), Vector3(0.9, 0.85, 0.9))
	for q in [[-6.0, -6.3, 0.0, "Idle_Talking", "porter"], [6.0, -6.3, 0.0, "Idle", "clerk"], [6.0, 7.3, PI, "Wipe", "clerk"], [-1.8, 0.6, 2.0, "Idle", "commuter"], [2.2, -0.8, 4.0, "Idle_Talking", "commuter"], [3.0, -1.6, 0.9, "Idle_Talking", "shopper"], [-4.4, 6.6, 1.0, "Sweep", "cleaner"], [0.4, -4.6, 3.0, "Hold", "cleaner"], [-4.6, -1.4, 5.0, "Idle", "commuter"], [1.4, 8.4, 0.4, "Idle_Talking", "shopper"], [6.8, 1.2, 1.6, "Sweep", "cleaner"]]:
		a.folk.append([Transform3D(Basis(Vector3.UP, q[2]), Vector3(100 + q[0], Y, 51 + q[1])), q[3], q[4], r.randi()])
		a.rounds_.append([Vector3(100 + q[0], Y, 51 + q[1]), 0.26, 1.45])
	for q in [[29.0, 92.0, 0.3, "Sweep", "cleaner"], [38.4, 90.4, 1.6, "Idle", "porter"], [34.6, 95.4, 2.5, "Idle", "commuter"], [70.0, -28.0, PI / 2, "Sweep", "cleaner"], [62.0, -26.6, 1.2, "Idle", "shopper"]]: a.folk.append([Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], Y, q[1])), q[3], q[4], r.randi()]) # library and cathedral
	tower(a, 104, 22, 28, 10, 9, 74, GRID)
	for s in [-1, 1]: tower(a, 104 + s * 10.5, 22, 7, 9.4, 0, 9, BRONZE, false)
	# glass spire beside the terminal
	for q in [[16, 24, 0, 40], [13, 19, 40, 45], [10, 14, 85, 36]]: tower(a, 70, 51, q[0], q[1], q[2], q[3], GLASS, q[2] > 80)
	a.crowns.append(["mast", Vector3(70, Y + 121, 51)])
	# the plaza tower: rink, flags, golden figure
	for q in [[27, 9, 0, 62], [22, 8, 62, 14], [14, 7, 76, 10]]: tower(a, 11.5, 3.5, q[0], q[1], q[2], q[3], STONE, q[2] > 70)
	for x in [4.5, 18.5]: _house(a, Vector3(x, Y, 19.5), 0.0, 12.0, 12.0, 2, 30)
	a.crowns.append(["rink", Vector3(RINK.x, Y - 1.0, RINK.y)])
	for q in [Vector3(28.5, Y, -1), Vector3(41, Y, 19), Vector3(28.5, Y, 19), Vector3(41, Y, -1)]:
		thing(a, "planter", Transform3D(Basis.IDENTITY, q), Vector3(2.4, 0.9, 1.4))
		a.loot_spots.append(q + Vector3(0, 0, 1.6))
	# the cathedral
	hall(a, Transform3D(Basis.IDENTITY, Vector3(66.8, Y, -28)), 17.0, 14.0, 12.0, [1, 1, 0, 1], 30)
	for s in [-1, 1]:
		tower(a, 60.0, -28 + s * 8.8, 4.2, 4.2, 0, 24, STONE, false)
		a.crowns.append(["spire", Vector3(60.0, Y + 24, -28 + s * 8.8)])
	for q in [Vector3(3.5, 0, -3.4), Vector3(3.5, 0, 3.4), Vector3(-1.5, 0, 3.4), Vector3(-1.5, 0, -3.4)]: thing(a, "pew", Transform3D(Basis.IDENTITY, Vector3(66.8, Y, -28) + q), Vector3(3.6, 0.95, 0.7))
	a.loot_spots.append(Vector3(72.5, Y, -28))
	a.loot_spots.append(Vector3(66, Y, -28))
	# the library, with its lawn behind
	hall(a, Transform3D(Basis.IDENTITY, Vector3(33.0, Y, 93)), 16.0, 25.0, 9.5, [0, 0, 3, 1], 30)
	for k in 6: thing(a, "shelf", Transform3D(Basis.IDENTITY, Vector3(29.5 + (k % 3) * 3.4, Y + 0.04, 86.5 + (k / 3) * 13.0)), Vector3(0.6, 2.1, 5.0))
	for k in 3: a.loot_spots.append(Vector3(31.2 + k * 2.6, Y, 93 + (k - 1) * 3.0))
	for s in [-1, 1]: thing(a, "beast", Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(42.4, Y, 93 + s * 6.4)), Vector3(1.0, 1.9, 2.4))
	for k in 14: tree(a, Vector3(-1.5 + (k / 2) * 3.6, Y, 80.5 if k % 2 else 105.5), 7.0 + r.randf() * 2.0, 0)
	for k in 5: thing(a, "planter", Transform3D(Basis(Vector3.UP, (k % 2) * PI / 2), Vector3(1.0 + k * 4.4, Y, 88 + (k * 5) % 11)), Vector3(2.2, 0.9, 1.2))
	for k in 3: a.loot_spots.append(Vector3(3.0 + k * 7, Y, 93))
	# the round arena at 33rd
	a.rounds_.append([Vector3(-58, Y, 174.5), 12.6, 10.0])
	a.block(-58, 174.5, 22, 22)
	a.crowns.append(["drum", Vector3(-58, Y, 174.5)])
	# twin towers on the circle, pencil tower on Park, the slab on the river
	tower(a, -95, -109.5, 17, 28, 0, 11, GLASS, false)
	for s in [-1, 1]: tower(a, -94, -109.5 + s * 8.0, 10, 9, 11, 68, GLASS)
	tower(a, 89.5, -72, 10, 10, 0, 142, GRID)
	tower(a, 191, 62, 5.5, 24, 0, 52, GREEN)
	a.crowns.append(["flags", Vector3(186.5, Y, 62)])
	# the circle at 59th and 8th
	a.rounds_.append([Vector3(-78, Y, -88), 2.6, 1.0])
	a.rounds_.append([Vector3(-78, Y, -88), 0.55, 14.0])
	a.block(-78, -88, 5, 5)
	a.crowns.append(["column", Vector3(-78, Y, -88)])
	# red steps in the square: a stand to climb with a view down Broadway
	var at := Vector3(broadway(14), Y, 14)
	a.solids.append(Transform3D(Basis(Vector3.RIGHT, atan(3.0 / 7.0)) * Basis.from_scale(Vector3(6.0, 0.3, 7.6)), at + Vector3(0, 1.4, 0)))
	a.solids.append(Transform3D(Basis.from_scale(Vector3(6.0, 3.0, 1.6)), at + Vector3(0, 1.5, -4.2)))
	a.block(at.x, at.z - 1.0, 6.0, 8.6)
	a.crowns.append(["steps", at])
	a.loot_spots.append(at + Vector3(0, 0, 5.4))
	a.loot_spots.append(Vector3(broadway(52), Y, 52))

static func _house(a: Arena, at: Vector3, turn: float, w: float, d: float, floors: int, skin: int) -> void:
	Buildings.house(a, Transform3D(Basis(Vector3.UP, turn), at), w, d, floors, skin)
	a.block(at.x, at.z, w, d)

# Something solid on the street: drawn by client/city_look.gd, solid and in the way of bots here
static func thing(a: Arena, kind: String, t: Transform3D, size: Vector3) -> void:
	a.things.append([kind, t, size])
	a.solids.append(t * Transform3D(Basis.from_scale(size), Vector3(0, size.y / 2, 0)))
	var turned := absf(t.basis.x.x) < 0.7
	a.block(t.origin.x, t.origin.z, size.z if turned else size.x, size.x if turned else size.z)

static func tree(a: Arena, at: Vector3, h: float, kind: int) -> void:
	a.greens.append([at, h, kind])
	a.rounds_.append([at, 0.16 + h * 0.008, h * 0.5])

# The garden walkway over the west side
static func _highline(a: Arena) -> void:
	var r := a.rng
	var x := HIGHLINE
	var z0 := -56.0
	var z1 := 170.0
	a._box(Transform3D.IDENTITY, Vector3(x, Y + DECK - 0.25, (z0 + z1) / 2), Vector3(6.4, 0.5, z1 - z0), 33)
	for s in [-1, 1]: a._box(Transform3D.IDENTITY, Vector3(x + s * 3.1, Y + DECK + 0.42, (z0 + z1) / 2), Vector3(0.18, 0.85, z1 - z0), 21)
	var long := 13.0
	for s in [-1, 1]: # ramps at the ends
		var end := z0 if s < 0 else z1
		var tilt := Basis(Vector3.RIGHT, s * atan(DECK / long))
		var size := Vector3(4.0, 0.3, Vector2(DECK, long).length() + 0.3)
		a.solids.append(Transform3D(tilt * Basis.from_scale(size), Vector3(x, Y + DECK / 2 - 0.15, end + s * long / 2)))
		a.ramps.append(a.solids[-1])
		a.block(x, end + s * long * 0.36, 4.4, long * 0.7)
	var z := z0 + 5
	while z < z1:
		for s in [-1, 1]:
			a.rounds_.append([Vector3(x + s * 2.4, Y, z), 0.26, DECK - 0.4])
			a.block(x + s * 2.4, z, 0.6, 0.6)
		var side := -1.0 if r.randf() < 0.5 else 1.0
		thing_up(a, "bed", Vector3(x + side * 1.9, Y + DECK, z + 4), Vector3(1.8, 0.65, r.randf_range(3.5, 6.5)))
		if r.randf() < 0.5: a.greens.append([Vector3(x + side * 1.9, Y + DECK + 0.5, z + 4), r.randf_range(3.6, 5.0), 2])
		if r.randf() < 0.30: a.inside.append([Vector3(x - side * 1.0, Y + DECK + 0.05, z + 1), -1]); a.loot_spots.append(a.inside[-1][0])
		z += 14.0
	for q in [[-30.0, 1], [15.0, -1], [92.0, 1], [132.0, -1]]: a.ladders.append([Transform3D(Basis(Vector3.UP, PI / 2 * q[1]), Vector3(x + 3.3 * q[1], Y, q[0])), DECK + 0.85])

static func thing_up(a: Arena, kind: String, at: Vector3, size: Vector3) -> void: # not on the ground, so not in the bots' way
	a.things.append([kind, Transform3D(Basis.IDENTITY, at), size])
	a.solids.append(Transform3D(Basis.from_scale(size), at + Vector3(0, size.y / 2, 0)))

static func _park(a: Arena) -> void:
	var r := a.rng
	var pr := RandomNumberGenerator.new() # the trees stay where they are from match to match
	pr.seed = 12
	var bridge := Vector3(LAKE.x + 2, 0, LAKE.y)
	a._box(Transform3D.IDENTITY, bridge + Vector3(0, Y + 0.25, 0), Vector3(3.2, 0.3, 46), 30)
	for s in [-1, 1]:
		a._box(Transform3D.IDENTITY, bridge + Vector3(s * 1.6, Y + 0.85, 0), Vector3(0.2, 0.95, 34), 30)
		var t := Basis(Vector3.RIGHT, s * 0.16)
		a.solids.append(Transform3D(t * Basis.from_scale(Vector3(3.2, 0.3, 6)), bridge + Vector3(0, Y - 0.2, s * 25.6)))
		a.ramps.append(a.solids[-1])
	_house(a, Vector3(25, a.height(25, -140), -140), -PI / 2, 9.0, 12.0, 1, 30)
	for i in 400:
		var p := Vector3(pr.randf_range(-68, 40), 0, pr.randf_range(-196, -96))
		p.y = a.height(p.x, p.z)
		if p.y < 1.6 or edge(p.x, p.z) > 198 or path(p.x, p.z) < 2.6: continue
		if a.greens.any(func(g): return Vector2(g[0].x - p.x, g[0].z - p.z).length() < 6.2) or Vector2(p.x - 25, p.z + 140).length() < 13 or absf(p.x - bridge.x) < 3 and absf(p.z - bridge.z) < 30: continue
		tree(a, p - Vector3(0, 0.1, 0), pr.randf_range(7.5, 12.5), 1 if pr.randf() < 0.16 else 0)
	for i in 14: # grey outcrops
		var p := Vector3(pr.randf_range(-62, 36), 0, pr.randf_range(-188, -102))
		p.y = a.height(p.x, p.z)
		if p.y < 2.2 or path(p.x, p.z) < 4.0 or Vector2(p.x - 25, p.z + 140).length() < 13: continue
		var s := pr.randf_range(1.8, 3.8)
		a.rocks.append(Transform3D(Basis(Vector3.UP, pr.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3(0, 0.18 * s, 0)))
		a.block(p.x, p.z, s, s)
	for i in 9:
		var p := Vector3(r.randf_range(-62, 36), 0, r.randf_range(-190, -100))
		p.y = a.height(p.x, p.z)
		if p.y > 1.5: a.loot_spots.append(p)

static func path(x: float, z: float) -> float: # distance to the park's winding paths
	var l := absf(Vector2((x - LAKE.x) / 1.5, z - LAKE.y).length() - 27.0)
	return minf(l, minf(absf(x - LAKE.x - 2 - sin(z * 0.07) * 9.0 * smoothstep(24.0, 34.0, absf(z - LAKE.y))), absf(z + 108 + sin(x * 0.08) * 5.0)))

static func _clear(a: Arena, p: Vector3, room: float) -> bool: # not in a doorway, a building or the river
	if edge(p.x, p.z) > 199: return false
	for h in a.houses:
		for d: Transform3D in h.doors: if (d * Vector3(0, 0, 1.2)).distance_to(p) < room + 1.4: return false
	for h in a.halls:
		var q: Vector3 = p - h[0].origin
		if absf(q.x) < h[1] / 2 + 1.0 and absf(q.z) < h[2] / 2 + 1.0: return false
		for d: Transform3D in h[5]: if d.origin.distance_to(p) < room + 3.4: return false
	return a.open(p.x, p.z) and a.open(p.x + room, p.z) and a.open(p.x - room, p.z) and a.open(p.x, p.z + room) and a.open(p.x, p.z - room)

static func _streets(a: Arena) -> void:
	var r := a.rng
	var corner := func(v: float, list: Array) -> float: # distance to the nearest crossing
		var best := 99.0
		for q in list: best = minf(best, absf(q - v))
		return best
	var spots: Array = [] # [position, heading]
	for x in AVENUES:
		if x == -10.0 or x == 50.0 or x == -78.0 or x == 104.0 or x == -138.0 or x == 156.0:
			var z := -190.0
			while z < 190.0:
				for s in [-1, 1]:
					var in_park: bool = x == -10.0 and z < -90.0
					if corner.call(z, STREETS) > 9.5 and not in_park and r.randf() < 0.36: spots.append([Vector3(x + s * 3.3, Y, z), 0.0 if s > 0 else PI])
				z += 6.2
	for k in STREETS.size():
		var x := -185.0
		while x < 185.0:
			for s in [-1, 1]:
				if STREETS[k] < -90 and x > -78 and x < 50: continue
				if corner.call(x, AVENUES) > 10.5 and absf(x - broadway(STREETS[k])) > 12 and r.randf() < 0.13: spots.append([Vector3(x, Y, STREETS[k] + s * (WIDE[k] - 3.6)), PI / 2 * s])
			x += 6.2
	for z in range(-76, 190, 7): if corner.call(float(z), STREETS) > 9.0 and r.randf() < 0.4: spots.append([Vector3(broadway(z) + (3.0 if z % 2 else -3.0), Y, z), atan2(-(broadway(z - 1.0) - broadway(z)), 1.0) + (PI if z % 2 else 0.0)])
	for q in spots:
		if absf(q[0].x - Rail.LINES[1].x) < 6.0 and a.legs.any(func(z): return absf(z - q[0].z) < 2.6 if r.randf() < 0.5 else false): continue
		if not _clear(a, q[0], 2.0) or a.rides.size() >= 86: continue
		var bus := r.randf() < 0.07 and absf(q[0].x - Rail.LINES[1].x) > 8.0
		var t := Transform3D(Basis(Vector3.UP, q[1] + r.randf_range(-0.04, 0.04)), q[0])
		var tint := r.randi()
		a.rides.append([t, Cars.BUS if bus else [0, 0, 0, 0, 0, 0, 2, 2, 3, 4][posmod(tint, 10)], tint])
		if bus:
			a.block(q[0].x, q[0].z, 3.0 if absf(t.basis.x.x) > 0.7 else 9.6, 9.6 if absf(t.basis.x.x) > 0.7 else 3.0)
		else:
			a.block(q[0].x, q[0].z, 2.0 if absf(t.basis.x.x) > 0.7 else 4.5, 4.5 if absf(t.basis.x.x) > 0.7 else 2.0)
			if r.randf() < 0.10: a.loot_spots.append(q[0] + t.basis * Vector3(1.9 * signf(r.randf() - 0.5), 0, 0))
	# pavements: trees, stands, planters, stairs down to the trains
	var walk: Array = []
	for x in AVENUES:
		for i in 60: walk.append([Vector3(x + (5.5 if i % 2 else -5.5), Y, -192 + i * 6.5), 0.0 if i % 2 else PI])
	for k in STREETS.size():
		for i in 58: walk.append([Vector3(-188 + i * 6.6, Y, STREETS[k] + (WIDE[k] - 1.3) * (1 if i % 2 else -1)), PI / 2])
	var n := 0
	for q in walk:
		var p: Vector3 = q[0]
		if PARK.has_point(Vector2(p.x, p.z)) or corner.call(p.x, AVENUES) < 9.0 and corner.call(p.z, STREETS) < 9.0: continue
		if absf(p.x - broadway(p.z)) < 9.0 and p.z > -90 or not _clear(a, p, 0.9): continue
		n += 1
		var t := Transform3D(Basis(Vector3.UP, q[1]), p)
		var roll := r.randf()
		if absf(p.x - Rail.LINES[1].x) < 7.0 and p.z > Rail.STOPS[0] - 21.0 and p.z < Rail.STOPS[3] + 19.0: # under the elevated line
			if roll < 0.44 or a.legs.any(func(z): return absf(z - p.z) < 1.9): continue
		if absf(p.x - Rail.LINES[0].x) < 8.0 and Rail.STOPS.any(func(z): return absf(absf(p.z - z) - Rail.HALL - 6.8) < 5.6): continue # stairs to the trains
		if roll < 0.44: tree(a, p, r.randf_range(5.5, 8.0), 1 if n % 7 == 0 else 0)
		elif roll < 0.53: thing(a, "planter", t, Vector3(0.9, 0.85, 2.4))
		elif roll < 0.59:
			thing(a, "stand", t, Vector3(1.5, 2.4, 2.6))
			if r.randf() < 0.8: a.folk.append([t * Transform3D(Basis(Vector3.UP, PI / 2), Vector3(-1.05, 0, r.randf_range(-0.8, 0.8))), "Idle_Talking", "clerk", r.randi()])
		elif roll < 0.65:
			thing(a, "cart", t, Vector3(0.9, 1.2, 1.9))
			a.folk.append([t * Transform3D(Basis(Vector3.UP, -PI / 2), Vector3(0.78, 0, 0.2)), "Wipe", "cook", r.randi()])
		elif roll < 0.69: thing(a, "planter", t, Vector3(0.9, 0.85, 2.4))
		elif roll < 0.75: thing(a, "bench", t, Vector3(0.6, 0.5, 1.9))
		elif roll < 0.78: a.loot_spots.append(p)
		elif roll < 0.86: a.folk.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU), p), "Sweep", "cleaner", r.randi()])
		elif roll < 0.885: a.folk.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU), p), "Hold", "cleaner", r.randi()])
		elif roll < 0.99: a.folk.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU), p), "Idle_Talking" if r.randf() < 0.5 else "Idle", "shopper" if r.randf() < 0.5 else "commuter", r.randi()])
	for x in [AVENUES[0], AVENUES[1], AVENUES[2], AVENUES[4]]: # people with deliveries, up and down close to the house fronts
		for k in range(1, STREETS.size() - 1):
			for s in [-1, 1]: if r.randf() < 0.45 and not (k == 4 and x == AVENUES[4]) and not PARK.has_point(Vector2(x + s * 6.3, STREETS[k] + 20)):
				a.folk.append([Transform3D(Basis(Vector3.UP, PI), Vector3(x + s * 6.3, Y, STREETS[k] + 9.0)), "Push", "cleaner", r.randi(), 20.0])
	for i in AVENUES.size(): # lamps and street signs on the corners
		for k in STREETS.size():
			for s in [[-1, -1], [1, 1]]:
				var p := Vector3(AVENUES[i] + s[0] * 5.2, Y, STREETS[k] + s[1] * (WIDE[k] - 0.8))
				if PARK.has_point(Vector2(p.x, p.z)) or absf(p.x - broadway(p.z)) < 5.0 or not a.open(p.x, p.z) or edge(p.x, p.z) > 200: continue
				a.posts.append([p, i, k, s[0]])
				a.rounds_.append([p, 0.09, 6.0])
