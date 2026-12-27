class_name Shots
extends Node3D
# Everything a gunshot leaves behind: tracer rounds, muzzle flash and smoke, brass, dust, sparks, splashes, bullet marks.
# Purely visual: rounds here fly by the same rules as on the server, but only the server decides hits.
const GRAVITY := 11.0
var game: Node
var rounds: Array = [] # [position, velocity, metres flown, shooter, pellet?, already whizzed past, how hard the gun shoves]
var bits := {} # batch name -> live particles [position, velocity, age, life, size, growth, colour, gravity, basis, floor]
var wisp := 0.0
var pools := {} # batch name -> MultiMesh
const CAP := {"streak": 520, "smoke": 420, "flash": 60, "brass": 60, "mark": 90}

func _ready() -> void:
	if crack.is_empty(): crack = _cracks() # now, not at the first landing
	var streak := BoxMesh.new()
	streak.size = Vector3.ONE
	var hot := StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hot.vertex_color_use_as_albedo = true
	hot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pool("streak", streak, hot)
	var fire := ShaderMaterial.new()
	fire.shader = load("res://world/shaders/muzzle.gdshader")
	_pool("flash", QuadMesh.new(), fire)
	_pool("smoke", QuadMesh.new(), _card())
	var brass := Kit.tube(0.006, 0.006, 0.034, 8)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.80, 0.56, 0.22)
	bm.metallic = 0.9
	bm.roughness = 0.3
	_pool("brass", brass, bm)
	var mark := ShaderMaterial.new()
	mark.shader = load("res://world/shaders/bullet_mark.gdshader")
	_pool("mark", QuadMesh.new(), mark)

func _soft(core: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, core, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func _card() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft(0.5)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	return m

func _pool(n: String, mesh: Mesh, mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = CAP[n]
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-600, -100, -600), Vector3(1200, 400, 1200))
	add_child(mi)
	pools[n] = mm
	bits[n] = []

func _bit(n: String, at: Vector3, vel: Vector3, life: float, size: float, growth: float, c: Color, fall := 0.0, b := Basis.IDENTITY, ground := -1e6) -> void:
	if bits[n].size() >= CAP[n]: bits[n].pop_front()
	bits[n].append([at, vel, 0.0, life, size, growth, c, fall, b, ground])

static func _rand() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))

# dirs: one per pellet, already including spread. size: how big the flash is. side: brass goes this way.
func shoot(shooter: int, gun: Dictionary, g: int, from: Vector3, dirs: Array, side: Vector3, feet: float, show_flash: bool) -> void:
	var big: float = gun.big
	var ahead: Vector3 = dirs[0]
	var quiet: bool = gun.loud < 1.0
	if show_flash:
		var p := Avatar.shove(gun)
		var long: float = (0.62 + 0.42 * p) * big
		if not quiet:
			_bit("flash", from, Vector3.ZERO, 0.05, 1.0, 0.0, Color(randf(), 1.0, 0.0, 1.0), 0.0, _along(ahead) * Basis.from_scale(Vector3(long * 0.42, 1.0, long)))
			if p > 0.55: # gas thrown out sideways by the big ones
				for k in [-1.0, 1.0]: _bit("flash", from - ahead * 0.04, Vector3.ZERO, 0.045, 1.0, 0.0, Color(randf(), 1.0, 0.0, 0.8), 0.0, _along((side * k + Vector3.UP * 0.25 + ahead * 0.35).normalized()) * Basis.from_scale(Vector3(long * 0.26, 1.0, long * 0.62)))
			for k in int(2 + 9 * p): _bit("streak", from + ahead * 0.1, (ahead + _rand() * 0.30).normalized() * randf_range(9.0, 26.0) + Vector3.UP, randf_range(0.05, 0.16), 0.005, 0.0, Color(3.0, 1.6, 0.5, 1.0), GRAVITY)
			if p > 0.55 and from.y - feet < 1.9: # dust jumps off the ground below the muzzle
				for k in int(9 * p):
					var a := randf() * TAU
					_bit("smoke", Vector3(from.x, feet + 0.05, from.z) + ahead * 0.5 + Vector3(cos(a), 0, sin(a)) * 0.25, Vector3(cos(a), 0.22, sin(a)) * randf_range(0.8, 2.6) * p + ahead * 0.8, randf_range(0.5, 1.0), 0.22, 0.9, Color(0.48, 0.45, 0.41, 0.16))
			_bit("flash", from + ahead * 0.03, Vector3.ZERO, 0.04, 1.0, 0.0, Color(randf(), 0.0, 0.0, 1.0), 0.0, Basis.from_scale(Vector3.ONE * (0.46 + 0.30 * p) * big))
		for k in int(2 + 4 * p): _bit("smoke", from + ahead * 0.1, ahead * randf_range(0.6, 1.8) + _rand() * 0.2 + Vector3.UP * 0.25, randf_range(0.35, 0.7), 0.09 * big, 0.55 * big, Color(0.62, 0.60, 0.57, 0.26))
	_bit("brass", from - ahead * [0.2, 0.45, 0.5, 0.7, 0.9, 0.3, 0.6, 0.6, 0.6, 0.55, 0.25, 0.45][g], side * randf_range(1.6, 2.6) + Vector3.UP * randf_range(1.2, 2.2), 1.6, [0.8, 1.7, 0.9, 1.3, 1.6, 0.7, 1.1, 1.0, 0.8, 1.4, 0.7, 1.7][g], 0.0, Color.WHITE, GRAVITY, Basis.from_euler(_rand() * 3), feet)
	for d: Vector3 in dirs: rounds.append([from, d * gun.speed, 0.0, shooter, dirs.size() > 1, false, Avatar.shove(gun)])

func explode(at: Vector3, big := 1.0) -> void:
	for k in 5: _bit("flash", at + _rand() * 0.6 * big + Vector3.UP * 0.6, Vector3.ZERO, randf_range(0.08, 0.16), 1.0, 0.0, Color(randf(), 0.0, 0.0, 1.0), 0.0, Basis.from_scale(Vector3.ONE * randf_range(3.0, 5.5) * big))
	for k in int(26 * big): _bit("smoke", at + _rand() * 0.8 * big, _rand() * 5.0 + Vector3.UP * randf_range(1.0, 5.0), randf_range(1.4, 3.4), 1.3 * big, randf_range(1.2, 2.4), Color(0.24, 0.21, 0.18, 0.85))
	for k in 60: _bit("streak", at + Vector3.UP * 0.2, (_rand() + Vector3.UP * 0.7).normalized() * randf_range(6.0, 22.0), randf_range(0.25, 0.8), 0.022, 0.0, Color(3.0, 1.5, 0.4, 1.0), GRAVITY)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.omni_range = 22 * big
	l.light_energy = 16
	add_child(l)
	l.global_position = at + Vector3.UP
	var tw := create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)

# Grit knocked loose by a heavy foot
func puff(at: Vector3, hard: float) -> void:
	for k in int(2 + 3 * hard): _bit("smoke", at + _rand() * Vector3(0.10, 0.02, 0.10) + Vector3.UP * 0.04, _rand() * Vector3(0.7, 0.2, 0.7) + Vector3.UP * 0.25, randf_range(0.35, 0.7), 0.16, randf_range(0.5, 0.9), Color(0.46, 0.43, 0.39, 0.10 + 0.13 * hard))

# Where something heavy came down: broken ground, chunks thrown up round it, a ring of dust
var holes: Array[Node3D] = []
static var crack: Array = [] # colour and relief
# drop: how many metres it fell. Under a storey only dust; then cracks, then a hole that grows with the height.
func crater(at: Vector3, drop: float) -> void:
	var hard := clampf(pow(maxf(drop - 0.6, 0.0) / 34.0, 0.62), 0, 1)
	for k in int(8 + 34 * hard): # dust rolls outwards
		var a := randf() * TAU
		_bit("smoke", at + Vector3(cos(a), 0.12, sin(a)) * 0.35, Vector3(cos(a), 0.18, sin(a)) * randf_range(2.0, 3.5 + 4.5 * hard), randf_range(0.7, 1.1 + 1.2 * hard), randf_range(0.7, 1.4), randf_range(1.2, 2.2), Color(0.46, 0.43, 0.39, 0.13 + 0.12 * hard))
	if drop < 3.6: return
	hard = clampf(pow((drop - 3.6) / 34.0, 0.7), 0.03, 1.0)
	for k in int(26 * hard): _bit("streak", at + Vector3.UP * 0.1, (_rand() * Vector3(1, 0, 1) + Vector3.UP * randf_range(0.4, 1.2)).normalized() * randf_range(2.0, 7.0), randf_range(0.3, 0.8), 0.018, 0.0, Color(0.34, 0.32, 0.29, 1.0), GRAVITY * 1.4)
	if crack.is_empty(): crack = _cracks()
	var hole := Node3D.new()
	add_child(hole)
	hole.global_position = at
	hole.rotation.y = randf() * TAU
	var wide := lerpf(0.8, 6.0, hard)
	var d := Decal.new()
	d.texture_albedo = crack[0]
	d.texture_normal = crack[1]
	d.size = Vector3(wide, 0.7, wide)
	d.albedo_mix = lerpf(0.55, 1.0, minf(hard * 3.0, 1.0))
	d.upper_fade = 0.02
	d.lower_fade = 0.02
	d.normal_fade = 0.55
	d.distance_fade_enabled = true
	d.distance_fade_begin = 45
	hole.add_child(d)
	var stone := Kit.shell(Color(0.30, 0.29, 0.27), 0.95, 0.0)
	var pieces := int(22 * hard + 1.5) if hard > 0.06 else 0
	for k in pieces: # slabs of the surface, tipped up round the rim
		var a := k * TAU / pieces + randf_range(-0.15, 0.15)
		var out := wide * randf_range(0.21, 0.30)
		var chunk := Kit.node(hole, Kit.block(Vector3(0.30, 0.09, 0.24), 0.012), Vector3(cos(a) * out, randf_range(0.0, 0.05), sin(a) * out))
		chunk.material_override = stone
		chunk.basis = Basis(Vector3.UP, -a + PI / 2) * Basis(Vector3.RIGHT, randf_range(0.25, 0.75)) * Basis.from_scale(Vector3.ONE * randf_range(0.4, 0.6 + 1.4 * hard))
		chunk.visibility_range_end = 50
	holes.append(hole)
	if holes.size() > 14: holes.pop_front().queue_free()
	var tw := create_tween()
	tw.tween_interval(26.0)
	tw.tween_property(d, "modulate:a", 0.0, 3.0)
	tw.tween_callback(func():
		if is_instance_valid(hole) and holes.has(hole):
			holes.erase(hole)
			hole.queue_free())

static func _cracks() -> Array:
	var n := 256
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var h := PackedFloat32Array() # depth
	h.resize(n * n)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2, y - n / 2).length() / (n / 2)
			h[y * n + x] = -smoothstep(0.55, 0.0, d + noise.get_noise_2d(x, y) * 0.16) * 0.8 + smoothstep(0.35, 0.50, d) * smoothstep(0.72, 0.52, d) * 0.35
	var lines := PackedFloat32Array()
	lines.resize(n * n)
	for k in 13: # cracks run outwards, wander and fork
		var walkers := [[Vector2(n / 2, n / 2) + Vector2.from_angle(k * TAU / 13) * 14, k * TAU / 13 + r.randf_range(-0.2, 0.2), 2.6, r.randf_range(60, 118)]]
		while not walkers.is_empty():
			var w: Array = walkers.pop_back()
			var gone := 0.0
			while gone < w[3]:
				w[1] += r.randf_range(-0.28, 0.28)
				w[0] += Vector2.from_angle(w[1])
				gone += 1.0
				if r.randf() < 0.012: walkers.append([w[0], w[1] + r.randf_range(0.5, 0.9) * (1 if r.randf() < 0.5 else -1), w[2] * 0.6, (w[3] - gone) * 0.6])
				var wide: float = w[2] * (1.0 - gone / w[3]) + 0.5
				for y in range(-3, 4):
					for x in range(-3, 4):
						var p := Vector2i(w[0]) + Vector2i(x, y)
						if p.x < 1 or p.y < 1 or p.x >= n - 1 or p.y >= n - 1: continue
						lines[p.y * n + p.x] = maxf(lines[p.y * n + p.x], clampf(wide - Vector2(x, y).length() + 0.5, 0, 1))
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var rel := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var i := y * n + x
			var d := Vector2(x - n / 2, y - n / 2).length() / (n / 2)
			var pit := smoothstep(0.52, 0.12, d + noise.get_noise_2d(x, y) * 0.2)
			var tone := lerpf(0.24, 0.10, pit) * (0.8 + 0.5 * (noise.get_noise_2d(x * 3.0, y * 3.0) + 0.5))
			var a := maxf(pit * 0.92, lines[i] * smoothstep(1.0, 0.75, d))
			img.set_pixel(x, y, Color(lerpf(tone, 0.03, lines[i]), lerpf(tone * 0.95, 0.028, lines[i]), lerpf(tone * 0.88, 0.025, lines[i]), a))
			var xx := mini(x + 1, n - 1)
			var yy := mini(y + 1, n - 1)
			var v := Vector3((h[i] - lines[i] * 0.4) - (h[y * n + xx] - lines[y * n + xx] * 0.4), (h[yy * n + x] - lines[yy * n + x] * 0.4) - (h[i] - lines[i] * 0.4), 0.06).normalized()
			rel.set_pixel(x, y, Color(v.x * 0.5 + 0.5, v.y * 0.5 + 0.5, v.z * 0.5 + 0.5, a))
	img.generate_mipmaps()
	rel.generate_mipmaps()
	return [ImageTexture.create_from_image(img), ImageTexture.create_from_image(rel)]

# One frame of flight. Returns true when the round is finished.
func _advance(r: Array, dt: float) -> bool:
	var from: Vector3 = r[0]
	r[1].y -= Rules.GRAVITY * dt
	var step: Vector3 = r[1] * dt
	var long := step.length()
	var dir := step / long
	var wall: Dictionary = game.pawn.ray(from, from + step, 3)
	var reach := long if wall.is_empty() else from.distance_to(wall.position)
	var kind := 0 if wall.is_empty() else 1
	var normal: Vector3 = -dir if wall.is_empty() else wall.normal
	var hit: Avatar = null
	for id in game.others: # a robot in the way gets sparks instead of dust
		var o: Dictionary = game.others[id]
		if id == r[3] or o.dead or not o.av.visible: continue
		var h := Server.hit_test(from, dir, o.pos, o.low)
		if h[0] > 0 and h[1] < reach + 0.05:
			reach = h[1]
			kind = 2
			normal = -dir
			hit = o.av
	var end := from + dir * reach
	if end.y < Rules.SEA and from.y >= Rules.SEA:
		end = from + (end - from) * ((from.y - Rules.SEA) / maxf(from.y - end.y, 0.001))
		kind = 3
		normal = Vector3.UP
	r[0] = end
	r[2] += reach
	if not r[5] and r[3] != game.mine: # a near miss cracks past the ear
		var ear: Vector3 = game.cam.global_position
		var near := Geometry3D.get_closest_point_to_segment(ear, from, end)
		if near.distance_to(ear) < 3.5 and near.distance_to(from) > 0.01:
			r[5] = true
			game.sound_at("whiz%d" % (randi() % 3), near, 4, 30)
	if kind == 2 and hit: hit.struck(dir, r[6] * (0.45 if r[4] else 1.0))
	if kind > 0: _land([end, 0, 0, kind, normal, r[4], r[6]])
	if kind == 1 and wall.collider.has_meta("door") and not bits.mark.is_empty() and bits.mark[-1][0].distance_to(end) < 0.2: bits.mark.pop_back() # no hole left hanging in the air when it opens
	return kind > 0 or r[2] > 450.0

func _land(r: Array) -> void:
	var at: Vector3 = r[0]
	var n: Vector3 = r[4]
	if r[3] == 0: return
	if r[3] == 3: # water
		for k in 5: _bit("smoke", at, Vector3(randf_range(-0.6, 0.6), randf_range(1.5, 3.4), randf_range(-0.6, 0.6)), 0.5, 0.10, 0.5, Color(0.85, 0.90, 0.92, 0.4), GRAVITY * 0.7)
		return
	var few: bool = r[5]
	var hard: float = r[6] * (0.35 if few else 1.0)
	for k in (2 if few else int((8 if r[3] == 2 else 4) + 8 * hard)):
		var v := (n * 1.2 + _rand()).normalized() * randf_range(2.0, 7.0)
		_bit("streak", at + n * 0.02, v, randf_range(0.10, 0.28), 0.006, 0.0, Color(2.6, 1.5, 0.5, 1.0), GRAVITY)
	if r[3] == 1: # chips of wall
		for k in int(1 + 9 * hard): _bit("streak", at + n * 0.03, (n + _rand() * 0.8).normalized() * randf_range(1.5, 5.5), randf_range(0.25, 0.6), 0.010 + 0.012 * hard, 0.0, Color(0.36, 0.34, 0.31, 1.0), GRAVITY)
		for k in int(5 * hard): _bit("smoke", at + n * 0.08, n * randf_range(1.0, 3.6) + _rand() * 0.6, randf_range(0.6, 1.3), 0.16, 0.9 + hard, Color(0.50, 0.47, 0.43, 0.30))
	for k in (1 if few else 3):
		_bit("smoke", at + n * 0.05, n * randf_range(0.4, 1.5) + _rand() * 0.3, randf_range(0.4, 0.9), 0.10, 0.7, Color(0.44, 0.41, 0.37, 0.34) if r[3] == 1 else Color(0.2, 0.2, 0.2, 0.28))
	if r[3] == 1:
		var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		_bit("mark", at + n * 0.012, Vector3.ZERO, 14.0, randf_range(0.09, 0.12) + 0.10 * hard, 0.0, Color(randf(), 0.0, 0.0, 1.0), 0.0, Basis(x, n.cross(x), n))
	if not few or randf() < 0.3: game.tick_sound(at, r[3] == 2)

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var eye := cam.global_position
	var thin := tan(deg_to_rad(cam.fov * 0.5)) * 0.0022 # keeps a distant round about a pixel wide
	rounds = rounds.filter(func(r): return not _advance(r, dt))
	wisp -= dt
	if wisp <= 0.0 and game: # hot barrels go on smoking
		wisp = 0.07
		for a: Avatar in [game.av] + game.others.values().map(func(o): return o.av):
			if a and a.visible and a.heat > 0.45 and a.hot < 1.3 and a.global_position.distance_squared_to(eye) < 900.0: _bit("smoke", a.muzzle.global_position, Vector3(randf_range(-0.08, 0.08), 0.55, randf_range(-0.08, 0.08)), randf_range(0.7, 1.2), 0.035, 0.16, Color(0.72, 0.71, 0.69, 0.16 * minf(a.heat, 1.0)))
	for n: String in pools:
		var mm: MultiMesh = pools[n]
		var live: Array = bits[n]
		for p in live:
			p[2] += dt
			p[1].y -= p[7] * dt
			p[0] += p[1] * dt
			if n == "brass" and p[0].y < p[9] + 0.02:
				p[0].y = p[9] + 0.02
				p[1] = Vector3(p[1].x * 0.4, absf(p[1].y) * 0.3, p[1].z * 0.4)
			elif n == "smoke": p[1] *= exp(-dt * 2.0)
		live = live.filter(func(p): return p[2] < p[3])
		bits[n] = live
		var k := 0
		for p in live:
			var f: float = p[2] / p[3]
			var c: Color = p[6]
			var b: Basis = p[8]
			if n == "streak":
				b = _along(p[1]) * Basis.from_scale(Vector3(p[4], p[4], p[1].length() * 0.022))
				c.a *= 1 - f
			else:
				b = b * Basis.from_scale(Vector3.ONE * (p[4] + p[5] * (p[2] if n == "smoke" else 0.0)))
				if n == "smoke" or n == "flash": c.a *= 1 - f
				elif n == "mark": c.a *= clampf((1 - f) * 4, 0, 1)
			mm.set_instance_transform(k, Transform3D(b, p[0]))
			mm.set_instance_color(k, c)
			k += 1
		if n == "streak":
			for r in rounds:
				if r[2] < 1.0: continue
				if k >= CAP.streak: break
				var w: float = maxf(0.010, eye.distance_to(r[0]) * thin) * (0.6 if r[4] else 1.0)
				var long: float = 1.1 if r[4] else 2.6
				mm.set_instance_transform(k, Transform3D(_along(r[1]) * Basis.from_scale(Vector3(w, w, long)), r[0] - r[1].normalized() * long * 0.5))
				mm.set_instance_color(k, Color(1.9, 1.35, 0.75, 0.75))
				k += 1
		mm.visible_instance_count = k

static func _along(d: Vector3) -> Basis:
	if d.length_squared() < 1e-6: return Basis.IDENTITY
	return Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)
