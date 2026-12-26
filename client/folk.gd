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
	visible = false

func enter(at: Transform3D, doing: String) -> void:
	act = doing
	av.act = doing
	transform = at
	afraid = 0.0
	visible = true
	av.show_state(Vector3.ZERO, 0, 0, true, false, false, -1, true, 0, 0.016)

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
	var skirt := func(m: Material, long: float) -> void: worn.pelvis.add(Kit.tube(wide * 0.72, wide * 1.12, long, 28), m, Vector3(0, 0.03 - long / 2, 0.0))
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
		_:
			var look := r.randi() % 4
			if look == 0:
				scarf.call(c)
				brim.call(Kit.shell(CLOTH[r.randi() % CLOTH.size()], 0.95, 0.0), 0.06, 0.142, 0.13, 0.0) # woolly hat
				worn.head.add(_dot(), pale, Vector3(0, 0.39, 0))
			elif look == 1:
				skirt.call(c, 0.46)
				worn.head.add(Kit.block(Vector3(0.10, 0.09, 0.04), 0.018), c, Vector3(-0.065, 0.29, 0), Vector3(0, 0, 25)).add(Kit.block(Vector3(0.10, 0.09, 0.04), 0.018), c, Vector3(0.065, 0.29, 0), Vector3(0, 0, -25)) # bow
			elif look == 2:
				brim.call(Kit.shell(Color(0.62, 0.48, 0.26), 0.95, 0.0), 0.11, 0.13, 0.10, 0.24) # straw hat
				scarf.call(c)
			else:
				skirt.call(dark, 0.62) # long coat
				tie.call(c)
				brim.call(dark, 0.105, 0.125, 0.12, 0.20)
	for k in worn:
		if worn[k].tools.is_empty(): continue
		var mi := Kit.node(a.part[k], worn[k].build())
		mi.visibility_range_end = 60

static func _dot() -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = 0.045
	s.height = 0.09
	s.radial_segments = 12
	s.rings = 6
	return s

func show_state(dt: float, eye: Vector3) -> void:
	var far := eye.distance_to(global_position)
	afraid = maxf(0, afraid - dt)
	lag += dt
	if lag < clampf((far - 12.0) * 0.0022, 0.0, 0.10): return # further off, fewer frames
	av.show_state(Vector3.ZERO, 0, 0, true, false, afraid > 0 and not act.begins_with("Sit"), -1, true, 0, lag)
	lag = 0.0

func hear(at: Vector3, reach: float) -> void:
	if global_position.distance_to(at) < reach: afraid = maxf(afraid, randf_range(5.0, 8.0))
