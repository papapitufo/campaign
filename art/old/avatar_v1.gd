class_name Avatar
extends Node3D
# An original robot, posed entirely by code: legs and arms use two-bone reach. Faces -Z.
const DARK := Color(0.075, 0.08, 0.10)
static var gun_cache := {}
var kind := 0
var accent := Color.WHITE
var body := Node3D.new()
var head := Node3D.new()
var mount := Node3D.new()
var limbs := {} # name -> [upper, lower]
var feet: Array[Node3D] = []
var guns: Array[Node3D] = []
var muzzle := Node3D.new()
var flash := OmniLight3D.new()
var sail: MeshInstance3D
var phase := 0.0
var stride := Vector2.ZERO
var low_amt := 0.0
var air := 0.0
var fall := 0.0
var lean := 0.0
var kickback := 0.0
var clock := 0.0
var shown_gun := -1
var up_leg := 0.44
var lo_leg := 0.44
var hip_h := 0.80
var hip_w := 0.15
var arm_w := 0.30

static func prepare(_host: Node) -> void:
	for g in Rules.GUNS.size(): gun_model(g).free()

static func gun_model(g: int) -> Node3D:
	if not gun_cache.has(g):
		var tone: Color = [Color(0.3, 0.9, 1.0), Color(1.0, 0.45, 0.2), Color(1.0, 0.85, 0.25), Color(0.6, 1.0, 0.45), Color(1.0, 0.3, 0.75)][g]
		var pale := Kit.shell(Color(0.80, 0.79, 0.76), 0.35)
		var dark := Kit.shell(DARK, 0.5, 0.5)
		var lit := Kit.glow(tone, 2.5)
		var k := Kit.new()
		k.add(Kit.block(Vector3(0.035, 0.13, 0.05), 0.012), dark, Vector3(0, -0.05, 0.02), Vector3(14, 0, 0))
		match g:
			0:
				k.add(Kit.block(Vector3(0.055, 0.075, 0.24), 0.022), pale, Vector3(0, 0.045, -0.06))
				k.add(Kit.tube(0.014, 0.014, 0.08), dark, Vector3(0, 0.055, -0.21), Vector3(90, 0, 0))
				k.add(Kit.block(Vector3(0.062, 0.014, 0.14), 0.006), lit, Vector3(0, 0.05, -0.06))
			1:
				k.add(Kit.block(Vector3(0.09, 0.10, 0.34), 0.03), pale, Vector3(0, 0.04, -0.06))
				k.add(Kit.tube(0.085, 0.040, 0.22), dark, Vector3(0, 0.05, -0.33), Vector3(-90, 0, 0))
				k.add(Kit.hoop(0.075, 0.092), lit, Vector3(0, 0.05, -0.43), Vector3(90, 0, 0))
				k.add(Kit.block(Vector3(0.05, 0.10, 0.22), 0.02), dark, Vector3(0, 0.0, 0.21), Vector3(-10, 0, 0))
			2:
				k.add(Kit.block(Vector3(0.065, 0.09, 0.44), 0.02), pale, Vector3(0, 0.045, -0.12))
				k.add(Kit.tube(0.085, 0.085, 0.055), dark, Vector3(0, -0.02, -0.16), Vector3(0, 0, 90))
				k.add(Kit.tube(0.045, 0.045, 0.060), lit, Vector3(0, -0.02, -0.16), Vector3(0, 0, 90))
				k.add(Kit.tube(0.018, 0.018, 0.22), dark, Vector3(0, 0.055, -0.43), Vector3(90, 0, 0))
				k.add(Kit.block(Vector3(0.045, 0.09, 0.20), 0.02), dark, Vector3(0, 0.01, 0.19))
			3:
				k.add(Kit.block(Vector3(0.055, 0.075, 0.52), 0.02), pale, Vector3(0, 0.04, -0.14))
				for x in [-0.018, 0.018]: k.add(Kit.block(Vector3(0.012, 0.03, 0.52), 0.005), dark, Vector3(x, 0.05, -0.64))
				for z in [-0.48, -0.62, -0.76]: k.add(Kit.block(Vector3(0.026, 0.018, 0.05), 0.006), lit, Vector3(0, 0.05, z))
				k.add(Kit.tube(0.026, 0.022, 0.20), dark, Vector3(0, 0.12, -0.08), Vector3(90, 0, 0))
				k.add(Kit.block(Vector3(0.045, 0.10, 0.24), 0.02), dark, Vector3(0, 0.0, 0.22))
			4:
				k.add(Kit.block(Vector3(0.075, 0.11, 0.50), 0.03), pale, Vector3(0, 0.04, -0.10))
				k.add(Kit.tube(0.012, 0.030, 0.75), dark, Vector3(0, 0.05, -0.70), Vector3(-90, 0, 0))
				for z in [-0.42, -0.52, -0.62]: k.add(Kit.hoop(0.036, 0.055), lit, Vector3(0, 0.05, z), Vector3(90, 0, 0))
				k.add(Kit.tube(0.034, 0.026, 0.24), dark, Vector3(0, 0.14, -0.06), Vector3(90, 0, 0))
				k.add(Kit.block(Vector3(0.055, 0.12, 0.24), 0.025), dark, Vector3(0, 0.0, 0.25))
		gun_cache[g] = k.build()
	var n := Node3D.new()
	Kit.node(n, gun_cache[g])
	return n

func setup(look: int, id := 0) -> void:
	kind = look % 3
	accent = Color.from_hsv(fmod(id * 0.618, 1.0), 0.78, 0.95)
	var paint := Kit.shell(accent, 0.34)
	var pale := Kit.shell([Color(0.86, 0.84, 0.79), Color(0.70, 0.73, 0.76), Color(0.90, 0.80, 0.62)][kind], 0.36)
	var dark := Kit.shell(DARK, 0.55, 0.4)
	var eye := Kit.glow([Color(0.35, 0.95, 1.0), Color(1.0, 0.80, 0.35), Color(0.55, 1.0, 0.5)][kind], 3.5)
	add_child(body)
	body.add_child(head)
	body.add_child(mount)
	var t := Kit.new()
	var h := Kit.new()
	match kind:
		0: # Buoy: round belly, visor band all the way round, bobbing fin
			t.add(Kit.block(Vector3(0.52, 0.56, 0.46), 0.22), paint, Vector3(0, 0.33, 0))
			t.add(Kit.hoop(0.225, 0.262), dark, Vector3(0, 0.27, 0), Vector3.ZERO, Vector3(1.03, 1.6, 0.92))
			t.add(Kit.tube(0.085, 0.085, 0.03), eye, Vector3(0, 0.40, -0.222), Vector3(90, 0, 0))
			t.add(Kit.block(Vector3(0.30, 0.34, 0.14), 0.06), pale, Vector3(0, 0.36, 0.25))
			h.add(Kit.block(Vector3(0.34, 0.24, 0.32), 0.11), pale)
			h.add(Kit.tube(0.075, 0.10, 0.22), dark, Vector3(0, -0.16, 0))
			h.add(Kit.block(Vector3(0.35, 0.075, 0.33), 0.036), eye, Vector3(0, 0.0, -0.004))
			h.add(Kit.block(Vector3(0.05, 0.15, 0.20), 0.024), paint, Vector3(0, 0.15, 0.03), Vector3(-18, 0, 0))
			arm_w = 0.32
		1: # Heron: tall, thin, backward knees, one lamp on a long neck
			t.add(Kit.block(Vector3(0.36, 0.30, 0.26), 0.07), pale, Vector3(0, 0.40, 0))
			t.add(Kit.block(Vector3(0.20, 0.30, 0.18), 0.05), dark, Vector3(0, 0.14, 0))
			t.add(Kit.block(Vector3(0.40, 0.09, 0.28), 0.04), paint, Vector3(0, 0.50, 0))
			for x in [-0.09, 0.09]: t.add(Kit.block(Vector3(0.05, 0.46, 0.05), 0.02), paint, Vector3(x, 0.46, 0.17), Vector3(-16, 0, x * -60))
			h.add(Kit.tube(0.035, 0.045, 0.22), dark, Vector3(0, -0.14, 0.03), Vector3(12, 0, 0))
			h.add(Kit.tube(0.13, 0.085, 0.20), paint, Vector3(0, 0.02, -0.03), Vector3(-90, 0, 0))
			h.add(Kit.tube(0.110, 0.110, 0.02), eye, Vector3(0, 0.02, -0.135), Vector3(90, 0, 0))
			h.add(Kit.block(Vector3(0.03, 0.03, 0.26), 0.012), pale, Vector3(0, 0.13, 0.06), Vector3(24, 0, 0))
			hip_w = 0.12
			arm_w = 0.25
		2: # Kettle: squat crate, uneven lamps, carry handle, chimney
			t.add(Kit.block(Vector3(0.58, 0.50, 0.42), 0.075), pale, Vector3(0, 0.33, 0))
			t.add(Kit.block(Vector3(0.60, 0.11, 0.44), 0.04), paint, Vector3(0, 0.22, 0))
			for x in [-0.16, 0.0, 0.16]: t.add(Kit.block(Vector3(0.10, 0.025, 0.02), 0.008), dark, Vector3(x, 0.40, -0.213))
			t.add(Kit.tube(0.050, 0.062, 0.30), dark, Vector3(0.19, 0.62, 0.13))
			t.add(Kit.hoop(0.045, 0.070), paint, Vector3(0.19, 0.76, 0.13))
			h.add(Kit.block(Vector3(0.36, 0.22, 0.28), 0.06), paint)
			h.add(Kit.tube(0.075, 0.075, 0.04), eye, Vector3(-0.075, 0.0, -0.135), Vector3(90, 0, 0))
			h.add(Kit.tube(0.042, 0.042, 0.04), eye, Vector3(0.095, 0.02, -0.135), Vector3(90, 0, 0))
			h.add(Kit.hoop(0.085, 0.108), dark, Vector3(0, 0.11, 0.0), Vector3(90, 0, 0))
			hip_w = 0.18
			arm_w = 0.35
	Kit.node(body, t.build())
	Kit.node(head, h.build())
	head.position = Vector3(0, 0.80, 0)
	for side in [-1, 1]:
		var fat: float = [0.075, 0.05, 0.095][kind]
		for part in ["leg", "arm"]:
			var l: float = 0.44 if part == "leg" else 0.32
			var w := fat if part == "leg" else fat * 0.78
			var a := Kit.new()
			a.add(Kit.block(Vector3(w, w, l), w * 0.4), dark, Vector3(0, 0, -l / 2))
			a.add(Kit.block(Vector3(w * 1.6, w * 1.6, l * 0.55), w * 0.6), paint if part == "leg" else pale, Vector3(0, 0, -l * 0.42))
			var b := Kit.new()
			b.add(Kit.block(Vector3.ONE * w * 1.5, w * 0.74), dark)
			b.add(Kit.block(Vector3(w * 0.9, w * 0.9, l), w * 0.4), dark, Vector3(0, 0, -l / 2))
			b.add(Kit.block(Vector3(w * 1.5, w * 1.5, l * 0.72), w * 0.55), pale if part == "leg" else paint, Vector3(0, 0, -l * 0.52))
			if part == "arm": b.add(Kit.block(Vector3(0.075, 0.075, 0.095), 0.03), dark, Vector3(0, 0, -l))
			var root: Node3D = self if part == "leg" else body
			limbs["%s%d" % [part, side]] = [Kit.node(root, a.build()), Kit.node(root, b.build())]
		var f := Kit.new()
		f.add(Kit.block(Vector3(0.13 + fat * 0.4, 0.075, 0.27), 0.034), dark, Vector3(0, 0.04, -0.045))
		f.add(Kit.block(Vector3(0.10 + fat * 0.4, 0.05, 0.12), 0.024), paint, Vector3(0, 0.085, -0.08))
		feet.append(Kit.node(self, f.build()))
	for g in Rules.GUNS.size():
		var m := gun_model(g)
		m.visible = false
		mount.add_child(m)
		guns.append(m)
	mount.add_child(muzzle)
	flash.light_color = Color(0.6, 0.9, 1.0)
	flash.omni_range = 6
	flash.light_energy = 0
	muzzle.add_child(flash)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]: # two swept solar sails
		for i in 6:
			var a := i / 6.0
			var b := (i + 1) / 6.0
			var p := func(q: float, z: float) -> Vector3: return Vector3(s * q * 2.6, 0.55 * sin(q * 2.4), z * (1.0 - q * 0.55) + q * 0.9)
			for v in [p.call(a, -0.7), p.call(b, -0.7), p.call(a, 0.7), p.call(b, -0.7), p.call(b, 0.7), p.call(a, 0.7)]: st.add_vertex(v)
	st.generate_normals()
	sail = Kit.node(self, st.commit(), Vector3(0, 2.2, 0))
	var sm := StandardMaterial3D.new()
	sm.albedo_color = accent
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.emission_enabled = true
	sm.emission = accent
	sm.emission_energy_multiplier = 0.5
	sail.material_override = sm

func fired() -> void:
	flash.light_energy = 5
	kickback = 1.0

# Two-bone reach: puts the joint on the bend side and aims both segments.
func _reach(n: String, from: Vector3, to: Vector3, l: float, bend: Vector3) -> void:
	var d := to - from
	var len := clampf(d.length(), 0.05, l * 1.995)
	var dir := d.normalized()
	var side := (bend - dir * bend.dot(dir)).normalized()
	var mid := from + dir * len * 0.5 + side * sqrt(maxf(0, l * l - len * len * 0.25))
	_point(limbs[n][0], from, mid)
	_point(limbs[n][1], mid, from + dir * len)

func _point(n: Node3D, a: Vector3, b: Vector3) -> void:
	var d := (b - a).normalized()
	n.transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.FORWARD), a)

func show_state(vel: Vector3, facing: float, tilt: float, grounded: bool, gliding: bool, low: bool, gun: int, alive: bool, depth: float, dt: float) -> void:
	rotation.y = facing
	clock += dt
	var local := Basis(Vector3.UP, -facing) * vel
	var flat := Vector2(local.x, local.z)
	stride = stride.lerp(flat if grounded else Vector2.ZERO, 1 - exp(-dt * 12))
	var pace := stride.length()
	phase += dt * (4.0 + pace * 1.55) * minf(1, pace)
	low_amt = move_toward(low_amt, 1.0 if low else 0.0, dt * 6)
	air = move_toward(air, 0.0 if grounded or not alive else 1.0, dt * 7)
	fall = move_toward(fall, 0.0 if alive else 1.0, dt * 2.6)
	kickback = move_toward(kickback, 0, dt * 9)
	var running := alive and pace > 5.8
	lean = lerpf(lean, 1.0 if running else 0.0, 1 - exp(-dt * 8))
	sail.visible = gliding and alive
	var bob := absf(sin(phase)) * 0.045 * minf(1, pace / 3) + sin(clock * 1.9 + kind) * 0.008
	var drop := low_amt * 0.45 + fall * 0.55
	body.position = Vector3(0, hip_h - drop + bob, 0)
	body.rotation = Vector3(-lean * 0.28 - low_amt * 0.12 - fall * 1.1 + (0.45 if gliding else 0.0) * -air, sin(phase) * 0.06 * minf(1, pace / 4), -stride.x * 0.014 + fall * 0.35)
	head.rotation = Vector3(clampf(tilt, -0.6, 0.6) - body.rotation.x * 0.8, sin(clock * 0.7 + kind * 2) * 0.10 * (1 - minf(1, pace)), 0)
	var dir := stride.normalized() if pace > 0.1 else Vector2.ZERO
	for i in 2:
		var side: float = [-1.0, 1.0][i]
		var ph := phase + i * PI
		var reach := minf(0.40, pace * 0.075)
		var swing := sin(ph) * reach
		var lift := maxf(0, cos(ph)) * (0.06 + pace * 0.022) * minf(1, pace)
		var foot := Vector3(side * hip_w + dir.x * swing, lift, dir.y * swing + (0.12 * side * low_amt))
		foot = foot.lerp(Vector3(side * hip_w, 0.22 + side * 0.07, 0.30 if gliding else 0.12 * side), air)
		foot = foot.lerp(Vector3(side * 0.34, 0.02, -0.25 * side), fall)
		var hip := Vector3(side * hip_w, body.position.y + 0.02, 0)
		var n := "leg%d" % int(side)
		_reach(n, hip, foot + Vector3(0, 0.08, 0.02), 0.44, Vector3(0, 0, 1 if kind == 1 else -1))
		feet[i].position = foot
		feet[i].rotation.x = -lift * 1.6 - air * 0.5
	# weapon: level aim normally, tucked across the chest while running
	var ready := 1.0 - lean
	mount.position = Vector3(0.17, 0.47, -0.34).lerp(Vector3(0.05, 0.30, -0.32), lean) + Vector3(0, 0, kickback * 0.07)
	mount.rotation = Vector3(tilt * ready - body.rotation.x + kickback * 0.10, lean * 0.9, 0)
	mount.visible = alive and not gliding
	var grip := mount.transform * Vector3(0, -0.04, 0.03)
	var fore := mount.transform * Vector3(-0.01, 0.01, -0.20)
	if gliding:
		grip = Vector3(0.55, 1.10, 0.0)
		fore = Vector3(-0.55, 1.10, 0.0)
	elif not alive:
		grip = Vector3(0.5, 0.1, -0.2)
		fore = Vector3(-0.5, 0.1, -0.1)
	_reach("arm1", Vector3(arm_w, 0.50, 0), grip, 0.32, Vector3(0.7, -1, 0.3))
	_reach("arm-1", Vector3(-arm_w, 0.50, 0), fore, 0.32, Vector3(-0.7, -1, 0.3))
	if gun != shown_gun:
		for i in guns.size(): guns[i].visible = i == gun
		shown_gun = gun
		if gun >= 0: muzzle.position = Vector3(0, 0.05, [-0.27, -0.46, -0.56, -0.92, -1.1][gun])
	flash.light_energy = move_toward(flash.light_energy, 0, dt * 60)
