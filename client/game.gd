class_name Game
extends Node3D
# Client side of a match: predicts the local player, interpolates everyone else.
const DELAY := 0.1
var net: Net
var controls := Controls.new()
var hud := Hud.new()
var cam := Camera3D.new()
var arena: Arena
var parcels: Parcels
var mail: ParcelLook
var told := {} # deliveries already announced
var record := Record.new()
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
var was_slot := 0
var alive_count := 0
var now := -9.0 # estimated server match time
var offset := 0.0
var synced := false
var yaw := 0.0
var pitch := 0.0
var glance := Vector2.ZERO # how far the view is turned away from where the robot is heading, see _aim
var peeking := false
var seq := 0
var pending: Array[PackedFloat32Array] = []
var trace := {} # seq -> predicted position
var rode := {} # seq -> the train it was then on
var fired: Array[int] = []
var snap := PackedFloat32Array()
var prev_pos := Vector3.ZERO
var smooth := Vector3.ZERO
var cool := 0.0
var bloom := 0.0
var kick := 0.0
var on_target := false
var near_gun := 0
var near_car := -1
var near_door := -1
var door_word := {} # doors this player has just used: number -> [answers still to come, last state the server gave, when]
var cure := {} # nearest thing that heals: {at, far}
var still_for := 0.0 # since the camera was last turned by hand
var drivers := {} # car -> [position, yaw, speed] as shown this frame
var motors := {} # car -> its engine sound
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
var dip := 0.0 # the view sinks with the knees
var eye_h := 1.6
var tread := 0.0
var shown_steady := false # for the smoothness test: same speed as a moment ago
var shown_steady_was := false
var over := 0.0 # how much higher the driving camera has to sit
var shake := 0.0
var echo := AudioStreamPlayer.new() # the street answering this player's gun; starts again with every shot
var echoed := {} # shooter -> when its last echo began
var jolt_back := Vector2.ZERO # how far the shot has shoved the view back (metres), and how fast it is going
var jolt_roll := Vector2.ZERO # the same for its lean
var owed := 0.0 # part of the climb of the last shots that settles back by itself
var arc := ThrowArc.new()
var can_climb := "" # what the jump button would do here
var aboard := -1 # the train this player was on a moment ago
var next_stop := -1
var rail_was := 0.0 # the clock of the last two steps: trains are drawn where this player's own steps say they are
var rail_now := 0.0
var warming := 0 # pictures still to be drawn before this player counts as ready: the first ones can take a minute on a new machine
var warmed := 0
const WARMED := "user://seen_%d" % Rules.VERSION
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
	amb.bus = "Air"
	add_child(amb)
	amb.play()
	hiss.stream = Sounds.bank["front"]
	hiss.volume_db = -60
	hiss.bus = "Air"
	add_child(hiss)
	hiss.play()
	echo.bus = "Guns"
	add_child(echo)

var film_clock := -1.0 # set by tests/film.gd, which draws every picture in its own time
func clock() -> float: return Time.get_ticks_usec() / 1e6 if film_clock < 0.0 else film_clock

func on_event(kind: String, d: Array) -> void:
	match kind:
		"match": _begin(d)
		"loot+": _add_loot(d[0], d[1], d[2])
		"loot-":
			if loot.has(d[0]):
				loot[d[0]].node.queue_free()
				loot.erase(d[0])
		"got":
			play("pick")
			hud.got(d[0])
		"car": _car(d)
		"door": _door(d)
		"hit":
			hud.marker = 1.0
			hud.marker_head = d[1]
			hud.marker_stopped = d.size() > 3
			if d.size() > 3: play("clang", -14.0)
			else:
				play("kill" if d[2] else ("head" if d[1] else "hit"))
				stats.hits += 1
		"hurt":
			hud.hurt = 1.0
			hud.hurt_from = d[1]
			play("hurt")
			controls.rumble(0.5, 0.7, 0.18)
			if av and not d[2]: # somebody's doing: the robot shows it, and the view gives a little
				var mid := av.global_position + Vector3(0, 1.15, 0)
				var way: Vector3 = (mid - (d[1] + Vector3(0, 1.3, 0))).normalized()
				var hard := clampf(d[0] / 60.0, 0.15, 1.0)
				if way.length() > 0.5 and not av.gliding_now: shots._meet(av, mid + Vector3(randf_range(-0.16, 0.16), randf_range(-0.35, 0.30), 0).rotated(Vector3.UP, av.rotation.y), way, hard, false, false)
				jolt_roll.y += (1.0 if randf() < 0.5 else -1.0) * (0.25 + 0.55 * hard)
		"blocked":
			play("clang", -5.0)
			controls.rumble(0.25, clampf(0.35 + d[0] / 60.0, 0, 1), 0.10)
			if av:
				var to: Vector3 = (d[1] - av.global_position) * Vector3(1, 0, 1)
				to = to.normalized() if to.length() > 0.1 else Rules.forward(yaw, 0)
				shots._meet(av, av.global_position + Vector3(0, randf_range(0.8, 1.35), 0) + to * 0.45, -to, clampf(d[0] / 60.0, 0.15, 1.0), true, false)
		"broke":
			var a: Avatar = av if d[0] == mine else (others[d[0]].av if others.has(d[0]) else null)
			if a and a.visible:
				var ahead := Rules.forward(a.rotation.y, 0)
				shots.shatter(a.global_position + Vector3(0, 1.05, 0) + ahead * 0.5, ahead, a.paint)
				sound_at("shatter", a.global_position + Vector3.UP, 12, 90)
			if d[0] == mine:
				hud.say("SHIELD BROKEN", 1.6)
				controls.rumble(0.8, 1.0, 0.25)
		"rack":
			var a: Avatar = av if d[0] == mine else (others[d[0]].av if others.has(d[0]) else null)
			if a: a.rack_for = maxf(a.rack_for, 0.9)
			if a and a.visible and d[0] != mine: sound_at("unfold", a.global_position + Vector3.UP, 5, 45)
		"kill":
			var gun: String = (Rules.BOMBS[d[2] - 100].name if d[2] < 100 + Rules.BOMBS.size() else {110: "Run over", 111: "Burning car", 112: "Train", 113: "Delivery"}.get(d[2], "")) if d[2] >= 100 else (Rules.GUNS[d[2]].name if d[2] >= 0 else "")
			hud.feed.append(["%s caught their own %s" % [names.get(d[0], "?"), gun] if d[0] == d[1] else "%s  >  %s   (%s)" % [names.get(d[0], "?"), names.get(d[1], "?"), gun] if d[0] != 0 else {112: "The train did not stop for %s", 113: "%s signed for a delivery with their head"}.get(d[2], "The Front took %s") % names.get(d[1], "?"), 6.0, Color(1.0, 0.72, 0.28) if mine in [d[0], d[1]] else Color(0.98, 0.94, 0.85)])
			if d[1] == mine:
				hud.say("You placed #%d" % d[4], 5)
				watch = d[0]
			elif d[0] == mine: hud.say("%s is out" % names.get(d[1], "?"), 1.6)
			if others.has(d[1]): others[d[1]].dead = true
			if watch == d[1]: watch = d[0]
		"report":
			hud.report = d
			if not auto: hud.earned = record.add(d) # a practice robot's matches do not count
			hud.record = record
		"gold":
			if d[0] == mine:
				hud.say("GOLDEN PLATING", 3)
				if not auto: hud.earned = record.gilded()
			elif names.has(d[0]): hud.feed.append(["%s took the golden plating" % names[d[0]], 7.0, Color(1.0, 0.72, 0.28)])
		"can":
			if d[0] != mine or d[1] == Rules.RACK: _can(d[1], d[2], d[3])
			sound_at("rocket" if d[1] == Rules.RACK else "throw", d[2], 14 if d[1] == Rules.RACK else 6, 160 if d[1] == Rules.RACK else 40, -3.0)
			if d[1] == Rules.RACK and d[0] == mine:
				controls.rumble(0.5, 0.35, 0.08)
				jolt_back.y += 0.7
		"boom":
			var spent: Array = []
			var near_ := 4.0 if d[0] != Rules.RACK else 14.0 # fast ones may have got further here
			for c in cans:
				if c[3] == d[0] and c[0].position.distance_to(d[1]) < near_:
					near_ = c[0].position.distance_to(d[1])
					spent = c
			if not spent.is_empty():
				spent[0].queue_free()
				cans.erase(spent)
			if d[0] != 1:
				var big: float = {2: 0.65, 3: 1.6, 4: 0.55, 9: 1.35}.get(d[0], 1.0)
				shots.explode(d[1], big)
				scenery.noise_at(d[1], 34.0)
				sound_at("boom", d[1], 30 * big, 320)
				var near := clampf(1.0 - cam.global_position.distance_to(d[1]) / (25.0 * big), 0, 1)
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
	for n in [arena, scenery, pawn, av, mail]:
		if n: n.queue_free()
	for o in others.values(): o.av.queue_free()
	for l in loot.values(): l.node.queue_free()
	others.clear()
	loot.clear()
	names.clear()
	pending.clear()
	trace.clear()
	rode.clear()
	fired.clear()
	shots.rounds.clear()
	for n in shots.bits: shots.bits[n].clear()
	for c in cans: c[0].queue_free()
	cans.clear()
	hud.report = []
	hud.earned = []
	scoped = false
	own = {}
	snap = PackedFloat32Array()
	watch = 0
	smooth = Vector3.ZERO
	arena = Arena.new()
	arena.map = d[6] if d.size() > 6 else 0
	add_child(arena)
	arena.build(d[0])
	if d.size() > 7:
		for c in d[7]: _car_fact(c)
	door_word.clear()
	if d.size() > 8:
		for q in d[8]: arena.set_door(q[0], q[1])
	for m in motors.values(): m.queue_free()
	motors.clear()
	drivers.clear()
	zone = Zone.new(d[0], arena)
	parcels = Parcels.new(d[0], arena, zone)
	told.clear()
	mail = ParcelLook.new()
	add_child(mail)
	mail.setup(parcels)
	mail.landed.connect(_mail_landed)
	scenery = Scenery.new()
	add_child(scenery)
	scenery.build(arena, quality)
	if scenery.trains: scenery.trains.called.connect(_train)
	aboard = -1
	next_stop = -1
	rail_was = 0.0
	rail_now = 0.0
	scenery.doors.moved.connect(func(where: Vector3, kind: String, opening: bool): sound_at("glide" if kind == "slide" else ("latch" if opening else "shut"), where + Vector3(0, 1.2, 0), 5, 32, -6.0))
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
		Scenery.loose(a)
		a.stepped.connect(_step.bind(a, w[0] == mine))
		a.landed.connect(_landed.bind(a, w[0] == mine))
		a.leapt.connect(_effort.bind(0.45, a, w[0] == mine))
		a.heaved.connect(func(on_top: bool): _effort(0.7 if on_top else 1.0, a, w[0] == mine))
		a.sail.opened.connect(func(): if a.visible and now > 0.5: sound_at("canopy", a.global_position, 12, 90))
		if w[0] == mine: av = a
		else: others[w[0]] = {"av": a, "buf": [], "dead": false, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "low": false, "gone": 0.0}
	if mine == 0: av = null
	for l in d[3]: _add_loot(l[0], l[1], l[2])
	synced = false
	print("LOADED world %d ms, players+loot %d ms" % [t_built - t_start, Time.get_ticks_msec() - t_built])
	yaw = INF
	pitch = -0.2
	warming = 30
	warmed = 0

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
		glow = {Rules.AMMO: Color(0.9, 0.35, 0.15), Rules.BALM: Color(0.3, 0.9, 0.4), Rules.PLATE: Color(0.3, 0.75, 1.0), Rules.KIT: Color(0.3, 1.0, 0.45), Rules.CORE: Color(1.0, 0.75, 0.2), Rules.GOLD: Color(1.0, 0.70, 0.16), Rules.FRAGS: Color(1.0, 0.2, 0.1), Rules.SMOKES: Color(0.8, 0.8, 0.85), Rules.SKIPS: Color(1.0, 0.45, 0.1), Rules.KETTLES: Color(1.0, 0.12, 0.05), Rules.HORNETS: Color(1.0, 0.45, 0.1)}.get(type, Color(0.85, 0.5, 1.0))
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
	if type in [Rules.BALM, Rules.KIT, Rules.CORE, Rules.GOLD]: n.add_child(Loot.beam(glow, type == Rules.CORE)) # seen from across the street
	for mi: GeometryInstance3D in n.find_children("*", "GeometryInstance3D", true, false):
		if mi.visibility_range_end == 0: mi.visibility_range_end = 70
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Scenery.loose(n)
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
	var g := 37 + int(d[16]) * 4
	own = {"alive": d[3] > 0, "hp": d[12], "armor": d[13], "balms": int(d[14]), "kits": int(d[15]), "slot": int(d[16]), "gun": maxi(0, int(d[g])), "mag": int(d[g + 1]), "res": int(d[g + 2]), "fits": int(d[g + 3]), "reload_left": d[17], "heal_left": d[18], "kills": int(d[19]),
		"bombs": [int(d[20]), int(d[21]), int(d[22]), int(d[23]), int(d[66])], "shield": d[65], "bomb": int(d[24]), "car_hp": d[36], "guns": [], "slots": []}
	for k in Rules.SLOTS:
		own.guns.append(int(d[37 + k * 4]))
		own.slots.append([int(d[37 + k * 4]), int(d[38 + k * 4]), int(d[39 + k * 4]), int(d[40 + k * 4])])
	pawn.shield = own.shield
	if own.slot != was_slot: # another weapon in hand: shots still on their way were the other one's
		was_slot = own.slot
		fired.clear()
	own.stat = Rules.tuned(own.gun, own.fits)
	if is_inf(yaw):
		pawn.position = Vector3(d[4], d[5], d[6])
		prev_pos = pawn.position
		yaw = atan2(d[4], d[6]) # face the middle of the map
	for k in range(Rules.OWN, d.size(), Rules.EACH):
		var o = others.get(int(d[k]))
		if o == null: continue
		o.buf.append([d[0], Vector3(d[k + 1], d[k + 2], d[k + 3]), d[k + 4], d[k + 5], int(d[k + 6]), int(d[k + 7]), int(d[k + 8]), d[k + 9]])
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
	var on: int = rode.get(ack, pawn.ride)
	for s in trace.keys():
		if s < ack:
			trace.erase(s)
			rode.erase(s)
	if guess != null and guess.distance_to(at) < 0.03 and pawn.car == int(d[34]) and on == int(d[63]): return
	if ack == 0 and pending.size() < 60: return
	var acked := 0
	if not pending.is_empty() and int(pending[0][0]) == ack: acked = int(pending.pop_front()[5])
	var before := pawn.position
	pawn.position = at
	pawn.velocity = Vector3(d[7], d[8], d[9])
	pawn.grounded = d[10] > 0
	pawn.gliding = d[11] > 0
	pawn.prev = acked
	pawn.climb_left = d[25]
	pawn.climb_time = maxf(d[26], 0.1)
	pawn.climb_from = Vector3(d[27], d[28], d[29])
	pawn.climb_to = Vector3(d[30], d[31], d[32])
	pawn.slide_rest = d[33]
	pawn.land = d[61]
	pawn.land_time = d[62]
	pawn.ride = int(d[63])
	pawn.ride_t = d[64]
	pawn.rammed = 0.0
	var swapped := pawn.car != int(d[34])
	if swapped:
		if pawn.car >= 0:
			var c: Dictionary = arena.cars.list[pawn.car]
			if c.driver == mine: arena.cars.seat(c, 0) # word that it is parked has not come yet: it will
			elif c.has("left_at"): arena.cars.place(c, c.left_at)
		pawn.board(int(d[34]), d[35])
		if pawn.car >= 0:
			arena.cars.seat(arena.cars.list[pawn.car], mine)
			still_for = 9.0
			play("door")
	else: pawn.car_yaw = d[35]
	for i in pending:
		pawn.step(i)
		pawn.prev = int(i[5])
		trace[int(i[0])] = pawn.position
		rode[int(i[0])] = pawn.ride
	var jump := before - pawn.position
	if swapped: # getting in or out is not a correction
		smooth = Vector3.ZERO
		prev_pos = pawn.position
		return
	stats.fixes += 1
	if auto: print("FIX t=%.2f ack=%d seq=%d pending=%d jump=%.2f guess=%s glide=%s" % [now, ack, seq, pending.size(), jump.length(), guess != null, pawn.gliding])
	if stats.snaps > 30: stats.worst = maxf(stats.worst, jump.length())
	smooth = smooth + jump if jump.length() < 3 else Vector3.ZERO
	prev_pos -= jump

func _physics_process(dt: float) -> void:
	if pawn == null or not synced: return
	now = clock() + offset
	_reconcile()
	for k in door_word.keys():
		if clock() - door_word[k][2] > 1.5: # no answer came: back to what the server last said
			arena.set_door(k, door_word[k][1])
			door_word.erase(k)
	cool = maxf(0, cool - dt)
	bloom = move_toward(bloom, 0, dt * 3)
	if now < 0: return
	for c in cans.duplicate():
		if c[1] == Vector3.ZERO and c[3] == Rules.RACK: # it has struck something: the bang is on its way
			c[0].visible = false
			c[2] = minf(c[2], 0.0) - dt
			if c[2] < -1.0:
				c[0].queue_free()
				cans.erase(c)
			continue
		var n := Rules.lob(pawn, c[0].position, c[1], dt, c[3])
		c[0].position = n[0]
		c[1] = n[1]
		if c[3] == Rules.RACK:
			if n[1].length() > 1.0:
				c[0].basis = Shots._along(n[1])
				shots.trail(n[0], n[1])
		else: c[0].rotate_x(n[1].length() * dt)
		c[2] -= dt
		if c[2] < -1.0:
			c[0].queue_free()
			cans.erase(c)
	if not own.get("alive", false): return
	near_gun = 0
	var near := 2.4
	for k in loot:
		var far := pawn.position.distance_to(loot[k].node.position)
		if loot[k].type < 100 and far < near:
			near = far
			near_gun = k
	near_door = -1
	if not pawn.busy():
		var q := arena.door_near(pawn.position, yaw)
		if q[0] >= 0 and q[1] <= near:
			near_door = q[0]
			near_gun = 0
	near_car = arena.cars.near(pawn.position) if near_gun == 0 and near_door < 0 and pawn.grounded and pawn.car < 0 else -1
	var c := [Vector2.ZERO, 0]
	if not paused: c = controls.drive() if pawn.car >= 0 else controls.sample(near_gun > 0 or near_car >= 0 or near_door >= 0, [0, 0, 0, 0, 0] if pawn.busy() else own.bombs, own.bomb, own.guns, own.slot)
	c[1] = int(c[1]) | Rules.HEFT * controls.heft
	if pawn.gliding: c[0].x = 0.0 # sideways turns the sail instead, see _aim
	seq += 1
	var i := PackedFloat32Array([seq, c[0].x, c[0].y, yaw, pitch, c[1], now - DELAY])
	prev_pos = pawn.position
	var was_vel := pawn.velocity
	var was_gliding := pawn.gliding
	rail_was = rail_now if rail_now > 0 else i[6]
	rail_now = i[6]
	pawn.step(i)
	if pawn.rammed > 0:
		shake = 1.0
		play("crash", 0.0)
		pawn.rammed = 0.0
	if pawn.ride >= 0:
		var q := Rail.at(pawn.ride, i[6])
		if q[1] != 0.0 and (aboard < 0 or next_stop != q[3]) and pawn.position.y < Rail.level(pawn.ride) + 1.5:
			next_stop = q[3]
			hud.say("%s LINE     NEXT STOP  %s" % [Rail.LINES[pawn.ride / 2].name, Rail.STOP_NAMES[q[3]]], 3)
	elif aboard >= 0: next_stop = -1
	aboard = pawn.ride
	shown_steady = shown_steady_was and was_vel.distance_to(pawn.velocity) < 0.02
	shown_steady_was = was_vel.distance_to(pawn.velocity) < 0.02
	if was_gliding and not pawn.gliding: controls.rumble(0.3, 0.5, 0.15)
	if pawn.bump > 2.5:
		play("crash", clampf(pawn.bump * 1.2 - 16.0, -14, 2))
		controls.rumble(0.6, clampf(pawn.bump / 14.0, 0.2, 1.0), 0.2)
		shake = maxf(shake, clampf(pawn.bump / 22.0, 0, 0.8))
		pawn.bump = 0.0
	if seq % 20 == 0: _find_cure()
	if av and controls.winding == Rules.RACK and not pawn.busy():
		if av.rack_for <= 0: play("unfold", -8.0)
		av.rack_for = maxf(av.rack_for, 0.25)
	arc.show_for(pawn, -1 if paused or pawn.busy() else controls.winding, yaw, pitch)
	if seq % 8 == 0: can_climb = _climb_hint()
	if int(c[1]) & ~pawn.prev & Rules.USE: _use_door(int(c[1]))
	_fire(int(c[1]), int(c[1]) & ~pawn.prev)
	pawn.prev = int(c[1])
	trace[seq] = pawn.position
	rode[seq] = pawn.ride
	pending.append(i)
	if pending.size() > 90: pending.pop_front()
	var pack := PackedFloat32Array()
	for q in pending.slice(-6): pack.append_array(q) # repeat recent inputs to survive packet loss
	if lag > 0 or loss > 0:
		if randf() * 100 >= loss: outbox.append([clock() + lag / 2000.0, pack])
	elif multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED: net.c_input.rpc_id(1, pack)

# Swings at once on this screen; the server does the same when this step reaches it
func _use_door(b: int) -> void:
	if pawn.busy() or b & (Rules.DROP | Rules.SWAP): return
	var q := arena.door_near(pawn.position, yaw)
	if q[0] < 0: return
	for k in loot: if loot[k].type < 100 and pawn.position.distance_to(loot[k].node.position) < minf(q[1], 2.4): return
	var here: Array = [pawn.position]
	for o in others.values(): if not o.dead and o.av.visible: here.append(o.pos)
	var to := arena.door_next(q[0], pawn.position, here)
	var word: Array = door_word.get(q[0], [0, arena.doors[q[0]].state, 0.0])
	door_word[q[0]] = [word[0] + 1, word[1], clock()]
	if to >= 0:
		arena.set_door(q[0], to)
		controls.rumble(0.0, 0.25, 0.05)

func _train(n: int, what: String) -> void: # heard from outside and in
	var at: Vector3 = scenery.trains.cars[n].position + Vector3(0, 1.4, 0)
	var way: float = clampf(cam.global_position.z - at.z, -11, 11) # the nearest door
	var bus := "Room" if n < 2 else "Master"
	var db := -14.0 if (n < 2) != Rail.dug(cam.global_position) else 0.0
	match what:
		"brake": sound_at("brake", at, 8, 80, db - 9.0, bus)
		"open": sound_at("gates", at + Vector3(0, 0, way), 6, 45, db - 5.0, bus)
		"shut": if Rail.at(n, now - DELAY + 0.6)[1] != 0.0 or true: sound_at("gates", at + Vector3(0, 0, way), 6, 45, db - 5.0, bus)
	if what == "open" and db == 0.0:
		await get_tree().create_timer(Rail.DWELL - 3.2).timeout
		if is_inside_tree() and scenery and scenery.trains and n < scenery.trains.cars.size(): sound_at("chime", scenery.trains.cars[n].position + Vector3(0, 1.4, way), 6, 45, -8.0, bus)

func _door(d: Array) -> void: # [number, state, who]
	if door_word.has(d[0]):
		var w: Array = door_word[d[0]]
		w[1] = d[1]
		if d[2] == mine: w[0] -= 1
		if w[0] > 0: return # more of this player's own presses are on their way
		door_word.erase(d[0])
	if arena.doors[d[0]].state != d[1]: arena.set_door(d[0], d[1])

func shown_mag() -> int:
	return maxi(0, own.get("mag", 0) - fired.size())

func _climb_hint() -> String:
	if pawn.on_ladder: return "Let go"
	if pawn.busy(): return ""
	if not pawn.grounded: return "Open parachute" if pawn.velocity.y < -3.0 and pawn.can_sail() else ""
	var to := pawn.ledge(Rules.forward(yaw, 0))
	if not to.is_finite(): return ""
	return "Climb" if to.y - pawn.position.y > 1.3 else "Climb over"

func _fire(b: int, pressed: int) -> void:
	if pawn.busy(): return
	if pawn.guarding:
		cool = maxf(cool, 0.25)
		return
	var gun: Dictionary = own.stat
	if pressed & (Rules.FRAG if own.bombs[own.bomb] > 0 else 0) or pressed & (Rules.SMOKE if own.bombs[1] > 0 else 0):
		var kind: int = own.bomb if pressed & Rules.FRAG and own.bombs[own.bomb] > 0 else 1
		if kind == Rules.RACK: # they leave one by one, when the server says so
			if av: av.rack_for = maxf(av.rack_for, 0.9)
		else: _can(kind, Rules.throw_from(pawn, kind), Rules.throw_speed(pawn, kind))
		cool = maxf(cool, 0.6)
	if pressed & Rules.SWAP or (b / Rules.PICK) & 7: cool = 0.35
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
	kick += deg_to_rad(jolt * 1.9) # jumps well past where it comes to rest
	owed += deg_to_rad(jolt * 0.9)
	yaw += deg_to_rad(randf_range(-0.3, 0.3) * jolt)
	var hard := Avatar.shove(gun)
	jolt_back.y += (1.5 if pawn.aiming else 2.6) * hard
	jolt_roll.y += (1.0 if randf() < 0.5 else -1.0) * randf_range(0.35, 0.8) * hard
	shake = maxf(shake, minf(0.22 + 0.42 * hard, shake + 0.08 + 0.45 * hard * hard))
	controls.recoil(gun)
	_report(own.gun, gun.loud, pawn.position, mine)
	if av: _show_shot(mine, av, own.gun + own.fits * 16, Rules.forward(yaw, pitch))

func on_fx(pid: int, gun: int, dir: Vector3) -> void:
	if pid == mine or not others.has(pid): return
	var o: Dictionary = others[pid]
	if not o.av.visible: return
	_show_shot(pid, o.av, gun, dir)
	_report(gun % 16, Rules.tuned(gun % 16, gun / 16).loud, o.pos, pid)

# What a shot sounds like from here: full and close, ringing in a room, or a boom from streets away that arrives late
func _report(g: int, loud: float, at: Vector3, pid: int) -> void:
	var tail: String = ["s", "l", "s", "m", "l", "s", "m", "m", "s", "m", "s", "m"][g]
	var inside := arena.house_at(at) >= 0 or arena.dry(at)
	if pid == mine:
		var s := play("g%d" % g if loud == 1.0 else "quiet", Sounds.level(Rules.GUNS[g]) if loud == 1.0 else -8.0)
		s.bus = "Room" if inside else "Guns"
		if loud == 1.0:
			echo.stream = Sounds.bank["tail_" + tail]
			echo.volume_db = Sounds.level(Rules.GUNS[g]) - (15.0 if inside else 6.0)
			echo.play()
		return
	if loud < 1.0:
		sound_at("quiet", at + Vector3.UP, 22 * loud, 280 * loud, -3.0)
		return
	var far := cam.global_position.distance_to(at)
	if far > 25.0:
		await get_tree().create_timer(minf(far / 340.0, 0.8)).timeout
		if not is_inside_tree(): return
	var near := 1.0 - smoothstep(45.0, 110.0, far)
	if near > 0.03: sound_at("g%d" % g, at + Vector3.UP, 20, 280, -4.0 + linear_to_db(near), "Room" if inside else "Guns")
	if near < 0.97: sound_at("f%d" % g, at + Vector3.UP, 34, 420, 2.0 + linear_to_db(1.0 - near), "Guns")
	elif clock() - echoed.get(pid, -9.0) > 0.28 and not inside:
		echoed[pid] = clock()
		sound_at("tail_" + tail, at + Vector3.UP, 16, 280, -8.0, "Guns")

# Draws one shot from the muzzle, steered onto the line the server uses.
func _show_shot(pid: int, a: Avatar, g: int, dir: Vector3) -> void:
	a.fired(Rules.tuned(g % 16, g / 16))
	if randf() < 0.3: scenery.noise_at(a.global_position, 20.0)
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
	var m := Loot.model(Rules.bomb_loot(kind) if kind != Rules.RACK else -1)
	if kind == Rules.RACK: Scenery.loose(m)
	add_child(m)
	m.position = from
	if kind == Rules.RACK: m.basis = Shots._along(vel)
	cans.append([m, vel, Rules.BOMBS[kind].fuse, kind])

func _mail_landed(at: Vector3) -> void:
	sound_at("stomp", at, 34, 260, 2.0)
	sound_at("crash", at, 20, 160, -4.0)
	shots.crater(at + Vector3(0, 0.05, 0), 3.2)
	shake = maxf(shake, clampf(1.0 - cam.global_position.distance_to(at) / 40.0, 0, 1) * 0.7)
	scenery.noise_at(at, 25.0)

func _landed(force: float, a: Avatar, own_feet: bool) -> void:
	var far := cam.global_position.distance_to(a.global_position)
	if not a.visible or far > 90.0: return
	var drop := Pawn.fell(force) # metres
	var hard := clampf(pow(maxf(drop - 0.6, 0.0) / 34.0, 0.62), 0, 1) # hop off a car 0.17, one floor 0.25, three floors 0.45, a tower 1
	if drop > 0.7:
		sound_at("stomp" if drop > 3.6 else "tread", a.global_position, 4 + 24 * hard, 40 + 140 * hard, lerpf(-8.0, 0.0, smoothstep(0.7, 5.0, drop)))
		var on_car := false
		for c in arena.cars.list: if c.t.origin.distance_squared_to(a.global_position) < 40.0 and a.global_position.y > c.t.origin.y + 0.6: on_car = true
		if on_car: sound_at("door", a.global_position, 8, 60)
		shots.crater(a.global_position, 0.0 if on_car else drop)
	if own_feet:
		dip = maxf(dip, clampf(0.05 + 0.45 * hard, 0.05, 0.45))
		if drop > 1.5:
			shake = maxf(shake, hard)
			controls.rumble(0.15 + 0.85 * hard, 0.2 + 0.8 * hard, 0.06 + 0.30 * hard)
	elif hard > 0.4: shake = maxf(shake, hard * clampf(1.0 - far / 14.0, 0, 1) * 0.6)

# Tonnes of robot pushing off, grabbing hold or getting up
func _effort(much: float, a: Avatar, own_feet: bool) -> void:
	if not a.visible or cam.global_position.distance_to(a.global_position) > 45.0: return
	sound_at("strain", a.global_position, 5, 45, lerpf(-14.0, -5.0, much))
	if much > 0.5: sound_at("tread", a.global_position, 6, 45, -7.0)
	if own_feet:
		dip = maxf(dip, 0.10 * much)
		controls.rumble(0.12 * much, 0.45 * much, 0.07)

func _step(pace: float, low: bool, a: Avatar, own_feet: bool) -> void:
	var far := cam.global_position.distance_to(a.global_position)
	if not a.visible or far > 46.0: return
	var bulk: float = [0.32, 0.75, 0.0][a.heft] * (0.35 if low else 1.0)
	var hard := smoothstep(1.5, 6.0, pace)
	var s := AudioStreamPlayer3D.new()
	s.stream = Sounds.bank["step"]
	s.pitch_scale = [0.92, 1.18, 0.70][a.kind] * lerpf(1.0, 0.80, bulk)
	s.volume_db = -26.0 + minf(pace, 7.2) * 1.7 - (14.0 if low else 0.0) - (7.0 if own_feet else 0.0) + [0, -2, 3][a.kind]
	s.unit_size = 7
	s.max_distance = 38
	add_child(s)
	s.global_position = a.global_position
	s.finished.connect(s.queue_free)
	s.play()
	if bulk > 0.2 and pace > 2.0: # the ground answers
		var t := AudioStreamPlayer3D.new()
		t.stream = Sounds.bank["tread"]
		t.pitch_scale = [1.0, 1.15, 0.85][a.kind] * randf_range(0.93, 1.07)
		t.volume_db = lerpf(-21.0, -9.0, hard) + 5.0 * (bulk - 0.55) - (5.0 if own_feet else 0.0)
		t.unit_size = 8
		t.max_distance = 46
		add_child(t)
		t.global_position = a.global_position
		t.finished.connect(t.queue_free)
		t.play()
		var foot := 0 if a.gait.up[0] < 0.0 and a.gait.fell > 0.0 and fposmod(a.gait.u, 1.0) < 0.25 else 1
		if far < 26.0 and hard > 0.25: shots.puff(a.to_global(a.gait.ankle[foot] * Avatar.SCALE), hard * bulk)
	if own_feet and bulk > 0.2 and pace > 4.6: controls.rumble(0.0, 0.16 + 0.22 * bulk * hard, 0.045)

func tick_sound(at: Vector3, metal: bool) -> void:
	if cam.global_position.distance_to(at) > 45: return
	sound_at("ping" if metal else "thud", at, 5, 60)

func sound_at(n: String, at: Vector3, size: float, far: float, db := 0.0, bus := "Master") -> void:
	var s := AudioStreamPlayer3D.new()
	s.bus = bus
	s.volume_db = db
	s.stream = Sounds.bank[n]
	s.unit_size = size
	s.max_distance = far
	s.pitch_scale = randf_range(0.94, 1.06)
	add_child(s)
	s.global_position = at
	s.finished.connect(s.queue_free)
	s.play()

func play(n: String, db := 0.0) -> AudioStreamPlayer:
	var s := AudioStreamPlayer.new()
	s.stream = Sounds.bank[n]
	s.volume_db = db
	add_child(s)
	s.finished.connect(s.queue_free)
	s.play()
	return s

func focus_pos() -> Vector3:
	if own.get("alive", false) or not others.has(watch): return pawn.position
	return others[watch].pos

func watch_name() -> String: return names.get(watch, "the field")

# ---- cars ----
func _car_fact(d: Array) -> void: # [id, driver, where, health]
	var c: Dictionary = arena.cars.list[d[0]]
	c.hp = d[3]
	c.left_at = d[2]
	if d[1] == mine and mine != 0: return # the snapshot puts me in, together with everything else that changes
	arena.cars.place(c, d[2])
	if c.driver != d[1]: arena.cars.seat(c, d[1])

func _car(d: Array) -> void:
	if arena == null: return
	var c: Dictionary = arena.cars.list[d[0]]
	var was: int = c.driver
	_car_fact(d)
	if was != c.driver and d[1] != mine and was != mine: sound_at("door", c.t.origin, 6, 40)

func _find_cure() -> void:
	cure = {}
	var near := 140.0
	for k in loot:
		if loot[k].type != Rules.BALM and loot[k].type != Rules.KIT: continue
		var d: float = pawn.position.distance_to(loot[k].node.position)
		if d < near and zone.outside(loot[k].node.position, now) < 0:
			near = d
			cure = {"at": loot[k].node.position, "far": d}

func _cars(dt: float, at: Vector3) -> void:
	drivers.clear()
	if pawn.car >= 0 and own.get("alive", false): drivers[pawn.car] = [at, pawn.car_yaw, Vector2(pawn.velocity.x, pawn.velocity.z).dot(Vector2(-sin(pawn.car_yaw), -cos(pawn.car_yaw))), pawn.car_tilt]
	for o in others.values():
		if o.get("car", -1) >= 0 and not o.dead and o.av.visible: drivers[o.car] = [o.pos, o.car_yaw, Vector2(o.vel.x, o.vel.z).dot(Vector2(-sin(o.car_yaw), -cos(o.car_yaw))), INF]
	for id in drivers:
		var q: Array = drivers[id]
		var c: Dictionary = arena.cars.list[id]
		if is_inf(q[3]): # someone else's: read the slope off the road
			var f: Vector3 = Cars.way(q[1]) * 1.4
			var a := pawn.ray(q[0] + f + Vector3(0, 1.2, 0), q[0] + f - Vector3(0, 2, 0))
			var b := pawn.ray(q[0] - f + Vector3(0, 1.2, 0), q[0] - f - Vector3(0, 2, 0))
			q[3] = lerpf(c.get("tilt", 0.0), clampf(atan2(a.position.y - b.position.y, 2.8), -0.5, 0.5) if not a.is_empty() and not b.is_empty() else 0.0, minf(1, dt * 12))
			c.tilt = q[3]
		if c.driver != 0: arena.cars.place(c, Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.RIGHT, q[3]), q[0]))
		c.speed = q[2]
		if not motors.has(id):
			var s := AudioStreamPlayer3D.new()
			s.stream = Sounds.bank["motor"]
			s.unit_size = 9
			s.max_distance = 130
			add_child(s)
			s.play()
			motors[id] = s
		motors[id].position = q[0] + Vector3.UP
		motors[id].pitch_scale = lerpf(motors[id].pitch_scale, 0.65 + absf(q[2]) * 0.055, minf(1, dt * 8))
		motors[id].volume_db = -9.0 + minf(absf(q[2]), 12.0) * 0.4
	for id in motors.keys():
		if drivers.has(id): continue
		arena.cars.list[id].speed = 0.0
		motors[id].queue_free()
		motors.erase(id)
	scenery.show_cars(dt)
	scenery.show_folk(dt, cam.global_position)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: controls.rolled = 1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		controls.mouse += e.relative
		if e.relative.length() > 2: controls.using_pad = false

func _process(dt: float) -> void:
	if warming > 0:
		shots.rehearse(warming > 1)
		warmed += 1
		warming = warming - 1 if dt < 0.07 or warmed > 240 else 25 # and they have to come at a steady pace, or it has waited long enough
		if warming == 0:
			if multiplayer.multiplayer_peer is ENetMultiplayerPeer: net.c_ready.rpc_id(1, round_no)
			if not FileAccess.file_exists(WARMED): FileAccess.open(WARMED, FileAccess.WRITE)
			hud.say("", 0)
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
	mail.show_state(now, dt)
	for q in parcels.list:
		if now >= q.called and now < q.lands and not told.has(q.called):
			told[q.called] = true
			play("bell")
			hud.say("SPECIAL DELIVERY", 4)
	burn = zone.outside(cam.global_position, now) if now > 0 else -1.0
	hiss.volume_db = lerpf(-46.0, -9.0, clampf(1.0 + burn / 25.0, 0, 1))
	_others(dt)
	var alive: bool = own.get("alive", false)
	var aiming := pawn.aiming and alive
	_aim(dt, aiming)
	smooth = smooth.lerp(Vector3.ZERO, 1 - exp(-dt * 14))
	var at := prev_pos.lerp(pawn.position, Engine.get_physics_interpolation_fraction()) + smooth
	_cars(dt, at)
	if scenery.trains:
		var rail_t := lerpf(rail_was, rail_now, Engine.get_physics_interpolation_fraction()) if alive and rail_now > 0 else now - DELAY
		arena.rail.move(rail_t)
		scenery.trains.show_state(rail_t, cam.global_position, dt)
	scenery.doors.show_state(cam.global_position, dt)
	if av:
		av.visible = now > -4.5 and not scoped
		av.position = at
		_seat(av, pawn.car, pawn.car_yaw)
		av.rotation.z = -bank * 0.45 if pawn.gliding else 0.0
		av.aiming = pawn.aiming
		av.glance = lerpf(av.glance, clampf(glance.x, -1.2, 1.2), 1 - exp(-dt * 14))
		if pawn.guarding and not av.guarding: play("unfold", -3.0)
		av.guarding = pawn.guarding
		av.gild(own.get("armor", 0.0) > 100.0)
		av.heft = pawn.heft
		av.doing = 3 if pawn.car >= 0 else (1 if pawn.climb_left > 0 else (2 if pawn.on_ladder else 0))
		av.haul = clampf(1.0 - (pawn.climb_left - Engine.get_physics_interpolation_fraction() * Rules.DT) / pawn.climb_time, 0, 1)
		av.ledge_up = pawn.climb_to.y - at.y
		av.show_state(pawn.velocity if pawn.car < 0 else Vector3.ZERO, yaw if pawn.car < 0 else pawn.car_yaw, pitch, pawn.grounded, pawn.gliding, pawn.crouched, own.get("gun", 0) + own.get("fits", 0) * 16, alive, Rules.SEA - at.y, dt)
	_camera(dt, at, alive, aiming)

func _seat(a: Avatar, id: int, turn: float) -> void: # behind the wheel, tilted with the car
	a.rotation.x = 0.0
	if id < 0: return
	var c: Dictionary = arena.cars.list[id]
	a.position = c.t * (Cars.KINDS[c.kind].seat as Vector3)
	a.rotation.x = c.t.basis.get_euler().x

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
		var on: int = ((q[4] >> 13) & 7) - 1
		if on >= 0: a.set_meta("train", Rail.at(on, t)[1])
		else: a.set_meta("train", 0.0)
		a.visible = true
		a.position = o.pos
		o.car = q[6] if q[6] == p[6] else -1
		o.car_yaw = lerp_angle(p[7], q[7], f)
		if o.car >= 0: _seat(a, o.car, o.car_yaw)
		a.aiming = q[4] & 8 != 0
		var up: bool = q[4] & 131072 != 0
		if up and not a.guarding: sound_at("unfold", o.pos + Vector3.UP, 5, 40)
		a.guarding = up
		a.gild(q[4] & 65536 != 0)
		a.heft = (q[4] >> 7) & 3
		a.doing = 3 if o.car >= 0 else (1 if q[4] & 32 else (2 if q[4] & 64 else 0))
		var through := lerpf((p[4] >> 9) & 15, (q[4] >> 9) & 15, f) / 15.0
		a.haul = through if q[4] & 32 and p[4] & 32 else (0.0 if q[4] & 32 else 1.0)
		a.ledge_up = 1.5 * (1.0 - smoothstep(0.12, 0.84, a.haul)) # near enough from outside
		a.show_state(o.vel - Vector3(0, 0, a.get_meta("train")) if o.car < 0 else Vector3.ZERO, o.car_yaw if o.car >= 0 else lerp_angle(p[2], q[2], f), lerpf(p[3], q[3], f), q[4] & 1 != 0, q[4] & 2 != 0, o.low, q[5], true, Rules.SEA - o.pos.y, dt)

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
	var free: bool = own.get("alive", false) and pawn.car < 0 and not aiming and not pawn.guarding and controls.winding < 0 and not controls.wheel and cool <= 0.0
	peeking = controls.peek(dt, free)
	if peeking: # the view turns, the robot goes on as it was
		var about := controls.look(dt, false, 1.0)
		glance = Vector2(clampf(glance.x + about.x, -2.9, 2.9), clampf(glance.y + about.y, -1.2 - pitch, 1.2 - pitch))
		bank = lerpf(bank, controls.steer(dt) if pawn.gliding else 0.0, 1 - exp(-dt * 6))
		yaw = wrapf(yaw - bank * 1.5 * dt, -PI, PI)
		return
	glance = glance.lerp(Vector2.ZERO, 1 - exp(-dt * (22.0 if aiming or controls.winding >= 0 else 11.0)))
	if glance.length() < 0.002: glance = Vector2.ZERO
	# gamepad only: the stick slows near an enemy, with a light pull while aiming
	var pad := controls.using_pad and pull != Vector2.ZERO
	var turn := controls.look(dt, aiming, (0.55 if pad else 1.0) * (3.0 / lens if scoped else 1.0))
	var tilt := controls.steer(dt) if pawn.gliding and own.get("alive", false) else 0.0
	bank = lerpf(bank, tilt, 1 - exp(-dt * 6))
	turn.x -= bank * 1.5 * dt
	still_for = 0.0 if turn.length() > 0.0006 else still_for + dt
	if pawn.car >= 0 and still_for > 0.9: # the view falls in behind the car again
		var pace := Vector2(pawn.velocity.x, pawn.velocity.z)
		var back: bool = pace.dot(Vector2(-sin(pawn.car_yaw), -cos(pawn.car_yaw))) < -2.0
		if pace.length() > 1.5 or still_for > 8.0:
			yaw = lerp_angle(yaw, pawn.car_yaw + (PI if back else 0.0), 1 - exp(-dt * 3.2))
			pitch = lerpf(pitch, -0.16, 1 - exp(-dt * 2.0))
	if pad and aiming: turn += pull * minf(1.0, dt * 2.2)
	yaw = wrapf(yaw + turn.x, -PI, PI)
	var rise := kick * minf(1, dt * 22)
	kick -= rise
	var sag := owed * (1 - exp(-dt * 6.0))
	owed -= sag
	pitch = clampf(pitch + turn.y + rise - sag, -1.4, 1.4)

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
	var turned := yaw + glance.x
	var tipped := pitch + glance.y
	if not alive and others.has(watch) and not others[watch].dead: at = others[watch].pos
	elif not alive:
		for k in others:
			if not others[k].dead and others[k].av.visible: watch = k
	if pawn.gliding and alive: back = 8.6
	eye_h = lerpf(eye_h, 1.15 if pawn.crouched and alive else 1.6, 1 - exp(-dt * 16)) # eased, never a snap
	dip = lerpf(dip, 0.0, 1 - exp(-dt * 5))
	tread = lerpf(tread, (av.gait.sink.x if av and alive and av.trudge > 0 else 0.0) * (0.05 if aiming else [0.16, 0.36, 0.0][av.heft]), 1 - exp(-dt * 30)) # each step comes through, less so when aiming
	var eye := at + Vector3(0, eye_h - dip * 0.6 + (0.0 if scoped else tread), 0)
	var piv := eye + Basis(Vector3.UP, turned) * Vector3(0.45, 0.05, 0)
	if pawn.car >= 0 and alive:
		var k: Dictionary = Cars.KINDS[arena.cars.list[pawn.car].kind]
		back = k.l * 1.5 + 2.6
		eye = at + Vector3(0, k.roof + 0.45, 0)
		piv = eye
		cam.fov = lerpf(72, 84, clampf(pawn.velocity.length() / 26.0, 0, 1))
	if not pawn.ray(eye, piv).is_empty(): piv = eye
	var f := Rules.forward(turned, tipped)
	if pawn.car >= 0 and alive: # something close behind: look down from higher up instead of from inside the car
		var lift := 0.0
		for q in [0.0, 0.3, 0.6, 0.95]:
			lift = q
			var f2 := Rules.forward(yaw, maxf(pitch - q, -1.4))
			if pawn.ray(piv, piv - f2 * back * 0.8).is_empty(): break
		over = lerpf(over, lift, 1 - exp(-dt * 5))
		f = Rules.forward(yaw, maxf(pitch - over, -1.4))
	for i in 2: # the shot shoves the view back and tips it, then a stiff spring brings it home
		jolt_back.y += (-jolt_back.x * 420.0 - jolt_back.y * 26.0) * dt * 0.5
		jolt_back.x += jolt_back.y * dt * 0.5
		jolt_roll.y += (-jolt_roll.x * 300.0 - jolt_roll.y * 15.0) * dt * 0.5
		jolt_roll.x += jolt_roll.y * dt * 0.5
	cam.fov *= 1.0 + clampf(jolt_back.x, -0.05, 0.14) * (0.30 if scoped else 0.65)
	if not scoped: back += clampf(jolt_back.x, 0.0, 0.16) * 1.6
	var goal := piv - f * back
	var hit := pawn.ray(piv, goal - f * 0.25)
	if not hit.is_empty(): goal = piv - f * maxf(0.15, piv.distance_to(hit.position) - 0.25)
	if not arena.dry(at): goal.y = maxf(goal.y, Rules.SEA + 0.35)
	if pawn.ride >= 0 and alive and at.y < Rail.level(pawn.ride) + 1.5: # the view stays in the carriage
		var in_ := goal - Vector3(Rail.mid(pawn.ride), Rail.level(pawn.ride), scenery.trains.cars[pawn.ride].position.z)
		var from := piv - goal
		for q in [[in_.x, from.x, 1.10], [in_.z, from.z, 12.6]]: # slide forward along the line of sight until inside
			if absf(q[0]) > q[2] and absf(q[1]) > 0.01: goal += (piv - goal) * clampf((absf(q[0]) - q[2]) / absf(q[1]), 0, 0.92)
		goal.y = clampf(goal.y, Rail.level(pawn.ride) + 0.25, Rail.level(pawn.ride) + 2.2)
	cam.look_at_from_position(goal, goal + f)
	shake = move_toward(shake, 0, dt * 2.2)
	if shake > 0: cam.rotate_object_local(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), shake * shake * 0.05)
	if pawn.gliding and alive: cam.rotate_object_local(Vector3.BACK, -bank * 0.10)
	if alive: cam.rotate_object_local(Vector3.BACK, clampf(jolt_roll.x, -0.06, 0.06))
	if av and alive and av.trudge > 0 and not scoped: cam.rotate_object_local(Vector3.BACK, av.gait.side * -0.0045 * av.lean)
	reach = 0.0
	if scoped:
		var seen := pawn.ray(goal, goal + f * 400)
		if not seen.is_empty(): reach = goal.distance_to(seen.position)
