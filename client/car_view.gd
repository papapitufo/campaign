class_name CarView
extends Node3D
# What one car looks like: body, glass and wheels in three levels of detail, lights, smoke when hurt, a burnt shell at the end.
const NAMES := ["sedan", "bus", "suv", "coupe", "van"] # as in Cars.KINDS
const RANGES := [[0.0, 15.0], [15.0, 48.0], [48.0, 0.0]]
const PAINTS := [Color(0.80, 0.80, 0.78), Color(0.34, 0.36, 0.38), Color(0.018, 0.019, 0.022), Color(0.13, 0.14, 0.15), Color(0.020, 0.055, 0.16), Color(0.32, 0.018, 0.018), Color(0.02, 0.10, 0.065), Color(0.42, 0.37, 0.27), Color(0.05, 0.22, 0.27), Color(0.55, 0.56, 0.57)]
# wheel radius, width, and where the axles are, front then back (-Z is forward)
const WHEELS := [[0.335, 0.225, -1.42, 1.38], [0.48, 0.30, -3.05, 2.95], [0.385, 0.25, -1.45, 1.42], [0.345, 0.265, -1.32, 1.28], [0.365, 0.235, -1.66, 1.54]]
static var meshes := {}
static var skin: ShaderMaterial
static var pane: ShaderMaterial
var c: Dictionary
var body := Node3D.new()
var wheels: Array[Node3D] = []
var painted: Array[MeshInstance3D] = []
var glass: Array[MeshInstance3D] = []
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
	if c.kind == Cars.VAN and die % 3: colour = PAINTS[0]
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
		mi.set_instance_shader_parameter("livery", 1.0 if taxi else (2.0 if c.kind == Cars.BUS else 0.0))
	if taxi: # the lamp on the roof
		var k := Kit.new()
		k.add(Kit.block(Vector3(0.62, 0.15, 0.17), 0.05), Kit.glow(Color(1.0, 0.86, 0.45), 1.1), Vector3(0, 1.555, 0.2)).add(Kit.block(Vector3(0.70, 0.05, 0.22), 0.02), Kit.shell(Color(0.015, 0.015, 0.016), 0.5, 0.0), Vector3(0, 1.485, 0.2))
		var lamp := Kit.node(body, k.build())
		lamp.visibility_range_end = 120
	was_yaw = c.t.basis.get_euler().y
	transform = c.t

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
