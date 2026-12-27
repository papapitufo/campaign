class_name RailLook
extends Node3D
# How the railways of shared/rail.gd look: tiled stations and dark tunnels, green iron over the avenue, and the trains themselves.
const LINE_COLOUR := [Color(0.05, 0.40, 0.44), Color(0.62, 0.13, 0.09)]
const BULLET := ["F", "2"]
var arena: Arena
var cars: Array[Node3D] = [] # the four trains
var leaves: Array = [] # [train, node, which way it slides, side, gate z]
var boards: Array = [] # [train, Label3D] next stop
var hums: Array = []
var heard: Array = [-1, -1, -1, -1]
var steps: Array[Vector3] = []
var s: Scenery
signal called(n: int, what: String)

static func stuff(sc: Scenery, built: Dictionary) -> void: # the materials of the boxes made in shared/rail.gd
	var tile := ShaderMaterial.new()
	tile.shader = load("res://world/shaders/tiles.gdshader")
	tile.set_shader_parameter("noise_tex", Scenery.noise())
	tile.set_shader_parameter("floor_y", Rail.LINES[0].floor)
	built[Rail.TILE] = tile
	built[Rail.BEDDING] = sc.mat("concrete_layers_02", Color(0.11, 0.10, 0.095), 2.4)
	built[Rail.IRON] = sc.mat("metal_plate_02", Color(0.30, 0.56, 0.45), 2.0)
	built[Rail.PLATFORM] = sc.mat("granite_tile", Color(1.55, 1.52, 1.46), 2.4)
	built[Rail.CONCRETE] = sc.mat("concrete_layers_02", Color(0.34, 0.33, 0.31), 3.2)

func build(sc: Scenery, q: int) -> void:
	s = sc
	arena = sc.arena
	var steel := Color(0.66, 0.68, 0.70)
	var dark := Color(0.13, 0.14, 0.15)
	var green := Color(0.10, 0.27, 0.20)
	var iron := s.mat("metal_plate_02", Color(0.30, 0.56, 0.45), 2.0)
	var rust := Color(0.34, 0.22, 0.15)
	var tube_ := Kit.glow(Color(0.93, 0.97, 1.0), 2.6)
	var warm := Kit.glow(Color(1.0, 0.72, 0.38), 2.2)
	var yellow := Color(0.93, 0.72, 0.08)
	for i in 2: # rails and sleepers
		var l: Dictionary = Rail.LINES[i]
		var bed: float = l.floor - Rail.BED
		var z := Rail.STOPS[0] - 20.0
		while z < Rail.STOPS[3] + 18.0:
			for side in [-1, 1]:
				for x in [-0.72, 0.72]: s.dab(Color(0.55, 0.53, 0.50), Vector3(l.x + side * Rail.TRACK + x, bed + 0.13, z + 3.0), Vector3(0.07, 0.12, 6.0))
				s.dab(yellow.darkened(0.45), Vector3(l.x + side * 0.42, bed + 0.17, z + 3.0), Vector3(0.12, 0.10, 6.0)) # the third rail
				for k in 8: s.dab(rust.darkened(0.25), Vector3(l.x + side * Rail.TRACK, bed + 0.03, z + 0.375 + k * 0.75), Vector3(2.1, 0.07, 0.24))
			z += 6.0
	for k in 4: _station(0, k, q, steel, dark, tube_, yellow)
	for k in 4: _station(1, k, q, steel, dark, warm, yellow)
	for st in arena.stairs_rail: # treads, rails and what is at the top
		var lo: Vector3 = st[0]
		var hi: Vector3 = st[1]
		var way := Vector3(0, 0, signf(hi.z - lo.z))
		var run := absf(hi.z - lo.z)
		var rise := hi.y - lo.y
		var n := roundi(rise / 0.19)
		for k in n:
			var at := lo + way * ((k + 0.5) * run / n) + Vector3(0, (k + 0.55) * rise / n, 0)
			if st[2]: s.slab(iron, at, Vector3(2.16, 0.07, run / n + 0.04))
			else: s.dab(Color(0.52, 0.51, 0.49), at - Vector3(0, 0.05, 0), Vector3(2.2, 0.17, run / n + 0.02))
			s.dab(yellow if k in [0, n - 1] else Color(0.75, 0.74, 0.70), at + way * -(run / n / 2 - 0.03) + Vector3(0, 0.041, 0), Vector3(2.16, 0.012, 0.05))
		var tilt := Basis(Vector3.UP, 0.0 if way.z < 0 else PI) * Basis(Vector3.RIGHT, atan2(rise, run))
		var long := Vector2(run, rise).length()
		for x in [-1, 1]:
			if st[2]:
				s.slab(iron, (lo + hi) / 2 + Vector3(x * 1.12, -0.12, 0), Vector3(0.09, 0.36, long), tilt)
				s.dab(green, (lo + hi) / 2 + Vector3(x * 1.12, 1.0, 0), Vector3(0.08, 0.07, long), tilt)
				for k in int(run / 0.42): s.dab(green, lo + way * (k * 0.42 + 0.2) + Vector3(x * 1.12, (k * 0.42 + 0.2) * rise / run + 0.5, 0), Vector3(0.03, 1.0, 0.03))
			else: s.dab(steel, (lo + hi) / 2 + Vector3(x * 1.0, 0.95, 0), Vector3(0.05, 0.05, long), tilt)
		if st[2]: # a roof over the upper flight, and legs under the middle
			s.slab(iron, (lo + hi) / 2 + Vector3(0, 2.75, 0), Vector3(2.7, 0.10, long), tilt)
			for f in [0.36, 0.72, 0.98]: for x in [-1, 1]:
				var foot := lo.lerp(hi, f) + Vector3(x * 1.2, 0, 0)
				s.slab(iron, Vector3(foot.x, (Rail.Y + foot.y + 2.7) / 2, foot.z), Vector3(0.14, foot.y + 2.7 - Rail.Y, 0.14))
			var mouth := lo - way * 0.15
			s.slab(iron, mouth + Vector3(0, 2.75, 0), Vector3(2.7, 0.5, 0.12))
			for x in [-1, 1]: s.slab(iron, mouth + Vector3(x * 1.28, 1.4, 0), Vector3(0.14, 2.8, 0.14))
			_name(Transform3D(Basis(Vector3.UP, 0.0 if way.z < 0 else PI), mouth + Vector3(0, 2.75, -way.z * 0.07)), "2 AV  EL", 0.0042)
			steps.append(lo)
	for p in arena.patches: # the pavement around a stair
		var g := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(p[1] - p[0], p[3] - p[2])
		g.mesh = pm
		g.material_override = _ground()
		g.position = Vector3((p[0] + p[1]) / 2, Rail.Y, (p[2] + p[3]) / 2)
		add_child(g)
	for e in arena.rail.exits:
		if e.line == 0: _entrance(e, green, tube_)
	_tunnels(q, dark)
	for t in arena.things: if t[0] in ["platbench", "vending", "bin", "newsstand", "tickets"]: _stand(t[0], t[1], t[2])
	_legs(iron)
	for n in 4: _train(n, q)
	_riders()

var ground_mat: ShaderMaterial
func _ground() -> ShaderMaterial:
	if ground_mat == null: ground_mat = CityLook.ground()
	return ground_mat

func _name(at: Transform3D, words: String, size: float, c := Color(0.92, 0.91, 0.86)) -> void: s._sign(at, words, c * 0.5, size, false, 60.0)

# Green railings, globes and a board over the way down
func _entrance(e: Dictionary, green: Color, _glow: Material) -> void:
	var top: Vector3 = e.top
	var sz: float = e.end
	var lip: float = Rail.STOPS[e.stop] + sz * (Rail.HALL + 4.0)
	var long := absf(top.z - lip)
	var mid := (top.z + lip) / 2
	var post := Kit.tube(1.0, 1.0, 1.0, 12)
	steps.append(top)
	for x in [-1, 1]:
		s.slab(s.mat("granite_tile", Color(1.2, 1.2, 1.15), 2.0), Vector3(top.x + x * 1.18, Rail.Y + 0.09, mid), Vector3(0.2, 0.22, long))
		for y in [0.32, 1.04]: s.dab(green, Vector3(top.x + x * 1.18, Rail.Y + y, mid), Vector3(0.06, 0.06, long))
		for k in int(long / 0.16): s.dab(green, Vector3(top.x + x * 1.18, Rail.Y + 0.62, minf(top.z, lip) + 0.08 + k * 0.16), Vector3(0.025, 0.86, 0.025))
		s.put(Kit.shell(green, 0.5, 0.4), Transform3D(Basis.from_scale(Vector3(0.07, 2.3, 0.07)), Vector3(top.x + x * 1.18, Rail.Y + 1.15, top.z)), post)
		s.put(Kit.glow(Color(0.40, 1.0, 0.50), 1.5), Transform3D(Basis.from_scale(Vector3.ONE * 0.36), Vector3(top.x + x * 1.18, Rail.Y + 2.45, top.z)), CityLook._ball())
		s.dab(yellow_(), Vector3(top.x + x * 0.62, Rail.Y + 0.48, top.z + sz * 0.15), Vector3(0.15, 0.94, 0.15))
	for y in [0.32, 1.04]: s.dab(green, Vector3(top.x, Rail.Y + y, lip), Vector3(2.4, 0.06, 0.06))
	for k in 15: s.dab(green, Vector3(top.x - 1.12 + k * 0.16, Rail.Y + 0.62, lip), Vector3(0.025, 0.86, 0.025))
	s.dab(Color(0.03, 0.03, 0.035), Vector3(top.x, Rail.Y + 2.05, top.z), Vector3(2.3, 0.50, 0.08))
	for f in [0.0, PI]:
		var t := Transform3D(Basis(Vector3.UP, f), Vector3(top.x, Rail.Y + 2.05, top.z + cos(f) * 0.045))
		_name(t.translated_local(Vector3(-0.15, 0.08, 0)), Rail.STOP_NAMES[e.stop] + " STATION", 0.0030)
		_name(t.translated_local(Vector3(-0.15, -0.13, 0)), "5 AV LINE", 0.0019)
		_bullet(t.translated_local(Vector3(0.88, 0, 0.004)), 0, 0.17)

func yellow_() -> Color: return Color(0.93, 0.72, 0.08)

func _bullet(t: Transform3D, line: int, r: float) -> void:
	s.put(Kit.shell(LINE_COLOUR[line], 0.5, 0.0), t * Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(r, 0.012, r)), Vector3.ZERO), Kit.tube(1.0, 1.0, 1.0, 28))
	_name(t.translated_local(Vector3(0, 0, 0.012)), BULLET[line], r * 0.0245)

func _station(i: int, k: int, q: int, steel: Color, dark: Color, glow: Material, yellow: Color) -> void:
	var l: Dictionary = Rail.LINES[i]
	var x: float = l.x
	var p: float = l.floor
	var c: float = Rail.STOPS[k]
	var up: bool = l.up
	var iron := s.mat("metal_plate_02", Color(0.30, 0.56, 0.45), 2.0)
	var wood := Homes.ground(0, Color(0.42, 0.30, 0.20))
	for side in [-1, 1]:
		var face := Basis(Vector3.UP, -PI / 2 * side) # +Z towards the tracks
		s.dab(yellow, Vector3(x + side * (Rail.EDGE + 0.22), p + 0.008, c), Vector3(0.44, 0.016, Rail.HALL * 2))
		for n in 56: s.dab(yellow.darkened(0.25), Vector3(x + side * (Rail.EDGE + 0.22), p + 0.02, c - Rail.HALL + 0.25 + n * 0.5), Vector3(0.34, 0.014, 0.10))
		s.dab(Color(0.80, 0.80, 0.76), Vector3(x + side * (Rail.EDGE - 0.01), p - 0.08, c), Vector3(0.03, 0.16, Rail.HALL * 2))
		if up:
			s.slab(wood, Vector3(x + side * 5.0, p + 0.005, c), Vector3(2.9, 0.02, Rail.HALL * 2))
			s.slab(iron, Vector3(x + side * 5.1, p + 3.07, c), Vector3(3.5, 0.10, Rail.HALL * 2 - 4.0)) # canopy
			s.dab(Color(0.86, 0.83, 0.72), Vector3(x + side * 5.1, p + 3.01, c), Vector3(3.3, 0.02, Rail.HALL * 2 - 4.2))
			for n in 25: s.dab(Color(0.86, 0.83, 0.72), Vector3(x + side * 3.36, p + 2.92 - 0.05 * (n % 2), c - 11.76 + n * 0.98), Vector3(0.03, 0.24, 0.9))
			for n in 6:
				var z := c - 10.5 + n * 4.2
				s.slab(iron, Vector3(x + side * 6.1, p + 1.5, z), Vector3(0.14, 3.0, 0.14))
				s.slab(iron, Vector3(x + side * 5.5, p + 2.72, z), Vector3(1.5, 0.09, 0.09), Basis(Vector3.BACK, side * -0.42))
				s.slab(glow, Vector3(x + side * 4.7, p + 2.95, z + 2.1), Vector3(0.22, 0.10, 0.22))
			for n in 14: s.dab(Color(0.10, 0.27, 0.20), Vector3(x + side * 6.38, p + 0.55, c - 13.0 + n * 2.0), Vector3(0.05, 0.9, 1.7))
			for z in [-7.0, 0.0, 7.0]:
				var t := Transform3D(face, Vector3(x + side * 6.02, p + 2.25, c + z))
				s.dab(Color(0.03, 0.03, 0.035), t.origin, Vector3(1.9, 0.42, 0.05), face)
				_name(t.translated_local(Vector3(0.12, 0, 0.03)), Rail.STOP_NAMES[k], 0.0046)
				_bullet(t.translated_local(Vector3(-0.70, 0, 0.03)), 1, 0.14)
		else:
			for z in [-9.0, 0.0, 9.0]: # the name in mosaic
				var t := Transform3D(face, Vector3(x + side * 6.88, p + 2.8, c + z))
				s.dab(Color(0.80, 0.66, 0.34), t.origin, Vector3(2.5, 0.72, 0.03), face)
				s.dab(Color(0.04, 0.16, 0.20), t * Vector3(0, 0, 0.012), Vector3(2.34, 0.58, 0.03), face)
				_name(t.translated_local(Vector3(0, 0, 0.032)), Rail.STOP_NAMES[k].replace("ST", "STREET"), 0.0056)
			var r := RandomNumberGenerator.new()
			r.seed = k * 5 + side + 9
			var ads := ["100% HAND-MADE\nBY HUMANS", "HUMAN TOO SLOW?\nTRY SNACKS", "UPGRADE TODAY\nREGRET NEVER", "NOW HIRING\nHUMANS\nno batteries needed", "MIND THE GAP\nIT MINDS YOU", "GOT RUST?", "SLEEP: WHY DO\nHUMANS DO IT?", "PLEASE DO NOT\nFEED THE STAFF"]
			for z in [-11.6, -5.4, 4.0, 12.2]: # posters
				var t := Transform3D(face, Vector3(x + side * 6.88, p + 1.55, c + z))
				var hue := Color.from_hsv(r.randf(), 0.55, 0.62)
				s.dab(dark, t.origin, Vector3(1.55, 1.25, 0.04), face)
				s.dab(hue, t * Vector3(0, 0, 0.012), Vector3(1.43, 1.13, 0.04), face)
				_name(t.translated_local(Vector3(0, 0.12, 0.036)), ads[(k * 4 + r.randi()) % ads.size()], 0.0021)
				s.dab(hue.lightened(0.45), t * Vector3(0, -0.42, 0.016), Vector3(1.43, 0.14, 0.04), face)
			for n in 6: # lamps, hung lengthwise
				var z := c - 11.5 + n * 4.6
				s.dab(steel, Vector3(x + side * 4.7, 2.05, z), Vector3(0.24, 0.10, 2.6))
				s.slab(glow, Vector3(x + side * 4.7, 1.985, z), Vector3(0.15, 0.04, 2.5))
			for n in 7: s.slab(iron, Vector3(x + side * 5.05, 2.06, c - 13.2 + n * 4.4), Vector3(3.9, 0.28, 0.16)) # beams
			var pipe := Kit.tube(1.0, 1.0, 1.0, 10)
			for y in [1.72, 1.90]: s.put(Kit.shell(Color(0.35, 0.36, 0.36), 0.5, 0.5), Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.05 + (y - 1.72) * 0.2, 27.6, 0.05 + (y - 1.72) * 0.2)), Vector3(x + side * 6.75, y, c)), pipe)
	if not up:
		for n in 5: # names on the columns, both ways
			var z := c - 11.2 + n * 5.6
			for side in [-1, 1]:
				var t := Transform3D(Basis(Vector3.UP, PI / 2 * side), Vector3(x + side * 0.155, p + 1.7, z))
				s.dab(Color(0.03, 0.03, 0.035), t.origin, Vector3(0.28, 0.75, 0.012), t.basis)
				_name(t.translated_local(Vector3(0, 0, 0.012)), Rail.STOP_NAMES[k].get_slice(" ", 0), 0.0032)
		for n in 2 if q > 0 else 1: for side in [-1, 1]: s._lamp(Vector3(x + side * 3.6, 1.2, c + (n * 13.0 - 6.5 if q > 0 else 0.0)), Color(0.92, 0.96, 1.0), 2.3, 13.0)
		_probe(Vector3(x, (p - 1.1 + 2.2) / 2, c), Vector3(14.2, 7.0, Rail.HALL * 2 + 0.2), Color(0.55, 0.58, 0.60), 0.62)

func _probe(at: Vector3, size: Vector3, c: Color, e: float) -> void: # daylight stays out; everything inside has this much light from all round
	var r := ReflectionProbe.new()
	r.interior = true
	r.box_projection = true
	r.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	r.ambient_color = c
	r.ambient_color_energy = e
	r.size = size
	r.blend_distance = 0.4
	r.cull_mask = 2
	r.max_distance = 40.0
	r.position = at
	add_child(r)

func _stand(kind: String, t: Transform3D, z: Vector3) -> void: # what stands on a platform, +Z towards the tracks
	var b := t.basis
	var r := RandomNumberGenerator.new()
	r.seed = int(t.origin.z * 7.0 + t.origin.x)
	var oak := Color(0.50, 0.33, 0.19)
	var dark := Color(0.10, 0.11, 0.12)
	var steel := Color(0.70, 0.72, 0.74)
	match kind:
		"platbench":
			for k in 4: s.dab(oak, t * Vector3(0, 0.45, -0.18 + k * 0.13), Vector3(z.x, 0.04, 0.11), b)
			for k in 3: s.dab(oak, t * Vector3(0, 0.62 + k * 0.14, -0.27), Vector3(z.x, 0.11, 0.035), b)
			for x in [-1.0, -0.33, 0.33, 1.0]:
				s.dab(dark, t * Vector3(x, 0.22, 0), Vector3(0.05, 0.44, 0.46), b)
				s.dab(dark, t * Vector3(x, 0.60, 0.02), Vector3(0.05, 0.05, 0.46), b)
				s.dab(dark, t * Vector3(x, 0.70, -0.25), Vector3(0.05, 0.50, 0.04), b)
		"bin":
			s.dab(Color(0.10, 0.27, 0.20), t * Vector3(0, 0.42, 0), Vector3(0.46, 0.84, 0.46), b)
			s.dab(dark, t * Vector3(0, 0.86, 0), Vector3(0.40, 0.05, 0.40), b)
			for k in 3: s.dab([Color(0.88, 0.86, 0.80), Color(0.75, 0.20, 0.12), Color(0.80, 0.62, 0.30)][k], t * Vector3(-0.1 + k * 0.1, 0.92, 0.04 * k), Vector3(0.16, 0.10, 0.12), b * Basis(Vector3(1, 1, 0).normalized(), k + 0.4))
		"vending":
			var hue := [Color(0.72, 0.08, 0.06), Color(0.06, 0.30, 0.62), Color(0.85, 0.52, 0.05)][r.randi() % 3] as Color
			s.dab(hue, t * Vector3(0, z.y / 2, 0), z, b)
			s.dab(dark, t * Vector3(-0.12, 1.08, z.z / 2), Vector3(0.66, 1.22, 0.03), b)
			s.slab(Kit.glow(Color(0.95, 0.97, 1.0), 1.4), t * Vector3(-0.12, 1.66, z.z / 2 + 0.012), Vector3(0.62, 0.05, 0.02), b)
			for y in 5: for x in 5: s.dab(Color.from_hsv(fmod((y * 3 + x) * 0.17, 1.0), 0.75, 0.85), t * Vector3(-0.37 + x * 0.125, 0.56 + y * 0.225, z.z / 2 + 0.02), Vector3(0.08, 0.15, 0.03), b)
			s.dab(steel, t * Vector3(0.36, 1.12, z.z / 2 + 0.01), Vector3(0.16, 0.36, 0.03), b)
			s.dab(dark, t * Vector3(-0.12, 0.26, z.z / 2 + 0.01), Vector3(0.6, 0.18, 0.03), b)
			_name(t * Transform3D(Basis.IDENTITY, Vector3(0, 1.77, z.z / 2 + 0.015)), ["COLD OIL", "BOLTS & NUTS", "HUMAN SNACKS"][r.randi() % 3], 0.0022)
		"tickets":
			for x in [-0.38, 0.38]:
				s.dab(steel, t * Vector3(x, z.y / 2, 0), Vector3(0.70, z.y, z.z), b)
				s.dab(LINE_COLOUR[0 if t.origin.x < 100 else 1], t * Vector3(x, z.y - 0.12, z.z / 2), Vector3(0.70, 0.24, 0.03), b)
				s.slab(Kit.glow(Color(0.30, 0.62, 0.95), 1.1), t * Vector3(x, 1.22, z.z / 2 + 0.01), Vector3(0.42, 0.32, 0.02), b)
				s.dab(dark, t * Vector3(x, 0.86, z.z / 2 + 0.01), Vector3(0.42, 0.14, 0.03), b)
				s.dab(Color(0.90, 0.72, 0.15), t * Vector3(x + 0.12, 0.62, z.z / 2 + 0.01), Vector3(0.12, 0.05, 0.03), b)
				_name(t * Transform3D(Basis.IDENTITY, Vector3(x, z.y - 0.12, z.z / 2 + 0.02)), "TICKETS", 0.0018)
		"newsstand":
			var green := Color(0.12, 0.30, 0.24)
			s.dab(green, t * Vector3(0, 0.45, 0), Vector3(z.x, 0.90, z.z), b)
			s.dab(green, t * Vector3(0, 1.6, -z.z / 2 + 0.04), Vector3(z.x, 1.4, 0.08), b)
			s.dab(green, t * Vector3(0, z.y, 0.05), Vector3(z.x + 0.1, 0.16, z.z + 0.2), b)
			for x in [-1, 1]: s.dab(green, t * Vector3(x * (z.x / 2 - 0.04), 1.6, 0), Vector3(0.08, 1.4, z.z), b)
			s.slab(Kit.glow(Color(1.0, 0.92, 0.74), 1.8), t * Vector3(0, z.y - 0.11, 0.1), Vector3(z.x - 0.4, 0.03, 0.12), b)
			_name(t * Transform3D(Basis.IDENTITY, Vector3(0, z.y, z.z / 2 + 0.16)), "THE DAILY RIVET", 0.0024)
			for y in 3: for x in 8: s.dab(Color.from_hsv(r.randf(), r.randf_range(0.2, 0.8), 0.85), t * Vector3(-1.0 + x * 0.285, 1.10 + y * 0.38, -z.z / 2 + 0.11 + 0.02 * y), Vector3(0.22, 0.30, 0.02), b)
			for x in 6: s.dab(Color(0.88, 0.86, 0.80), t * Vector3(-0.92 + x * 0.37, 0.94 + 0.03 * (x % 3), 0.2), Vector3(0.28, 0.08 + 0.06 * (x % 3), 0.36), b)

func _tunnels(q: int, dark: Color) -> void:
	var x: float = Rail.LINES[0].x
	var from := Rail.STOPS[0] - Rail.HALL - 7.0
	var lamp := Kit.glow(Color(1.0, 0.70, 0.36), 2.8)
	var blue := Kit.glow(Color(0.25, 0.45, 1.0), 3.0)
	for k in 5:
		var to: float = Rail.STOPS[k] - Rail.HALL if k < 4 else Rail.STOPS[3] + Rail.HALL + 7.0
		_probe(Vector3(x, -1.75, (from + to) / 2), Vector3(7.2, 5.4, to - from), Color(0.30, 0.27, 0.24), 0.34)
		var z := from + 4.0
		var n := 0
		while z < to - 2.0:
			for side in [-1, 1]:
				s.dab(dark, Vector3(x + side * 3.36, -1.2, z), Vector3(0.10, 0.26, 0.34))
				s.slab(lamp if n % 3 else blue, Vector3(x + side * 3.30, -1.2, z), Vector3(0.05, 0.16, 0.24))
				for y in [-0.2, -0.05, 0.12]: s.dab(dark.lightened(0.08), Vector3(x + side * 3.35, y, z + 3.5), Vector3(0.06, 0.05, 7.0)) # cables
			if n % 2 == 0 and q > 0: s._lamp(Vector3(x + (2.4 if n % 4 == 0 else -2.4), -1.2, z), Color(1.0, 0.70, 0.40), 1.5, 9.0)
			n += 1
			z += 7.0
		if k < 4: from = Rail.STOPS[k] + Rail.HALL
	for e in arena.rail.exits: # light over the stairs down
		if e.line == 0: s.slab(Kit.glow(Color(0.93, 0.97, 1.0), 2.6), Vector3(e.top.x, 2.17, Rail.STOPS[e.stop] + e.end * (Rail.HALL + 2.0)), Vector3(1.4, 0.04, 0.16))

func _legs(iron: Material) -> void: # arches, lattice and rivets on the elevated line
	var x: float = Rail.LINES[1].x
	var bed: float = Rail.LINES[1].floor - Rail.BED
	for z: float in arena.legs:
		for side in [-1, 1]:
			var at := Vector3(x + side * 4.95, 0, z)
			s.slab(iron, at + Vector3(0, Rail.Y + 0.35, 0), Vector3(0.62, 0.72, 0.62))
			for f in [-1, 1]: s.slab(iron, at + Vector3(f * 0.19, (Rail.Y + bed) / 2, 0), Vector3(0.05, bed - Rail.Y - 0.8, 0.52))
			s.slab(iron, Vector3(x + side * 4.1, bed - 1.35, z), Vector3(0.14, 1.9, 0.14), Basis(Vector3.BACK, side * -0.95))
			s.slab(iron, at + Vector3(0, bed - 0.55, 0), Vector3(0.5, 0.42, 0.6))
	var z := Rail.STOPS[0] - Rail.HALL - 6.0
	while z < Rail.STOPS[3] + Rail.HALL + 3.0: # stringers and braces seen from the street
		for side in [-1, 1]:
			s.slab(iron, Vector3(x + side * 2.45, bed - 0.55, z + 2.0), Vector3(0.22, 0.42, 4.0))
			s.slab(iron, Vector3(x + side * 1.05, bed - 0.55, z + 2.0), Vector3(0.22, 0.42, 4.0))
			s.slab(iron, Vector3(x + side * 3.40, bed + 0.02, z + 0.1), Vector3(0.30, 1.42, 0.12))
		s.slab(iron, Vector3(x, bed - 0.50, z + 2.0), Vector3(5.6, 0.10, 0.12), Basis(Vector3.UP, 0.62 if int(z / 4.0) % 2 else -0.62))
		z += 4.0
	for k in 4: # brackets under the platforms
		for n in 8: for side in [-1, 1]:
			var at_z: float = Rail.STOPS[k] - 12.6 + n * 3.6
			s.slab(iron, Vector3(x + side * 4.9, bed + 0.66, at_z), Vector3(3.3, 0.26, 0.14))
			s.slab(iron, Vector3(x + side * 4.5, bed - 0.02, at_z), Vector3(2.6, 0.12, 0.12), Basis(Vector3.BACK, side * 0.50))

# ---------- trains ----------
func _train(n: int, q: int) -> void:
	var t := Node3D.new()
	add_child(t)
	cars.append(t)
	var line := n / 2
	var old := line == 1 # the elevated line runs painted cars, the subway steel ones
	var hue: Color = LINE_COLOUR[line]
	var skin := Kit.shell(Color(0.33, 0.055, 0.04) if old else Color(0.62, 0.64, 0.66), 0.42 if old else 0.30, 0.1 if old else 0.65)
	var trim := Kit.shell(Color(0.72, 0.60, 0.36) if old else hue.srgb_to_linear() * 1.6, 0.45, 0.1)
	var dark := Kit.shell(Color(0.022, 0.024, 0.027), 0.6, 0.3)
	var roof := Kit.shell(Color(0.07, 0.075, 0.08) if old else Color(0.30, 0.31, 0.32), 0.6, 0.3)
	var inner := Kit.shell(Color(0.62, 0.58, 0.46) if old else Color(0.60, 0.61, 0.60), 0.5, 0.0)
	var floor_ := Kit.shell(Color(0.10, 0.075, 0.05) if old else Color(0.075, 0.08, 0.085), 0.55, 0.0)
	var seat := Kit.shell(Color(0.20, 0.11, 0.045) if old else Color(0.62, 0.24, 0.03), 0.4, 0.0)
	var pole := Kit.shell(Color(0.70, 0.55, 0.26) if old else Color(0.72, 0.74, 0.76), 0.22, 0.9)
	var light := Kit.glow(Color(1.0, 0.80, 0.52) if old else Color(0.95, 0.98, 1.0), 2.2)
	var k := Kit.new()
	var box := func(m: Material, at: Vector3, size: Vector3, r := 0.02, turn := Vector3.ZERO) -> void: k.add(Kit.block(size, r), m, at, turn)
	for half in [-1, 1]: # two cars and a bellows between them
		box.call(floor_, Vector3(0, -0.03, half * 6.52), Vector3(2.56, 0.06, 12.9), 0.01)
		box.call(dark, Vector3(0, -0.14, half * 6.52), Vector3(2.5, 0.18, 12.9), 0.02)
		box.call(roof, Vector3(0, 2.44, half * 6.52), Vector3(2.56, 0.14, 12.92), 0.06)
		box.call(roof, Vector3(0, 2.50, half * 6.52), Vector3(1.9, 0.18, 12.7), 0.08)
		box.call(inner, Vector3(0, 2.345, half * 6.52), Vector3(2.36, 0.05, 12.8), 0.01)
		for x in [-0.62, 0.62]: box.call(light, Vector3(x, 2.31, half * 6.52), Vector3(0.16, 0.03, 11.6), 0.01)
		for z in [2.6, 10.4]: # bogies
			box.call(dark, Vector3(0, -0.52, half * z), Vector3(1.9, 0.30, 2.0), 0.05)
			for x in [-0.72, 0.72]: for w in [-0.62, 0.62]: k.add(Kit.tube(0.36, 0.36, 0.13, 22), roof, Vector3(x, -0.70, half * z + w), Vector3(0, 0, 90))
		for z in [5.2, 7.0]: box.call(dark, Vector3(0, -0.48, half * z), Vector3(1.7, 0.42, 1.3), 0.05)
		for z in [3.0, 6.5, 10.0]: box.call(roof, Vector3(0, 2.62, half * z), Vector3(1.2, 0.16, 1.5), 0.05) # ventilators
	box.call(dark, Vector3(0, 1.15, 0), Vector3(2.42, 2.4, 0.14), 0.02) if false else null
	for x in [-1.22, 1.22]: box.call(dark, Vector3(x, 1.2, 0), Vector3(0.12, 2.5, 0.40), 0.02)
	var from := -Rail.HALF_L
	for g in Rail.GATES + [Rail.HALF_L + Rail.GATE / 2]:
		var to: float = g - Rail.GATE / 2
		var long: float = to - from
		var mid := (from + to) / 2
		for x in [-1, 1]:
			box.call(skin, Vector3(x * 1.26, 0.38, mid), Vector3(0.09, 1.16, long), 0.015)
			box.call(trim, Vector3(x * 1.312, 0.74, mid), Vector3(0.012, 0.16, long - 0.02), 0.004)
			if not old: for y in 5: box.call(skin, Vector3(x * 1.312, 0.02 + y * 0.12, mid), Vector3(0.022, 0.035, long - 0.02), 0.008)
			box.call(skin, Vector3(x * 1.26, 2.18, mid), Vector3(0.09, 0.48, long), 0.015)
			var panes := maxi(1, roundi(long / 1.5))
			for w in panes + 1: box.call(skin if not old else trim, Vector3(x * 1.26, 1.45, clampf(from + w * long / panes, from + 0.05, to - 0.05)), Vector3(0.085, 1.02, 0.10), 0.012)
			box.call(inner, Vector3(x * 1.205, 2.12, mid), Vector3(0.02, 0.34, long - 0.1), 0.004)
			box.call(inner, Vector3(x * 1.205, 0.48, mid), Vector3(0.02, 0.92, long - 0.02), 0.004)
			if long > 2.0: # a long seat
				var sl := long - 0.5
				box.call(seat, Vector3(x * 0.99, 0.43, mid), Vector3(0.42, 0.09, sl), 0.03)
				box.call(seat, Vector3(x * 1.16, 0.74, mid), Vector3(0.07, 0.44, sl), 0.03)
				box.call(dark, Vector3(x * 1.05, 0.20, mid), Vector3(0.26, 0.38, sl - 0.2), 0.02)
				for e in [-1, 1]:
					k.add(Kit.tube(0.017, 0.017, 2.3, 10), pole, Vector3(x * 0.80, 1.16, mid + e * (sl / 2 + 0.04)))
					k.add(Kit.tube(0.014, 0.014, 0.38, 8), pole, Vector3(x * 0.99, 0.95, mid + e * (sl / 2 + 0.04)), Vector3(0, 0, 90))
				k.add(Kit.tube(0.015, 0.015, sl, 10), pole, Vector3(x * 0.70, 2.02, mid), Vector3(90, 0, 0))
				for w in int(sl / 0.62): box.call(dark, Vector3(x * 0.70, 1.90, mid - sl / 2 + 0.35 + w * 0.62), Vector3(0.02, 0.22, 0.05), 0.008) # straps
		from = g + Rail.GATE / 2
	for g in Rail.GATES:
		k.add(Kit.tube(0.02, 0.02, 2.33, 12), pole, Vector3(0, 1.16, g))
		for x in [-1, 1]: box.call(skin, Vector3(x * 1.26, 2.26, g), Vector3(0.09, 0.34, Rail.GATE), 0.015)
	for e in [-1, 1]: # both ends can lead
		var z: float = e * (Rail.HALF_L - 0.03)
		box.call(skin, Vector3(0, 0.36, z), Vector3(2.58, 1.24, 0.12), 0.05)
		box.call(skin, Vector3(0, 2.20, z), Vector3(2.58, 0.50, 0.12), 0.05)
		for x in [-1.18, -0.42, 0.42, 1.18]: box.call(skin, Vector3(x, 1.45, z), Vector3(0.20, 1.04, 0.12), 0.03)
		box.call(trim, Vector3(0, 0.74, z + e * 0.064), Vector3(2.5, 0.16, 0.012), 0.004)
		for x in [-0.86, 0.86]:
			k.add(Kit.tube(0.11, 0.11, 0.05, 18), Kit.glow(Color(1.0, 0.94, 0.80), 5.0), Vector3(x, 0.30, z + e * 0.075), Vector3(90, 0, 0))
			box.call(Kit.glow(Color(1.0, 0.06, 0.03), 3.0), Vector3(x, 2.32, z + e * 0.07), Vector3(0.14, 0.06, 0.03), 0.01)
		box.call(dark, Vector3(0, -0.36, z + e * 0.05), Vector3(1.5, 0.24, 0.3), 0.05)
		box.call(dark, Vector3(0, 2.18, z + e * 0.062), Vector3(1.3, 0.28, 0.02), 0.006)
		for q2 in [[Rail.LINES[line].name, Vector3(-0.22, 2.18, 0), 0.0030, Color(1.4, 0.75, 0.15)], [BULLET[line], Vector3(0.47, 2.18, 0), 0.0036, Color(1.5, 1.5, 1.4)]]:
			_label(t, q2[0], Transform3D(Basis(Vector3.UP, 0.0 if e > 0 else PI), Vector3(q2[1].x * e, q2[1].y, z + e * 0.075)), q2[2], q2[3])
	var mi := Kit.node(t, k.build())
	mi.visibility_range_end = 330
	var glass := Kit.new()
	for x in [-1.262, 1.262]:
		from = -Rail.HALF_L
		for g in Rail.GATES + [Rail.HALF_L + Rail.GATE / 2]:
			var to: float = g - Rail.GATE / 2
			glass.add(Kit.block(Vector3(0.012, 1.0, to - from), 0.002), PlacesLook._glass(), Vector3(x, 1.45, (from + to) / 2))
			from = g + Rail.GATE / 2
	for e in [-1, 1]: glass.add(Kit.block(Vector3(2.3, 1.0, 0.012), 0.002), PlacesLook._glass(), Vector3(0, 1.45, e * 12.97))
	var gi := Kit.node(t, glass.build())
	gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi.visibility_range_end = 90
	var leaf := Kit.new()
	leaf.add(Kit.block(Vector3(0.05, 0.92, 0.73), 0.012), skin, Vector3(0, 0.46, 0)).add(Kit.block(Vector3(0.05, 0.16, 0.73), 0.012), skin, Vector3(0, 2.02, 0)).add(Kit.block(Vector3(0.056, 0.16, 0.72), 0.004), trim, Vector3(0, 0.74, 0))
	for z in [-0.32, 0.32]: leaf.add(Kit.block(Vector3(0.05, 1.06, 0.09), 0.012), skin, Vector3(0, 1.44, z))
	leaf.add(Kit.block(Vector3(0.012, 1.02, 0.56), 0.002), PlacesLook._glass(), Vector3(0, 1.44, 0))
	var lm := leaf.build()
	for side in [-1.0, 1.0]: for g in Rail.GATES: for w in [-1.0, 1.0]:
		var d := Kit.node(t, lm, Vector3(side * 1.255, 0, g + w * 0.37))
		d.visibility_range_end = 120
		if side == Rail.side(n): leaves.append([n, d, w, g])
	for side in [-1, 1]: for z in [-6.5, 6.5]: # what comes next, over the seats
		boards.append([n, _label(t, "", Transform3D(Basis(Vector3.UP, -PI / 2 * side), Vector3(side * 1.185, 2.12, z)), 0.0026, Color(1.5, 0.8, 0.15))])
	for z in [-6.5, 6.5] if q > 0 else [0.0]:
		var o := OmniLight3D.new()
		o.position = Vector3(0, 1.9, z)
		o.light_color = Color(1.0, 0.82, 0.58) if old else Color(0.94, 0.97, 1.0)
		o.light_energy = 1.1
		o.omni_range = 7.0
		o.distance_fade_enabled = true
		o.distance_fade_begin = 40
		o.distance_fade_length = 10
		t.add_child(o)
	var a := AudioStreamPlayer3D.new()
	a.stream = Sounds.bank.get("train")
	a.unit_size = 9.0
	a.max_distance = 120.0
	a.volume_db = -60
	t.add_child(a)
	hums.append(a)
	if line == 0: for m in t.find_children("*", "GeometryInstance3D", true, false): m.layers = 2

func _label(to: Node3D, words: String, at: Transform3D, size: float, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font_size = 64
	l.pixel_size = size
	l.outline_size = 0
	l.modulate = c
	l.double_sided = false
	l.transform = at
	l.visibility_range_end = 40
	to.add_child(l)
	return l

func _riders() -> void: # commuters sit, somebody polishes the poles
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for n in 4:
		for k in 3:
			var side := -1.0 if r.randf() < 0.5 else 1.0
			arena.folk.append([Transform3D(Basis(Vector3.UP, PI / 2 * side), Vector3(side * 0.86, 0.0, [-6.6, 0.8, 6.2][k] + r.randf_range(-0.8, 0.8))), "Sitting_Idle", "commuter", r.randi(), n])
		arena.folk.append([Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(0.0, 0.0, [-1.4, 1.6][n % 2])), "Sweep", "cleaner", r.randi(), n])

func show_state(t: float, eye: Vector3, dt: float) -> void:
	for n in 4:
		var q := Rail.at(n, t)
		cars[n].position = Rail.where(n, t)
		var near: float = eye.distance_to(cars[n].position)
		cars[n].visible = n > 1 or near < 60.0 or eye.y < 3.2
		var fast := absf(q[1]) / 10.9
		var a: AudioStreamPlayer3D = hums[n]
		if a.stream:
			if near < 120 and not a.playing: a.play()
			elif near > 130 and a.playing: a.stop()
			var thick := -14.0 if (n < 2) != Rail.dug(eye) else 0.0 # the street lies between
			a.volume_db = lerpf(a.volume_db, (-34.0 if fast < 0.02 else lerpf(-16.0, 1.0, sqrt(fast))) + thick, 1 - exp(-dt * 5))
			a.pitch_scale = 0.72 + 0.45 * fast
		var word := "at"
		if q[1] == 0.0: word = "open" if q[2] > 0.0 else "shut"
		else: word = "brake" if signf(q[1]) != 0 and _ends(n, t) else "go"
		if str(heard[n]) != word:
			if str(heard[n]) != "-1" and near < 70: called.emit(n, word)
			heard[n] = word
	for l in leaves: (l[1] as Node3D).position.z = l[3] + l[2] * (0.37 + 0.70 * smoothstep(0.0, 1.0, Rail.at(l[0], t)[2]))
	for b in boards:
		var q := Rail.at(b[0], t)
		b[1].text = ("THIS IS  " if q[1] == 0.0 else "NEXT STOP  ") + Rail.STOP_NAMES[q[3]]
	var open := eye.y < 3.2
	for p in steps: if p.distance_to(eye) < 42.0: open = true
	for m in s.deep: m.visible = open

func _ends(n: int, t: float) -> bool: return Rail.at(n, t + 2.6)[1] == 0.0
