class_name Rail
extends RefCounted
# Two railways through Meridian: a subway under 5 Avenue and an elevated line over 2 Avenue.
# Where every train is follows from the match clock alone, so nothing is sent about them. A robot aboard is moved by the
# clock of its own input, which makes riding exact on both sides; Pawn hands over to carry() and meet() below.
const Y := 3.0 # street
const STOPS := [-88.0, -8.0, 72.0, 152.0]
const STOP_NAMES := ["59 ST", "50 ST", "42 ST", "34 ST"]
const LINES := [{"x": 50.0, "floor": -3.0, "up": false, "name": "5 AV"}, {"x": 156.0, "floor": 10.0, "up": true, "name": "2 AV"}]
const HALL := 14.0 # half the length of a platform
const TRACK := 1.75 # middle of each track from the middle of the line
const BED := 1.1 # rails below the platform
const EDGE := 3.1 # where the platforms begin
const WIDE := 6.9 # where they end
const HALF_L := 13.0 # train
const HALF_W := 1.3
const ROOF := 2.5
const GATES := [-9.6, -3.4, 3.4, 9.6] # doors along a train
const GATE := 1.5
const LEG := 11.0 # seconds from stop to stop
const DWELL := 9.0
const LAP := 6 * (LEG + DWELL)
const STAIR := 5.6 # middle of the stairs from the middle of the line, underground
const STAIR_UP := 5.3 # and on the elevated line
const STEEP := 9.0 # how far the subway stairs run
const STEEP_UP := 10.5
var arena: Arena
var bodies: Array = [] # what stops bullets, one for each train
var exits: Array = [] # {line, stop, side, foot, top, out}
var spots: Array[Vector3] = [] # places to stand on the platforms

# ---------- the timetable ----------
# train n: 0, 1 underground, 2, 3 overhead. [z, speed along z, how far its doors are open, stop it is at or going to, heading]
static func at(n: int, t: float) -> Array:
	var u := fposmod(t + (60.0 if n % 2 else 0.0) + (10.0 if n > 1 else 0.0), LAP)
	var k := int(u / (LEG + DWELL))
	u -= k * (LEG + DWELL)
	var from := k if k < 3 else 6 - k
	var to := k + 1 if k < 3 else 5 - k
	if u < DWELL: return [STOPS[from], 0.0, clampf(minf((u - 0.5) / 0.8, (DWELL - 0.5 - u) / 0.8), 0, 1), from, signf(to - from)]
	var f := (u - DWELL) / LEG
	var gap: float = STOPS[to] - STOPS[from]
	return [STOPS[from] + gap * f * f * (3.0 - 2.0 * f), gap * 6.0 * f * (1.0 - f) / LEG, 0.0, to, signf(gap)]

static func side(n: int) -> float: return -1.0 if n % 2 == 0 else 1.0
static func mid(n: int) -> float: return LINES[n / 2].x + side(n) * TRACK
static func level(n: int) -> float: return LINES[n / 2].floor
static func where(n: int, t: float) -> Vector3: return Vector3(mid(n), level(n), at(n, t)[0])

# Under the street, where the sea does not reach
static func dug(p: Vector3) -> bool: return p.y < Y - 0.4 and absf(p.x - LINES[0].x) < 8.5 and p.z > STOPS[0] - 27.0 and p.z < STOPS[3] + 27.0

# Is there a way through the side of the train here, standing at lz along it?
static func _gate(lz: float, open: float) -> bool:
	if open < 0.55: return false
	for g in GATES: if absf(lz - g) < GATE / 2 - 0.22: return true
	return false

# ---------- robots ----------
# One step of somebody aboard: the train moves on, then they move inside it (or on its roof)
func carry(p: Pawn, t: float) -> void:
	var now := at(p.ride, t)
	p.position.z += now[0] - at(p.ride, p.ride_t)[0]
	p.ride_t = t
	var x := mid(p.ride)
	var fl := level(p.ride)
	var up := p.position.y > fl + ROOF - 0.4
	var low := fl + ROOF if up else fl
	p.position += p.velocity * Rules.DT
	p.grounded = false
	if p.position.y <= low + 0.001:
		p.position.y = low
		p.velocity.y = 0.0
		p.grounded = true
	var lx := p.position.x - x
	var lz: float = p.position.z - now[0]
	if up:
		if absf(lx) > HALF_W + 0.15 or absf(lz) > HALF_L + 0.15:
			p.velocity.z += now[1]
			p.ride = -1
		return
	p.position.y = minf(p.position.y, fl + ROOF - 1.95)
	var out := side(p.ride)
	if absf(lx) > 0.88:
		if lx * out > 0 and _gate(lz, now[2]):
			if absf(lx) > HALF_W + 0.32: p.ride = -1 # onto the platform
			return
		if absf(lx) > HALF_W and lx * out > 0: # caught by the doors: whichever side is nearer
			p.position.x = x + out * (HALF_W + 0.36)
			p.ride = -1
			return
		p.position.x = x + signf(lx) * 0.88
	p.position.z = now[0] + clampf(lz, -HALF_L + 0.5, HALF_L - 0.5)

# After a step on foot (or under a sail): trains are solid, can be boarded through open doors and landed on, and do not stop for anyone
func meet(p: Pawn, t: float) -> void:
	for n in 4:
		var lx := p.position.x - mid(n)
		if absf(lx) > HALF_W + 0.34: continue
		var fl := level(n)
		var ly := p.position.y - fl
		if ly < -BED - 0.6 or ly > ROOF + 0.4: continue
		var now := at(n, t)
		var lz: float = p.position.z - now[0]
		if absf(lz) > HALF_L + 0.34: continue
		if ly > ROOF - 0.55:
			if p.velocity.y <= 0.5 and ly < ROOF + 0.05 and absf(lx) < HALF_W + 0.1:
				p.ride = n
				p.ride_t = t
				p.position.y = fl + ROOF
				p.velocity = Vector3(p.velocity.x, 0, p.velocity.z)
				p.grounded = true
				p.gliding = false
			return
		var out := side(n)
		if ly > -0.3 and lx * out > 0.75 and absf(lz) < HALF_L:
			if _gate(lz, now[2]):
				if lx * out < HALF_W + 0.1:
					p.ride = n
					p.ride_t = t
					p.position.y = maxf(p.position.y, fl)
				return
			p.position.x = mid(n) + out * (HALF_W + 0.34)
			return
		if absf(now[1]) > 2.0:
			p.rammed = absf(now[1])
			return
		if absf(lz) > HALF_L - 0.6: p.position.z = now[0] + signf(lz) * (HALF_L + 0.34)
		else: p.position.x = mid(n) + signf(lx) * (HALF_W + 0.34)

# Where somebody aboard is at another moment than their own
static func seen(p: Pawn, t: float) -> Vector3:
	return p.position if p.ride < 0 else p.position + Vector3(0, 0, at(p.ride, t)[0] - at(p.ride, p.ride_t)[0])

func move(t: float) -> void: # the shells that stop bullets
	for n in bodies.size(): bodies[n].position = where(n, t)

# ---------- finding the way, for bots ----------
func _here(p: Vector3) -> int: # which line's platforms or tracks a point belongs to, or -1
	for i in 2:
		var l: Dictionary = LINES[i]
		if absf(p.x - l.x) < 7.3 and p.y > l.floor - 2.0 and p.y < l.floor + 2.0 and p.z > STOPS[0] - 26 and p.z < STOPS[3] + 26: return i
	return -1

func way(p: Vector3, near: Vector3, leaving: bool) -> Array[Vector3]: # between the street and a place on a platform
	var i := _here(p)
	var out: Array[Vector3] = []
	if i < 0: return out
	var best := {}
	var least := INF
	for e in exits:
		if e.line != i: continue
		var d: float = e.foot.distance_to(p) * 1.5 + e.out.distance_to(near) + (12.0 if (p.x - LINES[i].x) * e.side < 0 else 0.0)
		if d < least:
			least = d
			best = e
	out = [best.out, best.top, best.foot]
	if leaving: out.reverse()
	return out

# ---------- building it ----------
const TILE := 40 # material numbers, see client/rail_look.gd
const BEDDING := 41
const IRON := 42
const PLATFORM := 43
const CONCRETE := 44

func build(a: Arena) -> void:
	arena = a
	for i in 2: for k in 4: for sx in [-1, 1]: for sz in [-1, 1]:
		if i == 0 and [k, sx, sz] in [[1, 1, -1], [2, -1, 1]]: continue # a cathedral and a library stand there
		var l: Dictionary = LINES[i]
		var x: float = l.x + sx * (STAIR_UP if l.up else STAIR)
		var foot := Vector3(x, l.floor, STOPS[k] + sz * HALL)
		var top := Vector3(x, Y, STOPS[k] + sz * (HALL + (STEEP_UP if l.up else STEEP)))
		exits.append({"line": i, "stop": k, "side": sx, "end": sz, "foot": foot - Vector3(0, 0, sz * 0.9), "top": top, "out": top + Vector3(0, 0, sz * 1.7), "wide": 2.2})
		_stairs(a, foot, top, sz, l.up)
	_under(a, LINES[0])
	_over(a, LINES[1])
	for i in 2: for k in 4: _platforms(a, i, k)
	for n in 4:
		var b := StaticBody3D.new()
		b.collision_layer = 2
		b.collision_mask = 0
		for q in [[Vector3(0, -0.4, 0), Vector3(2.6, 0.8, 26)], [Vector3(0, ROOF - 0.08, 0), Vector3(2.6, 0.16, 26)], [Vector3(0, 0.45, 12.95), Vector3(2.6, 0.9, 0.12)], [Vector3(0, 0.45, -12.95), Vector3(2.6, 0.9, 0.12)]]: _shell(b, q[0], q[1])
		for s in [-1, 1]:
			var z := -HALF_L
			for g in GATES + [HALF_L + GATE / 2]:
				var to: float = g - GATE / 2
				_shell(b, Vector3(s * 1.26, 0.45, (z + to) / 2), Vector3(0.1, 0.9, to - z))
				z = g + GATE / 2
		a.add_child(b)
		bodies.append(b)
	move(0.0)

static func _shell(b: StaticBody3D, at_: Vector3, size: Vector3) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.position = at_
	b.add_child(c)

func _b(a: Arena, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, m: int) -> void:
	if x1 - x0 < 0.01 or z1 - z0 < 0.01: return
	a._box(Transform3D.IDENTITY, Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3(x1 - x0, y1 - y0, z1 - z0), m)

func _s(a: Arena, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void: # solid, drawn some other way
	a.solids.append(Transform3D(Basis.from_scale(Vector3(x1 - x0, y1 - y0, z1 - z0)), Vector3((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)))

func _stairs(a: Arena, foot: Vector3, top: Vector3, sz: int, up: bool) -> void:
	var lo := foot if foot.y < top.y else top
	var hi := top if foot.y < top.y else foot
	var run := hi - lo
	var flat := absf(run.z)
	var tilt := Basis(Vector3.UP, 0.0 if run.z < 0 else PI) * Basis(Vector3.RIGHT, atan2(run.y, flat))
	a.solids.append(Transform3D(tilt * Basis.from_scale(Vector3(2.2, 0.2, run.length())), (lo + hi) / 2 - tilt.y * 0.1))
	a.stairs_rail.append([lo, hi, up])
	var z0 := minf(foot.z, top.z)
	var z1 := maxf(foot.z, top.z)
	var x := foot.x
	if up: # sides you cannot fall through, and nothing to walk into beneath the low part
		for s in [-1, 1]: a.solids.append(Transform3D(tilt * Basis.from_scale(Vector3(0.1, 1.0, run.length())), (lo + hi) / 2 + Vector3(s * 1.12, 0.5, 0)))
		a.block(x, (z0 + z1) / 2, 2.4, z1 - z0)
		return
	for s in [-1, 1]: _b(a, x + s * 1.25 - 0.15, x + s * 1.25 + 0.15, -3.6, Y - 0.06, z0, z1 + 0.0, TILE)
	_b(a, x - 1.4, x + 1.4, -3.6, Y - 0.06, top.z + (0.0 if sz > 0 else -0.3), top.z + (0.3 if sz > 0 else 0.0), TILE)
	var lip := foot.z + sz * 4.0 # the street begins again here
	_b(a, x - 1.1, x + 1.1, 2.2, Y - 0.06, minf(foot.z, lip), maxf(foot.z, lip), CONCRETE)
	# a hole in the ground, and the pavement put back around it
	var c: float = LINES[0].x + signf(x - LINES[0].x) * 6.0 # on the ground grid, which has a corner every 2 m
	for q in [6.0, 8.0]: a.holes[Vector2i(roundi((c + Rules.HALF) / Arena.STEP), roundi((foot.z + sz * q + Rules.HALF) / Arena.STEP))] = true
	var h0 := minf(foot.z + sz * 4.0, foot.z + sz * 10.0)
	var h1 := maxf(foot.z + sz * 4.0, foot.z + sz * 10.0)
	a.patches.append([c - 2.0, x - 1.1, h0, h1])
	a.patches.append([x + 1.1, c + 2.0, h0, h1])
	a.patches.append([x - 1.1, x + 1.1, minf(top.z, foot.z + sz * 10.0), maxf(top.z, foot.z + sz * 10.0)])
	for q in a.patches.slice(-3): _s(a, q[0], q[1], Y - 0.5, Y, q[2], q[3])
	for s in [-1, 1]: _s(a, x + s * 1.18 - 0.07, x + s * 1.18 + 0.07, Y, Y + 1.05, minf(lip, top.z), maxf(lip, top.z))
	_s(a, x - 1.2, x + 1.2, Y, Y + 1.05, lip - 0.07, lip + 0.07)
	for s in [-1, 1]: a.rounds_.append([Vector3(x + s * 0.62, Y, top.z + sz * 0.15), 0.08, 0.95]) # keeps cars out
	a.block(x, (lip + top.z) / 2, 2.5, absf(top.z - lip))

func _under(a: Arena, l: Dictionary) -> void:
	var x: float = l.x
	var p: float = l.floor
	var bed := p - BED
	var end0: float = STOPS[0] - HALL - 7.0
	var end1: float = STOPS[3] + HALL + 7.0
	_b(a, x - 3.4, x + 3.4, bed - 0.4, bed, end0, end1, BEDDING)
	for z in [end0, end1]: _b(a, x - 3.8, x + 3.8, bed - 0.4, 1.0, z - 0.4, z + 0.4, CONCRETE)
	var from := end0
	for k in 5: # tunnels between the stations
		var to: float = STOPS[k] - HALL if k < 4 else end1
		for s in [-1, 1]: _b(a, x + s * 3.6 - 0.2, x + s * 3.6 + 0.2, bed - 0.4, 0.9, from, to, CONCRETE)
		_b(a, x - 3.4, x + 3.4, 0.6, 0.9, from, to, CONCRETE)
		var z := from + 3.0
		while z < to - 1.0:
			_b(a, x - 0.15, x + 0.15, bed, 0.6, z - 0.15, z + 0.15, IRON)
			z += 5.2
		if k < 4: from = STOPS[k] + HALL
	for k in 4:
		var c: float = STOPS[k]
		_b(a, x - 7.2, x + 7.2, 2.2, 2.75, c - HALL, c + HALL, CONCRETE)
		for s in [-1, 1]:
			_b(a, x + s * 5.05 - 1.95, x + s * 5.05 + 1.95, bed - 0.4, p, c - HALL, c + HALL, PLATFORM)
			_b(a, x + s * 7.05 - 0.15, x + s * 7.05 + 0.15, p, 2.2, c - HALL, c + HALL, TILE)
			for e in [-1, 1]:
				var z: float = c + e * (HALL + 0.15)
				var open := exits.any(func(q): return q.line == 0 and q.stop == k and q.side == s and q.end == e)
				var i0 := 3.4
				var i1 := STAIR - 1.1 if open else 7.2
				_b(a, minf(x + s * i0, x + s * i1), maxf(x + s * i0, x + s * i1), p - 0.4, 2.2, z - 0.15, z + 0.15, TILE)
				if open: _b(a, minf(x + s * (STAIR + 1.1), x + s * 7.2), maxf(x + s * (STAIR + 1.1), x + s * 7.2), p - 0.4, 2.2, z - 0.15, z + 0.15, TILE)
		for e in [-1, 1]: _b(a, x - 3.4, x + 3.4, 0.6, 2.2, c + e * (HALL + 0.15) - 0.15, c + e * (HALL + 0.15) + 0.15, TILE) # above the tunnel mouths
		for q in 5: _b(a, x - 0.15, x + 0.15, bed, 2.2, c - 11.2 + q * 5.6 - 0.15, c - 11.2 + q * 5.6 + 0.15, IRON)

func _over(a: Arena, l: Dictionary) -> void:
	var x: float = l.x
	var p: float = l.floor
	var bed := p - BED
	var end0: float = STOPS[0] - HALL - 6.0
	var end1: float = STOPS[3] + HALL + 4.0
	_b(a, x - 3.3, x + 3.3, bed - 0.35, bed, end0, end1, BEDDING)
	for z in [end0, end1]: _b(a, x - 3.3, x + 3.3, bed, bed + 1.3, z - 0.15, z + 0.15, IRON)
	var from := end0
	for k in 5:
		var to: float = STOPS[k] - HALL if k < 4 else end1
		for s in [-1, 1]: _b(a, x + s * 3.38 - 0.08, x + s * 3.38 + 0.08, bed - 0.7, bed + 0.75, from, to, IRON)
		if k < 4: from = STOPS[k] + HALL
	for k in 4:
		var c: float = STOPS[k]
		for s in [-1, 1]:
			_b(a, minf(x + s * EDGE, x + s * 6.5), maxf(x + s * EDGE, x + s * 6.5), p - 0.3, p, c - HALL, c + HALL, PLATFORM)
			_b(a, minf(x + s * 6.42, x + s * 6.5), maxf(x + s * 6.42, x + s * 6.5), p, p + 1.1, c - HALL, c + HALL, IRON)
			_s(a, minf(x + s * 3.5, x + s * 6.7), maxf(x + s * 3.5, x + s * 6.7), p + 3.0, p + 3.14, c - HALL + 2.0, c + HALL - 2.0)
			for e in [-1, 1]:
				_b(a, minf(x + s * EDGE, x + s * (STAIR_UP - 1.1)), maxf(x + s * EDGE, x + s * (STAIR_UP - 1.1)), p, p + 1.1, c + e * HALL - 0.05, c + e * HALL + 0.05, IRON)
	# legs: not on the crossings, not in the stairs
	var z := end0 + 1.0
	while z < end1:
		var cross := City.STREETS.any(func(q): return absf(q - z) < 9.0)
		var steps := STOPS.any(func(q): return absf(z - q) > HALL - 1.0 and absf(z - q) < HALL + STEEP_UP + 0.8)
		if not cross and not steps:
			a.legs.append(z)
			for s in [-1, 1]: _b(a, x + s * 4.95 - 0.19, x + s * 4.95 + 0.19, Y - 0.3, bed - 0.8, z - 0.19, z + 0.19, IRON)
			_b(a, x - 5.2, x + 5.2, bed - 0.85, bed - 0.35, z - 0.16, z + 0.16, IRON)
			z += 5.5
		else: z += 0.5

func _platforms(a: Arena, i: int, k: int) -> void: # what stands on them, who waits there, and what may be found
	var l: Dictionary = LINES[i]
	var r := a.rng
	var x: float = l.x
	var p: float = l.floor
	var c: float = STOPS[k]
	var back := 6.1 if l.up else 6.55
	for s in [-1, 1]:
		var face := Basis(Vector3.UP, -PI / 2 * s) # +Z towards the tracks
		var put := func(kind: String, dz: float, size: Vector3) -> void:
			var t := Transform3D(face, Vector3(x + s * (back - size.z / 2 + 0.25), p, c + dz))
			a.things.append([kind, t, size])
			a.solids.append(t * Transform3D(Basis.from_scale(size), Vector3(0, size.y / 2, 0)))
		put.call("platbench", -8.0, Vector3(2.2, 0.46, 0.55))
		put.call("platbench", 6.0, Vector3(2.2, 0.46, 0.55))
		put.call("vending", -2.6 + r.randf(), Vector3(1.0, 1.85, 0.75))
		put.call("bin", 9.6, Vector3(0.5, 0.9, 0.5))
		if k % 2 == (0 if s > 0 else 1): put.call("newsstand", 1.9, Vector3(2.4, 2.3, 0.9))
		else: put.call("tickets", 2.0, Vector3(1.5, 1.8, 0.5))
		for q in [-11.5, 10.6]:
			var spot := Vector3(x + s * 4.6, p + 0.05, c + q)
			spots.append(spot)
			a.inside.append([spot, -1])
			a.loot_spots.append(spot)
		a.folk.append([Transform3D(Basis(Vector3.UP, PI / 2 * s), Vector3(x + s * 4.4, p, c - 4.6 + r.randf())), "Idle_Talking" if r.randf() < 0.4 else "Idle", ["shopper", "commuter", "commuter"][r.randi() % 3], r.randi()])
		a.folk.append([Transform3D(Basis(Vector3.UP, PI * r.randf()), Vector3(x + s * 4.9, p, c + 7.8 - r.randf())), "Sweep", "cleaner", r.randi()])
		if r.randf() < 0.6: a.folk.append([Transform3D(Basis(Vector3.UP, PI / 2 * s + 0.3), Vector3(x + s * 4.2, p, c + 0.2)), "Idle", "commuter", r.randi()])
	if k == 0 and not l.up or k == 3 and l.up: # one each way with somebody on their knees mending the works
		a.folk.append([Transform3D(Basis(Vector3.UP, 0.4), Vector3(x + 4.5, p, c + 3.9)), "Fixing_Kneeling", "cleaner", r.randi()])
