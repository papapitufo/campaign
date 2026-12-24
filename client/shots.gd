class_name Shots
extends Node3D
# Everything a gunshot leaves behind: tracer rounds, muzzle flash and smoke, brass, dust, sparks, splashes, bullet marks.
# Purely visual. The server decides hits; a round here just flies to the point the server (or the prediction) gave.
const SPEED := 420.0 # metres per second
const GRAVITY := 11.0
var game: Node
var rounds: Array = [] # [position, direction, metres left, kind of end, normal]
var bits := {} # batch name -> live particles [position, velocity, age, life, size, growth, colour, gravity, basis, floor]
var pools := {} # batch name -> MultiMesh
const CAP := {"streak": 260, "smoke": 160, "flash": 40, "brass": 60, "mark": 90}

func _ready() -> void:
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
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t

func _card() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _soft(0.25)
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

# from: muzzle. ends: where each pellet stops. hit: [2 = robot, 1 = solid, 0 = nothing, surface normal] per pellet.
func shoot(gun: int, from: Vector3, ends: Array, hits: Array, side: Vector3, feet: float, show_flash: bool) -> void:
	var big: float = [0.7, 1.25, 0.8, 1.1, 1.4][gun]
	var ahead: Vector3 = (ends[0] - from).normalized()
	if show_flash:
		var long: float = [0.22, 0.50, 0.30, 0.42, 0.62][gun]
		_bit("flash", from, Vector3.ZERO, 0.05, 1.0, 0.0, Color(randf(), 1.0, 0.0, 1.0), 0.0, _along(ahead) * Basis.from_scale(Vector3(long * 0.42, 1.0, long)))
		_bit("flash", from + ahead * 0.03, Vector3.ZERO, 0.04, 1.0, 0.0, Color(randf(), 0.0, 0.0, 1.0), 0.0, Basis.from_scale(Vector3.ONE * 0.34 * big))
		for k in 2: _bit("smoke", from + ahead * 0.1, ahead * randf_range(0.6, 1.8) + _rand() * 0.2 + Vector3.UP * 0.25, randf_range(0.35, 0.7), 0.09 * big, 0.55 * big, Color(0.62, 0.60, 0.57, 0.20))
	if gun != 1 or randf() < 0.9:
		_bit("brass", from - ahead * [0.2, 0.45, 0.5, 0.7, 0.9][gun], side * randf_range(1.6, 2.6) + Vector3.UP * randf_range(1.2, 2.2), 1.6, [0.8, 1.7, 0.9, 1.3, 1.6][gun], 0.0, Color.WHITE, GRAVITY, Basis.from_euler(_rand() * 3), feet)
	for i in ends.size():
		var l := from.distance_to(ends[i])
		if l < 0.3: continue
		rounds.append([from, (ends[i] - from) / l, l, hits[i][0], hits[i][1], ends.size() > 1])

func _land(r: Array) -> void:
	var at: Vector3 = r[0]
	var n: Vector3 = r[4]
	if r[3] == 0: return
	if r[3] == 3: # water
		for k in 5: _bit("smoke", at, Vector3(randf_range(-0.6, 0.6), randf_range(1.5, 3.4), randf_range(-0.6, 0.6)), 0.5, 0.10, 0.5, Color(0.85, 0.90, 0.92, 0.4), GRAVITY * 0.7)
		return
	var few: bool = r[5]
	for k in (2 if few else (8 if r[3] == 2 else 4)):
		var v := (n * 1.2 + _rand()).normalized() * randf_range(2.0, 7.0)
		_bit("streak", at + n * 0.02, v, randf_range(0.10, 0.28), 0.006, 0.0, Color(2.6, 1.5, 0.5, 1.0), GRAVITY)
	for k in (1 if few else 3):
		_bit("smoke", at + n * 0.05, n * randf_range(0.4, 1.5) + _rand() * 0.3, randf_range(0.4, 0.9), 0.10, 0.7, Color(0.44, 0.41, 0.37, 0.34) if r[3] == 1 else Color(0.2, 0.2, 0.2, 0.28))
	if r[3] == 1:
		var x := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		_bit("mark", at + n * 0.012, Vector3.ZERO, 14.0, randf_range(0.10, 0.14), 0.0, Color(randf(), 0.0, 0.0, 1.0), 0.0, Basis(x, n.cross(x), n))
	if not few or randf() < 0.3: game.tick_sound(at, r[3] == 2)

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var eye := cam.global_position
	var thin := tan(deg_to_rad(cam.fov * 0.5)) * 0.0022 # keeps a distant round about a pixel wide
	for r in rounds.duplicate():
		var go: float = minf(r[2], SPEED * dt)
		r[0] += r[1] * go
		r[2] -= go
		if r[2] <= 0.01:
			rounds.erase(r)
			_land(r)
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
				if k >= CAP.streak: break
				var w: float = maxf(0.010, eye.distance_to(r[0]) * thin) * (0.6 if r[5] else 1.0)
				var long: float = 1.1 if r[5] else 2.6
				mm.set_instance_transform(k, Transform3D(_along(r[1]) * Basis.from_scale(Vector3(w, w, long)), r[0] - r[1] * long * 0.5))
				mm.set_instance_color(k, Color(1.9, 1.35, 0.75, 0.75))
				k += 1
		mm.visible_instance_count = k

static func _along(d: Vector3) -> Basis:
	if d.length_squared() < 1e-6: return Basis.IDENTITY
	return Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.98 else Vector3.RIGHT)
