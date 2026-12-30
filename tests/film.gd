extends Node
# Films scenes with the real game: the server and one player run in the same process on one clock, so every picture can take as long as it likes.
# Run: Godot --path . --write-movie out.avi --fixed-fps 60 --resolution 2560x1440 res://tests/film.tscn -- take=jump
# Prints "CUT name first last" with the picture numbers worth keeping.
class Hands extends Controls: # stands in for the player's
	var move := Vector2.ZERO; var b := 0; var see := false
	func save() -> void: pass
	func look(_dt: float, _a: bool, _s: float) -> Vector2: return Vector2.ZERO
	func steer(_dt: float) -> float: return 0.0
	func peek(_dt: float, _ok: bool) -> bool: return see
	func rumble(_w: float, _s: float, _t: float) -> void: pass
	func drive() -> Array: return [move, b]
	func zoom_pressed() -> bool: return false
	func sample(_n: bool, _bs := [], _bo := 0, _g := [], _s := 0) -> Array: return [move, b]
class Actor extends RefCounted: # stands in for a bot
	var move := Vector2.ZERO; var yaw := 0.0; var pitch := 0.0; var b := 0; var at: Pawn; var me: Pawn; var fire := false; var wide := 0.05; var t := 0.0; var foe = null
	func input(dt: float) -> PackedFloat32Array:
		t += dt
		var k := b
		if at:
			var d := at.eye() - Vector3(0, 0.4, 0) - me.aim_origin()
			yaw = rotate_toward(yaw, atan2(-d.x, -d.z) + wide * sin(t * 3.1), dt * 5.0); pitch = atan2(d.y, Vector2(d.x, d.z).length()) + wide * 0.6 * sin(t * 4.3)
			if fire and fmod(t, 0.9) < 0.55: k |= Rules.FIRE
		return PackedFloat32Array([0, move.x, move.y, yaw, pitch, k, 0])
class Blank extends Record:
	func add(_r: Array) -> Array: return []
	func gilded() -> Array: return []
	func save() -> void: pass
var sv: Server
var g: Game
var h := Hands.new()
var eye := Camera3D.new()
var frame := 0
var me: Pawn
var cam_move := Callable() # moves the film camera, given seconds since it was set
var cam_t := 0.0
var cut := ""
var cut_at := 0
var want := Vector2.INF # yaw and pitch the player turns towards
var haste := 4.0

func _ready() -> void:
	var o := {"take": "jump"}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	seed(11)
	get_window().content_scale_factor = get_viewport().get_visible_rect().size.y / 1080.0 # the same sights at any size
	process_priority = -50; process_physics_priority = -50
	Sounds.load_all(); Avatar.prepare(self)
	var box := SubViewport.new(); box.own_world_3d = true; box.size = Vector2i(2, 2); box.render_target_update_mode = SubViewport.UPDATE_DISABLED; add_child(box)
	var a := Node.new(); a.name = "A"; box.add_child(a); var b := Node.new(); b.name = "B"; add_child(b)
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), a.get_path()); get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), b.get_path())
	var na := Net.new(); na.name = "Net"; a.add_child(na); sv = Server.new(); sv.net = na; na.owner_obj = sv; sv.map = 1; sv.fixed_seed = 5; a.add_child(sv)
	if sv.listen(7871, true) != OK: print("NO PORT"); get_tree().quit(1); return
	var nb := Net.new(); nb.name = "Net"; b.add_child(nb)
	h.using_pad = true
	g = Game.new(); g.controls = h; g.net = nb; g.quality = 2; g.film_clock = 1.0; g.record = Blank.new(); nb.owner_obj = g; b.add_child(g); g.hud.bare = true
	load("res://main.gd")._upscale(get_viewport(), 2)
	b.add_child(eye)
	var e := ENetMultiplayerPeer.new(); e.create_client("127.0.0.1", 7871); b.multiplayer.multiplayer_peer = e
	b.multiplayer.connected_to_server.connect(func(): nb.c_join.rpc_id(1, "You", Rules.VERSION, 0, int(o.get("paint", "4"))))
	while sv.pawns.is_empty() or g.pawn == null or not sv.waiting.is_empty(): await get_tree().physics_frame
	for p: Pawn in sv.pawns.values():
		if p.peer != 0: me = p
		else: _still(p); p.position = Vector3(190, 3.2, -100 + p.id * 3); p.gliding = false
	sv.time = 8.0
	for k in 90: await get_tree().physics_frame
	print("FILM ready at ", frame, " player ", me.id)
	await call("_" + String(o.take))
	print("FILM done at ", frame); get_tree().quit()

func _physics_process(dt: float) -> void: g.film_clock += dt if g else 0.0
func _process(dt: float) -> void:
	frame += 1
	if want != Vector2.INF and g and not is_inf(g.yaw):
		g.yaw = lerp_angle(g.yaw, want.x, 1.0 - exp(-dt * haste)); g.pitch = lerpf(g.pitch, want.y, 1.0 - exp(-dt * haste))
	if cam_move.is_valid(): cam_t += dt; cam_move.call(cam_t)

func _still(p: Pawn) -> Actor:
	var q := Actor.new(); q.me = p; p.brain = q; return q
func secs(s: float) -> void: for k in int(s * 60): await get_tree().physics_frame
func roll(n: String) -> void: cut = n; cut_at = frame + 1
func stop() -> void: print("CUT %s %d %d" % [cut, cut_at, frame])
func film(f: Callable, fov := 50.0) -> void: cam_t = 0.0; cam_move = f; eye.fov = fov; f.call(0.0); eye.make_current(); g.hud.visible = false
func own_view() -> void: cam_move = Callable(); g.cam.make_current(); g.hud.visible = true
func ground(x: float, z: float) -> float: return sv.arena.height(x, z) + 0.05
func put(p: Pawn, at: Vector3, yaw := 0.0) -> void:
	p.position = at; p.velocity = Vector3.ZERO; p.gliding = false; p.hp = 100; p.alive = true; p.yaw = yaw; p.land = 0.0; p.shield = Rules.SHIELD
	if p.brain: p.brain.yaw = yaw
	if p == me: g.yaw = yaw; g.pitch = -0.05; want = Vector2(yaw, -0.05)
func arm(gun: int, fits := 0) -> void:
	me.slots[1] = [gun, Rules.tuned(gun, fits).mag, 200, fits]; me.slot = 1
func press(b: int) -> void: h.b |= b; await secs(0.05); h.b &= ~b
func to(at: Vector3, up := 0.0) -> Vector2: var d := at - me.aim_origin(); return Vector2(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()) + up)
func body() -> Vector3: return g.av.global_position

func until(f: Callable, most := 8.0) -> void:
	var n := 0
	while not f.call() and n < most * 60: await get_tree().physics_frame; n += 1

func _jump() -> void:
	var top := Vector3(-28.0, 147.1, -71.0)
	put(me, Vector3(-24.0, 147.1, -69.75), PI); arm(2); await secs(1.2)
	film(func(t: float) -> void: # over its shoulder: the city far below
		eye.look_at_from_position(body() + Vector3(1.5 - 0.12 * t, 3.3 + 0.1 * t, -2.9), body() + Vector3(-0.8, -2.2, 6.0)), 72)
	await secs(0.5); roll("open"); await secs(2.8); stop()
	put(me, top); own_view(); want = Vector2(0, -0.22); haste = 8.0; await secs(0.8)
	h.move = Vector2(0, -1); h.b = Rules.SPRINT; await until(func(): return me.position.z < -73.5); roll("leap"); await until(func(): return me.position.z < -80.0); await press(Rules.JUMP); haste = 2.6; want = Vector2(0.0, -1.0)
	await until(func(): return me.position.y < 27.0); stop(); await until(func(): return me.grounded and me.position.y < 20); print("LANDED ", me.position); var spot := me.position; h.move = Vector2.ZERO; h.b = 0
	await secs(1.5); put(me, top); await secs(1.0)
	film(func(_t: float) -> void:
		var aim := body() + Vector3(0, 0.95, 0); eye.look_at_from_position(spot + Vector3(-2.2, 1.35, -3.7), Vector3(aim.x, maxf(aim.y, spot.y + 0.95), aim.z)), 52)
	h.move = Vector2(0, -1); h.b = Rules.SPRINT; await until(func(): return me.position.z < -80.0); await press(Rules.JUMP); h.b = Rules.SPRINT
	await until(func(): return me.position.y < 40.0); roll("land"); await until(func(): return me.grounded and me.position.y < 20); h.move = Vector2.ZERO; await secs(2.1); stop()
	await secs(0.2)

func foe(id: int, at: Vector3, yaw: float, gun := 2, hp := 100.0) -> Actor:
	var p: Pawn = sv.pawns[id]
	put(p, at, yaw); p.hp = hp; p.slots[1] = [gun, 60, 200, 0]; p.slot = 1; p.armor = 0
	return p.brain

func _park() -> void: # over the bridge towards the skyline, with a look to the side; then the other way, seen from ahead
	var deck := func(z: float) -> Vector3: return me.ray(Vector3(-20, 9, z), Vector3(-20, -3, z)).position + Vector3(0, 0.06, 0)
	put(me, deck.call(-173.0), PI); arm(2); want = Vector2(PI, 0.08); await secs(1.5)
	h.move = Vector2(0, -1); h.b = Rules.SPRINT; await secs(0.3); roll("bridge"); await secs(1.9)
	h.see = true; var t := 0.0
	while t < 2.0: g.glance = Vector2(1.3 * pow(sin(t / 2.0 * PI), 0.8), 0.05); await get_tree().process_frame; t += 1.0 / 60
	h.see = false; await secs(1.9); stop(); print("NOTE bridge run ended ", me.position)
	h.move = Vector2.ZERO; await secs(0.5); put(me, deck.call(-126.0), 0.0); want = Vector2(0, -0.05); await secs(1.0)
	h.move = Vector2(0, -1); h.b = Rules.SPRINT
	film(func(_t: float) -> void: eye.look_at_from_position(body() + Vector3(-0.9, 0.9, -3.9), body() + Vector3(0.2, 1.55, 0)), 62)
	await secs(0.5); roll("ahead"); await secs(3.6); stop(); print("NOTE ahead run ended ", me.position)

func _street() -> void:
	put(me, Vector3(-136.4, 3.05, -40), PI); arm(2); await secs(1.5)
	h.move = Vector2(0, -1); h.b = Rules.SPRINT
	film(func(t: float) -> void: eye.look_at_from_position(body() + Vector3(lerpf(-3.0, -2.0, t / 5.0), 0.8, lerpf(0.4, 3.6, t / 5.0)), body() + Vector3(0.5, 1.15, 0.9)), 60)
	await secs(0.6); roll("street"); await secs(2.9); h.b |= Rules.CROUCH; await secs(0.75); h.b &= ~Rules.CROUCH; await secs(0.8); stop(); print("NOTE street ended ", me.position)

func _fight() -> void:
	put(me, Vector3(-138.0, 3.05, -42), PI); arm(7)
	var a := foe(2, Vector3(-139.2, 3.05, -26), 0.0, 2, 60); var b := foe(3, Vector3(-150, 3.05, 60), 0.0, 7, 60)
	haste = 10.0; await secs(1.2)
	var p2: Pawn = sv.pawns[2]; var p3: Pawn = sv.pawns[3]
	h.b = Rules.AIM; var on := func(p: Pawn) -> void: want = to(p.eye() - Vector3(0, 0.40, 0)) + Vector2(0.006 * sin(frame * 0.31), 0.004 * sin(frame * 0.23))
	a.at = me; a.fire = true; a.wide = 0.10; b.at = me
	p2.hp = 900; p2.armor = 100
	for k in 40: on.call(p2); await get_tree().physics_frame
	roll("burst"); h.b |= Rules.FIRE
	for k in 80: on.call(p2); await get_tree().physics_frame
	stop(); p2.hp = 420; p2.armor = 0; a.b = Rules.AIM; me.slots[1][1] = 75; me.hp = 100
	film(func(t: float) -> void: eye.look_at_from_position(others(2) + Vector3(-1.0 + 0.2 * t, 1.35, -2.9), others(2) + Vector3(0.3, 1.1, 0)), 48)
	if not p2.alive: print("NOTE died early")
	for k in 8: on.call(p2); await get_tree().physics_frame
	roll("hit"); for k in 125:
		on.call(p2)
		if k == 62: p2.hp = minf(p2.hp, 20)
		await get_tree().physics_frame
	stop(); print("NOTE first down ", not p2.alive, " mine ", me.hp); if p2.alive: sv._hurt(p2, 500, me, 7, me.position)
	put(p3, Vector3(-136.9, 3.05, -28), 0.0); p3.hp = 60; h.b = Rules.GUARD; b.fire = true; b.wide = 0.008; me.shield = 180; me.hp = 100
	film(func(t: float) -> void: eye.look_at_from_position(body() + Vector3(1.7 - 0.2 * t, 1.25, 3.3), body() + Vector3(-0.1, 1.05, 0.0)), 50)
	for k in 45: on.call(p3); await get_tree().physics_frame
	roll("shield"); for k in 130: on.call(p3); me.shield = maxf(me.shield, 60); await get_tree().physics_frame
	stop(); print("NOTE shield left ", me.shield); b.fire = false; own_view(); h.b = Rules.AIM; for k in 34: on.call(p3); await get_tree().physics_frame
	roll("answer"); h.b |= Rules.FIRE
	for k in 95: on.call(p3); await get_tree().physics_frame
	h.b = 0; stop(); print("NOTE second down ", not p3.alive, " mine ", me.hp)

func _rockets() -> void:
	put(me, Vector3(-10.4, 3.05, -78), PI); arm(9); me.bombs = [0, 0, 0, 0, 3]; me.bomb = 4
	var aim := Vector3(-9.8, 3.0, -35)
	for q in [[2, -11.2, -34.0], [3, -8.4, -35.5], [4, -9.8, -32.0]]: foe(q[0], Vector3(q[1], 3.05, q[2]), 0.0, 2, 14)
	for c in sv.arena.cars.list: if c.t.origin.distance_to(aim) < 7.0: c.hp = 12.0; print("NOTE car near ", c.id)
	await secs(1.0); haste = 3.5
	var from := Rules.throw_from(me, 4); var d := Vector2(aim.x - from.x, aim.z - from.z).length(); var up := 0.0; var close_ := INF
	for k in 400: # the angle that comes down there
		var q := -0.3 + k * 0.0015; var v := 42.0 * sin(clampf(q + 0.22, -1.2, 1.3)); var w := 42.0 * cos(q + 0.22); var y := from.y + v * d / w - 7.5 * pow(d / w, 2.0)
		if absf(y - 3.4) < close_: close_ = absf(y - 3.4); up = q
	var way := atan2(-(aim.x - from.x), -(aim.z - from.z))
	want = Vector2(way + 0.13, up + 0.10); await secs(0.8); h.winding = 4; await secs(0.35); roll("aim"); await secs(0.6); want = Vector2(way, up); await secs(1.7); stop()
	film(func(t: float) -> void: eye.look_at_from_position(body() + Vector3(1.7, 1.75 + 0.1 * t, -2.5), body() + Vector3(-0.2, 1.75 + 0.35 * t, 0.9)), 56)
	await secs(0.4); roll("launch"); h.winding = -1; await press(Rules.FRAG); await secs(0.85); stop()
	film(func(t: float) -> void: eye.look_at_from_position(aim + Vector3(1.6 + 0.3 * t, 1.6, 11.0 + 0.6 * t), aim + Vector3(0.0, 1.9, 0)), 56)
	roll("impact"); await secs(3.3); stop()
	print("NOTE left standing ", [2, 3, 4].filter(func(i): return sv.pawns[i].alive))

func _scope() -> void:
	await secs(0.2); var y: float = me.ray(Vector3(-69.8, 60, 61), Vector3(-69.8, -5, 61)).position.y + 0.05; var edge := 61.0
	while absf(me.ray(Vector3(-69.8, 60, edge - 0.2), Vector3(-69.8, -5, edge - 0.2)).position.y + 0.05 - y) < 0.1: edge -= 0.2
	print("NOTE roof ", y, " north edge ", edge)
	put(me, Vector3(-69.8, y, edge + 0.62), 0.0); arm(4); var a := foe(2, Vector3(-80.4, 3.05, -14), -PI / 2, 2, 60)
	var p: Pawn = sv.pawns[2]; await secs(1.0); haste = 5.0; h.b = 0
	film(func(t: float) -> void: g.av.hot = 1.4; eye.look_at_from_position(body() + Vector3(1.9 - 0.3 * t, 1.75, 2.7 - 0.2 * t), body() + Vector3(-0.9, 0.7, -3.0)), 58)
	want = to(p.position + Vector3(0, 1.2, 0)); await secs(0.6); roll("perch"); await secs(1.8); stop()
	own_view(); h.b = 0; want = to(p.position + Vector3(0, 1.2, 0)) + Vector2(0.03, 0.012); await secs(0.8); roll("scope"); await secs(0.4); h.b |= Rules.AIM
	await secs(0.6); a.move = Vector2(0, -0.30); haste = 3.0
	var n := 0
	while n < 175:
		var far := me.aim_origin().distance_to(p.eye()); var fly := far / 700.0 + 0.12
		var at := p.position + p.velocity * fly + Vector3(0, 1.25 + 0.5 * Rules.GRAVITY * pow(far / 700.0, 2.0), 0)
		want = to(at) + Vector2(0.004 * sin(n * 0.045), 0.003 * sin(n * 0.061)) * (1.0 - smoothstep(60, 115, n))
		if n == 118: haste = 30.0
		if n == 135: h.b |= Rules.FIRE
		if n == 139: h.b &= ~Rules.FIRE
		if n < 135 or n > 150: await get_tree().physics_frame
		else: await get_tree().physics_frame
		n += 1
	await secs(0.9); stop(); print("NOTE hit ", not p.alive, " ", p.hp)

func _close() -> void:
	put(me, Vector3(-20, 60, -20), PI); arm(2); await secs(1.0)
	film(func(t: float) -> void: eye.look_at_from_position(Vector3(-6 - t * 1.1, 26 + t * 5.0, -196 + t * 1.0), Vector3(-22, 40 + t * 3.0, -75)), 66)
	await secs(0.6); roll("close"); await secs(6.8); stop()


func others(id: int) -> Vector3: return g.others[id].av.global_position

func _hero() -> void: # for the end card
	var deck: Vector3 = me.ray(Vector3(-20, 9, -160), Vector3(-20, -3, -160)).position
	put(me, deck + Vector3(0, 0.06, 0), 0.35); arm(9); await secs(1.2)
	film(func(t: float) -> void: var a := lerpf(-0.28, 0.16, t / 8.5); eye.look_at_from_position(body() + Vector3(sin(a) * 3.6, 0.75 + 0.05 * t, -cos(a) * 3.6), body() + Vector3(-0.2, 1.75, 0)), 56)
	await secs(0.5); roll("hero"); await secs(7.6); stop()

func _grove() -> void: # along the path between the cherry trees
	var line := func(x: float) -> float: return -108.0 - sin(x * 0.08) * 5.0
	var x0 := 36.0; put(me, Vector3(x0, ground(x0, line.call(x0)), line.call(x0)), PI / 2); arm(7); await secs(1.2)
	h.move = Vector2(0, -1); h.b = Rules.SPRINT; haste = 8.0
	film(func(t: float) -> void: eye.look_at_from_position(body() + Vector3(-3.6 + 0.7 * t, 1.0, 2.6 - 0.2 * t), body() + Vector3(-0.4, 1.2, 0)), 62)
	for k in 330:
		var ahead := Vector3(me.position.x - 4.0, 0, line.call(me.position.x - 4.0)); want = Vector2(atan2(-(ahead.x - me.position.x), -(ahead.z - me.position.z)), 0)
		if k == 45: roll("grove")
		await get_tree().physics_frame
	stop(); print("NOTE grove ended ", me.position)
