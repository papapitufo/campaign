class_name Arena
extends Node3D
# The whole map from one seed: heights, colliders, loot spots. The server builds only this;
# the client adds visuals on top (client/scenery.gd).
const STEP := 2.0
const N := int(Rules.HALF * 2 / STEP) + 1
var rng := RandomNumberGenerator.new()
var heights := PackedFloat32Array()
var hills: Array[Vector4] = [] # x, z, height, radius
var boxes: Array = [] # [Transform3D with scale, material index]
var rocks: Array = [] # Transform3D
var ships: Array = [] # [Transform3D, variant]
var trees: Array = [] # [base, height, trunk radius]
var spires: Array = [] # [Transform3D, height, radius]
var houses: Array = [] # enterable buildings, see Buildings.house
var sheds: Array = [] # [Transform3D, width, depth, height]
var windows: Array = [] # [Transform3D facing out, closed?]
var stairs: Array = [] # foot of each flight
var ramps: Array = []
var solids: Array = [] # colliders drawn some other way: Transform3D with scale
var furniture: Array = [] # [Transform3D on the floor, size (long side Z), kind, random]: shelf, desk, crate, locker
var tanks: Array = [] # [base, radius, height]
var barrels: Array = [] # Transform3D
var barriers: Array = [] # Transform3D
var haulers: Array = [] # Transform3D
var masts: Array = [] # base of each relay mast
var sites: Array = [] # [x, z, ground height, kind]
var roads: Array = [] # [from Vector2, to Vector2]
var inside: Array = [] # [loot position, house index]; these keep their own height
var doorways: Array = [] # where a real door hangs: [frame at its foot, +Z out of the building; width, height, kind], see client/doors.gd
var doors: Array = [] # the same, once built: {o, wide, high, kind, state, body}; state 0 shut, 1 swung towards -Z, 2 towards +Z
var door_map := {} # map square of 8 m -> numbers of the doors in or beside it
var ladders: Array = [] # [foot, +Z pointing away from the wall; height of the ledge at the top]
var decks: Array = [] # [Transform3D with scale] walkways between blocks
# the city only
var map := 0 # 0 the harbour, 1 Meridian
var drop := 95.0 # height players glide in from
var towers: Array = [] # [foot, size, facade style, has a finished roof]
var crowns: Array = [] # [what, where]
var halls: Array = [] # [Transform3D, width, depth, height, skin, arches]
var arches: Array = [] # [Transform3D, width, height]
var things: Array = [] # [kind, Transform3D, size]
var greens: Array = [] # [foot, height, kind (0 park, 1 cherry, 2 walkway, 3 plane, 4 locust, 5 street cherry), way it faces]
var bushes: Array = [] # [foot, size, look]: high enough to crouch behind; bots lose sight of whoever does
var rides: Array = [] # where cars stand at the start: [Transform3D, kind, random]
var cars := Cars.new()
var folk: Array = [] # townsfolk, who only stand about: [Transform3D, what they do, trade, random]
var posts: Array = [] # [foot, avenue, street, side]
var rounds_: Array = [] # upright cylinders: [foot, radius, height]
var nav: AStarGrid2D # street routing for bots; none on the open harbour map
var rail: Rail # trains; none at the harbour
var holes := {} # corners of the ground grid that are left out: stairs go down there
var patches: Array = [] # pavement put back around them: [x0, x1, z0, z1]
var stairs_rail: Array = [] # [foot, head, on the elevated line?]
var legs: Array = [] # where the elevated line stands
const CELL := 2.0
const YARD := Vector2(41, 48) # half-size of the harbour district
const YARD_H := 3.4
const FLAT := 25.0 # radius of level ground at each settlement
const CROWN := 15.0 # height of the levelled top of the highest hill
var loot_spots: Array[Vector3] = []
var taken: Array[Vector3] = [] # x, z, radius

func build(sd: int) -> void:
	rng.seed = sd
	if map == 1:
		nav = AStarGrid2D.new()
		var n := int(Rules.HALF / CELL)
		nav.region = Rect2i(-n, -n, n * 2, n * 2)
		nav.cell_size = Vector2(CELL, CELL)
		nav.offset = Vector2(CELL, CELL) / 2
		nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		nav.update()
		City.build(self)
		_collide()
		return
	var noise := FastNoiseLite.new()
	noise.seed = sd
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var turn := rng.randf() * TAU
	for i in 4:
		var a := turn + i * TAU / 4 + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(102 if i == 0 else 70, 135) # the station hill keeps clear of the harbour
		hills.append(Vector4(cos(a) * r, sin(a) * r, [15.5, 10.0, 8.5, 6.5][i], [58, 50, 44, 40][i]))
	var mix := [0, 1, 2, 3]
	for i in 4: mix.append(mix.pop_at(rng.randi() % (4 - i)))
	for i in 4: # a settlement in each gap between hills, joined to the harbour by a road
		var a := turn + (i + 0.5) * TAU / 4 + rng.randf_range(-0.12, 0.12)
		var c := Vector2(cos(a), sin(a)) * rng.randf_range(122, 142)
		sites.append([c.x, c.y, rng.randf_range(2.6, 4.2), mix[i]])
		roads.append([Vector2(clampf(c.x, -YARD.x + 6, YARD.x - 6), clampf(c.y, -YARD.y + 6, YARD.y - 6)), c])
	heights.resize(N * N)
	for j in N:
		for i in N:
			var x := i * STEP - Rules.HALF
			var z := j * STEP - Rules.HALF
			var h := 2.0 + noise.get_noise_2d(x, z) * 3.2
			var top := 0.0
			for k in hills:
				var d := Vector2(x - k.x, z - k.y).length() / k.w
				top = maxf(top, k.z * exp(-d * d * 1.6))
			h += top
			var here := Vector2(x, z)
			for q in roads: # roads are graded: never steep across
				var g := Geometry2D.get_closest_point_to_segment(here, q[0], q[1]).distance_to(here)
				if g < 9.0: h = lerpf(minf(h, 6.5), h, smoothstep(2.5, 9.0, g))
			for q in sites: h = lerpf(q[2], h, smoothstep(FLAT, FLAT + 14.0, here.distance_to(Vector2(q[0], q[1]))))
			h = lerpf(CROWN, h, smoothstep(13.0, 25.0, here.distance_to(Vector2(hills[0].x, hills[0].y))))
			h = lerpf(YARD_H, h, smoothstep(0.0, 22.0, yard_gap(x, z)))
			h = lerpf(h, -3.0, smoothstep(Rules.HALF * 0.82, Rules.HALF, Vector2(x, z).length()))
			heights[j * N + i] = h
	_place()
	var clear := func(t: Transform3D, room: float) -> bool: # nothing parked in front of a door
		for h in houses:
			for d: Transform3D in h.doors:
				if (d * Vector3(0, 0, 1.4)).distance_to(t.origin) < room: return false
		return true
	barrels = barrels.filter(clear.bind(1.7))
	barriers = barriers.filter(clear.bind(2.4))
	haulers = haulers.filter(clear.bind(5.0))
	var cr := RandomNumberGenerator.new() # a few cars still run here: two beside every road
	cr.seed = sd + 77
	for q in roads:
		for part in [0.42, 0.78]:
			var g: Vector2 = q[0].lerp(q[1], part)
			var way: Vector2 = (q[1] - q[0]).normalized()
			g += way.orthogonal() * (2.2 if part < 0.5 else -2.2)
			var spot := Vector3(g.x, height(g.x, g.y), g.y)
			if spot.y < 1.0 or yard_gap(g.x, g.y) < 5.0 or not clear.call(Transform3D(Basis.IDENTITY, spot), 5.0): continue
			if haulers.any(func(h): return h.origin.distance_to(spot) < 7.5) or barriers.any(func(h): return h.origin.distance_to(spot) < 4.0) or barrels.any(func(h): return h.origin.distance_to(spot) < 3.5): continue
			if boxes.any(func(h): return h[0].origin.distance_to(spot) < 3.0 + h[0].basis.get_scale().length() / 2): continue
			var tilt := atan2(height(g.x + way.x * 1.4, g.y + way.y * 1.4) - height(g.x - way.x * 1.4, g.y - way.y * 1.4), 2.8)
			rides.append([Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.y)) * Basis(Vector3.RIGHT, tilt), spot), [Cars.SUV, Cars.VAN, Cars.SUV, Cars.SEDAN][cr.randi() % 4], cr.randi()])
	_collide()

# Distance outside the district, 0 within it
static func yard_gap(x: float, z: float) -> float:
	return Vector2(maxf(absf(x) - YARD.x, 0), maxf(absf(z) - YARD.y, 0)).length()

func height(x: float, z: float) -> float:
	var fx := clampf((x + Rules.HALF) / STEP, 0, N - 1.001)
	var fz := clampf((z + Rules.HALF) / STEP, 0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	return lerpf(lerpf(heights[j * N + i], heights[j * N + i + 1], fx - i), lerpf(heights[(j + 1) * N + i], heights[(j + 1) * N + i + 1], fx - i), fz - j)

func _spot(radius: float, reach := 195.0) -> Vector3:
	for t in 60:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * reach
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = height(p.x, p.z)
		var ok := p.y > 0.6
		for q in taken: ok = ok and Vector2(q.x - p.x, q.y - p.z).length() > q.z + radius
		var slope := absf(height(p.x + radius, p.z) - height(p.x - radius, p.z)) + absf(height(p.x, p.z + radius) - height(p.x, p.z - radius))
		if ok and slope < radius * 0.55:
			taken.append(Vector3(p.x, p.z, radius))
			return p
	return Vector3.INF

func _box(base: Transform3D, at: Vector3, size: Vector3, mat: int) -> void:
	boxes.append([base * Transform3D(Basis.from_scale(size), at), mat])

func indoor(p: Vector3, house: int) -> void:
	loot_spots.append(p)
	inside.append([p, house])

func _yard() -> void:
	taken.append(Vector3(0, 0, 64))
	var plan := {}
	for c in 4:
		for r in 5:
			if rng.randf() < 0.80: plan[Vector2i(c, r)] = [rng.randf_range(9.2, 10.4), rng.randf_range(12.0, 13.4), [2, 3, 3, 3, 4][rng.randi() % 5]]
	var links := {}
	for k: Vector2i in plan: # walkways between neighbouring roofs of the same height
		var e := k + Vector2i(1, 0)
		if not plan.has(e) or plan[e][2] != plan[k][2] or rng.randf() < 0.25: continue
		links.get_or_add(k, []).append([1.0, 4.2])
		links.get_or_add(e, []).append([-1.0, 4.2])
		var x0: float = -28.5 + k.x * 19 + plan[k][0] / 2
		var x1: float = -28.5 + e.x * 19 - plan[e][0] / 2
		decks.append(Transform3D(Basis.from_scale(Vector3(x1 - x0 + 0.5, 0.25, 2.2)), Vector3((x0 + x1) / 2, YARD_H + plan[k][2] * Buildings.H - 0.12, -38 + k.y * 19 + 4.2)))
	for c in 4:
		for r in 5:
			var at := Vector3(-28.5 + c * 19, YARD_H, -38 + r * 19)
			var k := Vector2i(c, r)
			if not plan.has(k): # open yard with cargo to hide behind
				for j in 3:
					var t := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), at + Vector3(-3 + j * 3.1, 0, rng.randf_range(-3, 3)))
					_box(t, Vector3(0, 1.22, 0), Vector3(2.45, 2.5, 6.2), 2)
					if j == 1 and rng.randf() < 0.6: _box(t, Vector3(0.2, 3.7, 0.3), Vector3(2.45, 2.45, 6.2), 2)
				for j in 2: loot_spots.append(at + Vector3(-4.8 + j * 9.6, 0, 5.2))
				continue
			Buildings.house(self, Transform3D(Basis.IDENTITY, at), plan[k][0], plan[k][1], plan[k][2], 10 + rng.randi() % 3, links.get(k, []))
			if rng.randf() < 0.4: loot_spots.append(at + Vector3(7.0, 0, rng.randf_range(-4, 4)))
	for i in 12: barriers.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3) + (PI / 2 if i % 2 else 0.0)), Vector3([-19, 0, 19][i % 3] + rng.randf_range(-2.6, 2.6), YARD_H, rng.randf_range(-44, 44))))
	for i in 5: haulers.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.12, 0.12) + PI * (i % 2)), Vector3([-19, 0, 19][i % 3] + (2.0 if i % 2 else -2.0), YARD_H, -34 + i * 16 + rng.randf_range(-3, 3))))
	for i in 14: _barrels(Vector3(-28.5 + (rng.randi() % 4) * 19 + (6.0 if i % 2 else -6.2), YARD_H, rng.randf_range(-44, 44)))

func _barrels(p: Vector3) -> void:
	for k in rng.randi_range(1, 4):
		var q := p + Vector3((k % 2) * 0.68 + rng.randf_range(-0.05, 0.05), 0, (k / 2) * 0.68)
		q.y = height(q.x, q.z) if yard_gap(p.x, p.z) > 0 else YARD_H
		barrels.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q))

func _site(c: Vector3, kind: int) -> void:
	taken.append(Vector3(c.x, c.z, FLAT + 2))
	var way := atan2(-c.x, -c.z) # faces the harbour
	var t := Transform3D(Basis(Vector3.UP, way), c)
	match kind:
		0: # cargo terminal: stacked rows with lanes between
			for x in 4:
				for z in 3:
					if rng.randf() < 0.14: continue
					var b := t * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.04, 0.04)), Vector3(-12.5 + x * 6.2 + (1.4 if z == 1 else 0.0), 0, -13 + z * 9.5))
					var n: int = [1, 2, 2, 3][rng.randi() % 4]
					for y in n: _box(b, Vector3(rng.randf_range(-0.1, 0.1), 1.22 + y * 2.47, 0), Vector3(2.45, 2.45, 6.2), 2)
			for q in [Vector3(-9.4, 0, -8), Vector3(-3.2, 0, 1.5), Vector3(3.0, 0, -8), Vector3(9, 0, 1.5), Vector3(0, 0, 13)]: loot_spots.append(t * q)
			Buildings.house(self, t * Transform3D(Basis.IDENTITY, Vector3(14.5, 0, 5)), 8.6, 11.5, 2, 12)
			haulers.append(t * Transform3D(Basis(Vector3.UP, 0.3), Vector3(-6, 0, 16)))
		1: # tank farm
			for k in 4:
				var p := t * Vector3([-11, 0.5, -11, 0.5][k], 0, [-11, -11, 1.5, 1.5][k])
				tanks.append([p, 4.3, 7.4 if k % 3 else 5.6])
				var turn := Basis(Vector3.UP, (tanks.size() - 1) * 1.3) # matches the drawn ladder
				ladders.append([Transform3D(turn, p + turn * Vector3(0, 0, 4.42)), tanks[-1][2]])
				loot_spots.append(p + t.basis * Vector3(5.8, 0, 3.5))
			Buildings.house(self, t * Transform3D(Basis.IDENTITY, Vector3(14, 0, -2)), 8.8, 11.8, 2, 11)
			_box(t, Vector3(-5.2, 0.55, 9.5), Vector3(17, 1.1, 0.4), 11)
			for k in 4: _barrels(t * Vector3(-13 + k * 4.5, 0, 11.5))
		2:
			Buildings.hangar(self, t * Transform3D(Basis.IDENTITY, Vector3(-4, 0, 0)))
			Buildings.house(self, t * Transform3D(Basis(Vector3.UP, 0.0), Vector3(14.5, 0, 6)), 8.6, 11.5, 1, 10)
			haulers.append(t * Transform3D(Basis(Vector3.UP, 0.1), Vector3(13, 0, -8)))
			for k in 3: _barrels(t * Vector3(8, 0, -13 + k * 6))
		3: # workers' quarter around a yard
			for k in 4:
				var q := Transform3D(Basis(Vector3.UP, [0.0, PI, 0.06, PI - 0.05][k]), Vector3([-11.5, 11.5, -11, 12][k], 0, [-9, -8, 8, 9][k]))
				Buildings.house(self, t * q, rng.randf_range(8.6, 9.4), rng.randf_range(11.5, 12.4), rng.randi_range(1, 3), 10 + k % 3)
			for k in 3: _barrels(t * Vector3(-3 + k * 3, 0, -5 + k * 5))
			for k in 2: loot_spots.append(t * Vector3(0, 0, -7 + k * 13))

func _place() -> void:
	_yard()
	for q in sites: _site(Vector3(q[0], q[2], q[1]), q[3])
	var crown := Vector3(hills[0].x, CROWN, hills[0].y)
	taken.append(Vector3(crown.x, crown.z, 12))
	Buildings.house(self, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), crown), 8.8, 11.6, 2, 10)
	masts.append(crown + (houses[-1].t as Transform3D).basis * Vector3(7.4, 0, 0))
	for q in roads: # lamps and wreckage along the road, and nothing else on it
		var long: float = q[0].distance_to(q[1])
		var dir: Vector2 = (q[1] - q[0]) / long
		var x := 12.0
		var side := 1.0
		while x < long - FLAT:
			var g: Vector2 = q[0] + dir * x
			taken.append(Vector3(g.x, g.y, 4.5))
			var p: Vector2 = g + Vector2(-dir.y, dir.x) * side * 5.2
			if yard_gap(p.x, p.y) > 4.0 and int(x) % 24 == 0:
				trees.append([Vector3(p.x, height(p.x, p.y), p.y), 7.5, 0.30])
				side = -side
			if yard_gap(g.x, g.y) > 10.0 and rng.randf() < 0.22: haulers.append(Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y) + rng.randf_range(-0.5, 0.5)), Vector3(g.x, height(g.x, g.y), g.y)))
			elif yard_gap(g.x, g.y) > 6.0 and rng.randf() < 0.3: barriers.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(g.x, height(g.x, g.y), g.y)))
			x += 6.0
	for i in 2:
		var p := _spot(17)
		if p == Vector3.INF: continue
		ships.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(0.10, 0.26) * (1 if i % 2 else -1), rng.randf() * TAU, 0)), p + Vector3(0, 0.6, 0)), i % 2])
		for k in 3:
			var a := rng.randf() * TAU
			loot_spots.append(p + Vector3(cos(a), 0, sin(a)) * 13)
	# one lookout on each hill, then huts everywhere
	for i in 20:
		var p: Vector3
		if i > 0 and i < hills.size():
			var hx := hills[i].x + rng.randf_range(-6, 6)
			var hz := hills[i].y + rng.randf_range(-6, 6)
			p = Vector3(hx, height(hx, hz), hz)
			taken.append(Vector3(hx, hz, 6))
		else: p = _spot(5.5)
		if p == Vector3.INF: continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)
		var m := rng.randi() % 2
		_box(t, Vector3(0, 0.5, -2.5), Vector3(6, 5, 0.18), m)
		_box(t, Vector3(3, 0.5, 0), Vector3(0.18, 5, 5), m)
		_box(t, Vector3(-3, -0.4, 0), Vector3(0.18, 3.0, 5), m) # window side
		_box(t, Vector3(-3, 2.7, 0), Vector3(0.18, 0.6, 5), m)
		_box(t, Vector3(-1.95, 0.5, 2.5), Vector3(2.1, 5, 0.18), m)
		_box(t, Vector3(1.95, 0.5, 2.5), Vector3(2.1, 5, 0.18), m)
		_box(t, Vector3(0, 2.75, 2.5), Vector3(1.8, 0.5, 0.18), m)
		_box(t, Vector3(0, 3.08, 0), Vector3(6.6, 0.16, 5.8), 1 - m)
		loot_spots.append(t * Vector3(1.6, 0, -1.2))
		loot_spots.append(t * Vector3(-1.6, 0, -1.0))
	for i in 46: # loose barricades and crate stacks
		var p := _spot(2.6)
		if p == Vector3.INF: continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)
		if i % 3 == 0:
			_box(t, Vector3(0, 0.3, 0), Vector3(4.2, 2.4, 0.22), 0)
		else:
			_box(t, Vector3(0, 0.4, 0), Vector3(1.5, 1.8, 1.5), 1)
			_box(t, Vector3(1.6, 0.1, 0.2), Vector3(1.3, 1.6, 1.3), 1)
			if i % 3 == 1: _box(t, Vector3(0.2, 1.8, 0), Vector3(1.1, 1.0, 1.1), 1)
		if i % 4 == 0: loot_spots.append(t * Vector3(0, 0, 1.7))
	for i in 60:
		var s := rng.randf_range(1.6, 4.2)
		var p := _spot(s * 1.1)
		if p == Vector3.INF: continue
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3(0, 0.12 * s, 0)))
	for i in 34:
		var p := _spot(1.4)
		if p == Vector3.INF: continue
		trees.append([p, rng.randf_range(7, 14), rng.randf_range(0.28, 0.5)])
	for i in 26:
		var p := _spot(1.8)
		if p == Vector3.INF: continue
		for k in rng.randi_range(2, 4):
			var h := rng.randf_range(1.6, 5.0) / (1.0 + k * 0.35)
			var tip := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
			spires.append([Transform3D(tip, p + Vector3(rng.randf_range(-0.8, 0.8), -0.3, rng.randf_range(-0.8, 0.8))), h, h * 0.13 + 0.12])

func _collide() -> void:
	var body := StaticBody3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = N
	hm.map_depth = N
	var data := heights.duplicate()
	for i in data.size(): data[i] /= STEP
	for q: Vector2i in holes: data[q.y * N + q.x] = NAN
	hm.map_data = data
	_shape(body, hm, Transform3D(Basis.from_scale(Vector3.ONE * STEP), Vector3.ZERO))
	for b in boxes:
		var bs := BoxShape3D.new()
		var t: Transform3D = b[0]
		bs.size = t.basis.get_scale()
		_shape(body, bs, Transform3D(t.basis.orthonormalized(), t.origin))
	add_child(body)
	body = StaticBody3D.new()
	for t: Transform3D in solids:
		var bs := BoxShape3D.new()
		bs.size = t.basis.get_scale()
		_shape(body, bs, Transform3D(t.basis.orthonormalized(), t.origin))
	add_child(body)
	body = StaticBody3D.new() # a second and a third: one body can only hold so many shapes
	for t in rounds_: _tube(body, t[0] + Vector3(0, t[2] / 2, 0), t[1], t[2])
	for t in tanks: _tube(body, t[0] + Vector3(0, t[2] / 2 - 0.3, 0), t[1], t[2] + 0.6)
	for t: Transform3D in barrels: _tube(body, t.origin + Vector3(0, 0.44, 0), 0.31, 0.88)
	for t: Vector3 in masts: _tube(body, t + Vector3(0, 13, 0), 0.7, 27)
	for t: Transform3D in barriers: _block(body, t, Vector3(0, 0.42, 0), Vector3(2.0, 0.86, 0.5))
	for t: Transform3D in haulers:
		_block(body, t, Vector3(0, 1.45, -2.55), Vector3(2.3, 2.3, 1.9))
		_block(body, t, Vector3(0, 0.95, 1.0), Vector3(2.3, 0.7, 5.0))
		_block(body, t, Vector3(0, 1.75, 1.9), Vector3(2.0, 1.0, 2.6))
	for d: Transform3D in decks:
		var bs := BoxShape3D.new()
		bs.size = d.basis.get_scale()
		_shape(body, bs, Transform3D(Basis.IDENTITY, d.origin))
	for s in ships:
		var bs := BoxShape3D.new()
		var t: Transform3D = s[0]
		bs.size = Vector3(28, 7.4, 6.4)
		_shape(body, bs, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0)))
	var rock := _mesh_points("res://assets/models/namaqualand_boulder_02/namaqualand_boulder_02.gltf")
	for r: Transform3D in rocks:
		var cv := ConvexPolygonShape3D.new()
		var s := r.basis.get_scale().x
		var pts := PackedVector3Array()
		for p in rock: pts.append(p * s)
		cv.points = pts
		_shape(body, cv, Transform3D(r.basis.orthonormalized(), r.origin))
	for t in trees:
		var cy := CylinderShape3D.new()
		cy.radius = t[2]
		cy.height = t[1]
		_shape(body, cy, Transform3D(Basis.IDENTITY, t[0] + Vector3(0, t[1] / 2 - 0.5, 0)))
	for s in spires:
		var cy := CylinderShape3D.new()
		cy.radius = s[2] * 0.85
		cy.height = s[1]
		_shape(body, cy, s[0] * Transform3D(Basis.IDENTITY, Vector3(0, s[1] / 2, 0)))
	add_child(body)
	for q in doorways: # every door is a body of its own, there only while it is shut
		var db := StaticBody3D.new()
		var ds := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(q[1], q[2], 0.09)
		ds.shape = box
		ds.position.y = q[2] / 2
		db.add_child(ds)
		db.transform = q[0]
		db.set_meta("door", doors.size())
		add_child(db)
		doors.append({"o": q[0], "wide": q[1], "high": q[2], "kind": q[3], "state": 0, "body": db})
		var spots := {}
		for x in [-3.3, 3.3]: for z in [-3.3, 3.3]: spots[Vector2i(floori((db.position.x + x) / 8.0), floori((db.position.z + z) / 8.0))] = true
		for k in spots: door_map.get_or_add(k, []).append(doors.size() - 1)
	for q in rides: cars.add(self, q[0], q[1], q[2])

func _tube(body: StaticBody3D, at: Vector3, r: float, h: float) -> void:
	var cy := CylinderShape3D.new()
	cy.radius = r
	cy.height = h
	_shape(body, cy, Transform3D(Basis.IDENTITY, at))

func _block(body: StaticBody3D, t: Transform3D, at: Vector3, size: Vector3) -> void:
	var bs := BoxShape3D.new()
	bs.size = size
	_shape(body, bs, t * Transform3D(Basis.IDENTITY, at))

func _shape(body: StaticBody3D, sh: Shape3D, t: Transform3D) -> void:
	var o := body.create_shape_owner(body)
	body.shape_owner_set_transform(o, t)
	body.shape_owner_add_shape(o, sh)

func set_door(i: int, state: int) -> void:
	doors[i].state = state
	doors[i].body.collision_layer = 1 if state == 0 else 0

# The door a robot here, looking this way, would open or shut: [number, distance], or [-1, INF]
func door_near(p: Vector3, yaw: float) -> Array:
	var best := [-1, INF]
	for i in door_map.get(Vector2i(floori(p.x / 8.0), floori(p.z / 8.0)), []):
		var d: Dictionary = doors[i]
		var o: Transform3D = d.o
		if absf(p.x - o.origin.x) > 3.2 or absf(p.z - o.origin.z) > 3.2 or absf(p.y - o.origin.y) > 1.2: continue
		var q := (p - o.origin) * o.basis
		if absf(q.z) < 0.25: continue # standing in it
		var to := Vector2(clampf(q.x, -d.wide * 0.3, d.wide * 0.3) - q.x, -q.z)
		var far := to.length()
		if far > 1.9 or far >= best[1]: continue
		var way := Vector3(-sin(yaw), 0, -cos(yaw)) * o.basis
		if to.normalized().dot(Vector2(way.x, way.z)) > 0.6: best = [i, far]
	return best

# What using it would do: the new state, or -1 while somebody stands in the way of shutting it
func door_next(i: int, p: Vector3, robots: Array) -> int:
	var d: Dictionary = doors[i]
	var inv: Transform3D = (d.o as Transform3D).affine_inverse()
	if d.state == 0: return 1 if (inv * p).z > 0 else 2
	for r: Vector3 in robots:
		var q := inv * r
		if absf(q.x) < d.wide / 2 + 0.36 and absf(q.z) < 0.46 and q.y > -1.9 and q.y < d.high: return -1
	return 0

# Below sea level but dry: only down in the subway
func dry(p: Vector3) -> bool: return rail != null and Rail.dug(p)

# Which building a point is in, or -1
func house_at(p: Vector3) -> int:
	for i in houses.size():
		var q: Vector3 = (houses[i].t as Transform3D).affine_inverse() * p
		if absf(q.x) < houses[i].w / 2 and absf(q.z) < houses[i].d / 2 and q.y > -1.0 and q.y < houses[i].get("tall", houses[i].floors * Buildings.H) - 0.5: return i
	return -1

# Walking points between two places, through doors where a building is in the way.
func route(from: Vector3, to: Vector3, to_house: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var here := house_at(from)
	if here >= 0 and here == to_house: return [to]
	if here >= 0: out.append_array(_door(here, to, true))
	var tail: Array[Vector3] = []
	if rail:
		if rail._here(from) >= 0 and rail._here(from) == rail._here(to): return [to]
		if here < 0: out.append_array(rail.way(from, to, true))
		if to_house < 0: tail = rail.way(to, from, false)
	if to_house >= 0: tail = _door(to_house, from, false)
	if nav: out.append_array(_streets(from if out.is_empty() else out[-1], to if tail.is_empty() else tail[0]))
	out.append_array(tail)
	out.append(to)
	return out

func _solid(t: Transform3D, at: Vector3, size: Vector3) -> void:
	solids.append(t * Transform3D(Basis.from_scale(size), at))

# Mark ground as taken, for routing and for placing things
func in_bush(p: Vector3) -> bool:
	for b in bushes: if absf(p.x - b[0].x) < 1.1 * b[1] and absf(p.z - b[0].z) < 1.1 * b[1]: return true
	return false

func block(x: float, z: float, w: float, d: float) -> void:
	nav.fill_solid_region(Rect2i(Vector2i(floori((x - w / 2 - 0.3) / CELL), floori((z - d / 2 - 0.3) / CELL)), Vector2i.ZERO).expand(Vector2i(ceili((x + w / 2 + 0.3) / CELL), ceili((z + d / 2 + 0.3) / CELL))))

func open(x: float, z: float) -> bool:
	if nav == null: return true
	var c := Vector2i(floori(x / CELL), floori(z / CELL))
	return nav.is_in_boundsv(c) and not nav.is_point_solid(c)

func _free(p: Vector3) -> Vector2i: # nearest open cell
	var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
	for r in 14:
		var best := Vector2i.MAX
		var near := INF
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r: continue
				var q := c + Vector2i(i, j)
				if nav.is_in_boundsv(q) and not nav.is_point_solid(q) and Vector2(q - c).length() < near:
					near = Vector2(q - c).length()
					best = q
		if best != Vector2i.MAX: return best
	return Vector2i.ZERO

func _streets(from: Vector3, to: Vector3) -> Array[Vector3]:
	var pts := nav.get_point_path(_free(from), _free(to), true)
	var out: Array[Vector3] = []
	var i := 0
	while i < pts.size() - 1: # skip ahead to the furthest point in a clear line
		var j := mini(i + 24, pts.size() - 1)
		while j > i + 1 and not _line(pts[i], pts[j]): j -= 1
		out.append(Vector3(pts[j].x, 0, pts[j].y))
		i = j
	return out

func _line(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b))
	var side := (b - a).normalized().orthogonal() * 0.5
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		if not open(p.x + side.x, p.y + side.y) or not open(p.x - side.x, p.y - side.y): return false
	return true

func _door(house: int, near: Vector3, leaving: bool) -> Array[Vector3]:
	var best: Transform3D = houses[house].doors[0]
	for d: Transform3D in houses[house].doors:
		if d.origin.distance_squared_to(near) < best.origin.distance_squared_to(near): best = d
	var pts: Array[Vector3] = [best * Vector3(0, 0, 1.7), best * Vector3(0, 0, -1.3)]
	if leaving: pts.reverse()
	return pts

static var _rock_cache := PackedVector3Array()
func _mesh_points(path: String) -> PackedVector3Array:
	if _rock_cache.is_empty():
		var n: Node = (load(path) as PackedScene).instantiate()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		_rock_cache = mi.mesh.create_convex_shape(true, true).points
		n.free()
	return _rock_cache
