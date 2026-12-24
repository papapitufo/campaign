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

func _init(server: Node, pawn: Pawn, sd: int) -> void:
	sv = server
	me = pawn
	rng.seed = sd
	skill = [rng.randf_range(0.0, 0.25), rng.randf_range(0.15, 0.6), rng.randf_range(0.5, 1.0)][server.level]
	think = rng.randf() * 0.3
	yaw = pawn.yaw
	goal = _wander()

func _wander() -> Vector3:
	var a: Arena = sv.arena
	if rng.randf() < 0.6 and a.loot_spots.size() > 0: return a.loot_spots[rng.randi() % a.loot_spots.size()]
	var h: Vector4 = a.hills[rng.randi() % a.hills.size()]
	return Vector3(h.x + rng.randf_range(-25, 25), 0, h.y + rng.randf_range(-25, 25))

func _think() -> void:
	foe = null
	var best := 75.0
	for p: Pawn in sv.pawns.values():
		if p == me or not p.alive or p.gliding: continue
		var d := me.position.distance_to(p.position)
		if d > best: continue
		if p.peer != 0 and sv.level < 2 and (sv.time < 40.0 or d > 45.0): continue # let people land and loot
		var to := (p.eye() - me.eye()).normalized()
		if d > 14 and to.dot(Rules.forward(yaw, 0)) < 0.2: continue
		if p.crouched and d > 40: continue
		if me.ray(me.eye(), p.eye()).is_empty():
			best = d
			foe = p
	var a: Arena = sv.arena
	var fc := Rules.forecast(sv.time)
	var need: float = fc[2] + 1.0
	if (fc[1] or fc[0] < 32.0) and a.height(me.position.x, me.position.z) < need:
		var pick := Vector3.ZERO
		var cost := INF
		for h in a.hills: # nearest hill that stays dry
			var c := Vector2(h.x - me.position.x, h.y - me.position.z).length()
			if a.height(h.x, h.y) > need and c < cost:
				cost = c
				pick = Vector3(h.x + rng.randf_range(-7, 7), 0, h.y + rng.randf_range(-7, 7))
		if cost == INF: pick = Vector3(a.hills[0].x, 0, a.hills[0].y)
		if a.height(goal.x, goal.z) < need: goal = pick
	elif me.slots[1][0] < 0 or rng.randf() < 0.15:
		var near := 60.0
		for l in sv.loot.values():
			if l[0] >= 100 or l[0] == 0: continue
			var d: float = me.position.distance_to(l[1])
			if d < near and me.slots[1][0] < 0 and l[1].y > Rules.sea(sv.time):
				near = d
				goal = l[1]
	if Vector2(goal.x - me.position.x, goal.z - me.position.z).length() < 2.5: goal = _wander()
	if rng.randf() < 0.25: strafe = -strafe
	err = Vector2(rng.randfn(), rng.randfn()) * lerpf(0.075, 0.014, skill)

func input(dt: float) -> PackedFloat32Array:
	think -= dt
	if think <= 0:
		think = rng.randf_range(0.22, 0.38)
		_think()
	var b := 0
	var move := Vector2.ZERO
	var to := goal - me.position
	var want := atan2(-to.x, -to.z)
	var want_p := 0.0
	var gun: Dictionary = Rules.GUNS[me.slots[me.slot][0]]
	if foe != null and foe.alive and not me.gliding:
		seen_for += dt
		var d := me.eye().distance_to(foe.eye())
		var at := foe.eye() - Vector3(0, 0.35, 0) - me.aim_origin()
		want = atan2(-at.x, -at.z) + err.x
		want_p = atan2(at.y, Vector2(at.x, at.z).length()) + err.y
		if d > 12: b |= Rules.AIM
		move = Vector2(strafe * 0.8, -0.6 if d > gun.far * 0.7 else 0.25)
		var react := lerpf(1.0, 0.3, skill)
		fire_gate -= dt
		if seen_for > react and absf(angle_difference(yaw, want)) < 0.10 and fire_gate <= 0:
			b |= Rules.FIRE
			if not gun.auto: fire_gate = 60.0 / gun.rpm + rng.randf_range(0.08, 0.35)
			elif rng.randf() < 0.05: fire_gate = rng.randf_range(0.2, 0.6)
	else:
		seen_for = maxf(0, seen_for - dt * 2)
		move = Vector2(0, -1)
		if not me.gliding: b |= Rules.SPRINT
		if me.hp < 60 and me.balms > 0: b |= Rules.HEAL
		if me.slots[me.slot][1] < gun.mag * 0.5: b |= Rules.RELOAD
		if sv.time > 1 and int(sv.time * 2) % 2 == 0: b |= Rules.USE
		# walk around things that block the way
		var ahead := Rules.forward(want + detour, 0)
		var low := me.position + Vector3(0, 0.8, 0)
		if not me.gliding and not me.ray(low, low + ahead * 2.4).is_empty():
			if detour == 0: detour_dir = 1.0 if rng.randf() < 0.5 else -1.0
			detour = clampf(detour + detour_dir * 3.5 * dt, -2.2, 2.2)
		else: detour = move_toward(detour, 0, 0.7 * dt)
		want += detour
		if me.position.distance_to(last) < 1.2 * dt and me.grounded: stuck += dt
		else: stuck = maxf(0, stuck - dt)
		if stuck > 0.5: b |= Rules.JUMP
		if stuck > 2.0:
			stuck = 0
			goal = _wander()
	last = me.position
	if me.slots[me.slot][1] + me.slots[me.slot][2] == 0 or (me.slot == 0 and me.slots[1][0] > 0 and me.slots[1][1] + me.slots[1][2] > 0):
		if int(sv.time * 4) % 2 == 0: b |= Rules.SWAP
	var turn := lerpf(4.0, 9.0, skill) * dt
	yaw = rotate_toward(yaw, want, turn)
	pitch = move_toward(pitch, want_p, turn)
	return PackedFloat32Array([0, move.x, move.y, yaw, pitch, b, sv.time])
