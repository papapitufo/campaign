class_name Game
extends Node3D
# Client side of a match: predicts the local player, interpolates everyone else.
const DELAY := 0.1
var net: Net
var controls := Controls.new()
var hud := Hud.new()
var cam := Camera3D.new()
var arena: Arena
var zone: Zone
var scenery: Scenery
var pawn: Pawn
var mine := 0
var round_no := -1
var quality := 1
var others := {} # id -> {av, buf, name, dead, pos, vel, low}
var names := {}
var loot := {} # id -> {type, node}
var own := {}
var alive_count := 0
var now := -9.0 # estimated server match time
var offset := 0.0
var synced := false
var yaw := 0.0
var pitch := 0.0
var seq := 0
var pending: Array[PackedFloat32Array] = []
var trace := {} # seq -> predicted position
var fired: Array[int] = []
var snap := PackedFloat32Array()
var prev_pos := Vector3.ZERO
var smooth := Vector3.ZERO
var cool := 0.0
var bloom := 0.0
var kick := 0.0
var on_target := false
var near_gun := 0
var watch := 0
var paused := false
var av: Avatar
var zoom := 0.0
var last_closing := false
var burn := 0.0 # metres past the wall
var hiss := AudioStreamPlayer.new()
var shots := Shots.new()
var scoped := false
var power := 0.0 # scope magnification
var zoom_step := 0
var reach := 0.0 # range finder, metres
var bank := 0.0
var shake := 0.0
var arc := ThrowArc.new()
var can_climb := "" # what the jump button would do here
var cans: Array = [] # [node, velocity, fuse, kind]
# test hooks
var auto := false
var lag := 0.0
var loss := 0.0
var inbox: Array = []
var outbox: Array = []
var stats := {"snaps": 0, "fixes": 0, "worst": 0.0, "hits": 0, "shots": 0, "matches": 0}

func _ready() -> void:
	Sounds.load_all()
	add_child(cam)
	cam.far = 1400
	cam.make_current()
	hud.g = self
	shots.game = self
	add_child(shots)
	add_child(arc)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	var amb := AudioStreamPlayer.new()
	amb.stream = Sounds.bank["sea"]
	amb.volume_db = -14
	add_child(amb)
	amb.play()
	hiss.stream = Sounds.bank["front"]
	hiss.volume_db = -60
	add_child(hiss)
	hiss.play()

func clock() -> float: return Time.get_ticks_usec() / 1e6

func on_event(kind: String, d: Array) -> void:
	match kind:
		"match": _begin(d)
		"loot+": _add_loot(d[0], d[1], d[2])
		"loot-":
			if loot.has(d[0]):
				loot[d[0]].node.queue_free()
				loot.erase(d[0])
		"got": play("pick")
		"hit":
			hud.marker = 1.0
			hud.marker_head = d[1]
			play("kill" if d[2] else ("head" if d[1] else "hit"))
			stats.hits += 1
		"hurt":
			hud.hurt = 1.0
			hud.hurt_from = d[1]
			play("hurt")
			controls.rumble(0.5, 0.7, 0.18)
		"kill":
			var gun: String = "Frag" if d[2] == 100 else (Rules.GUNS[d[2]].name if d[2] >= 0 else "")
			hud.feed.append(["%s  >  %s   (%s)" % [names.get(d[0], "?"), names.get(d[1], "?"), gun] if d[0] != 0 else "The Front took %s" % names.get(d[1], "?"), 6.0])
			if d[1] == mine:
				hud.say("You placed #%d" % d[4], 5)
				watch = d[0]
			elif d[0] == mine: hud.say("%s is out" % names.get(d[1], "?"), 1.6)
			if others.has(d[1]): others[d[1]].dead = true
			if watch == d[1]: watch = d[0]
		"report": hud.report = d
		"can":
			if d[0] != mine: _can(d[1], d[2], d[3])
			sound_at("throw", d[2], 6, 40)
		"boom":
			for c in cans.duplicate():
				if c[0].position.distance_to(d[1]) < 4.0 and c[3] == d[0]:
					c[0].queue_free()
					cans.erase(c)
					break
			if d[0] == 0:
				shots.explode(d[1])
				sound_at("boom", d[1], 30, 320)
				var near := clampf(1.0 - cam.global_position.distance_to(d[1]) / 25.0, 0, 1)
				shake = maxf(shake, near)
				if near > 0.1: controls.rumble(near, near, 0.35)
			else:
				scenery.cloud(d[1])
				sound_at("fizz", d[1], 9, 70)
		"end":
			hud.say("LAST ONE RUNNING" if d[0] == mine else "%s wins" % names.get(d[0], "?"), 9)
			if d[0] == mine: play("horn")

func _begin(d: Array) -> void:
	var t_start := Time.get_ticks_msec()
	stats.matches += 1
	for n in [arena, scenery, pawn, av]:
		if n: n.queue_free()
	for o in others.values(): o.av.queue_free()
	for l in loot.values(): l.node.queue_free()
	others.clear()
	loot.clear()
	names.clear()
	pending.clear()
	trace.clear()
	fired.clear()
	shots.rounds.clear()
	for n in shots.bits: shots.bits[n].clear()
	for c in cans: c[0].queue_free()
	cans.clear()
	hud.report = []
	scoped = false
	own = {}
	snap = PackedFloat32Array()
	watch = 0
	smooth = Vector3.ZERO
	arena = Arena.new()
	arena.map = d[6] if d.size() > 6 else 0
	add_child(arena)
	arena.build(d[0])
	zone = Zone.new(d[0], arena)
	scenery = Scenery.new()
	add_child(scenery)
	scenery.build(arena, quality)
	var t_built := Time.get_ticks_msec()
	mine = d[1]
	round_no = d[5]
	pawn = Pawn.new()
	pawn.arena = arena
	add_child(pawn)
	pawn.position = Vector3(0, 95, 0)
	for w in d[2]:
		names[w[0]] = w[1]
		var a := Avatar.new()
		add_child(a)
		a.setup(w[2], w[0], w[3])
		a.visible = false
		a.stepped.connect(_step.bind(a, w[0] == mine))
		if w[0] == mine: av = a
		else: others[w[0]] = {"av": a, "buf": [], "dead": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "low": false, "gone": 0.0}
	if mine == 0: av = null
	for l in d[3]: _add_loot(l[0], l[1], l[2])
	synced = false
	print("LOADED world %d ms, players+loot %d ms" % [t_built - t_start, Time.get_ticks_msec() - t_built])
	yaw = INF
	pitch = -0.2
	if lag < 1000 and multiplayer.multiplayer_peer is ENetMultiplayerPeer: net.c_ready.rpc_id(1, round_no)

func _add_loot(k: int, type: int, at: Vector3) -> void:
	var n := Node3D.new()
	var glow := Color(1.0, 0.7, 0.25)
	if type < 100:
		var m := Avatar.gun_model(type)
		m.scale = Vector3.ONE * 1.5
		m.rotation_degrees = Vector3(0, k * 47 % 360, 0)
		m.position.y = 0.45
		n.add_child(m)
	else:
		glow = {Rules.AMMO: Color(0.9, 0.35, 0.15), Rules.BALM: Color(0.3, 0.9, 0.4), Rules.PLATE: Color(0.3, 0.75, 1.0), Rules.FRAGS: Color(1.0, 0.2, 0.1), Rules.SMOKES: Color(0.8, 0.8, 0.85)}.get(type, Color(0.85, 0.5, 1.0))
		n.add_child(Loot.model(type))
	var disc := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.42
	t.outer_radius = 0.47
	disc.mesh = t
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = glow
	disc.material_override = gm
	disc.position.y = 0.05
	n.add_child(disc)
	for mi: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		mi.visibility_range_end = 70
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.position = at
	loot[k] = {"type": type, "node": n}

func on_snap(d: PackedFloat32Array) -> void:
	if lag > 0 or loss > 0:
		if randf() * 100 >= loss: inbox.append([clock() + lag / 2000.0, d])
	else: _take_snap(d)

func _take_snap(d: PackedFloat32Array) -> void:
	if pawn == null or d.size() < Rules.OWN or int(d[2]) / 100 != round_no: return
	stats.snaps += 1
	var est := d[0] - clock()
	if not synced or absf(est - offset) > 0.4: offset = est
	elif est > offset: offset = lerpf(offset, est, 0.5) # the least delayed packets are the most truthful
	else: offset = lerpf(offset, est, 0.01)
	synced = true
	alive_count = int(d[2]) % 100
	snap = d
	var g := 16 if d[15] == 0 else 19
	own = {"alive": d[3] > 0, "hp": d[12], "armor": d[13], "balms": int(d[14]), "gun": maxi(0, int(d[g])), "mag": int(d[g + 1]), "res": int(d[g + 2]), "reload_left": d[22], "heal_left": d[23], "kills": int(d[24]), "fits": int(d[25 if d[15] == 0 else 26]), "frags": int(d[27]), "smokes": int(d[28])}
	own.stat = Rules.tuned(own.gun, own.fits)
	if is_inf(yaw):
		pawn.position = Vector3(d[4], d[5], d[6])
		prev_pos = pawn.position
		yaw = atan2(d[4], d[6]) # face the middle of the map
	for k in range(Rules.OWN, d.size(), 8):
		var o = others.get(int(d[k]))
		if o == null: continue
		o.buf.append([d[0], Vector3(d[k + 1], d[k + 2], d[k + 3]), d[k + 4], d[k + 5], int(d[k + 6]), int(d[k + 7])])
		if o.buf.size() > 24: o.buf.pop_front()

func _reconcile() -> void:
	if snap.is_empty(): return
	var d := snap
	snap = PackedFloat32Array()
	if d[3] == 0 or now < 0: return
	var ack := int(d[1])
	while not pending.is_empty() and pending[0][0] < ack: pending.pop_front()
	fired = fired.filter(func(s): return s > ack)
	var at := Vector3(d[4], d[5], d[6])
	var guess = trace.get(ack)
	for s in trace.keys():
		if s < ack: trace.erase(s)
	if guess != null and guess.distance_to(at) < 0.03: return
	if ack == 0 and pending.size() < 60: return
	var acked := 0
	if not pending.is_empty() and int(pending[0][0]) == ack: acked = int(pending.pop_front()[5])
	var before := pawn.position
	pawn.position = at
	pawn.velocity = Vector3(d[7], d[8], d[9])
	pawn.grounded = d[10] > 0
	pawn.gliding = d[11] > 0
	pawn.prev = acked
	pawn.climb_left = d[29]
	pawn.climb_time = maxf(d[30], 0.1)
	pawn.climb_from = Vector3(d[31], d[32], d[33])
	pawn.climb_to = Vector3(d[34], d[35], d[36])
	pawn.slide_rest = d[37]
	for i in pending:
		pawn.step(i)
		pawn.prev = int(i[5])
		trace[int(i[0])] = pawn.position
	var jump := before - pawn.position
	stats.fixes += 1
	if auto: print("FIX t=%.2f ack=%d seq=%d pending=%d jump=%.2f guess=%s glide=%s" % [now, ack, seq, pending.size(), jump.length(), guess != null, pawn.gliding])
	if stats.snaps > 30: stats.worst = maxf(stats.worst, jump.length())
	smooth = smooth + jump if jump.length() < 3 else Vector3.ZERO
	prev_pos -= jump

func _physics_process(dt: float) -> void:
	if pawn == null or not synced: return
	now = clock() + offset
	_reconcile()
	cool = maxf(0, cool - dt)
	bloom = move_toward(bloom, 0, dt * 3)
	if now < 0 or not own.get("alive", false): return
	for c in cans.duplicate():
		var n := Rules.lob(pawn, c[0].position, c[1], dt)
		c[0].position = n[0]
		c[1] = n[1]
		c[0].rotate_x(n[1].length() * dt)
		c[2] -= dt
		if c[2] < -1.0:
			c[0].queue_free()
			cans.erase(c)
	near_gun = 0
	var near := 2.4
	for k in loot:
		var far := pawn.position.distance_to(loot[k].node.position)
		if loot[k].type < 100 and far < near:
			near = far
			near_gun = k
	var c := [Vector2.ZERO, 0] if paused else controls.sample(near_gun > 0, 0 if pawn.busy() else own.frags, 0 if pawn.busy() else own.smokes)
	if pawn.gliding: c[0].x = 0.0 # sideways turns the sail instead, see _aim
	seq += 1
	var i := PackedFloat32Array([seq, c[0].x, c[0].y, yaw, pitch, c[1], now - DELAY])
	prev_pos = pawn.position
	var was_gliding := pawn.gliding
	pawn.step(i)
	if was_gliding and not pawn.gliding: controls.rumble(0.3, 0.5, 0.15)
	arc.show_for(pawn, -1 if paused or pawn.busy() else controls.winding, yaw, pitch)
	if seq % 8 == 0: can_climb = _climb_hint()
	_fire(int(c[1]), int(c[1]) & ~pawn.prev)
	pawn.prev = int(c[1])
	trace[seq] = pawn.position
	pending.append(i)
	if pending.size() > 90: pending.pop_front()
	var pack := PackedFloat32Array()
	for q in pending.slice(-6): pack.append_array(q) # repeat recent inputs to survive packet loss
	if lag > 0 or loss > 0:
		if randf() * 100 >= loss: outbox.append([clock() + lag / 2000.0, pack])
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: net.c_input.rpc_id(1, pack)

func shown_mag() -> int:
	return maxi(0, own.get("mag", 0) - fired.size())

func _climb_hint() -> String:
	if pawn.on_ladder: return "Let go"
	if pawn.busy(): return ""
	if not pawn.grounded: return "Open sails" if pawn.velocity.y < -3.0 and pawn.can_sail() else ""
	var to := pawn.ledge(Rules.forward(yaw, 0))
	if not to.is_finite(): return ""
	return "Climb" if to.y - pawn.position.y > 1.3 else "Climb over"

func _fire(b: int, pressed: int) -> void:
	if pawn.busy(): return
	var gun: Dictionary = own.stat
	if pressed & (Rules.FRAG if own.frags > 0 else 0) or pressed & (Rules.SMOKE if own.smokes > 0 else 0):
		var kind := 0 if pressed & Rules.FRAG and own.frags > 0 else 1
		_can(kind, Rules.throw_from(pawn), Rules.throw_speed(pawn))
		cool = maxf(cool, 0.6)
	if pressed & Rules.SWAP: cool = 0.35
	if pressed & Rules.RELOAD and own.mag < gun.mag and own.res > 0: play("reload")
	if not ((b if gun.auto else pressed) & Rules.FIRE) or cool > 0 or own.reload_left > 0: return
	if shown_mag() <= 0:
		if pressed & Rules.FIRE: play("reload" if own.res > 0 else "empty")
		return
	fired.append(seq)
	stats.shots += 1
	cool = 60.0 / gun.rpm
	bloom = minf(2.5, bloom + gun.kick * 0.5)
	var jolt: float = gun.kick * (0.75 if pawn.crouched else 1.0) * (0.45 if scoped else 1.0)
	kick += deg_to_rad(jolt)
	yaw += deg_to_rad(randf_range(-0.3, 0.3) * jolt)
	controls.recoil(gun)
	play("g%d" % own.gun if gun.loud == 1.0 else "quiet", -5)
	if av: _show_shot(mine, av, own.gun + own.fits * 16, Rules.forward(yaw, pitch))

func on_fx(pid: int, gun: int, dir: Vector3) -> void:
	if pid == mine or not others.has(pid): return
	var o: Dictionary = others[pid]
	if not o.av.visible: return
	_show_shot(pid, o.av, gun, dir)
	var loud: float = Rules.tuned(gun % 16, gun / 16).loud
	sound_at("g%d" % (gun % 16) if loud == 1.0 else "quiet", o.pos + Vector3.UP, 22 * loud, 280 * loud)

# Draws one shot from the muzzle, steered onto the line the server uses.
func _show_shot(pid: int, a: Avatar, g: int, dir: Vector3) -> void:
	a.fired()
	var gun := Rules.tuned(g % 16, g / 16)
	var eye: Vector3 = pawn.aim_origin() if pid == mine else (others[pid].pos as Vector3) + Vector3(0, 1.15 if others[pid].low else 1.6, 0)
	var wall := pawn.ray(eye, eye + dir * 60.0)
	var aim_at: Vector3 = eye + dir * 60.0 if wall.is_empty() else wall.position
	var from := a.muzzle.global_position
	if from.distance_to(aim_at) < 1.5: from = eye
	var dirs := [(aim_at - from).normalized()]
	for k in gun.pellets - 1: dirs.append((dirs[0] + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * deg_to_rad(gun.hip) * 0.45).normalized())
	shots.shoot(pid, gun, g % 16, from, dirs, a.global_basis.x, a.position.y, not (pid == mine and scoped))

func _can(kind: int, from: Vector3, vel: Vector3) -> void:
	var m := Loot.model(Rules.FRAGS + kind)
	add_child(m)
	m.position = from
	cans.append([m, vel, Rules.FUSE, kind])

func _step(pace: float, low: bool, a: Avatar, own_feet: bool) -> void:
	if not a.visible or cam.global_position.distance_to(a.global_position) > 38.0: return
	var s := AudioStreamPlayer3D.new()
	s.stream = Sounds.bank["step"]
	s.pitch_scale = [0.92, 1.18, 0.70][a.kind]
	s.volume_db = -26.0 + minf(pace, 7.2) * 1.7 - (14.0 if low else 0.0) - (7.0 if own_feet else 0.0) + [0, -2, 3][a.kind]
	s.unit_size = 7
	s.max_distance = 38
	add_child(s)
	s.global_position = a.global_position
	s.finished.connect(s.queue_free)
	s.play()

func tick_sound(at: Vector3, metal: bool) -> void:
	if cam.global_position.distance_to(at) > 45: return
	sound_at("ping" if metal else "thud", at, 5, 60)

func sound_at(n: String, at: Vector3, size: float, far: float) -> void:
	var s := AudioStreamPlayer3D.new()
	s.stream = Sounds.bank[n]
	s.unit_size = size
	s.max_distance = far
	s.pitch_scale = randf_range(0.94, 1.06)
	add_child(s)
	s.global_position = at
	s.finished.connect(s.queue_free)
	s.play()

func play(n: String, db := 0.0) -> void:
	var s := AudioStreamPlayer.new()
	s.stream = Sounds.bank[n]
	s.volume_db = db
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()

func focus_pos() -> Vector3:
	if own.get("alive", false) or not others.has(watch): return pawn.position
	return others[watch].pos

func watch_name() -> String: return names.get(watch, "the field")

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		controls.mouse += e.relative
		if e.relative.length() > 2: controls.using_pad = false

func _process(dt: float) -> void:
	while not inbox.is_empty() and inbox[0][0] <= clock(): _take_snap(inbox.pop_front()[1])
	while not outbox.is_empty() and outbox[0][0] <= clock(): net.c_input.rpc_id(1, outbox.pop_front()[1])
	if pawn == null or not synced or is_inf(yaw): return
	now = clock() + offset
	var closing: bool = zone.status(now)[2]
	scenery.set_front(zone.ring(now), closing)
	if closing and not last_closing and now > 0:
		play("horn")
		hud.say("The Front is advancing", 3)
	last_closing = closing
	burn = zone.outside(cam.global_position, now) if now > 0 else -1.0
	hiss.volume_db = lerpf(-46.0, -9.0, clampf(1.0 + burn / 25.0, 0, 1))
	_others(dt)
	var alive: bool = own.get("alive", false)
	var aiming := pawn.aiming and alive
	_aim(dt, aiming)
	smooth = smooth.lerp(Vector3.ZERO, 1 - exp(-dt * 14))
	var at := prev_pos.lerp(pawn.position, Engine.get_physics_interpolation_fraction()) + smooth
	if av:
		av.visible = now > -4.5 and not scoped
		av.position = at
		av.rotation.z = -bank * 0.45 if pawn.gliding else 0.0
		av.doing = 1 if pawn.climb_left > 0 else (2 if pawn.on_ladder else 0)
		av.show_state(pawn.velocity, yaw, pitch, pawn.grounded, pawn.gliding, pawn.crouched, own.get("gun", 0) + own.get("fits", 0) * 16, alive, Rules.SEA - at.y, dt)
	_camera(dt, at, alive, aiming)

func _others(dt: float) -> void:
	var t := now - DELAY
	for o in others.values():
		var a: Avatar = o.av
		if o.dead:
			o.gone += dt
			a.visible = a.visible and o.gone < 5
			a.show_state(Vector3.ZERO, a.rotation.y, 0, true, false, false, -1, false, 0, dt)
			continue
		var b: Array = o.buf
		if b.is_empty() or b[-1][0] < now - 1.0:
			a.visible = false
			continue
		var n := b.size() - 1
		while n > 0 and b[n - 1][0] > t: n -= 1
		var p: Array = b[maxi(n - 1, 0)]
		var q: Array = b[n]
		var f := clampf((t - p[0]) / maxf(q[0] - p[0], 0.001), 0, 1)
		o.pos = (p[1] as Vector3).lerp(q[1], f)
		if q[0] > p[0]: o.vel = (o.vel as Vector3).lerp((q[1] - p[1]) / (q[0] - p[0]), 0.3)
		o.low = q[4] & 4 != 0
		a.visible = true
		a.position = o.pos
		a.doing = 1 if q[4] & 32 else (2 if q[4] & 64 else 0)
		a.show_state(o.vel, lerp_angle(p[2], q[2], f), lerpf(p[3], q[3], f), q[4] & 1 != 0, q[4] & 2 != 0, o.low, q[5], true, Rules.SEA - o.pos.y, dt)

func _aim(dt: float, aiming: bool) -> void:
	var from := pawn.eye()
	var lens := maxf(1.0, power) if scoped else 1.0
	var best := 0.075 / lens
	var pull := Vector2.ZERO
	on_target = false
	var nearest := 65.0
	var bot_yaw := INF
	for o in others.values():
		if o.dead or not o.av.visible: continue
		var to: Vector3 = o.pos + Vector3(0, 0.8 if o.low else 1.15, 0) - from
		var d := to.length()
		if d > (230 if scoped else 90) or d < 0.5: continue
		var da := Vector2(angle_difference(yaw, atan2(-to.x, -to.z)), atan2(to.y, Vector2(to.x, to.z).length()) - pitch)
		var seen := pawn.ray(from, from + to).is_empty()
		if auto and seen and d < nearest:
			nearest = d
			bot_yaw = yaw + da.x
			if d < 60: pitch += da.y * minf(1, dt * 10)
		if da.length() < best and seen:
			best = da.length()
			pull = da
			on_target = best < atan(0.45 / d)
	if auto and not is_inf(bot_yaw): yaw = lerp_angle(yaw, bot_yaw, minf(1, dt * 10))
	if paused: return
	# gamepad only: the stick slows near an enemy, with a light pull while aiming
	var pad := controls.using_pad and pull != Vector2.ZERO
	var turn := controls.look(dt, aiming, (0.55 if pad else 1.0) * (3.0 / lens if scoped else 1.0))
	var tilt := controls.steer(dt) if pawn.gliding and own.get("alive", false) else 0.0
	bank = lerpf(bank, tilt, 1 - exp(-dt * 6))
	turn.x -= bank * 1.5 * dt
	if pad and aiming: turn += pull * minf(1.0, dt * 2.2)
	yaw = wrapf(yaw + turn.x, -PI, PI)
	var rise := kick * minf(1, dt * 22)
	kick -= rise
	pitch = clampf(pitch + turn.y + rise, -1.4, 1.4)

func _camera(dt: float, at: Vector3, alive: bool, aiming: bool) -> void:
	zoom = move_toward(zoom, 1.0 if aiming else 0.0, dt * 6)
	var glass: Array = (own.get("stat", {}) as Dictionary).get("scope", [])
	if glass.is_empty() or not aiming: zoom_step = 0
	elif controls.zoom_pressed(): zoom_step = (zoom_step + 1) % glass.size()
	var through := not glass.is_empty() and aiming and zoom > 0.75
	var p: float = glass[zoom_step] if through else 0.0
	if through != scoped or p != power:
		scoped = through
		power = p
		for o in others.values(): o.av.magnify(maxf(1.0, p))
	cam.fov = lerpf(72, 50, zoom)
	var back := lerpf(2.9, 1.5, zoom)
	if scoped: # eye to the glass, exactly on the line the shot takes
		cam.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(36.0)) / power))
		back = 0.0
	cam.near = 0.05
	if not alive and others.has(watch) and not others[watch].dead: at = others[watch].pos
	elif not alive:
		for k in others:
			if not others[k].dead and others[k].av.visible: watch = k
	if pawn.gliding and alive: back = 6.5
	var eye := at + Vector3(0, 1.15 if pawn.crouched and alive else 1.6, 0)
	var piv := eye + Basis(Vector3.UP, yaw) * Vector3(0.45, 0.05, 0)
	if not pawn.ray(eye, piv).is_empty(): piv = eye
	var f := Rules.forward(yaw, pitch)
	var goal := piv - f * back
	var hit := pawn.ray(piv, goal - f * 0.25)
	if not hit.is_empty(): goal = piv - f * maxf(0.15, piv.distance_to(hit.position) - 0.25)
	goal.y = maxf(goal.y, Rules.SEA + 0.35)
	cam.look_at_from_position(goal, goal + f)
	shake = move_toward(shake, 0, dt * 2.2)
	if shake > 0: cam.rotate_object_local(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), shake * shake * 0.05)
	if pawn.gliding and alive: cam.rotate_object_local(Vector3.BACK, -bank * 0.10)
	reach = 0.0
	if scoped:
		var seen := pawn.ray(goal, goal + f * 400)
		if not seen.is_empty(): reach = goal.distance_to(seen.position)
