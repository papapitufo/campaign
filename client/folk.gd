class_name Folk
extends Node3D
# Townsfolk of Meridian: the same robots in fresh paint and everyday clothes, minding shops and chatting. Never armed. They duck when shooting starts.
const COATS := [Color(0.62, 0.66, 0.68), Color(0.24, 0.50, 0.52), Color(0.74, 0.56, 0.24), Color(0.66, 0.34, 0.28), Color(0.40, 0.52, 0.34), Color(0.70, 0.62, 0.52), Color(0.46, 0.42, 0.62), Color(0.78, 0.76, 0.70)]
const CLOTH := [Color(0.60, 0.07, 0.05), Color(0.05, 0.16, 0.42), Color(0.80, 0.50, 0.06), Color(0.05, 0.28, 0.18), Color(0.42, 0.10, 0.30), Color(0.80, 0.78, 0.72), Color(0.06, 0.06, 0.07)]
var av := Avatar.new()
var act := "Idle"
var afraid := 0.0
var lag := 0.0

var trade := ""

func setup(what: String, die: int) -> void:
	trade = what
	add_child(av)
	av.setup(die % 3, die % 90 + 10, 0, false)
	var r := RandomNumberGenerator.new()
	r.seed = die
	av.clock = r.randf() * 10.0
	dress(av, trade, r)
	if trade in ["shopper", "commuter"]: _carry(r)
	visible = false

var beat := 0.0 # metres strolled to and fro, 0 for standing still
var home := Transform3D.IDENTITY
var gone := 0.0
var pace := 0.0
var yaw := 0.0

func spot() -> Vector3: return av.global_position

func enter(at: Transform3D, doing: String, walk := 0.0) -> void:
	act = doing
	av.act = "Idle" if walk > 0 else doing
	beat = walk
	home = at
	yaw = 0.0
	pace = 0.0
	av.treadmill = false
	av.position = Vector3.ZERO
	transform = at
	if walk > 0: # out for a walk: the feet need to know where they are in the world
		transform = Transform3D.IDENTITY
		gone = fposmod(at.origin.x * 3.1 + at.origin.z, walk)
		yaw = at.basis.get_euler().y
		av.position = at * Vector3(0, 0, -gone)
	afraid = 0.0
	visible = true
	av.show_state(Vector3.ZERO, yaw, 0, true, false, false, -1, true, 0, 0.016)
	_hang()

# trade: clerk, cook, waiter, porter, office, shopper
static func dress(a: Avatar, trade: String, r: RandomNumberGenerator) -> void:
	a.repaint(COATS[r.randi() % COATS.size()], CLOTH[r.randi() % CLOTH.size()])
	var c := Kit.shell(CLOTH[r.randi() % CLOTH.size()], 0.92, 0.0)
	var pale := Kit.shell(Color(0.82, 0.80, 0.74), 0.92, 0.0)
	var dark := Kit.shell(Color(0.045, 0.045, 0.05), 0.85, 0.0)
	var brass := Kit.shell(Color(0.85, 0.60, 0.22), 0.3, 0.9)
	var wide: float = a.body.sh.x # shoulder, a measure of the build
	var deep: float = [0.185, 0.150, 0.240][a.kind] # chest front from the middle
	var worn := {"chest": Kit.new(), "head": Kit.new(), "pelvis": Kit.new()}
	var apron := func(m: Material) -> void:
		worn.chest.add(Kit.block(Vector3(wide * 1.05, 0.42, 0.025), 0.012), m, Vector3(0, 0.20, -deep - 0.045), Vector3(-3, 0, 0))
		worn.pelvis.add(Kit.block(Vector3(wide * 1.35, 0.46, 0.03), 0.014), m, Vector3(0, -0.10, -deep * 0.86 - 0.05), Vector3(5, 0, 0))
		for x in [-1, 1]: worn.chest.add(Kit.block(Vector3(0.03, 0.24, 0.02), 0.008), m, Vector3(x * wide * 0.42, 0.47, -deep + 0.03), Vector3(-32, 0, 0))
	var brim := func(m: Material, r0: float, r1: float, h: float, rim: float) -> void:
		worn.head.add(Kit.tube(r0, r1, h, 24), m, Vector3(0, 0.215 + h / 2, 0.0))
		if rim > 0: worn.head.add(Kit.tube(rim, rim, 0.018, 28), m, Vector3(0, 0.222, 0.0))
	var scarf := func(m: Material) -> void:
		worn.chest.add(Kit.hoop(0.085, 0.165), m, Vector3(0, 0.515, -0.005), Vector3(8, 0, 0))
		worn.chest.add(Kit.block(Vector3(0.09, 0.34, 0.03), 0.012), m, Vector3(0.07, 0.34, -deep - 0.02), Vector3(-6, 0, 4))
	var tie := func(m: Material) -> void:
		worn.chest.add(Kit.block(Vector3(0.05, 0.05, 0.03), 0.012), m, Vector3(0, 0.44, -deep - 0.01)).add(Kit.block(Vector3(0.075, 0.30, 0.02), 0.008), m, Vector3(0, 0.26, -deep - 0.018), Vector3(-3, 0, 0))
		worn.chest.add(Kit.block(Vector3(0.20, 0.06, 0.05), 0.012), pale, Vector3(0, 0.475, -deep + 0.025))
	match trade:
		"cook":
			apron.call(pale)
			brim.call(pale, 0.155, 0.115, 0.20, 0.0)
			worn.head.add(Kit.block(Vector3(0.36, 0.13, 0.36), 0.06), pale, Vector3(0, 0.46, 0))
		"waiter":
			apron.call(c)
			brim.call(c, 0.10, 0.135, 0.075, 0.0)
			worn.head.add(Kit.block(Vector3(0.20, 0.015, 0.12), 0.006), c, Vector3(0, 0.232, -0.165), Vector3(8, 0, 0))
		"clerk":
			if r.randf() < 0.5: apron.call(c)
			else: tie.call(c)
			if r.randf() < 0.5:
				brim.call(c, 0.115, 0.14, 0.09, 0.0)
				worn.head.add(Kit.block(Vector3(0.21, 0.016, 0.13), 0.006), c, Vector3(0, 0.232, -0.17), Vector3(8, 0, 0))
		"porter":
			tie.call(dark)
			brim.call(c, 0.125, 0.125, 0.09, 0.0)
			worn.head.add(Kit.tube(0.128, 0.128, 0.018, 24), brass, Vector3(0, 0.235, 0))
			for x in [-1, 1]: for y in 3: worn.chest.add(Kit.tube(0.013, 0.013, 0.012, 10), brass, Vector3(x * 0.09, 0.14 + y * 0.10, -deep - 0.012), Vector3(90, 0, 0))
		"office":
			tie.call(c)
			if r.randf() < 0.45: brim.call(dark, 0.115, 0.13, 0.11, 0.21)
		_: # out in town: every one its own mix of hat, neckwear and strap
			var c2 := Kit.shell(CLOTH[r.randi() % CLOTH.size()], 0.95, 0.0)
			var felt := Kit.shell([Color(0.16, 0.12, 0.09), Color(0.05, 0.05, 0.055), Color(0.30, 0.27, 0.22), Color(0.10, 0.14, 0.20)][r.randi() % 4], 0.95, 0.0)
			match r.randi() % (5 if trade == "commuter" else 8):
				0: brim.call(felt, 0.105, 0.128, 0.12, 0.205) # trilby
				1: # bowler
					worn.head.add(_dot(), felt, Vector3(0, 0.245, 0), Vector3.ZERO, Vector3(2.75, 2.5, 2.9))
					worn.head.add(Kit.tube(0.175, 0.170, 0.016, 28), felt, Vector3(0, 0.232, 0))
				2: # headphones
					worn.head.add(Kit.hoop(0.158, 0.180), dark, Vector3(0, 0.14, 0), Vector3(90, 0, 0))
					for x in [-1, 1]: worn.head.add(Kit.tube(0.058, 0.058, 0.045, 18), c, Vector3(x * 0.168, 0.11, 0), Vector3(0, 0, 90))
				3: # flat cap
					worn.head.add(_dot(), felt, Vector3(0, 0.225, 0.0), Vector3(-6, 0, 0), Vector3(3.1, 1.3, 3.4))
					worn.head.add(Kit.block(Vector3(0.20, 0.014, 0.10), 0.006), felt, Vector3(0, 0.215, -0.17), Vector3(10, 0, 0))
				4, 5: # woolly hat
					brim.call(c2, 0.06, 0.142, 0.13, 0.0)
					worn.head.add(Kit.tube(0.146, 0.146, 0.045, 24), c, Vector3(0, 0.232, 0))
					worn.head.add(_dot(), pale, Vector3(0, 0.39, 0))
				6: # straw hat with a ribbon
					brim.call(Kit.shell(Color(0.55, 0.42, 0.22), 0.95, 0.0), 0.11, 0.13, 0.10, 0.24)
					worn.head.add(Kit.tube(0.128, 0.132, 0.028, 24), c, Vector3(0, 0.240, 0))
				7: for x in [-1, 1]: worn.head.add(Kit.block(Vector3(0.11, 0.09, 0.04), 0.018), c, Vector3(x * 0.066, 0.29, 0), Vector3(0, 0, x * -25)) # bow
			match r.randi() % 5:
				0, 1: scarf.call(c)
				2: tie.call(c2)
				3: # bow tie
					for x in [-1, 1]: worn.chest.add(Kit.block(Vector3(0.085, 0.06, 0.03), 0.012), c2, Vector3(x * 0.045, 0.452, -deep - 0.012), Vector3(0, 0, x * 14))
				4: # a bag across the body
					var band := Kit.shell(Color(0.20, 0.11, 0.06), 0.7, 0.0)
					worn.chest.add(Kit.block(Vector3(0.045, 0.66, 0.012), 0.005), band, Vector3(0, 0.24, -deep - 0.030), Vector3(-3, 0, 38))
					worn.pelvis.add(Kit.block(Vector3(0.09, 0.22, 0.28), 0.03), band, Vector3(wide * 1.12, -0.02, 0.0)).add(Kit.block(Vector3(0.02, 0.10, 0.26), 0.01), c, Vector3(wide * 1.12 + 0.045, 0.03, 0.0))
	for k in worn:
		if worn[k].tools.is_empty(): continue
		var mi := Kit.node(a.part[k], worn[k].build())
		mi.visibility_range_end = 60

# Something in the hand, hanging straight down however the arm moves
var held: Node3D
func _carry(r: RandomNumberGenerator) -> void:
	var c := Kit.shell(CLOTH[r.randi() % CLOTH.size()], 0.75, 0.0)
	var pale := Kit.shell(Color(0.66, 0.64, 0.58), 0.85, 0.0)
	var dark := Kit.shell(Color(0.05, 0.045, 0.04), 0.6, 0.1)
	var brass := Kit.shell(Color(0.85, 0.60, 0.22), 0.3, 0.9)
	var k := Kit.new()
	match r.randi() % (3 if trade == "commuter" else 5) + (0 if trade == "commuter" else 2):
		0, 1: # briefcase
			k.add(Kit.block(Vector3(0.10, 0.29, 0.42), 0.02), Kit.shell(Color(0.24, 0.12, 0.06), 0.45, 0.0) if r.randf() < 0.5 else dark, Vector3(0, -0.22, 0)).add(Kit.hoop(0.045, 0.062), dark, Vector3(0, -0.06, 0), Vector3(0, 0, 90))
			for z in [-0.12, 0.12]: k.add(Kit.block(Vector3(0.108, 0.035, 0.03), 0.006), brass, Vector3(0, -0.12, z))
		2: # a paper cup
			k.add(Kit.tube(0.042, 0.032, 0.12, 16), pale, Vector3(0, 0.02, -0.03)).add(Kit.tube(0.043, 0.045, 0.014, 16), dark, Vector3(0, 0.085, -0.03)).add(Kit.tube(0.0405, 0.037, 0.05, 16), c, Vector3(0, 0.02, -0.03))
		3, 4: # shopping, sometimes two bags of it
			for n in 1 + r.randi() % 2:
				k.add(Kit.block(Vector3(0.14, 0.36, 0.30), 0.008), [c, pale][n], Vector3(n * 0.10 - 0.03, -0.32 + n * 0.03, n * 0.04)).add(Kit.block(Vector3(0.146, 0.07, 0.304), 0.004), [pale, c][n], Vector3(n * 0.10 - 0.03, -0.27 + n * 0.03, n * 0.04))
				for x in [-0.05, 0.05]: k.add(Kit.hoop(0.055, 0.063), dark, Vector3(n * 0.10 - 0.03 + x, -0.12 + n * 0.03, n * 0.04), Vector3(0, 0, 90), Vector3(1.5, 1, 1))
		_: # flowers for somebody
			k.add(Kit.tube(0.075, 0.018, 0.24, 14), pale, Vector3(0, 0.06, -0.04), Vector3(-24, 0, 0))
			for n in 11: k.add(_dot(), Kit.shell([Color(0.75, 0.10, 0.14), Color(0.85, 0.62, 0.10), Color(0.70, 0.30, 0.50)][n % 3], 0.8, 0.0), Vector3(0.055 * sin(n * 2.4) * sqrt(n / 11.0) * 1.3, 0.19 + 0.02 * cos(n), -0.10 + 0.055 * cos(n * 2.4) * sqrt(n / 11.0) * 1.3), Vector3.ZERO, Vector3.ONE * 0.62)
	held = Node3D.new()
	add_child(held)
	held.top_level = true
	Kit.node(held, k.build()).visibility_range_end = 50

func _hang() -> void:
	if held == null: return
	held.visible = visible and not act.begins_with("Sit")
	var h: Node3D = av.part["hand_l"]
	held.global_transform = Transform3D(Basis(Vector3.UP, av.global_transform.basis.get_euler().y), h.global_position + Vector3(0, -0.05, 0))

static func _dot() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	s.radial_segments = 12
	s.rings = 6
	return s

func show_state(dt: float, eye: Vector3) -> void:
	var far := eye.distance_to(spot())
	afraid = maxf(0, afraid - dt)
	lag += dt
	if lag < clampf((far - 12.0) * 0.0022, 0.0, 0.10): return # further off, fewer frames
	var vel := Vector3.ZERO
	if beat > 0:
		var back := fposmod(gone, beat * 2) > beat
		var want := home.basis.get_euler().y + (PI if back else 0.0)
		var off := absf(angle_difference(yaw, want))
		yaw = rotate_toward(yaw, want, lag * 2.0)
		pace = move_toward(pace, 1.45 if afraid <= 0 and off < 0.9 else 0.0, lag * 2.2)
		gone += pace * lag
		var leg := fposmod(gone, beat * 2)
		av.position = home * Vector3(0, 0, -(beat * 2 - leg if leg > beat else leg))
		vel = Basis(Vector3.UP, yaw) * Vector3(0, 0, -pace)
	av.show_state(vel, yaw, 0, true, false, afraid > 0 and not act.begins_with("Sit"), -1, true, 0, lag)
	_hang()
	lag = 0.0

func hear(at: Vector3, reach: float) -> void:
	if spot().distance_to(at) < reach: afraid = maxf(afraid, randf_range(5.0, 8.0))
