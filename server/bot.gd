class_name Bot
extends RefCounted
# Produces the same input packets a human sends, so bots obey every rule players do.
var sv: Node
var me: Pawn
var rng := RandomNumberGenerator.new()
var goal := Vector3.ZERO
var foe: Pawn
var seen_for := 0.0
var think := 0.0
var yaw := 0.0
var pitch := 0.0
var err := Vector2.ZERO
var strafe := 1.0
var stuck := 0.0
var detour := 0.0
var detour_dir := 1.0
var last := Vector3.ZERO
var fire_gate := 0.0
var skill := 0.5
var hurry := false
var cover := Vector3.INF # where it is backing off to
var cover_for := 0.0
var last_seen := Vector3.INF
var chase := 0.0
var best_gun := 0
var toss := 0.0 # winding up a throw
var path: Array[Vector3] = []
var path_for := Vector3.INF
var heard := -1.0 # the last delivery it made up its mind about
var was_hp := 100.0
var shelter := 0.0 # keeps the shield up this long
var rest := 0.0 # and does not raise it again before this
var with_rack := false # what it is winding up is rockets
var knock := 0.0 # until it may use a door again

func _init(server: Node, pawn: Pawn, sd: int) -> void:
	sv = server
	me = pawn
	rng.seed = sd
	skill = [rng.randf_range(0.0, 0.25), rng.randf_range(0.15, 0.6), rng.randf_range(0.5, 1.0)][server.level]
	think = rng.randf() * 0.3
	yaw = pawn.yaw
	goal = _wander()

func _inside(safe: Vector3) -> Vector3:
	var p := Vector3.ZERO
	for t in 8:
		var q := rng.randf() * TAU
		var d := sqrt(rng.randf()) * safe.z * 0.75
		p = Vector3(safe.x + cos(q) * d, 0, safe.y + sin(q) * d)
		if sv.arena.height(p.x, p.z) > 0.5 and sv.arena.open(p.x, p.z): break
	return p

func _loot_goal(a: Arena) -> Vector3: # bots search ground floors and open ground
	for t in 8:
		var p: Vector3 = a.loot_spots[rng.randi() % a.loot_spots.size()]
		if absf(p.y - a.height(p.x, p.z)) < 1.0: return p
	return a.loot_spots[0]

func _wander() -> Vector3:
	var a: Arena = sv.arena
	if rng.randf() < lerpf(0.0, 0.75, smoothstep(70.0, 240.0, sv.time)): return _inside(sv.zone.next_ring(sv.time))
	if a.rail and rng.randf() < 0.10: # down to the trains, or up to them
		var p: Vector3 = a.rail.spots[rng.randi() % a.rail.spots.size()]
		if me.position.distance_to(p) < 90.0: return p
	if rng.randf() < 0.6 and a.loot_spots.size() > 0: return _loot_goal(a)
	var h: Vector4 = a.hills[rng.randi() % a.hills.size()]
	return Vector3(h.x + rng.randf_range(-25, 25), 0, h.y + rng.randf_range(-25, 25))

# How well each gun suits a distance: [best from, best to]
const SUITS := [[0.0, 12.0], [0.0, 11.0], [6.0, 45.0], [28.0, 110.0], [50.0, 200.0], [0.0, 24.0], [8.0, 60.0], [5.0, 50.0], [0.0, 32.0], [15.0, 85.0], [0.0, 15.0], [0.0, 10.0]]
func _choose(d: float) -> void:
	var top := -INF
	for i in me.slots.size():
		var s: Array = me.slots[i]
		if s[0] < 0 or s[1] + s[2] == 0: continue
		var fit: Array = SUITS[s[0]]
		var score: float = -maxf(maxf(fit[0] - d, d - fit[1]), 0) - (18.0 if s[0] == 0 else 0.0) + (9.0 if i == me.slot else 0.0) - (12.0 if s[1] == 0 else 0.0)
		if score > top:
			top = score
			best_gun = i

func _think() -> void:
	foe = null
	var held := Rules.tuned(me.slots[me.slot][0], me.slots[me.slot][3])
	var scoped: bool = held.has("scope")
	var best: float = [75.0, 100.0, 140.0][sv.level] if scoped else 75.0
	for p: Pawn in sv.pawns.values():
		if p == me or not p.alive or p.gliding: continue
		var d := me.position.distance_to(p.position)
		if d > best: continue
		if p.peer == 0 and d > lerpf(9.0, 110.0, smoothstep(60.0, 430.0, sv.time)) and p.brain.foe != me: continue # among themselves they loot first and hunt later
		if p.peer != 0 and sv.level < 2 and (sv.time < 40.0 or d > 45.0): continue # let people land and loot
		var to := (p.eye() - me.eye()).normalized()
		if d > 14 and to.dot(Rules.forward(yaw, 0)) < 0.2: continue
		if p.crouched and d > 40: continue
		if p.crouched and d > 7.0 and p.brain == null and sv.arena.in_bush(p.position) and foe != p: continue # keeping down behind the greenery
		if me.ray(me.eye(), p.eye()).is_empty() and (sv.clouds.is_empty() or not sv.smoked(me.eye(), p.eye())):
			best = d
			foe = p
	_choose(best if foe != null else 25.0)
	if foe != null:
		last_seen = foe.position
		chase = 5.0
		if cover == Vector3.INF and rng.randf() < lerpf(0.25, 0.9, skill) and (me.hp < 45 or (me.reload_left > 0.8 and best < 40)): _find_cover()
		if toss <= 0 and (me.bombs[0] > 0 or me.bombs[2] > 0) and best > 9.0 and best < (34.0 if me.bombs[2] > 0 else 18.0) and me.cool <= 0 and rng.randf() < 0.10 + 0.15 * skill:
			toss = 0.9
			with_rack = false
		elif toss <= 0 and me.bombs[Rules.RACK] > 0 and best > 18.0 and me.cool <= 0 and rng.randf() < 0.06 + 0.12 * skill and me.ray(me.eye(), me.eye() + Vector3(0, 9, 0) + Rules.forward(yaw, 0) * 9.0).is_empty(): # only under an open sky
			toss = 1.1
			with_rack = true
	elif chase > 0 and last_seen != Vector3.INF and not hurry and me.hp > 50 and rng.randf() < 0.5: goal = last_seen
	var st: Array = sv.zone.status(sv.time)
	var safe: Vector3 = sv.zone.next_ring(sv.time)
	var gap := Vector2(me.position.x - safe.x, me.position.z - safe.y).length() - safe.z * 0.85
	hurry = (st[2] or st[1] < 22.0 + gap / 3.5) and gap > 0
	if hurry:
		if Vector2(goal.x - safe.x, goal.z - safe.y).length() > safe.z * 0.8: goal = _inside(safe)
	elif me.slots[1][0] < 0 or rng.randf() < 0.15 or (me.hp < 70 and me.balms + me.kits == 0):
		var near := 60.0
		for l in sv.loot.values():
			var cure: bool = l[0] == Rules.BALM or l[0] == Rules.KIT
			if l[0] == 0 or (l[0] >= 100 and not (cure and me.hp < 70)): continue
			var d: float = me.position.distance_to(l[1])
			if d < near and absf(l[1].y - me.position.y) < 2.5 and (me.slots[1][0] < 0 or cure) and sv.zone.outside(l[1], sv.time + 20.0) < 0:
				near = d
				goal = l[1]
	var post: Dictionary = sv.parcels.news(sv.time)
	if not post.is_empty() and post.called != heard and sv.time > post.lands - 12.0: # one roll each: worth the walk, or a trap?
		heard = post.called
		if not hurry and me.position.distance_to(post.at) < 150.0 and me.hp > 45 and rng.randf() < 0.55: goal = post.at
	elif goal == post.get("at", Vector3.INF) and sv.time < post.lands + 0.5 and me.position.distance_to(goal) < 9.0: goal = post.at + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7)) # not underneath
	if Vector2(goal.x - me.position.x, goal.z - me.position.z).length() < 2.5: goal = _wander()
	if rng.randf() < 0.25: strafe = -strafe
	err = Vector2(rng.randfn(), rng.randfn()) * lerpf(0.075, 0.014, skill)

# The nearest spot the enemy cannot see
func _find_cover() -> void:
	var near := INF
	for i in 14:
		var a := i * TAU / 14 + rng.randf() * 0.3
		for d in [3.0, 6.5, 11.0]:
			var p := me.position + Vector3(cos(a) * d, 0, sin(a) * d)
			p.y = maxf(sv.arena.height(p.x, p.z), me.position.y - 1.5) if not sv.arena.dry(me.position) else me.position.y
			if d >= near or sv.zone.outside(p, sv.time + 6.0) > 0: continue
			var chest := p + Vector3(0, 1.1, 0)
			if me.ray(foe.eye(), chest).is_empty(): continue
			if not me.ray(me.position + Vector3(0, 0.8, 0), chest).is_empty(): continue # must be able to walk there
			near = d
			cover = p
	cover_for = 5.0

# Stuck in a room: feel out the floor in small steps, round tables and through inner doorways, to the nearest way out.
const PACE := 0.6
var aim_for := Vector3.INF # the point it is walking to, the closest it has been, and for how long it has got no closer
var closest := INF
var no_nearer := 0.0
var indoors := 0 # points of the path that are still inside
func _way_out(house: int) -> Array[Vector3]:
	var h: Dictionary = sv.arena.houses[house]
	var from := me.position
	var y := from.y + 0.45
	var seen := {Vector2i.ZERO: Vector2i.ZERO}
	var line: Array[Vector2i] = [Vector2i.ZERO]
	var n := 0
	while n < line.size() and n < 1100:
		var c := line[n]
		n += 1
		var p := Vector3(from.x + c.x * PACE, y, from.z + c.y * PACE)
		for o: Transform3D in h.doors:
			var q: Vector3 = o.affine_inverse() * p
			if absf(q.x) > 0.5 or q.z < 0.7 or q.z > 1.7 or absf(q.y) > 1.2: continue
			var out: Array[Vector3] = [p - Vector3(0, 0.45, 0)]
			while c != Vector2i.ZERO:
				out.push_front(Vector3(from.x + c.x * PACE, from.y, from.z + c.y * PACE))
				c = seen[c]
			return out
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if seen.has(c + d): continue
			var to := p + Vector3(d.x, 0, d.y) * PACE
			var side := Vector3(-d.y, 0, d.x) * 0.27
			var free := true
			for e in [-side, side]:
				var hit := me.ray(p + e, to + e + Vector3(d.x, 0, d.y) * 0.2)
				if not hit.is_empty() and not hit.collider.has_meta("door"): free = false
			if not free: continue
			seen[c + d] = c
			line.append(c + d)
	return []

# The next point on the way to the goal, going through doors.
func _step_to() -> Vector3:
	if me.gliding: return goal
	if path_for != goal:
		path_for = goal
		var house := -1
		for q in sv.arena.inside:
			if q[0] == goal: house = q[1]
		path = sv.arena.route(me.position, goal, house)
		indoors = 0
	while path.size() > 1 and Vector2(path[0].x - me.position.x, path[0].z - me.position.z).length() < (0.7 if indoors == 0 else 0.4):
		path.pop_front()
		indoors = maxi(0, indoors - 1)
	return path[0]

func input(dt: float) -> PackedFloat32Array:
	think -= dt
	if think <= 0:
		think = rng.randf_range(0.22, 0.38)
		_think()
	var b := 0
	var move := Vector2.ZERO
	var to := _step_to() - me.position
	var want := atan2(-to.x, -to.z)
	var want_p := 0.0
	var gun := Rules.tuned(me.slots[me.slot][0], me.slots[me.slot][3])
	chase = maxf(0, chase - dt)
	cover_for -= dt
	if cover_for <= 0: cover = Vector3.INF
	toss = maxf(0, toss - dt)
	shelter = maxf(0, shelter - dt)
	rest = maxf(0, rest - dt)
	if me.hp < was_hp - 1.0 and foe != null and rest <= 0 and me.shield > 50 and rng.randf() < 0.10 + 0.45 * skill: # that hurt
		shelter = rng.randf_range(0.7, 1.7)
		rest = shelter + rng.randf_range(3.0, 7.0)
	was_hp = me.hp
	if foe != null and foe.alive and not me.gliding:
		seen_for += dt
		var d := me.eye().distance_to(foe.eye())
		var t: float = d / gun.speed
		var at := foe.eye() - Vector3(0, 0.35, 0) - me.aim_origin()
		at += foe.velocity * t * lerpf(0.4, 1.0, skill) + Vector3(0, 0.5 * Rules.GRAVITY * t * t, 0) # lead and drop
		var far: bool = gun.has("scope") and d > 38.0
		var shake := err * (0.45 if far else 1.0)
		want = atan2(-at.x, -at.z) + shake.x
		want_p = atan2(at.y, Vector2(at.x, at.z).length()) + shake.y
		if d > 12: b |= Rules.AIM
		move = Vector2(strafe * 0.8, -0.6 if d > gun.far * 0.7 else 0.25)
		if far: # settle down for the long shot, shift now and then
			move = Vector2(strafe * 0.7, 0) if fmod(sv.time + me.id * 1.7, 5.0) < 1.1 else Vector2.ZERO
			b |= Rules.CROUCH
		if cover != Vector3.INF:
			var away := cover - me.position
			if Vector2(away.x, away.z).length() > 0.6:
				var local := Basis(Vector3.UP, -yaw) * away.normalized()
				move = Vector2(local.x, local.z).normalized()
				b &= ~(Rules.CROUCH | Rules.AIM)
				if me.bombs[1] > 0 and me.hp < 40 and me.cool <= 0 and int(sv.time * 4) % 2 == 0: b |= Rules.SMOKE
		var react := lerpf(1.0, 0.3, skill) + (0.6 if far else 0.0)
		fire_gate -= dt
		if toss > 0:
			var kind := Rules.RACK if with_rack else (0 if me.bombs[0] > 0 and d < 18.0 else 2)
			b |= Rules.BOMB * (kind + 1)
			var quick: float = Rules.BOMBS[kind].speed
			want_p = 0.5 * asin(clampf(15.0 * d / (quick * quick), 0, 1)) - 0.22
			if absf(pitch - want_p) < (0.02 if with_rack else 0.08) and absf(angle_difference(yaw, want)) < (0.03 if with_rack else 0.12):
				b |= Rules.FRAG
				toss = 0.0
		elif shelter > 0: b |= Rules.GUARD
		elif seen_for > react and absf(angle_difference(yaw, want)) < (0.03 if far else 0.10) and fire_gate <= 0:
			b |= Rules.FIRE
			if not gun.auto: fire_gate = 60.0 / gun.rpm + rng.randf_range(0.08, 0.35)
			elif rng.randf() < 0.05: fire_gate = rng.randf_range(0.2, 0.6)
	else:
		seen_for = maxf(0, seen_for - dt * 2)
		move = Vector2(0, -1)
		if not me.gliding and indoors == 0: b |= Rules.SPRINT
		if me.hp < 60 and me.balms + me.kits > 0: b |= Rules.HEAL
		if me.slots[me.slot][1] < gun.mag * 0.5: b |= Rules.RELOAD
		if sv.time > 1 and int(sv.time * 2) % 2 == 0: b |= Rules.USE
		# walk around things that block the way
		var ahead := Rules.forward(want + detour, 0)
		var low := me.position + Vector3(0, 0.8, 0)
		if indoors > 0: detour = 0.0
		var block := {} if me.gliding or indoors > 0 else me.ray(low, low + ahead * 2.4)
		knock -= dt
		var door: Array = sv.arena.door_near(me.position, yaw) if not me.gliding else [-1, INF]
		if door[0] >= 0:
			b &= ~Rules.USE # leaves open ones alone
			if sv.arena.doors[door[0]].state == 0 and knock <= 0:
				b |= Rules.USE
				knock = 0.7
		if not block.is_empty() and block.collider.has_meta("door"): detour = move_toward(detour, 0, 3.0 * dt) # walks up to it
		elif not block.is_empty():
			if detour == 0: detour_dir = 1.0 if rng.randf() < 0.5 else -1.0
			detour = clampf(detour + detour_dir * 3.5 * dt, -2.2, 2.2)
		else: detour = move_toward(detour, 0, 0.7 * dt)
		want += detour
		if me.position.distance_to(last) < 1.2 * dt and me.grounded: stuck += dt
		else: stuck = maxf(0, stuck - dt)
		if stuck > 0.5: b |= Rules.JUMP
		var gap := Vector2(to.x, to.z).length()
		if not path.is_empty() and path[0] != aim_for or gap < closest - 0.4:
			aim_for = path[0] if not path.is_empty() else Vector3.INF
			closest = gap
			no_nearer = 0.0
		elif not me.gliding: no_nearer += dt # shuffling along a wall is not getting anywhere either
		if stuck > 2.0 or no_nearer > 4.0:
			stuck = 0
			no_nearer = 0.0
			closest = INF
			var house: int = sv.arena.house_at(me.position)
			var out: Array[Vector3] = _way_out(house) if house >= 0 else ([] as Array[Vector3])
			if out.is_empty():
				path_for = Vector3.INF
				goal = _wander()
			else:
				if sv.arena.inside.any(func(q): return q[0] == goal): goal = _inside(sv.zone.next_ring(sv.time)) # not that room again
				path_for = goal
				path = out
				indoors = out.size()
				path.append_array(sv.arena.route(out[-1] + Vector3(0, 0, 0), goal, -1))
	last = me.position
	if foe == null and me.hp < 60 and me.balms + me.kits > 0 and me.heal_left <= 0 and int(sv.time * 4) % 2 == 0: b |= Rules.HEAL
	b |= Rules.PICK * (best_gun + 1)
	if me.car >= 0: b = Rules.USE if int(sv.time * 4) % 2 == 0 else 0 # took over from someone who left at the wheel
	var turn := lerpf(4.0, 9.0, skill) * dt
	yaw = rotate_toward(yaw, want, turn)
	pitch = move_toward(pitch, want_p, turn)
	return PackedFloat32Array([0, move.x, move.y, yaw, pitch, b, sv.time])
