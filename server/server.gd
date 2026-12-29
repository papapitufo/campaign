class_name Server
extends Node3D
# Authoritative match. Clients only ever send inputs.
const NAMES := ["Tock", "Rivet", "Mumble", "Sprocket", "Dimmer", "Pocket", "Fuse", "Clank", "Wobble", "Static", "Gasket", "Ember", "Ditto", "Pixel", "Magnet", "Toggle"]
var net: Net
var arena: Arena
var zone: Zone
var parcels: Parcels
var opened := 0 # deliveries that have landed
var pawns := {} # id -> Pawn
var people := {} # peer -> [name, body, paint]
var rounds: Array = [] # bullets in flight: [shooter, gun with fittings, position, velocity, metres flown, view delay, shot tally]
var cans: Array = [] # thrown canisters: [thrower, kind, position, velocity, fuse]
var racks: Array = [] # rockets still to leave a back: [who, how many, seconds to the next, velocity]
var fuses: Array = [] # wrecked cars about to go up: [car, seconds, who did it]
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
var test_fall := false
var test_door := false
var test_ride := -1 # and beside the platform of this train
var handy := false # for tests: people start beside a car with some of everything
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
	racks.clear()
	fuses.clear()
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
	parcels = Parcels.new(sd, arena, zone)
	opened = 0
	for s in arena.loot_spots:
		var gun := 2
		var roll := rng.randi() % 100
		for k in Rules.FINDS:
			roll -= Rules.FINDS[k]
			if roll < 0:
				gun = k
				break
		var indoors := arena.inside.any(func(q): return q[0] == s)
		_drop(gun, s, Rules.GUNS[gun].mag, Rules.GUNS[gun].res / 2, indoors)
		_drop(_extra(), s + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(0.5, 0.8)), 0, 0, indoors)
		if rng.randf() < 0.4: _drop(_extra(), s + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.8, -0.5)), 0, 0, indoors)
	var roster := people.keys()
	var turn := rng.randf() * TAU
	for i in Rules.MAX_PLAYERS:
		var p := Pawn.new()
		p.id = i + 1
		p.look = i % 3 if p.peer == 0 else people[p.peer][1]
		p.paint = (i * 5 + 1) % (Rules.PAINTS - 1) if p.peer == 0 else people[p.peer][2]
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
		if handy and p.peer != 0 and arena.cars.list.size() > 0:
			var c: Dictionary = arena.cars.list[arena.cars.list.size() / 3]
			p.gliding = false
			p.position = c.t * Vector3(-Cars.KINDS[c.kind].w - 0.8, 0.2, 0)
			p.yaw = PI
			if test_fall: # and straight down onto the road from high up
				p.position = Vector3(-10, 24, 60)
			if test_ride >= 0:
				p.position = Vector3(Rail.mid(test_ride) + Rail.side(test_ride) * 2.7, Rail.level(test_ride) + 0.1, Rail.STOPS[1] - 3.4)
			if test_door:
				var o: Transform3D = arena.doors[arena.doors.size() / 2].o
				p.position = o * Vector3(0, 0.1, 1.5)
				p.yaw = atan2(o.basis.z.x, o.basis.z.z)
			p.slots = [[0, 12, 48, 0], [2, 30, 90, 9], [4, 5, 15, 0], [1, 5, 20, 0], [6, 60, 60, 2], [-1, 0, 0, 0]]
			p.bombs = [2, 1, 3, 1, 3]
			p.hp = 62
			p.kits = 1
	running = true
	waiting = people.keys()
	patience = 170.0
	if people.size() > 0: time = -6.0
	for peer in people: _send_match(peer, sd)
	print("MATCH seed=%d map=%d humans=%d" % [sd, arena.map, people.size()])
	set_meta("seed", sd)

# What lies beside a gun: nearly a third of it heals
const EXTRAS := {Rules.BALM: 24, Rules.KIT: 7, Rules.AMMO: 17, Rules.PLATE: 13, Rules.FRAGS: 8, Rules.HORNETS: 5, Rules.SMOKES: 5, Rules.SKIPS: 8, Rules.KETTLES: 5, Rules.FIT: 2, Rules.FIT + 1: 2, Rules.FIT + 2: 2, Rules.FIT + 3: 2}
func _extra() -> int:
	var n := rng.randi() % 100
	for k in EXTRAS:
		n -= EXTRAS[k]
		if n < 0: return k
	return Rules.AMMO

func _send_match(peer: int, sd: int) -> void:
	var who := []
	var mine := 0
	for p: Pawn in pawns.values():
		who.append([p.id, p.title, p.look, p.paint])
		if p.peer == peer: mine = p.id
	var l := []
	for k in loot: l.append([k, loot[k][0], loot[k][1]])
	var moved := []
	for c in arena.cars.list: if c.moved or c.hp < Cars.KINDS[c.kind].hp: moved.append(_car_state(c))
	var ajar := []
	for i in arena.doors.size(): if arena.doors[i].state != 0: ajar.append([i, arena.doors[i].state])
	net.s_event.rpc_id(peer, "match", [sd, mine, who, l, time, round_no, arena.map, moved, ajar])

func _car_state(c: Dictionary) -> Array: return [c.id, c.driver, c.t, c.hp]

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
	var to := v.position + Vector3(rng.randf_range(-1.5, 1.5), 0.3, rng.randf_range(-1.5, 1.5))
	if not v.ray(v.position + Vector3(0, 0.3, 0), to).is_empty(): to = v.position # not through a wall
	_drop(type, _floor(v, to), mag, res, true, fits)

func on_join(peer: int, title: String, version: int, look: int, paint: int) -> void:
	if version != Rules.VERSION or people.has(peer):
		multiplayer.multiplayer_peer.disconnect_peer(peer)
		return
	title = title.strip_edges().left(16)
	people[peer] = [title if title != "" else "Drifter", clampi(look, 0, 2), clampi(paint, 0, Rules.PAINTS - 1)]
	print("JOIN ", peer)
	(multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(peer).set_timeout(0, 180000, 240000) # survive slow loading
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
	if test_door: print("DOORS server: used %d times, open %s" % [stats.get("doors", 0), range(arena.doors.size()).filter(func(i): return arena.doors[i].state != 0)])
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
		_mend(p, dt)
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
		if p.car >= 0: _at_wheel(p)
		if p.alive and tick % 30 == 0 and zone.outside(p.position, time) > 0:
			_hurt(p, zone.damage(time) * 0.5, null, -1, p.position)
	if arena.rail: arena.rail.move(time)
	var now := {}
	for p: Pawn in pawns.values():
		if p.alive and not p.gliding: now[p.id] = [p.feet() if p.ride < 0 else Rail.seen(p, time), p.crouched or p.car >= 0, p.lean(), p.yaw if p.guarding else INF]
	trail.append([time, now])
	if trail.size() > 30: trail.pop_front()
	_fly(dt)
	_racks(dt)
	_cans(dt)
	_fuses(dt)
	if opened < parcels.list.size() and time >= parcels.list[opened].lands: _deliver(parcels.list[opened])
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
	if absf(i[6] - time) > 0.6: i[6] = time # nobody rides on a clock of their own
	p.step(i)
	if p.rammed > 0:
		_hurt(p, 500.0, null, 112, p.position)
		p.rammed = 0.0
		if not p.alive: return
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
			if p.mending == 1:
				p.hp = 100
				p.kits -= 1
			else:
				p.hp = minf(100, p.hp + Rules.CELL)
				p.balms -= 1
	if p.gliding: return
	_heal(p, pressed)
	if p.car >= 0:
		if pressed & Rules.USE: _get_out(p)
		return
	_auto_pickup(p)
	var bomb := (b / Rules.BOMB) & 7
	if bomb > 0 and bomb <= Rules.BOMBS.size(): p.bomb = bomb - 1
	if p.busy(): return
	if p.guarding: # both arms are behind it
		p.reload_left = 0
		p.heal_left = 0
		p.cool = maxf(p.cool, 0.25)
		return
	var want := (b / Rules.PICK) & 7
	if pressed & Rules.DROP:
		_drop_gun(p, want - 1 if want > 0 and want <= Rules.SLOTS else p.slot)
		return
	if want > 0 and want <= Rules.SLOTS and want - 1 != p.slot and p.slots[want - 1][0] >= 0:
		_hold(p, want - 1)
		return
	if pressed & Rules.SWAP: # back to the weapon held before, or the next one along
		var to := p.last_slot
		for k in Rules.SLOTS:
			if to != p.slot and p.slots[to][0] >= 0: break
			to = (p.slot + 1 + k) % Rules.SLOTS
		if to != p.slot and p.slots[to][0] >= 0:
			_hold(p, to)
			return
	if pressed & Rules.USE and not _use_door(p) and not _take_gun(p): _get_in(p)
	if p.car >= 0: return
	var wants: bool = (b if gun.auto else pressed) & Rules.FIRE != 0
	if (pressed & Rules.RELOAD or (wants and s[1] == 0)) and p.reload_left <= 0 and s[1] < gun.mag and s[2] > 0:
		p.reload_left = gun.reload
	elif wants and p.cool <= 0 and p.reload_left <= 0 and s[1] > 0 and ending <= 0:
		s[1] -= 1
		p.cool = 60.0 / gun.rpm
		p.heal_left = 0
		_shoot(p, s[0] + s[3] * 16, i[6])
	if pressed & Rules.FRAG and p.bombs[p.bomb] > 0: _throw(p, p.bomb)
	elif pressed & Rules.SMOKE and p.bombs[1] > 0: _throw(p, 1)

func _heal(p: Pawn, pressed: int) -> void: # the full kit when badly hurt or when nothing else is left
	if not (pressed & Rules.HEAL) or p.hp >= 100 or p.heal_left > 0 or p.balms + p.kits == 0: return
	p.mending = 1 if p.kits > 0 and (p.hp <= 45 or p.balms == 0) else 0
	p.heal_left = Rules.KIT_T if p.mending == 1 else Rules.CELL_T

func _hold(p: Pawn, n: int) -> void:
	p.last_slot = p.slot
	p.slot = n
	p.reload_left = 0
	p.cool = 0.35

func _drop_gun(p: Pawn, n: int) -> void:
	var s: Array = p.slots[n]
	if s[0] < 0 or p.slots.filter(func(q): return q[0] >= 0).size() < 2: return # never empty-handed
	_drop(s[0], _floor(p, p.position + Rules.forward(p.yaw, 0) * 0.5 if p.ray(p.position + Vector3(0, 0.6, 0), p.position + Vector3(0, 0.6, 0) + Rules.forward(p.yaw, 0) * 0.8).is_empty() else p.position), s[1], s[2], true, s[3])
	p.slots[n] = [-1, 0, 0, 0]
	if n == p.slot:
		var to := n
		while p.slots[to][0] < 0: to = (to + 1) % Rules.SLOTS
		_hold(p, to)
		p.last_slot = to

# ---- cars ----
func _get_in(p: Pawn) -> void:
	var n := arena.cars.near(p.position)
	if n < 0 or not p.grounded: return
	var c: Dictionary = arena.cars.list[n]
	arena.cars.seat(c, p.id)
	p.board(n, c.t.basis.get_euler().y)
	p.position = c.t.origin
	p.velocity = Vector3.ZERO
	p.reload_left = 0
	tell("car", _car_state(c))

func _get_out(p: Pawn, thrown := false) -> bool:
	var to := Cars.way_out(p)
	if not to.is_finite():
		if not thrown: return false
		to = p.position + Vector3(0, Cars.KINDS[arena.cars.list[p.car].kind].roof + 0.1, 0)
	var c: Dictionary = arena.cars.list[p.car]
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	arena.cars.place(c, Transform3D(Basis(Vector3.UP, p.car_yaw) * Basis(Vector3.RIGHT, p.car_tilt), p.position))
	arena.cars.seat(c, 0)
	p.board(-1, 0)
	p.position = to
	p.velocity = Vector3.ZERO
	p.grounded = false
	tell("car", _car_state(c))
	if pace > 9.0 and not thrown: _hurt(p, (pace - 9.0) * 4.0, null, -1, c.t.origin)
	return true

# After each step at the wheel: knocks, robots in the way, deep water
func _at_wheel(p: Pawn) -> void:
	var c: Dictionary = arena.cars.list[p.car]
	arena.cars.place(c, Transform3D(Basis(Vector3.UP, p.car_yaw) * Basis(Vector3.RIGHT, p.car_tilt), p.position))
	if p.bump > 6.0:
		_dent(c, (p.bump - 5.0) * 11.0, null)
		if p.car < 0 or not p.alive: return
	p.bump = 0.0
	if p.position.y < Rules.SEA - 1.0:
		c.hp = maxf(0, c.hp - 4.0) # drowns quietly, and the driver floats up
		if c.hp <= 0:
			_get_out(p, true)
			return
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	if pace < 4.5: return
	var k: Dictionary = Cars.KINDS[c.kind]
	var back := Basis(Vector3.UP, -p.car_yaw)
	for q: Pawn in pawns.values():
		if q == p or not q.alive or q.gliding or q.car >= 0 or q.hit_by_car > time - 0.8: continue
		var d := back * (q.position - p.position)
		if absf(d.x) > k.w + 0.3 or absf(d.z) > k.l + 0.35 or d.y < -1.2 or d.y > k.waist: continue
		q.hit_by_car = time
		var harm := (pace - 2.5) * 7.0
		p.dealt += minf(harm, q.hp)
		_hurt(q, harm, p, 110, p.position)
		if p.peer != 0: net.s_event.rpc_id(p.peer, "hit", [harm, false, not q.alive])

func _dent(c: Dictionary, harm: float, by: Pawn) -> void:
	if c.hp <= 0: return
	var full: float = Cars.KINDS[c.kind].hp
	var was: float = c.hp / full
	c.hp = maxf(0, c.hp - harm)
	var now: float = c.hp / full
	if c.hp <= 0: fuses.append([c, 0.35, by])
	if c.hp <= 0 or int(was * 5) != int(now * 5): tell("car", _car_state(c)) # tell in steps, not for every bullet

func _fuses(dt: float) -> void:
	for f in fuses.duplicate():
		f[1] -= dt
		if f[1] > 0: continue
		fuses.erase(f)
		var c: Dictionary = f[0]
		if pawns.has(c.driver): _get_out(pawns[c.driver], true)
		tell("boom", [9, c.t.origin])
		_blast(c.t.origin + Vector3(0, 0.8, 0), 7.0, 120.0, f[2], 111, c)

# Harm to everyone and every car in reach that is not behind something solid
func _blast(at: Vector3, radius: float, most: float, by: Pawn, code: int, from_car := {}) -> void:
	for v: Pawn in pawns.values():
		if not v.alive or v.gliding: continue
		var mid := v.feet() + Vector3(0, 0.6 if v.crouched else 0.9, 0)
		var d: float = mid.distance_to(at)
		if d > radius: continue
		var wall := v.ray(at + Vector3(0, 0.15, 0), mid)
		if not wall.is_empty() and wall.collider.get_meta("car", -1) != from_car.get("id", -2): continue
		var harm := most * pow(1.0 - d / radius, 0.8) * (0.6 if v.car >= 0 else 1.0)
		if v.guarding and Pawn.covers(v.yaw, at - mid):
			_block(v, harm, by, at)
			continue
		if by != null and v != by: by.dealt += minf(harm, v.hp)
		_hurt(v, harm, by, code, at)
		if by != null and by.peer != 0 and v != by: net.s_event.rpc_id(by.peer, "hit", [harm, false, not v.alive])
	for i in arena.doors.size(): # blown open, away from the blast
		var o: Transform3D = arena.doors[i].o
		if arena.doors[i].state == 0 and (o * Vector3(0, 1.1, 0)).distance_to(at) < radius * 0.5:
			arena.set_door(i, 1 if (o.affine_inverse() * at).z > 0 else 2)
			tell("door", [i, arena.doors[i].state, 0])
	for c in arena.cars.list:
		var d: float = c.t.origin.distance_to(at)
		if c.hp > 0 and d < radius + 1.5: _dent(c, most * 3.2 * (1.0 - d / (radius + 1.5)), by)

# A crate comes down: a gun with everything on it, the golden plating, and repairs for whoever holds the place
func _deliver(q: Dictionary) -> void:
	opened += 1
	for p: Pawn in pawns.values(): # it does not look where it is going
		if p.alive and not p.gliding and Vector2(p.position.x - q.at.x, p.position.z - q.at.z).length() < Parcels.LID and p.position.y < q.at.y + 3.0: _hurt(p, 500.0, null, 113, q.at + Vector3(0, 4, 0))
	var gun: int = [4, 6, 9, 3, 7][rng.randi() % 5]
	var fits := 0
	for bit in [Rules.SCOPE, Rules.GRIP, Rules.LONGMAG, Rules.QUIET if rng.randf() < 0.5 else 0]: if bit and Rules.can_fit(gun, bit): fits |= bit
	var heap := [Rules.GOLD, gun, Rules.KIT, Rules.KIT, Rules.AMMO, Rules.KETTLES, Rules.HORNETS]
	for i in heap.size():
		var a: float = q.way + i * TAU / (heap.size() - 1)
		var at: Vector3 = q.at + (Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * 0.95)
		if heap[i] < 100: _drop(gun, at, Rules.tuned(gun, fits).mag, Rules.GUNS[gun].res, false, fits)
		else: _drop(heap[i], at, 0, 0)
	stats.parcels = stats.get("parcels", 0) + 1

func _auto_pickup(p: Pawn) -> void:
	if (tick + p.id) % 6 != 0: return
	for k in loot.keys():
		var l: Array = loot[k]
		if l[0] < 100 or p.position.distance_squared_to(l[1]) > 2.6: continue
		if l[0] == Rules.AMMO:
			for s in p.slots:
				if s[0] >= 0: s[2] = mini(s[2] + Rules.GUNS[s[0]].mag * 2, Rules.GUNS[s[0]].res * 2)
		elif l[0] >= Rules.FIT and l[0] < Rules.FIT + 4:
			var bit: int = 1 << (l[0] - Rules.FIT)
			var into: Array = []
			for q in Rules.SLOTS: # the gun in hand first
				var g: Array = p.slots[(p.slot + q) % Rules.SLOTS]
				if into.is_empty() and g[0] >= 0 and not g[3] & bit and Rules.can_fit(g[0], bit): into = g
			if into.is_empty(): continue
			into[3] |= bit
		elif Rules.bomb_of(l[0]) >= 0:
			var n := Rules.bomb_of(l[0])
			if p.bombs[n] >= Rules.BOMBS[n].most: continue
			p.bombs[n] += 1
			if p.bombs[p.bomb] == 0 or (p.bomb == 1 and n != 1 and p.bombs[n] == 1): p.bomb = n
		elif l[0] == Rules.BALM:
			if p.balms >= 5: continue
			p.balms += 1
		elif l[0] == Rules.KIT:
			if p.kits >= 2: continue
			p.kits += 1
		elif l[0] == Rules.CORE: # what is left in a beaten robot: ammunition for everything and some armour
			for s in p.slots:
				if s[0] >= 0: s[2] = mini(s[2] + Rules.GUNS[s[0]].mag * 2, Rules.GUNS[s[0]].res * 2)
			p.armor = maxf(p.armor, minf(100, p.armor + 25))
		elif l[0] == Rules.GOLD:
			if p.armor >= 150: continue
			p.armor = 150
			tell("gold", [p.id])
		else:
			if p.armor >= 100: continue
			p.armor = minf(100, p.armor + 50)
		_take(p, k)

func _take(p: Pawn, k: int) -> void:
	if p.peer != 0: net.s_event.rpc_id(p.peer, "got", [loot[k][0]])
	loot.erase(k)
	tell("loot-", [k])

# A door in front of it goes before a gun lying further off
func _use_door(p: Pawn) -> bool:
	var q := arena.door_near(p.position, p.yaw)
	if q[0] < 0: return false
	for k in loot: if loot[k][0] < 100 and p.position.distance_to(loot[k][1]) < minf(q[1], 2.4): return false
	var to := arena.door_next(q[0], p.position, pawns.values().filter(func(v): return v.alive).map(func(v): return v.position))
	if to >= 0:
		arena.set_door(q[0], to)
		stats.doors = stats.get("doors", 0) + 1
	tell("door", [q[0], arena.doors[q[0]].state, p.id])
	return true

func _take_gun(p: Pawn) -> bool:
	var best := 0
	var near := 2.4
	for k in loot:
		if loot[k][0] < 100 and p.position.distance_to(loot[k][1]) < near:
			near = p.position.distance_to(loot[k][1])
			best = k
	if best == 0: return false
	var l: Array = loot[best]
	for s in p.slots: # same gun: take the ammunition
		if s[0] == l[0]:
			s[2] = mini(s[2] + l[2] + l[3], Rules.GUNS[l[0]].res * 2)
			s[3] |= l[4]
			_take(p, best)
			return true
	var at := p.slot
	for k in range(Rules.SLOTS - 1, -1, -1): if p.slots[k][0] < 0: at = k # the first empty place, or swap with the one in hand
	var old: Array = p.slots[at]
	_take(p, best)
	if old[0] >= 0: _drop(old[0], _floor(p, p.position), old[1], old[2], true, old[3])
	p.slots[at] = [l[0], l[2], l[3], l[4]]
	if at == p.slot or p.slots[p.slot][0] == 0 or p.slots[p.slot][1] + p.slots[p.slot][2] == 0: _hold(p, at) # better than the pistol: straight into the hands
	return true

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
		var wall := p.ray(from, from + step, 3)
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
		if who != 0 and (past[who].size() > 3 and not is_inf(past[who][3]) and Pawn.covers(past[who][3], -dir) or pawns[who].guarding and Pawn.covers(pawns[who].yaw, -dir)):
			_block(pawns[who], Rules.tuned(b[1] % 16, b[1] / 16).dmg, p, p.position)
			continue
		if who == 0:
			if wall.is_empty() and b[4] < 450.0 and from.y > -8.0:
				b[2] = from + step
				keep.append(b)
			elif not wall.is_empty() and wall.collider.has_meta("car"):
				_dent(arena.cars.list[wall.collider.get_meta("car")], Rules.GUNS[b[1] % 16].dmg, p)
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
	p.bombs[kind] -= 1
	p.cool = maxf(p.cool, 0.6)
	p.heal_left = 0
	var vel := Rules.throw_speed(p, kind)
	if kind == Rules.RACK:
		racks.append([p, Rules.SALVO, 0.10, vel])
		tell("rack", [p.id])
		stats.salvos = stats.get("salvos", 0) + 1
	else: _loose(p, kind, Rules.throw_from(p, kind), vel)
	if p.bombs[kind] == 0 and kind == p.bomb: # move on to something there is some of
		for k in p.bombs.size(): if p.bombs[p.bomb] == 0: p.bomb = (p.bomb + 1) % p.bombs.size()

func _loose(p: Pawn, kind: int, from: Vector3, vel: Vector3) -> void:
	cans.append([p, kind, from, vel, Rules.BOMBS[kind].fuse])
	tell("can", [p.id, kind, from, vel])

# One rocket after another, each a little off the line of the others
func _racks(dt: float) -> void:
	for r in racks.duplicate():
		var p: Pawn = r[0]
		r[2] -= dt
		if r[2] > 0 and p.alive: continue
		if not p.alive or r[1] <= 0 or p.car >= 0:
			racks.erase(r)
			continue
		var vel: Vector3 = r[3]
		var side := vel.cross(Vector3.UP).normalized()
		_loose(p, Rules.RACK, Rules.throw_from(p, Rules.RACK), vel.rotated(Vector3.UP, rng.randf_range(-0.032, 0.032)).rotated(side, rng.randf_range(-0.018, 0.018)) if r[1] < Rules.SALVO else vel)
		r[1] -= 1
		r[2] = Rules.SALVO_GAP

# The shield takes it instead of the robot
func _block(v: Pawn, d: float, by: Pawn, from: Vector3) -> void:
	if not v.alive or ending > 0 or v.shield <= 0: return
	stats.blocked = stats.get("blocked", 0) + 1
	v.shield -= d
	v.shield_wait = Rules.SHIELD_REST
	if v.shield <= 0:
		v.shield = 0.0
		v.shield_wait = Rules.SHIELD_LOST
		tell("broke", [v.id])
	if v.peer != 0: net.s_event.rpc_id(v.peer, "blocked", [d, from])
	if by != null and by.peer != 0 and by != v: net.s_event.rpc_id(by.peer, "hit", [0.0, false, false, true])

func _mend(p: Pawn, dt: float) -> void:
	p.shield_wait = maxf(0, p.shield_wait - dt)
	if p.shield_wait > 0 or p.shield >= Rules.SHIELD: return
	p.shield = maxf(p.shield, Rules.SHIELD * 0.3) # back in one piece, if not as good as new
	if not p.guarding: p.shield = minf(Rules.SHIELD, p.shield + Rules.SHIELD_MEND * dt)

func _cans(dt: float) -> void:
	for c in cans.duplicate():
		var kind: Dictionary = Rules.BOMBS[c[1]]
		var n := Rules.lob(c[0], c[2], c[3], dt, c[1])
		if kind.touch: # also goes off against a robot
			for v: Pawn in pawns.values():
				if v != c[0] and v.alive and not v.gliding and Geometry3D.get_closest_point_to_segment(v.feet() + Vector3(0, 0.9, 0), c[2], n[0]).distance_to(v.feet() + Vector3(0, 0.9, 0)) < 0.9: n[2] = true
		c[2] = n[0]
		c[3] = n[1]
		c[4] -= dt
		if c[4] > 0 and not n[2]: continue
		cans.erase(c)
		tell("boom", [c[1], c[2]])
		stats.boom = stats.get("boom", 0) + 1
		if c[1] == 1:
			clouds.append([c[2], time + Rules.SMOKE_T])
			continue
		_blast(c[2], kind.blast, kind.harm, c[0], 100 + c[1])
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
	else:
		stats.burned += 1
		var why := "lost_%d" % g # -1 the Front, 112 a train, 113 a delivery
		stats[why] = stats.get(why, 0) + 1
	if v.car >= 0: _get_out(v, true)
	_drop(Rules.CORE, _floor(v, v.position), 0, 0, true) # everyone leaves something worth walking over for
	for s in v.slots:
		if s[0] >= 0: _spill(s[0], v, s[1], s[2], s[3])
	for n in maxi(1, v.balms): _spill(Rules.BALM, v, 0, 0)
	for n in v.kits: _spill(Rules.KIT, v, 0, 0)
	for k in v.bombs.size(): for n in v.bombs[k]: _spill(Rules.bomb_loot(k), v, 0, 0)
	if v.armor >= 25: _spill(Rules.PLATE, v, 0, 0)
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
			o.append_array(PackedFloat32Array([int(p.alive), at.x, at.y, at.z, p.velocity.x, p.velocity.y, p.velocity.z, int(p.grounded), int(p.gliding), p.hp, p.armor, p.balms, p.kits, p.slot, p.reload_left, p.heal_left, p.kills, p.bombs[0], p.bombs[1], p.bombs[2], p.bombs[3], p.bomb,
				p.climb_left, p.climb_time, p.climb_from.x, p.climb_from.y, p.climb_from.z, p.climb_to.x, p.climb_to.y, p.climb_to.z, p.slide_rest,
				p.car, p.car_yaw, arena.cars.list[p.car].hp / Cars.KINDS[arena.cars.list[p.car].kind].hp if p.car >= 0 else 0.0]))
			for s in p.slots: o.append_array(PackedFloat32Array(s))
			o.append_array(PackedFloat32Array([p.land, p.land_time, p.ride, p.ride_t, p.shield, p.bombs[Rules.RACK]]))
		for q: Pawn in pawns.values():
			if q == p or not q.alive: continue
			if p != null and p.alive and q.position.distance_to(at) > 260: continue # never reveal far players
			var f := int(q.grounded) | int(q.gliding) << 1 | int(q.crouched) << 2 | int(q.aiming) << 3 | int(q.reload_left > 0) << 4 | int(q.climb_left > 0) << 5 | int(q.on_ladder) << 6 | q.heft << 7 | (int(15.0 * clampf(1.0 - q.climb_left / q.climb_time, 0, 1)) << 9 if q.climb_left > 0 else 0) | (q.ride + 1) << 13 | int(q.armor > 100) << 16 | int(q.guarding) << 17
			var there := Rail.seen(q, time) # everybody else is told where the train has got to
			o.append_array(PackedFloat32Array([q.id, there.x, there.y, there.z, q.yaw, q.pitch, f, q.slots[q.slot][0] + q.slots[q.slot][3] * 16, q.car, q.car_yaw]))
		net.s_snap.rpc_id(peer, o)
