class_name Server
extends Node3D
# Authoritative match. Clients only ever send inputs.
const NAMES := ["Tock", "Rivet", "Mumble", "Sprocket", "Dimmer", "Pocket", "Fuse", "Clank", "Wobble", "Static", "Gasket", "Ember", "Ditto", "Pixel", "Magnet", "Toggle"]
var net: Net
var arena: Arena
var zone: Zone
var pawns := {} # id -> Pawn
var people := {} # peer -> [name, body, paint]
var rounds: Array = [] # bullets in flight: [shooter, gun with fittings, position, velocity, metres flown, view delay, shot tally]
var cans: Array = [] # thrown canisters: [thrower, kind, position, velocity, fuse]
var clouds: Array = [] # smoke: [position, until]
var loot := {} # id -> [type, position, magazine, reserve, attachments]
var next_loot := 1
var time := 0.0
var running := false
var ending := 0.0
var tick := 0
var trail: Array = [] # recent [time, {id: [position, crouched]}]
var rng := RandomNumberGenerator.new()
var solo := false
var waiting: Array = [] # peers still loading the map; the countdown holds for them
var patience := 0.0
var empty_for := 0.0
var fixed_seed := 0
var round_no := 0 # stamped on snapshots so late ones from an old match are ignored
var map := 0 # 0 harbour, 1 Meridian, 2 in turn
var level := 0 # bot difficulty: 0 easy, 1 normal, 2 hard
var stats := {"shots": 0, "hits": 0, "max_ms": 0.0, "sum_ms": 0.0, "ticks": 0, "burned": 0}
signal finished(winner: Pawn)

func _ready() -> void:
	rng.randomize()

func listen(port: int, local_only: bool) -> int:
	var enet := ENetMultiplayerPeer.new()
	if local_only: enet.set_bind_ip("127.0.0.1")
	var err := enet.create_server(port, Rules.MAX_PLAYERS)
	if err != OK: return err
	multiplayer.multiplayer_peer = enet
	multiplayer.peer_disconnected.connect(_left)
	print("SERVER listening on ", port)
	return OK

func start_match() -> void:
	for p in pawns.values(): p.queue_free()
	if arena: arena.queue_free()
	pawns.clear()
	loot.clear()
	trail.clear()
	rounds.clear()
	cans.clear()
	clouds.clear()
	time = 0.0
	ending = 0.0
	round_no = (round_no + 1) % 1000
	var sd := fixed_seed if fixed_seed != 0 else rng.randi_range(1, 999999)
	arena = Arena.new()
	arena.map = map if map < 2 else round_no % 2
	add_child(arena)
	arena.build(sd)
	zone = Zone.new(sd, arena)
	for s in arena.loot_spots:
		var roll := rng.randf()
		var gun := 2 if roll < 0.22 else (1 if roll < 0.38 else (5 if roll < 0.56 else (6 if roll < 0.68 else (3 if roll < 0.86 else 4))))
		var indoors := arena.inside.any(func(q): return q[0] == s)
		_drop(gun, s, Rules.GUNS[gun].mag, Rules.GUNS[gun].res / 2, indoors)
		_drop([Rules.AMMO, Rules.AMMO, Rules.BALM, Rules.PLATE, Rules.FRAGS, Rules.SMOKES, Rules.FIT + rng.randi() % 4, Rules.FIT + rng.randi() % 4][rng.randi() % 8], s + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(0.5, 0.8)), 0, 0, indoors)
	var roster := people.keys()
	var turn := rng.randf() * TAU
	for i in Rules.MAX_PLAYERS:
		var p := Pawn.new()
		p.id = i + 1
		p.look = i % 3 if p.peer == 0 else people[p.peer][1]
		p.paint = i % 6 if p.peer == 0 else people[p.peer][2]
		if i < roster.size():
			p.peer = roster[i]
			p.title = people[p.peer][0]
		else: p.title = NAMES[i]
		var a := turn + i * TAU / Rules.MAX_PLAYERS
		add_child(p)
		p.arena = arena
		p.position = Vector3(cos(a) * 205, arena.drop, sin(a) * 205)
		p.yaw = atan2(cos(a), sin(a))
		if p.peer == 0: p.brain = Bot.new(self, p, rng.randi())
		pawns[p.id] = p
	running = true
	waiting = people.keys()
	patience = 60.0
	if people.size() > 0: time = -6.0
	for peer in people: _send_match(peer, sd)
	print("MATCH seed=%d map=%d humans=%d" % [sd, arena.map, people.size()])
	set_meta("seed", sd)

func _send_match(peer: int, sd: int) -> void:
	var who := []
	var mine := 0
	for p: Pawn in pawns.values():
		who.append([p.id, p.title, p.look, p.paint])
		if p.peer == peer: mine = p.id
	var l := []
	for k in loot: l.append([k, loot[k][0], loot[k][1]])
	net.s_event.rpc_id(peer, "match", [sd, mine, who, l, time, round_no, arena.map])

func tell(kind: String, data: Array) -> void:
	for peer in people: net.s_event.rpc_id(peer, kind, data)

func _drop(type: int, at: Vector3, mag: int, res: int, exact := false, fits := 0) -> void:
	if not exact: at.y = arena.height(at.x, at.z) + 0.05
	loot[next_loot] = [type, at, mag, res, fits]
	if running and time > 0: tell("loot+", [next_loot, type, at])
	next_loot += 1

# Things fall to whatever is underfoot, on any floor of a building.
func _floor(p: Pawn, at: Vector3) -> Vector3:
	var hit := p.ray(at + Vector3(0, 0.8, 0), at - Vector3(0, 40, 0))
	return at if hit.is_empty() else hit.position + Vector3(0, 0.05, 0)

func _spill(type: int, v: Pawn, mag: int, res: int, fits := 0) -> void:
	var to := v.position + Vector3(rng.randf_range(-1, 1), 0.3, rng.randf_range(-1, 1))
	if not v.ray(v.position + Vector3(0, 0.3, 0), to).is_empty(): to = v.position # not through a wall
	_drop(type, _floor(v, to), mag, res, true, fits)

func on_join(peer: int, title: String, version: int, look: int, paint: int) -> void:
	if version != Rules.VERSION or people.has(peer):
		multiplayer.multiplayer_peer.disconnect_peer(peer)
		return
	title = title.strip_edges().left(16)
	people[peer] = [title if title != "" else "Drifter", clampi(look, 0, 2), clampi(paint, 0, 5)]
	print("JOIN ", peer)
	(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer).set_timeout(0, 60000, 90000) # survive slow loading
	if not running or people.size() == 1 or time < 45.0: start_match()
	else: _send_match(peer, get_meta("seed")) # watches until the next match

func on_ready(peer: int, n: int) -> void:
	if n == round_no: waiting.erase(peer)

func _left(peer: int) -> void:
	waiting.erase(peer)
	people.erase(peer)
	for p: Pawn in pawns.values():
		if p.peer == peer:
			p.peer = 0
			p.brain = Bot.new(self, p, rng.randi()) # a bot takes over
	print("LEFT ", peer)

func on_input(peer: int, data: PackedFloat32Array) -> void:
	if data.size() % 7 != 0 or data.size() > 56: return
	for v in data:
		if not is_finite(v): return
	for p: Pawn in pawns.values():
		if p.peer != peer: continue
		for k in range(0, data.size(), 7):
			var i := data.slice(k, k + 7)
			var newest := p.ack if p.queue.is_empty() else int(p.queue[-1][0])
			if int(i[0]) <= newest or p.queue.size() > 20: continue
			var m := Vector2(i[1], i[2]).limit_length(1.0)
			i[1] = m.x
			i[2] = m.y
			i[4] = clampf(i[4], -1.45, 1.45)
			i[5] = clampf(i[5], 0, Rules.BUTTONS)
			p.queue.append(i)

func _physics_process(dt: float) -> void:
	if solo:
		empty_for = 0.0 if people.size() > 0 else empty_for + dt
		if empty_for > 20: get_tree().quit()
	if not running: return
	var t0 := Time.get_ticks_usec()
	if not waiting.is_empty() and patience > 0:
		patience -= dt
	else: time += dt
	tick += 1
	if time < 0:
		for p: Pawn in pawns.values(): p.queue.clear()
		if tick % 2 == 0: _snapshots()
		return
	for p: Pawn in pawns.values():
		if not p.alive: continue
		if p.peer == 0:
			_run(p, p.brain.input(dt))
		else:
			# spend at most one tick of movement per real tick, with a small burst allowance
			p.tokens = minf(p.tokens + 1.0, 12.0)
			var n := 0
			while p.alive and p.tokens >= 1 and n < 3 and not p.queue.is_empty():
				var i: PackedFloat32Array = p.queue.pop_front()
				p.ack = int(i[0])
				p.tokens -= 1
				n += 1
				_run(p, i)
			p.idle_ticks = 0 if n > 0 else p.idle_ticks + 1
			if p.idle_ticks > 30: _run(p, PackedFloat32Array([0, 0, 0, p.yaw, p.pitch, 0, time]))
		if p.alive and tick % 30 == 0 and zone.outside(p.position, time) > 0:
			_hurt(p, zone.damage(time) * 0.5, null, -1, p.position)
	var now := {}
	for p: Pawn in pawns.values():
		if p.alive and not p.gliding: now[p.id] = [p.position, p.crouched, p.lean()]
	trail.append([time, now])
	if trail.size() > 30: trail.pop_front()
	_fly(dt)
	_cans(dt)
	if tick % 2 == 0: _snapshots()
	if ending > 0:
		ending -= dt
		if ending <= 0:
			if people.is_empty(): running = false
			else: start_match()
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	stats.max_ms = maxf(stats.max_ms, ms)
	stats.sum_ms += ms
	stats.ticks += 1

func _run(p: Pawn, i: PackedFloat32Array) -> void:
	p.step(i)
	_act(p, i)
	p.prev = int(i[5])

func _act(p: Pawn, i: PackedFloat32Array) -> void:
	var b := int(i[5])
	var pressed := b & ~p.prev
	p.cool = maxf(0, p.cool - Rules.DT)
	var s: Array = p.slots[p.slot]
	var gun := Rules.tuned(s[0], s[3])
	if p.reload_left > 0:
		p.reload_left -= Rules.DT
		if p.reload_left <= 0:
			var n := mini(gun.mag - s[1], s[2])
			s[1] += n
			s[2] -= n
	if p.heal_left > 0:
		p.heal_left -= Rules.DT
		if p.heal_left <= 0:
			p.hp = minf(100, p.hp + 45)
			p.balms -= 1
	if p.gliding: return
	if p.busy():
		_auto_pickup(p)
		return
	_auto_pickup(p)
	if pressed & Rules.SWAP and p.slots[1 - p.slot][0] >= 0:
		p.slot = 1 - p.slot
		p.reload_left = 0
		p.cool = 0.35
		return
	if pressed & Rules.USE: _take_gun(p)
	if pressed & Rules.HEAL and p.balms > 0 and p.hp < 100 and p.heal_left <= 0: p.heal_left = 2.2
	var wants: bool = (b if gun.auto else pressed) & Rules.FIRE != 0
	if (pressed & Rules.RELOAD or (wants and s[1] == 0)) and p.reload_left <= 0 and s[1] < gun.mag and s[2] > 0:
		p.reload_left = gun.reload
	elif wants and p.cool <= 0 and p.reload_left <= 0 and s[1] > 0 and ending <= 0:
		s[1] -= 1
		p.cool = 60.0 / gun.rpm
		p.heal_left = 0
		_shoot(p, s[0] + s[3] * 16, i[6])
	if pressed & Rules.FRAG and p.frags > 0: _throw(p, 0)
	elif pressed & Rules.SMOKE and p.smokes > 0: _throw(p, 1)

func _auto_pickup(p: Pawn) -> void:
	if (tick + p.id) % 6 != 0: return
	for k in loot.keys():
		var l: Array = loot[k]
		if l[0] < 100 or p.position.distance_squared_to(l[1]) > 2.6: continue
		if l[0] == Rules.AMMO:
			for s in p.slots:
				if s[0] >= 0: s[2] = mini(s[2] + Rules.GUNS[s[0]].mag * 2, Rules.GUNS[s[0]].res * 2)
		elif l[0] >= Rules.FIT:
			var bit: int = 1 << (l[0] - Rules.FIT)
			var into: Array = []
			for q in [p.slot, 1 - p.slot]: # the gun in hand first
				var g: Array = p.slots[q]
				if into.is_empty() and g[0] >= 0 and not g[3] & bit and Rules.can_fit(g[0], bit): into = g
			if into.is_empty(): continue
			into[3] |= bit
		elif l[0] == Rules.FRAGS:
			if p.frags >= 3: continue
			p.frags += 1
		elif l[0] == Rules.SMOKES:
			if p.smokes >= 3: continue
			p.smokes += 1
		elif l[0] == Rules.BALM:
			if p.balms >= 4: continue
			p.balms += 1
		else:
			if p.armor >= 100: continue
			p.armor = minf(100, p.armor + 50)
		_take(p, k)

func _take(p: Pawn, k: int) -> void:
	if p.peer != 0: net.s_event.rpc_id(p.peer, "got", [loot[k][0]])
	loot.erase(k)
	tell("loot-", [k])

func _take_gun(p: Pawn) -> void:
	var best := 0
	var near := 2.4
	for k in loot:
		if loot[k][0] < 100 and p.position.distance_to(loot[k][1]) < near:
			near = p.position.distance_to(loot[k][1])
			best = k
	if best == 0: return
	var l: Array = loot[best]
	for s in p.slots: # same gun: take the ammunition
		if s[0] == l[0]:
			s[2] = mini(s[2] + l[2] + l[3], Rules.GUNS[l[0]].res * 2)
			_take(p, best)
			return
	var at := 1 if p.slots[1][0] < 0 else p.slot
	var old: Array = p.slots[at]
	_take(p, best)
	if old[0] >= 0: _drop(old[0], _floor(p, p.position), old[1], old[2], true, old[3])
	p.slots[at] = [l[0], l[2], l[3], l[4]]
	p.slot = at
	p.reload_left = 0
	p.cool = 0.35

# Closest hit of a ray against one player: 0 miss, 1 body, 2 head; and the distance.
static func hit_test(from: Vector3, dir: Vector3, feet: Vector3, low: bool, lean := Vector3.ZERO) -> Array:
	var top := 1.15 if low else 1.6
	var oc := from - (feet + lean + Vector3(0, top + 0.02, 0))
	var bq := oc.dot(dir)
	var disc := bq * bq - (oc.length_squared() - 0.19 * 0.19)
	if disc > 0 and -bq > 0: return [2, -bq - sqrt(disc)]
	var a := feet + Vector3(0, 0.25, 0)
	var c := feet + lean * 0.75 + Vector3(0, top - 0.28, 0)
	var pts := Geometry3D.get_closest_points_between_segments(from, from + dir * 400.0, a, c)
	if pts[0].distance_to(pts[1]) < 0.33: return [1, maxf(0, from.distance_to(pts[0]) - 0.2)]
	return [0, 0.0]

func _shoot(p: Pawn, g: int, view: float) -> void:
	stats.shots += 1
	p.shots += 1
	var gun := Rules.tuned(g % 16, g / 16)
	var delay := clampf(time - view, 0.0, 0.3) if p.peer != 0 else 0.0 # targets are tested where the shooter saw them
	var spread: float = gun.aim if p.aiming else gun.hip
	if not p.grounded: spread += 3.0
	elif Vector2(p.velocity.x, p.velocity.z).length() > 3.5: spread *= 1.35
	if p.crouched: spread *= 0.75
	var tally := {} # shared by the pellets of one shot
	var first := Vector3.ZERO
	for n in gun.pellets:
		var r := deg_to_rad(spread) * sqrt(rng.randf())
		var a := rng.randf() * TAU
		var dir := Rules.forward(p.yaw + cos(a) * r / maxf(0.2, cos(p.pitch)), p.pitch + sin(a) * r)
		if n == 0: first = dir
		rounds.append([p, g, p.aim_origin(), dir * gun.speed, 0.0, delay, tally])
	for peer in people: net.s_fx.rpc_id(peer, p.id, g, first)

func _past(delay: float) -> Dictionary:
	if trail.is_empty(): return {}
	if delay <= 0: return trail[-1][1]
	var i := trail.size() - 1
	while i > 0 and trail[i][0] > time - delay: i -= 1
	return trail[i][1]

# Every bullet flies for real: it takes time to arrive and drops on the way.
func _fly(dt: float) -> void:
	var keep: Array = []
	for b in rounds:
		var p: Pawn = b[0]
		var from: Vector3 = b[2]
		b[3].y -= Rules.GRAVITY * dt
		var step: Vector3 = b[3] * dt
		var long := step.length()
		var dir := step / long
		var wall := p.ray(from, from + step)
		var reach := long if wall.is_empty() else from.distance_to(wall.position)
		var past := _past(b[5])
		var who := 0
		var part := 0
		for id in past:
			if id == p.id or not pawns.has(id) or not pawns[id].alive: continue
			var feet: Vector3 = past[id][0]
			if feet.distance_squared_to(from) > (long + 3.0) * (long + 3.0): continue
			var h := hit_test(from, dir, feet, past[id][1], past[id][2])
			if h[0] > 0 and h[1] < reach:
				reach = h[1]
				who = id
				part = h[0]
		b[4] += reach
		if who == 0:
			if wall.is_empty() and b[4] < 450.0 and from.y > -8.0:
				b[2] = from + step
				keep.append(b)
			continue
		var gun := Rules.tuned(b[1] % 16, b[1] / 16)
		var d: float = gun.dmg * (1.8 if part == 2 else 1.0) * lerpf(1.0, 0.45, clampf((b[4] - gun.far) / maxf(gun.far, 1.0), 0, 1))
		var v: Pawn = pawns[who]
		if b[6].is_empty(): p.landed += 1
		if not b[6].has(who): b[6][who] = 0.0
		b[6][who] += d
		stats.hits += 1
		p.dealt += minf(d, v.hp)
		_hurt(v, d, p, b[1] % 16, p.position)
		if p.peer != 0: net.s_event.rpc_id(p.peer, "hit", [d, part == 2, not v.alive])
	rounds = keep

func _throw(p: Pawn, kind: int) -> void:
	if kind == 0: p.frags -= 1
	else: p.smokes -= 1
	p.cool = maxf(p.cool, 0.6)
	p.heal_left = 0
	var vel := Rules.throw_speed(p)
	var from := Rules.throw_from(p)
	cans.append([p, kind, from, vel, Rules.FUSE])
	tell("can", [p.id, kind, from, vel])

func _cans(dt: float) -> void:
	for c in cans.duplicate():
		var n := Rules.lob(c[0], c[2], c[3], dt)
		c[2] = n[0]
		c[3] = n[1]
		c[4] -= dt
		if c[4] > 0: continue
		cans.erase(c)
		tell("boom", [c[1], c[2]])
		stats.boom = stats.get("boom", 0) + 1
		if c[1] == 1:
			clouds.append([c[2], time + Rules.SMOKE_T])
			continue
		for v: Pawn in pawns.values():
			if not v.alive or v.gliding: continue
			var mid := v.position + Vector3(0, 0.6 if v.crouched else 0.9, 0)
			var d: float = mid.distance_to(c[2])
			if d > Rules.BLAST or not v.ray(c[2] + Vector3(0, 0.15, 0), mid).is_empty(): continue
			var harm := 115.0 * pow(1.0 - d / Rules.BLAST, 0.8)
			if v != c[0]: c[0].dealt += minf(harm, v.hp)
			_hurt(v, harm, c[0], 100, c[2])
			if c[0].peer != 0 and v != c[0]: net.s_event.rpc_id(c[0].peer, "hit", [harm, false, not v.alive])
	clouds = clouds.filter(func(q): return q[1] > time)

# Does smoke hide b from a?
func smoked(a: Vector3, b: Vector3) -> bool:
	for c in clouds:
		if Geometry3D.get_closest_point_to_segment(c[0] + Vector3(0, 1.5, 0), a, b).distance_to(c[0] + Vector3(0, 1.5, 0)) < Rules.SMOKE_R * 0.8: return true
	return false

func _hurt(v: Pawn, d: float, by: Pawn, g: int, from: Vector3) -> void:
	if not v.alive or ending > 0: return
	if by != null and v.armor > 0:
		var soak := minf(v.armor, d * 0.5)
		v.armor -= soak
		d -= soak
	v.hp -= d
	if v.peer != 0: net.s_event.rpc_id(v.peer, "hurt", [d, from, by == null])
	if v.hp > 0: return
	v.hp = 0
	v.alive = false
	v.died_at = time
	if by != null and by != v: by.kills += 1
	else: stats.burned += 1
	for s in v.slots:
		if s[0] >= 0: _spill(s[0], v, s[1], s[2], s[3])
	for n in v.balms: _spill(Rules.BALM, v, 0, 0)
	if v.frags > 0: _spill(Rules.FRAGS, v, 0, 0)
	if v.smokes > 0: _spill(Rules.SMOKES, v, 0, 0)
	var left := pawns.values().filter(func(q): return q.alive)
	tell("kill", [by.id if by else 0, v.id, g, left.size(), left.size() + 1])
	if v.peer != 0: net.s_event.rpc_id(v.peer, "report", report(v, left.size() + 1))
	if left.size() <= 1:
		if left.size() == 1 and left[0].peer != 0: net.s_event.rpc_id(left[0].peer, "report", report(left[0], 1))
		var w: Pawn = left[0] if left.size() == 1 else v
		ending = 12.0
		w.died_at = time
		tell("end", [w.id, w.kills, time])
		print("END winner=%s kills=%d time=%.0f" % [w.title, w.kills, time])
		finished.emit(w)

func report(p: Pawn, place: int) -> Array:
	return [place, pawns.size(), p.kills, roundi(p.dealt), p.shots, p.landed, time]

func _snapshots() -> void:
	var left := 0
	for q: Pawn in pawns.values(): left += int(q.alive)
	for peer in people:
		var p: Pawn = null
		for q: Pawn in pawns.values():
			if q.peer == peer: p = q
		var o := PackedFloat32Array([time, 0, left + round_no * 100])
		var at := Vector3(0, 0, 0)
		if p == null: o.resize(Rules.OWN)
		else:
			at = p.position
			o[1] = p.ack
			o.append_array(PackedFloat32Array([int(p.alive), at.x, at.y, at.z, p.velocity.x, p.velocity.y, p.velocity.z, int(p.grounded), int(p.gliding), p.hp, p.armor, p.balms, p.slot,
				p.slots[0][0], p.slots[0][1], p.slots[0][2], p.slots[1][0], p.slots[1][1], p.slots[1][2], p.reload_left, p.heal_left, p.kills, p.slots[0][3], p.slots[1][3], p.frags, p.smokes, p.climb_left, p.climb_time, p.climb_from.x, p.climb_from.y, p.climb_from.z, p.climb_to.x, p.climb_to.y, p.climb_to.z, p.slide_rest]))
		for q: Pawn in pawns.values():
			if q == p or not q.alive: continue
			if p != null and p.alive and q.position.distance_to(at) > 260: continue # never reveal far players
			var f := int(q.grounded) | int(q.gliding) << 1 | int(q.crouched) << 2 | int(q.aiming) << 3 | int(q.reload_left > 0) << 4 | int(q.climb_left > 0) << 5 | int(q.on_ladder) << 6
			o.append_array(PackedFloat32Array([q.id, q.position.x, q.position.y, q.position.z, q.yaw, q.pitch, f, q.slots[q.slot][0] + q.slots[q.slot][3] * 16]))
		net.s_snap.rpc_id(peer, o)
