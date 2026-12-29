extends SceneTree
# The rules of weapons, canisters, healing, cars and what a beaten robot leaves. Run: Godot --headless --path . --fixed-fps 60 -s res://tests/gear.gd
class Hand extends RefCounted: # stands in for a player's controller
	var move := Vector2.ZERO; var yaw := 0.0; var pitch := 0.0; var b := 0
	func input(_dt: float) -> PackedFloat32Array: return PackedFloat32Array([0, move.x, move.y, yaw, pitch, b, 0])
var sv: Server
var a: Pawn; var h := Hand.new()
var bad := 0
func ok(n: String, yes: bool, more := "") -> void:
	print("%s  %s  %s" % ["ok  " if yes else "FAIL", n, more]); if not yes: bad += 1
func steps(n: int) -> void: for i in n: await physics_frame
func press(b: int) -> void:
	h.b = b; await steps(3); h.b = 0; await steps(3)
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var net := Net.new(); sv = Server.new(); sv.net = net; net.owner_obj = sv; root.add_child(net); root.add_child(sv)
	sv.map = 1; sv.fixed_seed = 5; sv.start_match(); sv.time = 1.0
	await steps(3)
	var idle := Hand.new()
	for p: Pawn in sv.pawns.values(): p.brain = idle; p.gliding = false; p.position = Vector3(190, 3.2, -100 + p.id * 3); p.hp = 100
	a = sv.pawns[1]; a.brain = h
	var open := Vector3(-10, 3.1, 60); a.position = open
	for k in sv.loot.keys(): if sv.loot[k][1].distance_to(open) < 14: sv.loot.erase(k)
	await steps(20)
	# six places
	for g in [2, 3, 4, 5, 6]:
		sv._drop(g, a.position + Vector3(0, 0.1, 0), Rules.GUNS[g].mag, 30, true); await press(Rules.USE)
	ok("carries six weapons", a.slots.all(func(s): return s[0] >= 0), str(a.slots.map(func(s): return s[0])))
	ok("first real gun goes straight into the hands", a.slots[a.slot][0] == 2)
	for k in 6: await press(Rules.PICK * (k + 1)); await steps(25); if a.slot != k: ok("pick place %d" % (k + 1), false)
	ok("any place can be picked", a.slot == 5)
	await press(Rules.SWAP); ok("a tap goes back to the one before", a.slot == 4); await steps(25)
	sv._drop(1, a.position + Vector3(0, 0.1, 0), 5, 20, true); await press(Rules.USE)
	ok("full: swaps with the one in hand", a.slots[4][0] == 1 and sv.loot.values().any(func(l): return l[0] == 5 and l[1].distance_to(a.position) < 1.5))
	for k in sv.loot.keys(): if sv.loot[k][1].distance_to(a.position) < 4: sv.loot.erase(k)
	var had: int = a.slots[1][2]; sv._drop(2, a.position + Vector3(0, 0.1, 0), 30, 30, true, Rules.GRIP); await press(Rules.USE)
	ok("same gun: its ammunition and parts", a.slots[1][2] > had and a.slots[1][3] & Rules.GRIP and a.slots.filter(func(s): return s[0] == 2).size() == 1)
	await press(Rules.DROP | Rules.PICK * 3); ok("drops a chosen weapon", a.slots[2][0] == -1 and a.slot == 4)
	for k in 6: await press(Rules.DROP | Rules.PICK * (k + 1)); await steps(3)
	ok("never empty-handed", a.slots.filter(func(s): return s[0] >= 0).size() == 1 and a.slots[a.slot][0] >= 0)
	# healing
	a.hp = 20; a.balms = 2; a.kits = 1; await press(Rules.HEAL); await steps(250); ok("badly hurt: the kit, to full", a.hp == 100 and a.kits == 0 and a.balms == 2)
	a.hp = 40; await press(Rules.HEAL); await steps(140); ok("a cell gives 45", a.hp == 85 and a.balms == 1)
	# canisters
	for k in 5:
		a.bombs = [0, 0, 0, 0, 0]; a.bombs[k] = 1; a.bomb = k; a.position = open; a.velocity = Vector3.ZERO; h.yaw = 0; h.pitch = 0.25; await steps(5)
		var from := a.position; h.b = Rules.FRAG; await steps(1); h.b = 0
		var last := Vector3.INF; var t := 0
		while (sv.cans.size() > 0 or sv.racks.size() > 0) and t < 600: last = sv.cans[0][2] if sv.cans.size() > 0 else last; await steps(1); t += 1
		ok("throws a %s" % Rules.BOMBS[k].name, a.bombs[k] == 0 and last.is_finite(), "%.0f m in %.1f s" % [Vector2(last.x - from.x, last.z - from.z).length(), t / 60.0])
		a.hp = 100
	# two robots, one bomb each
	for q in [[0, 3.0], [2, 2.0], [3, 6.0]]:
		var v: Pawn = sv.pawns[2]; v.hp = 100; v.armor = 0; v.position = Vector3(-10, 3.1, 40); await steps(3)
		sv.cans.append([a, q[0], v.position + Vector3(q[1], 0.3, 0), Vector3.ZERO, 0.02]); await steps(4)
		ok("%s hurts at %.0f m" % [Rules.BOMBS[q[0]].name, q[1]], v.hp < 75, "%.0f health left" % v.hp)
		if not v.alive: ok("survives one", false); v.alive = true
	# the shield: faces the shooter, then turns its back
	var foe: Pawn = sv.pawns[4]; foe.position = open + Vector3(0, 0, -12); foe.velocity = Vector3.ZERO
	a.position = open; a.velocity = Vector3.ZERO; a.hp = 100; a.armor = 0; h.yaw = 0; h.pitch = 0; h.b = Rules.GUARD; await steps(10)
	var bang := func(from: Vector3) -> void:
		var way := (a.position + Vector3(0, 1.1, 0) - from).normalized(); sv.rounds.append([foe, 4, from, way * 270.0, 0.0, 0.0, {}])
	ok("raises the shield", a.guarding and a.shield == Rules.SHIELD)
	bang.call(open + Vector3(0, 1.2, -10)); await steps(8); ok("it stops a bullet from the front", a.hp == 100 and a.shield < Rules.SHIELD, "%.0f of %.0f left" % [a.shield, Rules.SHIELD])
	bang.call(open + Vector3(0, 1.2, 10)); await steps(8); ok("but not from behind", a.hp < 100, "%.0f health" % a.hp)
	a.hp = 100; a.shield = Rules.SHIELD; sv.cans.append([foe, 4, a.position + Vector3(0, 0.4, -1.2), Vector3.ZERO, 0.02]); await steps(4); ok("it stops a rocket", a.hp == 100 and a.shield < Rules.SHIELD, "%.0f left" % a.shield)
	a.hp = 100; a.shield = Rules.SHIELD; sv.cans.append([foe, 4, a.position + Vector3(0, 0.4, 1.2), Vector3.ZERO, 0.02]); await steps(4); ok("but not one behind it", a.hp < 100, "%.0f health" % a.hp)
	var shots_had: int = a.shots; h.b = Rules.GUARD | Rules.FIRE; await steps(20); ok("no shooting behind it", a.shots == shots_had)
	h.b = Rules.GUARD | Rules.SPRINT; h.move = Vector2(0, -1); await steps(40); ok("and only a slow walk", Vector2(a.velocity.x, a.velocity.z).length() < 3.1, "%.1f m/s" % Vector2(a.velocity.x, a.velocity.z).length()); h.move = Vector2.ZERO; h.b = Rules.GUARD; a.position = open; await steps(5)
	a.hp = 100; a.shield = 40; bang.call(open + Vector3(0, 1.2, -10)); await steps(8); ok("breaks when it has had enough", a.shield == 0 and not a.guarding and a.hp == 100)
	h.b = 0; await steps(int(Rules.SHIELD_LOST * 60) - 60); ok("is gone for a while", a.shield == 0); await steps(90); ok("and comes back", a.shield >= Rules.SHIELD * 0.3, "%.0f" % a.shield); await steps(600); ok("mends", a.shield == Rules.SHIELD)
	# a whole salvo at somebody in the open: where it was aimed
	var tgt: Pawn = sv.pawns[2]; tgt.position = open + Vector3(0, 0, -45); tgt.velocity = Vector3.ZERO; tgt.hp = 100; tgt.armor = 0; a.position = open; h.yaw = 0; h.pitch = 0.5 * asin(15.0 * 45 / (42.0 * 42.0)) - 0.235; a.bombs[4] = 1; a.bomb = 4; await steps(3); await press(Rules.FRAG); await steps(200)
	ok("a salvo hurts at 45 m, and need not kill", tgt.hp < 85, "%.0f health left" % tgt.hp); tgt.alive = true; a.hp = 100
	# doors
	var dn := 0
	for k in sv.arena.doors.size(): if sv.arena.doors[k].kind == "wood": dn = k
	var door: Dictionary = sv.arena.doors[dn]; var o: Transform3D = door.o; var was_at := a.position; var was_yaw := h.yaw
	for k in sv.loot.keys(): if sv.loot[k][1].distance_to(o.origin) < 7: sv.loot.erase(k)
	h.yaw = atan2(o.basis.z.x, o.basis.z.z); a.position = o * Vector3(0, 0.1, 1.3); a.velocity = Vector3.ZERO; await steps(20)
	await press(Rules.USE); ok("opens a door", door.state == 1)
	var other: Pawn = sv.pawns[2]; var other_at := other.position; other.position = o * Vector3(0.2, 0.05, 0); await steps(5)
	await press(Rules.USE); ok("does not shut on somebody", door.state == 1)
	other.position = other_at; await steps(5)
	await press(Rules.USE); ok("shuts it", door.state == 0)
	h.yaw += PI; await steps(5); await press(Rules.USE); ok("not with its back turned", door.state == 0); h.yaw -= PI
	sv._drop(9, o * Vector3(0, 0.1, 1.2), 20, 20, true); await steps(5); var held := a.slots.map(func(q): return q[0])
	await press(Rules.USE); ok("a gun at its feet goes first", door.state == 0 and a.slots.map(func(q): return q[0]) != held)
	for k in sv.loot.keys(): if sv.loot[k][1].distance_to(o.origin) < 7: sv.loot.erase(k)
	a.position = was_at; h.yaw = was_yaw; await steps(5)
	sv._blast(o * Vector3(0, 0.5, 1.5), 7.5, 1.0, a, 100); ok("a blast throws it open", door.state == 1)
	# cars
	var n := -1
	for c in sv.arena.cars.list: if n < 0 and c.kind == Cars.SEDAN and City.AVENUES.any(func(q): return absf(c.t.origin.x - q) < 6) and absf(c.t.basis.z.z) > 0.9 and a.ray(c.t * Vector3(0, 0.7, -2.5), c.t * Vector3(0, 0.7, -22)).is_empty(): n = c.id # with a clear road ahead
	var c: Dictionary = sv.arena.cars.list[n]
	a.position = c.t * Vector3(-1.6, 0.1, 0); a.velocity = Vector3.ZERO; await steps(20)
	for k in sv.loot.keys(): if sv.loot[k][1].distance_to(a.position) < 4: sv.loot.erase(k)
	await press(Rules.USE); ok("gets in", a.car == n and c.driver == a.id, "car %d at %s, robot at %s, near %d, health %.0f, armed %s" % [n, c.t.origin, a.position, sv.arena.cars.near(a.position), a.hp, a.alive])
	h.move = Vector2(0, -1); await steps(100); ok("drives off", a.velocity.length() > 5, "%.1f m/s after 1.7 s, moved %.1f m" % [a.velocity.length(), a.position.distance_to(c.t.origin)])
	h.move = Vector2(0, 1); await steps(40); h.move = Vector2.ZERO; await steps(90)
	await press(Rules.USE); ok("gets out beside it", a.car < 0 and a._fits(Pawn.tall, a.position + Vector3(0, 0.1, 0)) and c.body.collision_layer == 1, "%.1f m from the middle" % a.position.distance_to(c.t.origin))
	await steps(10); await press(Rules.USE); ok("gets in again", a.car == n)
	# run someone over
	var v: Pawn = sv.pawns[3]; v.hp = 100; v.armor = 0; a.velocity = Cars.way(a.car_yaw) * 12; v.position = a.position + Cars.way(a.car_yaw) * 4; h.move = Vector2(0, -1); await steps(20)
	ok("a car hurts whoever it hits", v.hp < 60 and a.hp == 100, "%.0f health left" % v.hp); h.move = Vector2.ZERO
	# shoot the driver through the window, and the car through its door
	a.velocity = Vector3.ZERO; await steps(3); a.hp = 100; a.armor = 0
	var side := Basis(Vector3.UP, a.car_yaw) * Vector3(-1, 0, 0)
	var shot := func(y: float) -> void: sv.rounds.append([sv.pawns[4], 0, a.feet() + side * 2.5 + Vector3(0, y, 0), -side * 270, 0.0, 0.0, {}])
	shot.call(1.17); await steps(3); ok("the driver can be hit through the window", a.hp < 100, "%.0f" % a.hp)
	a.hp = 100; var ch: float = c.hp; shot.call(0.6); await steps(3); ok("the door stops a bullet", a.hp == 100 and c.hp < ch, "car %.0f to %.0f" % [ch, c.hp])
	# blow it up with the driver inside
	a.armor = 100; sv._dent(c, 2000, v); await steps(40); ok("a wrecked car throws its driver out and burns", a.car < 0 and c.hp <= 0 and a.hp < 100, "driver at %.0f" % a.hp)
	ok("and cannot be used again", sv.arena.cars.near(a.position) != n)
	# what is left behind
	for k in sv.loot.keys(): sv.loot.erase(k)
	v.alive = true; v.position = open; v.slots[1] = [3, 8, 16, Rules.QUIET]; v.balms = 0; v.kits = 1; v.bombs = [2, 0, 1, 0, 1]; v.armor = 60; v.hp = 1; sv._hurt(v, 500, a, 0, open); await steps(2)
	var left := sv.loot.values().map(func(l): return l[0]); left.sort(); ok("a beaten robot leaves everything", left == [0, 3, 101, 103, 103, 105, 107, 108, 120], str(left))
	a.position = open; a.velocity = Vector3.ZERO; a.armor = 0; a.slots[a.slot][2] = 0; await steps(20); ok("the core gives ammunition and armour", a.slots[a.slot][2] > 0 and a.armor >= 25)
	var kinds := {}; sv.start_match(); for l in sv.loot.values(): kinds[Rules.loot_name(l[0]).left(12)] = kinds.get(Rules.loot_name(l[0]).left(12), 0) + 1
	print("LOOT on the city map: ", sv.loot.size(), " ", kinds)
	print("GEAR ", "PASS" if bad == 0 else "%d FAILED" % bad); quit()
