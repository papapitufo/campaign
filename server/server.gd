class_name Server
extends Node3D
# Authoritative match. Clients only ever send inputs.
const NAMES := ["Tock", "Rivet", "Mumble", "Sprocket", "Dimmer", "Pocket", "Fuse", "Clank", "Wobble", "Static", "Gasket", "Ember", "Ditto", "Pixel", "Magnet", "Toggle"]
var net: Net
var arena: Arena
var pawns := {} # id -> Pawn
var people := {} # peer -> name
var loot := {} # id -> [type, position, magazine, reserve]
var next_loot := 1
var time := 0.0
var running := false
var ending := 0.0
var tick := 0
var trail: Array = [] # recent [time, {id: [position, crouched]}]
var rng := RandomNumberGenerator.new()
var solo := false
var empty_for := 0.0
var fixed_seed := 0
var round_no := 0 # stamped on snapshots so late ones from an old match are ignored
var level := 0 # bot difficulty: 0 easy, 1 normal, 2 hard
var stats := {"shots": 0, "hits": 0, "max_ms": 0.0, "sum_ms": 0.0, "ticks": 0, "drowned": 0}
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
	time = 0.0
	ending = 0.0
	round_no = (round_no + 1) % 1000
	var sd := fixed_seed if fixed_seed != 0 else rng.randi_range(1, 999999)
	arena = Arena.new()
	add_child(arena)
	arena.build(sd)
	for s in arena.loot_spots:
		var roll := rng.randf()
		var gun := 2 if roll < 0.32 else (1 if roll < 0.54 else (3 if roll < 0.80 else 4))
		_drop(gun, s, Rules.GUNS[gun].mag, Rules.GUNS[gun].res / 2)
		_drop([Rules.AMMO, Rules.BALM, Rules.PLATE][rng.randi() % 3], s + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(0.5, 1)), 0, 0)
	var roster := people.keys()
	var turn := rng.randf() * TAU
	for i in Rules.MAX_PLAYERS:
		var p := Pawn.new()
		p.id = i + 1
		p.look = i % 3
		if i < roster.size():
			p.peer = roster[i]
			p.title = people[p.peer]
		else: p.title = NAMES[i]
		var a := turn + i * TAU / Rules.MAX_PLAYERS
		add_child(p)
		p.position = Vector3(cos(a) * 205, 95, sin(a) * 205)
		p.yaw = atan2(cos(a), sin(a))
		if p.peer == 0: p.brain = Bot.new(self, p, rng.randi())
		pawns[p.id] = p
	running = true
	if people.size() > 0: time = -9.0 # room for a slow computer to load the map before the drop
	for peer in people: _send_match(peer, sd)
	print("MATCH seed=%d humans=%d" % [sd, people.size()])
	set_meta("seed", sd)

func _send_match(peer: int, sd: int) -> void:
	var who := []
	var mine := 0
	for p: Pawn in pawns.values():
		who.append([p.id, p.title, p.look])
		if p.peer == peer: mine = p.id
	var l := []
	for k in loot: l.append([k, loot[k][0], loot[k][1]])
	net.s_event.rpc_id(peer, "match", [sd, mine, who, l, time, round_no])

func tell(kind: String, data: Array) -> void:
	for peer in people: net.s_event.rpc_id(peer, kind, data)

func _drop(type: int, at: Vector3, mag: int, res: int) -> void:
	at.y = arena.height(at.x, at.z) + 0.05
	loot[next_loot] = [type, at, mag, res]
	if running and time > 0: tell("loot+", [next_loot, type, at])
	next_loot += 1

func on_join(peer: int, title: String, version: int) -> void:
	if version != Rules.VERSION or people.has(peer):
		multiplayer.multiplayer_peer.disconnect_peer(peer)
		return
	title = title.strip_edges().left(16)
	people[peer] = title if title != "" else "Drifter"
	print("JOIN ", peer)
	(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer).set_timeout(0, 30000, 60000) # survive slow loading
	if not running or people.size() == 1 or time < 45.0: start_match()
	else: _send_match(peer, get_meta("seed")) # watches until the next match

func _left(peer: int) -> void:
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
			i[5] = clampf(i[5], 0, 511)
			p.queue.append(i)

func _physics_process(dt: float) -> void:
	if solo:
		empty_for = 0.0 if people.size() > 0 else empty_for + dt
		if empty_for > 20: get_tree().quit()
	if not running: return
	var t0 := Time.get_ticks_usec()
	time += dt
	tick += 1
	if time < 0:
		for p: Pawn in pawns.values(): p.queue.clear()
		if tick % 2 == 0: _snapshots()
		return
	var sea := Rules.sea(time)
	for p: Pawn in pawns.values():
		if not p.alive: continue
		if p.peer == 0:
			_run(p, p.brain.input(dt), sea)
		else:
			# spend at most one tick of movement per real tick, with a small burst allowance
			p.tokens = minf(p.tokens + 1.0, 12.0)
			var n := 0
			while p.alive and p.tokens >= 1 and n < 3 and not p.queue.is_empty():
				var i: PackedFloat32Array = p.queue.pop_front()
				p.ack = int(i[0])
				p.tokens -= 1
				n += 1
				_run(p, i, sea)
			p.idle_ticks = 0 if n > 0 else p.idle_ticks + 1
			if p.idle_ticks > 30: _run(p, PackedFloat32Array([0, 0, 0, p.yaw, p.pitch, 0, time]), sea)
		if p.alive and sea - p.position.y > 0.9 and tick % 30 == 0:
			_hurt(p, 2.5 + time * 0.012, null, -1, p.position)
	var now := {}
	for p: Pawn in pawns.values():
		if p.alive and not p.gliding: now[p.id] = [p.position, p.crouched]
	trail.append([time, now])
	if trail.size() > 30: trail.pop_front()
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

func _run(p: Pawn, i: PackedFloat32Array, sea: float) -> void:
	p.step(i, sea)
	_act(p, i)
	p.prev = int(i[5])

func _act(p: Pawn, i: PackedFloat32Array) -> void:
	var b := int(i[5])
	var pressed := b & ~p.prev
	p.cool = maxf(0, p.cool - Rules.DT)
	var s: Array = p.slots[p.slot]
	var gun: Dictionary = Rules.GUNS[s[0]]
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
		_shoot(p, s[0], i[6])

func _auto_pickup(p: Pawn) -> void:
	if (tick + p.id) % 6 != 0: return
	for k in loot.keys():
		var l: Array = loot[k]
		if l[0] < 100 or p.position.distance_squared_to(l[1]) > 2.6: continue
		if l[0] == Rules.AMMO:
			for s in p.slots:
				if s[0] >= 0: s[2] = mini(s[2] + Rules.GUNS[s[0]].mag * 2, Rules.GUNS[s[0]].res * 2)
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
	if old[0] >= 0: _drop(old[0], p.position, old[1], old[2])
	p.slots[at] = [l[0], l[2], l[3]]
	p.slot = at
	p.reload_left = 0
	p.cool = 0.35

# Closest hit of a ray against one player: 0 miss, 1 body, 2 head; and the distance.
static func hit_test(from: Vector3, dir: Vector3, feet: Vector3, low: bool) -> Array:
	var top := 1.15 if low else 1.6
	var oc := from - (feet + Vector3(0, top + 0.02, 0))
	var bq := oc.dot(dir)
	var disc := bq * bq - (oc.length_squared() - 0.19 * 0.19)
	if disc > 0 and -bq > 0: return [2, -bq - sqrt(disc)]
	var a := feet + Vector3(0, 0.25, 0)
	var c := feet + Vector3(0, top - 0.28, 0)
	var pts := Geometry3D.get_closest_points_between_segments(from, from + dir * 400.0, a, c)
	if pts[0].distance_to(pts[1]) < 0.33: return [1, maxf(0, from.distance_to(pts[0]) - 0.2)]
	return [0, 0.0]

func _shoot(p: Pawn, g: int, view: float) -> void:
	stats.shots += 1
	var gun: Dictionary = Rules.GUNS[g]
	var past: Dictionary = trail[-1][1] if trail.size() > 0 else {}
	if p.peer != 0: # rewind to what the shooter saw, at most 300 ms
		view = clampf(view, time - 0.3, time)
		for t in trail:
			if absf(t[0] - view) <= Rules.DT * 0.51: past = t[1]
	var from := p.aim_origin()
	var spread: float = gun.aim if p.aiming else gun.hip
	if not p.grounded: spread += 3.0
	elif Vector2(p.velocity.x, p.velocity.z).length() > 3.5: spread *= 1.35
	if p.crouched: spread *= 0.75
	var tally := {}
	var end := Vector3.ZERO
	for n in gun.pellets:
		var r := deg_to_rad(spread) * sqrt(rng.randf())
		var a := rng.randf() * TAU
		var dir := Rules.forward(p.yaw + cos(a) * r / maxf(0.2, cos(p.pitch)), p.pitch + sin(a) * r)
		var wall := p.ray(from, from + dir * 400)
		var reach: float = 400.0 if wall.is_empty() else from.distance_to(wall.position)
		var who := 0
		var part := 0
		for id in past:
			if id == p.id or not pawns[id].alive: continue
			var h := hit_test(from, dir, past[id][0], past[id][1])
			if h[0] > 0 and h[1] < reach:
				reach = h[1]
				who = id
				part = h[0]
		end = from + dir * reach
		if who == 0 or not p.ray(p.eye(), end - dir * 0.1).is_empty(): continue
		var d: float = gun.dmg * (1.8 if part == 2 else 1.0) * lerpf(1.0, 0.45, clampf((reach - gun.far) / maxf(gun.far, 1.0), 0, 1))
		var had: Array = tally.get(who, [0.0, false])
		tally[who] = [had[0] + d, had[1] or part == 2]
	for peer in people: net.s_fx.rpc_id(peer, p.id, g, end)
	for who in tally:
		stats.hits += 1
		var v: Pawn = pawns[who]
		_hurt(v, tally[who][0], p, g, p.position)
		if p.peer != 0: net.s_event.rpc_id(p.peer, "hit", [tally[who][0], tally[who][1], not v.alive])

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
	if by != null: by.kills += 1
	else: stats.drowned += 1
	for s in v.slots:
		if s[0] >= 0: _drop(s[0], v.position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), s[1], s[2])
	for n in v.balms: _drop(Rules.BALM, v.position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)), 0, 0)
	var left := pawns.values().filter(func(q): return q.alive)
	tell("kill", [by.id if by else 0, v.id, g, left.size(), left.size() + 1])
	if left.size() <= 1:
		var w: Pawn = left[0] if left.size() == 1 else v
		ending = 12.0
		tell("end", [w.id, w.kills, time])
		print("END winner=%s kills=%d time=%.0f" % [w.title, w.kills, time])
		finished.emit(w)

func _snapshots() -> void:
	var left := 0
	for q: Pawn in pawns.values(): left += int(q.alive)
	for peer in people:
		var p: Pawn = null
		for q: Pawn in pawns.values():
			if q.peer == peer: p = q
		var o := PackedFloat32Array([time, 0, left + round_no * 100])
		var at := Vector3(0, 0, 0)
		if p == null: o.append_array(PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]))
		else:
			at = p.position
			o[1] = p.ack
			o.append_array(PackedFloat32Array([int(p.alive), at.x, at.y, at.z, p.velocity.x, p.velocity.y, p.velocity.z, int(p.grounded), int(p.gliding), p.hp, p.armor, p.balms, p.slot,
				p.slots[0][0], p.slots[0][1], p.slots[0][2], p.slots[1][0], p.slots[1][1], p.slots[1][2], p.reload_left, p.heal_left, p.kills]))
		for q: Pawn in pawns.values():
			if q == p or not q.alive: continue
			if p != null and p.alive and q.position.distance_to(at) > 260: continue # never reveal far players
			var f := int(q.grounded) | int(q.gliding) << 1 | int(q.crouched) << 2 | int(q.aiming) << 3 | int(q.reload_left > 0) << 4
			o.append_array(PackedFloat32Array([q.id, q.position.x, q.position.y, q.position.z, q.yaw, q.pitch, f, q.slots[q.slot][0]]))
		net.s_snap.rpc_id(peer, o)
