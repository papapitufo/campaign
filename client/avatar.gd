class_name Avatar
extends Node3D
# The Longshore, posed entirely by code: rigid parts on joints, two-bone reach for legs and arms. Faces -Z.
# Model units are studio metres; SCALE brings the head onto the server's head hitbox.
const SCALE := 0.885
const BODIES := [ # joint positions in the standing model; hands, head height and hitbox are the same for all
	{"name": "longshore", "pelvis": 1.06, "hx": 0.135, "thigh": 0.46, "shin": 0.465, "ankle": 0.135, "sh": Vector3(0.325, 1.585, 0.01), "arm": 0.31, "stance": 0.165,
		"tag": Vector3(-0.140, 1.592, -0.1715), "tag_size": 0.082, "tag2": Vector3(0.4545, 1.553, 0.0), "tag2_size": 0.075, "tag2_accent": true, "weight": 1.0},
	{"name": "lantern", "pelvis": 1.08, "hx": 0.100, "thigh": 0.47, "shin": 0.46, "ankle": 0.150, "sh": Vector3(0.252, 1.555, 0.01), "arm": 0.31, "stance": 0.125,
		"tag": Vector3(0.082, 1.575, -0.1295), "tag_size": 0.052, "tag2": Vector3(0.3215, 1.525, 0.0), "tag2_size": 0.046, "tag2_accent": true, "weight": 0.7},
	{"name": "ballast", "pelvis": 1.00, "hx": 0.178, "thigh": 0.43, "shin": 0.415, "ankle": 0.155, "sh": Vector3(0.405, 1.560, 0.01), "arm": 0.34, "stance": 0.205,
		"tag": Vector3(-0.198, 1.393, -0.2275), "tag_size": 0.034, "tag2": Vector3(0.5585, 1.530, 0.0), "tag2_size": 0.090, "tag2_accent": true, "weight": 1.5}]
const CHEST := Vector3(0, 1.20, 0.02)
const HEAD := Vector3(0, 1.765, -0.01)
const MUZZLES := [Vector3(0, 0.080, -0.22), Vector3(0, 0.096, -0.51), Vector3(0, 0.090, -0.60), Vector3(0, 0.085, -0.81), Vector3(0, 0.086, -1.02), Vector3(0, 0.082, -0.36), Vector3(0, 0.090, -0.80)]
const FORES := [Vector3(0, -0.02, -0.02), Vector3(0, 0.020, -0.25), Vector3(0, 0.055, -0.30), Vector3(0, 0.045, -0.27), Vector3(0, 0.050, -0.28), Vector3(0, 0.010, -0.19), Vector3(0, 0.040, -0.30)] # underside of each handguard
# body paint and accent; every livery stays muted so robots sit in the world
const PAINTS := [[Color(0.42, 0.43, 0.40), Color(0.72, 0.45, 0.03)], [Color(0.43, 0.31, 0.17), Color(0.40, 0.10, 0.05)], [Color(0.16, 0.17, 0.19), Color(0.62, 0.60, 0.53)], [Color(0.40, 0.12, 0.07), Color(0.60, 0.58, 0.50)], [Color(0.20, 0.31, 0.33), Color(0.75, 0.36, 0.08)], [Color(0.55, 0.53, 0.47), Color(0.12, 0.30, 0.36)]]
const RANGES := [[0.0, 13.0], [13.0, 42.0], [42.0, 0.0]] # metres each detail level is drawn at
static var meshes := {} # "L0_chest" -> Mesh
static var skin: ShaderMaterial
signal stepped(pace: float, low: bool)
var paint := Color.WHITE
var accent := Color.WHITE
var rig := Node3D.new()
var part := {}
var mount := Node3D.new()
var guns: Array[Node3D] = []
var muzzle := Node3D.new()
var flash := OmniLight3D.new()
var sail: MeshInstance3D
var kind := 0
var body: Dictionary = BODIES[0]
var phase := 0.0
var stride := Vector2.ZERO
var low_amt := 0.0
var air := 0.0
var fall := 0.0
var lean := 0.0
var kickback := 0.0
var clock := 0.0
var run := 0.0
var drive := Vector2.ZERO
var swerve := 0.0
var was_facing := 0.0
var doing := 0 # 1 pulling up over something, 2 on a ladder
var busy := 0.0
var pull := 0.0 # how far through the pull-up
var climb_beat := 0.0
var shown_gun := -1
var add_on: Node3D # fitted scope
var can: Node3D # fitted silencer

static func prepare(_host: Node) -> void:
	if skin: return
	skin = ShaderMaterial.new()
	skin.shader = load("res://world/shaders/longshore.gdshader")
	skin.set_shader_parameter("noise_tex", Scenery.noise())
	for q in BODIES:
		var src: Node = (load("res://assets/characters/%s_game.glb" % q.name) as PackedScene).instantiate()
		for mi: MeshInstance3D in src.find_children("*", "MeshInstance3D", true, false):
			var n := String(mi.name)
			meshes[n if n.contains("_g") else n.insert(3, q.name + "_")] = mi.mesh
		src.free()

# One moving part in all its detail levels. Close up, the middle level casts the shadow.
static func _part(to: Node3D, id: String, body: Color, trim: Color, lods := true) -> void:
	for l in 3:
		var m: Mesh = meshes.get("L%d_%s" % [l, id])
		if m == null or (not lods and l != 1): continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.material_override = skin
		if lods:
			mi.visibility_range_begin = RANGES[l][0]
			mi.visibility_range_end = RANGES[l][1]
			mi.set_meta("lod", l)
			if l == 0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_instance_shader_parameter("paint", body)
		mi.set_instance_shader_parameter("accent", trim)
		to.add_child(mi)
		if lods and l == 0 and meshes.has("L1_" + id):
			var s := MeshInstance3D.new()
			s.mesh = meshes["L1_" + id]
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			s.visibility_range_end = RANGES[0][1]
			to.add_child(s)

static func gun_model(g: int) -> Node3D: # for loot on the ground
	prepare(null)
	var n := Node3D.new()
	_part(n, "g%d" % g, Color(0.30, 0.31, 0.29), Color(0.55, 0.34, 0.04), false)
	return n

func setup(look: int, id := 0, livery := -1) -> void:
	prepare(null)
	kind = look % 3
	body = BODIES[kind]
	if livery < 0: livery = id
	paint = PAINTS[livery % PAINTS.size()][0]
	accent = PAINTS[livery % PAINTS.size()][1]
	add_child(rig)
	rig.scale = Vector3.ONE * SCALE
	for n in ["pelvis", "chest", "head", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r"]:
		part[n] = Node3D.new()
		rig.add_child(part[n])
		_part(part[n], body.name + "_" + n, paint, accent)
	# every robot wears its own number
	_number(part.chest, id, body.tag - CHEST, PI, body.tag_size)
	_number(part.arm_r, id, body.tag2 - body.sh, PI / 2, body.tag2_size)
	rig.add_child(mount)
	for g in Rules.GUNS.size():
		var m := Node3D.new()
		_part(m, "g%d" % g, Color(0.30, 0.31, 0.29), accent)
		m.visible = false
		mount.add_child(m)
		guns.append(m)
	mount.add_child(muzzle)
	add_on = Loot.model(Rules.FIT)
	mount.add_child(add_on)
	can = Loot.model(Rules.FIT + 3)
	mount.add_child(can)
	flash.light_color = Color(1.0, 0.78, 0.5)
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
	sail = Kit.node(self, st.commit(), Vector3(0, 2.35, 0))
	var sm := StandardMaterial3D.new()
	sm.albedo_color = accent
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.emission_enabled = true
	sm.emission = accent
	sm.emission_energy_multiplier = 0.25
	sail.material_override = sm

func _number(to: Node3D, id: int, at: Vector3, turn: float, size: float) -> void:
	var t := TextMesh.new()
	t.text = "%02d" % (posmod(id, 100))
	t.font_size = 32
	t.pixel_size = size / 32.0
	t.depth = 0.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.063, 0.068) if paint.get_luminance() > 0.24 else Color(0.70, 0.69, 0.64)
	if to == part.arm_r: m.albedo_color = Color(0.06, 0.063, 0.068) if accent.get_luminance() > 0.24 else Color(0.70, 0.69, 0.64)
	m.roughness = 0.6
	t.material = m
	var mi := Kit.node(to, t, at)
	mi.rotation.y = turn
	mi.visibility_range_end = 30
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A scope brings distant robots close, so it must bring their detail along too.
func magnify(m: float) -> void:
	for mi: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		if mi.has_meta("lod"):
			mi.visibility_range_begin = RANGES[mi.get_meta("lod")][0] * m
			mi.visibility_range_end = RANGES[mi.get_meta("lod")][1] * m

func fired() -> void:
	flash.light_energy = 5
	kickback = 1.0

# Two-bone reach: bones rest along -Y, the hinge is X. Returns where the end really lands.
func _reach(up: String, lo: String, from: Vector3, to: Vector3, l1: float, l2: float, bend: Vector3) -> Vector3:
	var d := to - from
	var len := clampf(d.length(), 0.12, (l1 + l2) * 0.998)
	var dir := d.normalized()
	var c := (l1 * l1 + len * len - l2 * l2) / (2 * l1 * len)
	var side := (bend - dir * bend.dot(dir)).normalized()
	var mid := from + dir * l1 * c + side * l1 * sqrt(maxf(0, 1 - c * c))
	var tip := from + dir * len
	var hinge := dir.cross(side)
	if hinge.x < 0: hinge = -hinge
	for q in [[up, from, mid], [lo, mid, tip]]:
		var y: Vector3 = (q[1] - q[2]).normalized()
		var x := (hinge - y * hinge.dot(y)).normalized()
		(part[q[0]] as Node3D).transform = Transform3D(Basis(x, y, x.cross(y)), q[1])
	return tip

func show_state(vel: Vector3, facing: float, tilt: float, grounded: bool, gliding: bool, low: bool, gun: int, alive: bool, _depth: float, dt: float) -> void:
	var fits := maxi(gun, 0) / 16
	if gun >= 0: gun = gun % 16
	rotation.y = facing
	clock += dt
	var local := Basis(Vector3.UP, -facing) * vel
	var flat := Vector2(local.x, local.z)
	stride = stride.lerp(flat if grounded else Vector2.ZERO, 1 - exp(-dt * 12))
	var pace := stride.length()
	var go := minf(1, pace)
	var beat := int(phase / PI)
	run = lerpf(run, smoothstep(2.4, 6.6, pace), 1 - exp(-dt * 7))
	# share of each step a foot spends on the ground, how far it reaches, and so how fast the legs must turn over
	var duty := lerpf(0.60, 0.29, run)
	var reach := lerpf(0.30, 0.50, smoothstep(0.5, 4.0, pace))
	phase += dt * TAU * pace * duty / (2.0 * reach * SCALE * 1.12) * go
	if int(phase / PI) != beat and pace > 1.0 and grounded and alive: stepped.emit(pace, low)
	if doing == 2: climb_beat += vel.y * dt * 3.4
	pull = move_toward(pull, 1.0, dt * 2.2) if doing == 1 else 0.0
	low_amt = move_toward(low_amt, 1.0 if low else 0.0, dt * 6)
	air = move_toward(air, 0.0 if grounded or not alive or doing > 0 else 1.0, dt * 7)
	fall = move_toward(fall, 0.0 if alive else 1.0, dt * 2.2)
	kickback = move_toward(kickback, 0, dt * 9)
	lean = lerpf(lean, 1.0 if alive and pace > 5.8 else 0.0, 1 - exp(-dt * 8))
	sail.visible = gliding and alive
	var armed := alive and not gliding and gun >= 0
	var tip_over := fall * fall * (3 - 2 * fall)
	busy = move_toward(busy, 1.0 if doing > 0 and alive else 0.0, dt * 9)
	var push := flat - stride if grounded else Vector2.ZERO # speeding up or braking
	drive = drive.lerp(push.limit_length(4.0), 1 - exp(-dt * 10))
	var spin := angle_difference(was_facing, facing) / maxf(dt, 0.001)
	was_facing = facing
	swerve = lerpf(swerve, clampf(spin, -4, 4) * pace * 0.010, 1 - exp(-dt * 6))
	var cyc := fposmod(phase / TAU, 1.0)
	var onward := clampf(-stride.y / maxf(pace, 0.1), -1, 1) * go # 1 forwards, -1 backwards
	var on_foot := (1.0 - air) * (1.0 - tip_over)
	var sprint := lean # the last bit of effort at full speed
	# pelvis: sinks over the planted foot, floats between steps at a run; rides lower so the knees stay bent
	var bounce := -cos(2.0 * TAU * (cyc - duty * 0.5)) * lerpf(-0.012, 0.040, run) * sqrt(body.weight) * go
	var bob: float = (bounce + sin(clock * 1.7 + kind) * 0.006) * on_foot
	var crouch_in := run * 0.045 + sprint * 0.030
	var hips := Vector3(sin(phase) * -0.020 * body.weight * go, body.pelvis - 0.035 - crouch_in - low_amt * 0.465 + bob - tip_over * 0.86, low_amt * 0.10 + tip_over * 0.25)
	var travel := clampf(stride.x * 0.09, -0.4, 0.4)
	var tuck := (0.08 * run + 0.17 * sprint) * onward - drive.y * 0.045
	var pelvis := Transform3D(Basis.from_euler(Vector3(-tuck - low_amt * 0.20 + tip_over * 1.35, cos(phase) * lerpf(0.06, 0.17, run) * onward - travel, sin(phase) * 0.045 * run - swerve * 0.5 + drive.x * 0.03)), hips)
	part.pelvis.transform = pelvis
	# chest: bladed behind the gun, squarer when sprinting; shoulders turn against the hips
	var ready := (1.0 - lean) * (1.0 if armed else 0.0)
	var twist := lerpf(-0.18, -0.66, ready) if armed else 0.0
	var pump := armed and (gun == 0 or gun == 5) # light guns leave the other arm free to swing
	if armed: twist = lerpf(twist, 0.0 if pump else -0.30, sprint)
	var chest := Transform3D(Basis.from_euler(Vector3(-0.07 - (0.07 * run + 0.23 * sprint) * onward - tuck * 0.5 - low_amt * 0.14 + clampf(tilt, -0.7, 0.7) * 0.30 * ready + tip_over * 1.42 + (0.35 if gliding else 0.0) * -air - cos(2.0 * phase) * 0.018 * run, twist - cos(phase) * lerpf(0.08, 0.24, run) * onward * (1 - ready * 0.7), -stride.x * 0.012 - swerve - sin(phase) * 0.03 * run)), pelvis * (CHEST - Vector3(0, body.pelvis, 0)))
	part.chest.transform = chest
	var neck := chest * (HEAD - CHEST + Vector3(0, -0.026, 0))
	var gaze := Basis.from_euler(Vector3(clampf(tilt, -0.7, 0.7) * 0.9 - sprint * 0.06, sin(clock * 0.6 + kind * 2) * 0.10 * (1 - go), -swerve * 0.4)) if alive else chest.basis
	part.head.transform = Transform3D(gaze, neck)
	var dir := stride.normalized() if pace > 0.1 else Vector2.ZERO
	for i in 2:
		var side: float = [-1.0, 1.0][i]
		var s: String = ["_l", "_r"][i]
		var ph := fposmod(cyc + i * 0.5, 1.0)
		var along := 0.0 # ahead of the hip, along the way it is going
		var lift := 0.0
		var toe := 0.0 # negative points the toes down
		if ph < duty: # planted: sweeps straight back, rolling from heel to toe
			var u := ph / duty
			along = reach * (1.0 - 2.0 * u)
			var roll := smoothstep(0.55, 1.0, u)
			toe = lerpf(0.22, 0.0, smoothstep(0.0, 0.22, u)) - roll * lerpf(0.45, 0.75, run)
			lift = roll * lerpf(0.05, 0.10, run)
		else: # swinging: heel kicks up behind, knee drives through, foot reaches out
			var w := (ph - duty) / (1.0 - duty)
			along = lerpf(-reach, reach, smoothstep(0.0, 1.0, w)) - sin(w * PI) * 0.10 * run
			var kick := sin(PI * pow(w, 0.72))
			lift = lerpf(lerpf(0.05, 0.10, run), 0.0, w) + kick * lerpf(0.07, 0.30 + 0.08 * sprint, run)
			toe = lerpf(-lerpf(0.45, 0.75, run), 0.22, smoothstep(0.0, 0.9, w)) - kick * 0.65 * run * (1.0 - w)
		toe *= onward
		var stand := Vector3(side * lerpf(body.stance, body.stance * 0.62, run * absf(onward)), 0, (-0.10 if i == 0 else 0.10) * (1 - go) + 0.16 * side * low_amt)
		var foot := stand + Vector3(dir.x * along, lift, dir.y * along) * go
		foot.z += 0.05 * sprint # the body leads, the feet push from behind
		toe *= go
		foot = foot.lerp(Vector3(side * 0.15, 0.26 + side * 0.08, 0.42 if gliding else 0.14 * side), air)
		toe = lerpf(toe, -0.55, air)
		if busy > 0: # knees up in turn, soles against the wall
			var step := sin(climb_beat + i * PI) if doing == 2 else (0.9 if i == 0 else -0.2)
			foot = foot.lerp(Vector3(side * 0.17, 0.32 + step * 0.20, -0.20 - step * 0.05), busy)
			toe = lerpf(toe, 0.15, busy)
		foot = foot.lerp(Vector3(side * 0.24, 0.02, -0.62 + 0.06 * side), tip_over)
		toe += tip_over * 0.7
		var hip := pelvis * Vector3(side * body.hx, 0, 0)
		var ankle := _reach("thigh" + s, "shin" + s, hip, foot + Vector3(0, body.ankle, 0), body.thigh, body.shin, Vector3(side * 0.22 * (1.0 - run * 0.7), 0.0 + tip_over * 1.4, -1))
		part["foot" + s].transform = Transform3D(Basis.from_euler(Vector3(toe, -side * 0.20 * (1 - go), 0)), ankle)
	# gun: butt in front of the right shoulder, level with the aim; held across the body at a sprint
	var hold_at := Vector3(0.135, 1.425, -0.440 + (0.05 if gun == 0 else 0.0) * -1.6)
	var aim := Transform3D(Basis.from_euler(Vector3(tilt + kickback * 0.05, 0, 0)), Vector3(0, 1.50, 0)) * Transform3D(Basis.IDENTITY, hold_at - Vector3(0, 1.50, 0) + Vector3(0, 0, kickback * 0.045))
	aim.origin += hips - Vector3(0, body.pelvis - 0.035, 0) + Vector3(0, -low_amt * 0.05, -low_amt * 0.06)
	var beat_y := -cos(2.0 * TAU * (cyc - duty * 0.5) - 0.6) * 0.022 # the load lags a little behind the body
	var carry := Transform3D(Basis.from_euler(Vector3(-0.42 + beat_y * 1.5, 0.80 + cos(phase) * 0.10, 0.16)), chest * (Vector3(0.15 + cos(phase) * 0.035, 1.17 + beat_y, -0.32 - cos(phase) * 0.02) - CHEST))
	if pump: carry = Transform3D(Basis.from_euler(Vector3(0.10 - cos(phase) * 0.55, 0.12, 0.0)), chest * (Vector3(body.sh.x - 0.04, 1.20 + absf(cos(phase)) * 0.07, -0.13 - cos(phase) * 0.23) - CHEST))
	mount.transform = aim.interpolate_with(carry, lean)
	mount.visible = armed and doing == 0
	var right := mount.transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.030, -0.015, 0.112))
	var fore: Vector3 = FORES[maxi(gun, 0)]
	var left := mount.transform * Transform3D(Basis(Vector3.BACK, PI / 2), fore + Vector3(-0.075, -0.034, 0))
	if not armed:
		var up := 1.0 if gliding else 0.0
		var hang := chest * Transform3D(Basis.IDENTITY, -CHEST)
		right = hang * Transform3D(Basis(Vector3.BACK, PI * 0.92 * up), Vector3(body.sh.x + 0.095, 1.02, 0.02).lerp(Vector3(0.50, 2.08, -0.08), up))
		left = hang * Transform3D(Basis(Vector3.BACK, -PI * 0.92 * up), Vector3(-body.sh.x - 0.095, 1.02, 0.02).lerp(Vector3(-0.50, 2.08, -0.08), up))
		if not alive:
			right.origin = right.origin.lerp(Vector3(0.66, 0.10, 0.55), tip_over)
			left.origin = left.origin.lerp(Vector3(-0.62, 0.10, 0.85), tip_over)
	if pump and sprint > 0.01 and doing == 0: # free arm: elbow bent, hand from hip to chest
		var c := -cos(phase)
		var swing := Transform3D(chest.basis * Basis(Vector3.RIGHT, 0.9 - c * 0.5) * Basis(Vector3.UP, -0.2), chest * (Vector3(-body.sh.x + 0.03, 1.16 + maxf(-c, 0.0) * 0.15, -0.10 + c * 0.27) - CHEST))
		left = left.interpolate_with(swing, sprint)
	if busy > 0: # hands on the edge, or one over the other up a ladder
		for i in 2:
			var side: float = [-1.0, 1.0][i]
			var up := sin(climb_beat + i * PI) if doing == 2 else 0.0
			var grip := Transform3D(Basis(Vector3.RIGHT, PI * 0.95), Vector3(side * 0.20, clampf(1.95 + up * 0.22 - pull * 1.15, 0.75, 2.2), -0.40))
			if i == 0: left = left.interpolate_with(grip, busy)
			else: right = right.interpolate_with(grip, busy)
	for q in [["_r", right, 1.0], ["_l", left, -1.0]]:
		var sh := chest * (Vector3(body.sh.x * q[2], body.sh.y, body.sh.z) - CHEST)
		var hand: Transform3D = q[1]
		hand.origin = _reach("arm" + q[0], "fore" + q[0], sh, hand.origin, body.arm, body.arm, Vector3(0.75 * q[2], -1, 0.35))
		part["hand" + q[0]].transform = hand
	var both := gun + fits * 16 if gun >= 0 else -1
	if both != shown_gun:
		for i in guns.size(): guns[i].visible = i == gun
		shown_gun = both
		if gun >= 0:
			muzzle.position = MUZZLES[gun]
			add_on.visible = fits & Rules.SCOPE != 0
			add_on.position = Vector3(0, [0.125, 0.15, 0.20, 0.15, 0.15, 0.135, 0.165][gun], -0.02)
			can.visible = fits & Rules.QUIET != 0
			can.position = muzzle.position + Vector3(0, 0, -0.07)
			if can.visible: muzzle.position.z -= 0.17
	flash.light_energy = move_toward(flash.light_energy, 0, dt * 60)
