class_name CarView
extends Node3D
# What one car looks like: body, glass and wheels in three levels of detail, lights, smoke when hurt, a burnt shell at the end.
const NAMES := ["sedan", "bus", "suv", "coupe", "van", "truck"] # as in Cars.KINDS
const RANGES := [[0.0, 17.0], [17.0, 52.0], [52.0, 0.0]]
const PAINTS := [Color(0.62, 0.62, 0.60), Color(0.30, 0.32, 0.34), Color(0.012, 0.013, 0.015), Color(0.085, 0.092, 0.10), Color(0.012, 0.040, 0.13), Color(0.27, 0.010, 0.012), Color(0.012, 0.065, 0.042), Color(0.30, 0.25, 0.17), Color(0.03, 0.14, 0.19), Color(0.42, 0.43, 0.44)]
const FIRMS := [["ACME", "EVERYTHING CO.", Color(0.62, 0.60, 0.55), Color(0.55, 0.03, 0.02)], ["SPARKS", "HOT IN 30 MINUTES", Color(0.02, 0.25, 0.24), Color(0.85, 0.80, 0.68)], ["FRESH & DAILY", "OIL · GREASE · GREENS", Color(0.62, 0.61, 0.56), Color(0.02, 0.22, 0.09)],
	["BOLT & SONS", "WE MOVE ROBOTS", Color(0.60, 0.26, 0.02), Color(0.03, 0.03, 0.04)], ["COLD OIL", "SINCE 2031", Color(0.03, 0.09, 0.26), Color(0.80, 0.78, 0.72)], ["HUMAN RESOURCES", "FRESH STAFF DELIVERED", Color(0.62, 0.62, 0.60), Color(0.05, 0.12, 0.35)]] # name, what they do, body, lettering
# wheel radius, width, and where the axles are, front then back (-Z is forward)
const WHEELS := [[0.335, 0.225, -1.42, 1.38], [0.48, 0.30, -3.05, 2.95], [0.385, 0.25, -1.45, 1.42], [0.345, 0.265, -1.32, 1.28], [0.365, 0.235, -1.66, 1.54], [0.41, 0.235, -2.02, 1.72]]
static var meshes := {}
static var skin: ShaderMaterial
static var pane: ShaderMaterial
var c: Dictionary
var body := Node3D.new()
var wheels: Array[Node3D] = []
var painted: Array[MeshInstance3D] = []
var glass: Array[MeshInstance3D] = []
var names: Array[Label3D] = []
var spin := 0.0
var steer := 0.0
var was_yaw := 0.0
var was_speed := 0.0
var sway := Vector2.ZERO
var smoke: CPUParticles3D
var state := -1
var settled := false

static func prepare() -> void:
	if skin: return
	skin = ShaderMaterial.new()
	skin.shader = load("res://world/shaders/car.gdshader")
	skin.set_shader_parameter("noise_tex", Scenery.noise())
	pane = ShaderMaterial.new()
	pane.shader = load("res://world/shaders/car_glass.gdshader")
	pane.set_shader_parameter("noise_tex", Scenery.noise())
	var src: Node = (load("res://assets/cars/cars.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false): meshes[String(mi.name)] = mi.mesh
	src.free()

func setup(car: Dictionary, city: bool) -> void:
	prepare()
	c = car
	var n: String = NAMES[c.kind]
	var die: int = posmod(c.tint / 10, 1000)
	var taxi: bool = city and c.kind == Cars.SEDAN and die % 10 < 6
	var colour: Color = CityLook.TAXI if taxi else (Color(0.78, 0.79, 0.78) if c.kind == Cars.BUS else PAINTS[(die / 10) % PAINTS.size()])
	var firm: Array = FIRMS[(die / 10) % FIRMS.size()] if c.kind == Cars.TRUCK or c.kind == Cars.VAN and die % 3 else []
	if firm: colour = firm[2]
	add_child(body)
	for l in 3:
		painted.append(_mesh(body, "%s_L%d" % [n, l], l, skin, true))
		glass.append(_mesh(body, "%s_glass_L%d" % [n, l], l, pane, false))
	var w: Array = WHEELS[c.kind]
	for z in [w[2], w[3]]:
		for s in [-1, 1]:
			var hub := Node3D.new()
			hub.position = Vector3(s * (Cars.KINDS[c.kind].w - w[1] / 2 - 0.02), w[0], z)
			add_child(hub)
			wheels.append(hub)
			var turn := Node3D.new()
			hub.add_child(turn)
			for l in 3:
				var mi := _mesh(turn, "%s_wheel_L%d" % [n, l], l, skin, l < 2)
				if s < 0: mi.rotation.y = PI
				painted.append(mi)
	for mi in painted:
		mi.set_instance_shader_parameter("paint", colour)
		mi.set_instance_shader_parameter("livery", 1.0 if taxi else (2.0 if c.kind == Cars.BUS else (3.0 if firm and c.kind == Cars.TRUCK else 0.0)))
	if taxi: # the lamp on the roof
		var k := Kit.new()
		k.add(Kit.block(Vector3(0.62, 0.15, 0.17), 0.05), Kit.glow(Color(0.95, 0.80, 0.42), 0.7), Vector3(0, 1.555, 0.2)).add(Kit.block(Vector3(0.70, 0.05, 0.22), 0.02), Kit.shell(Color(0.015, 0.015, 0.016), 0.5, 0.0), Vector3(0, 1.485, 0.2))
		var lamp := Kit.node(body, k.build())
		lamp.visibility_range_end = 120
		for side in [-1, 1]: # number on the door, name on the wing
			_say("%d%s%02d" % [die % 9 + 1, "ABCDEFGHJK"[die % 10], (die * 7) % 90 + 10], Vector3(side * 0.945, 0.90, 0.72), side, 0.0011, Color(0.02, 0.02, 0.022))
			_say("CAB", Vector3(side * 0.945, 0.795, -0.22), side, 0.0017, Color(0.02, 0.02, 0.022))
	if firm:
		var truck: bool = c.kind == Cars.TRUCK
		for side in [-1, 1]:
			_say(firm[0], Vector3(side * (1.074 if truck else 0.985), 2.15 if truck else 1.42, 1.08 if truck else 1.0), side, minf(0.0072, 3.5 / firm[0].length() / 46.0) if truck else minf(0.0040, 2.4 / firm[0].length() / 46.0), firm[3])
			_say(firm[1], Vector3(side * (1.074 if truck else 0.992), 1.66 if truck else 1.17, 1.08 if truck else 1.0), side, 0.0024 if truck else 0.0014, firm[3])
	for mi in painted: mi.set_instance_shader_parameter("second", firm[3] if firm else Color(0.02, 0.10, 0.30))
	if c.kind != Cars.BUS and die % 3: steer = [0.0, 0.24, -0.30][die % 3] # left as they were parked
	for i in 2: wheels[i].rotation.y = steer
	was_yaw = c.t.basis.get_euler().y
	transform = c.t

func _say(words: String, at: Vector3, side: int, size: float, colour: Color) -> void:
	var l := Label3D.new()
	l.text = words
	l.font = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
	l.font_size = 96
	l.pixel_size = size
	l.outline_size = 0
	l.modulate = colour
	l.shaded = true
	l.double_sided = false
	l.visibility_range_end = 26.0 if size < 0.002 else 70.0
	body.add_child(l)
	l.position = at
	l.rotation.y = PI / 2 * side
	names.append(l)

func _mesh(to: Node3D, id: String, l: int, m: Material, shadow: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = meshes[id]
	mi.material_override = m
	mi.visibility_range_begin = RANGES[l][0]
	mi.visibility_range_end = RANGES[l][1]
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi

func show_state(dt: float) -> void:
	var now := 0 if c.hp > Cars.KINDS[c.kind].hp * 0.4 else (1 if c.hp > 0 else 2)
	if now != state: _wear(now)
	var busy: bool = c.driver != 0 or absf(c.speed) > 0.01 or not transform.is_equal_approx(c.t)
	if not busy and settled: return
	settled = not busy
	transform = c.t
	var r: float = WHEELS[c.kind][0]
	var yaw: float = c.t.basis.get_euler().y
	var turning := angle_difference(was_yaw, yaw) / maxf(dt, 0.001)
	was_yaw = yaw
	var push: float = clampf((c.speed - was_speed) / maxf(dt, 0.001), -20, 20)
	was_speed = c.speed
	spin = fposmod(spin - c.speed * dt / r, TAU)
	steer = lerpf(steer, clampf(turning * Cars.KINDS[c.kind].base / (absf(c.speed) + 0.6) * signf(c.speed), -0.55, 0.55), minf(1, dt * 10))
	sway = sway.lerp(Vector2(clampf(push * 0.004, -0.045, 0.045), clampf(turning * c.speed * 0.0045, -0.06, 0.06)), minf(1, dt * 6)) if busy else Vector2.ZERO
	body.rotation = Vector3(sway.x, 0, -sway.y)
	for i in 4:
		wheels[i].rotation.y = steer if i < 2 else 0.0
		(wheels[i].get_child(0) as Node3D).rotation.x = spin
	var braking := 1.0 if c.driver != 0 and push < -4.0 else 0.0
	for l in 3:
		painted[l].set_instance_shader_parameter("brake", braking)
		painted[l].set_instance_shader_parameter("lamps", 1.0 if c.driver != 0 else 0.12)

func _wear(now: int) -> void: # 0 sound, 1 smoking, 2 burnt out
	state = now
	settled = false
	if smoke:
		smoke.queue_free()
		smoke = null
	for mi in painted: mi.set_instance_shader_parameter("burnt", 1.0 if now == 2 else 0.0)
	for mi in glass: mi.visible = now < 2
	for l in names: l.visible = now < 2
	if now == 0: return
	smoke = CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1) * (1.0 if now == 1 else 1.9)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Scenery.puff()
	q.material = m
	smoke.mesh = q
	smoke.amount = 16 if now == 1 else 34
	smoke.lifetime = 1.8 if now == 1 else 2.6
	smoke.preprocess = smoke.lifetime # all of them already on their way: those still to come are drawn as black discs
	smoke.direction = Vector3.UP
	smoke.spread = 14
	smoke.gravity = Vector3(0.4, 1.2, 0.2)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 2.4
	smoke.angle_max = 360
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.4
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smoke.emission_box_extents = Vector3(0.5, 0.1, 0.4) if now == 1 else Vector3(0.7, 0.3, 1.5)
	var g := Gradient.new()
	if now == 1:
		g.colors = PackedColorArray([Color(0.10, 0.10, 0.10, 0.0), Color(0.12, 0.12, 0.12, 0.55), Color(0.2, 0.2, 0.2, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	else:
		g.colors = PackedColorArray([Color(1.0, 0.65, 0.15, 0.0), Color(1.0, 0.42, 0.06, 0.95), Color(0.08, 0.06, 0.05, 0.8), Color(0.10, 0.10, 0.10, 0.0)])
		g.offsets = PackedFloat32Array([0.0, 0.12, 0.38, 1.0])
	smoke.color_ramp = g
	smoke.local_coords = false
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.visibility_range_end = 160
	smoke.position = Vector3(0, Cars.KINDS[c.kind].waist + 0.1, -Cars.KINDS[c.kind].l * 0.7 if now == 1 else 0.0)
	add_child(smoke)
