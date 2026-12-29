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
const MUZZLES := [Vector3(0, 0.080, -0.22), Vector3(0, 0.096, -0.51), Vector3(0, 0.090, -0.60), Vector3(0, 0.085, -0.81), Vector3(0, 0.086, -1.02), Vector3(0, 0.082, -0.36), Vector3(0, 0.090, -0.80), Vector3(0, 0.088, -0.75), Vector3(0, 0.084, -0.69), Vector3(0, 0.088, -0.71), Vector3(0, 0.080, -0.285), Vector3(0, 0.112, -0.575)]
const FORES := [Vector3(0, -0.02, -0.02), Vector3(0, 0.020, -0.25), Vector3(0, 0.055, -0.30), Vector3(0, 0.045, -0.27), Vector3(0, 0.050, -0.28), Vector3(0, 0.010, -0.19), Vector3(0, 0.040, -0.30), Vector3(0, 0.025, -0.33), Vector3(0, -0.005, -0.30), Vector3(0, 0.044, -0.32), Vector3(0, 0.0, -0.155), Vector3(0, 0.028, -0.345)] # underside of each handguard
# body paint and accent; every livery stays muted so robots sit in the world
const PAINTS := [ # paint, accent, finish (see longshore.gdshader), name; the first six are free, the rest are earned, see Record
	[Color(0.46, 0.48, 0.45), Color(0.86, 0.50, 0.02), 0, "Dock grey"], [Color(0.60, 0.40, 0.15), Color(0.48, 0.08, 0.04), 0, "Sand"], [Color(0.13, 0.14, 0.16), Color(0.74, 0.72, 0.62), 0, "Coal"], [Color(0.55, 0.10, 0.045), Color(0.72, 0.69, 0.58), 0, "Oxide red"], [Color(0.09, 0.31, 0.39), Color(0.90, 0.38, 0.05), 0, "Harbour blue"], [Color(0.68, 0.65, 0.55), Color(0.07, 0.34, 0.42), 0, "Bone"],
	[Color(0.88, 0.56, 0.02), Color(0.02, 0.02, 0.022), 1, "Taxi"], [Color(0.07, 0.072, 0.08), Color(0.95, 0.52, 0.02), 2, "Mind your step"], [Color(0.78, 0.24, 0.38), Color(0.92, 0.86, 0.70), 0, "Pink lemonade"], [Color(0.78, 0.80, 0.76), Color(0.03, 0.22, 0.42), 3, "Subway"],
	[Color(0.34, 0.38, 0.20), Color(0.52, 0.40, 0.22), 4, "Park ranger"], [Color(0.82, 0.84, 0.86), Color(0.10, 0.45, 0.75), 5, "Chrome"], [Color(0.05, 0.05, 0.055), Color(0.70, 0.05, 0.04), 6, "Race day"], [Color(1.0, 0.62, 0.16), Color(0.92, 0.90, 0.84), 5, "Solid gold"]]
const GILT := Color(1.0, 0.60, 0.10)
const STOUT := {"thigh": 1.24, "shin": 1.20, "arm": 1.20, "fore": 1.18, "foot": 1.14, "pelvis": 1.14, "chest": 1.05, "head": 1.07} # thicker than the models were drawn, so they carry at a distance; lengths stay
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
var sail := Chute.new()
var kind := 0
var body: Dictionary = BODIES[0]
var phase := 0.0
var stride := Vector2.ZERO
var low_amt := 0.0
var air := 0.0
var fall := 0.0
var lean := 0.0
var gun_back := Vector2.ZERO # recoil, each [how far, how fast] on a spring: the gun into the shoulder, its muzzle up,
var gun_up := Vector2.ZERO
var gun_side := Vector2.ZERO # sideways,
var rock := Vector2.ZERO # and the body behind it rocked back
var brace := 0.0 # leans into a long burst
var bracing := 0.0
var jar := Vector3.ZERO # knocked about by a hit: a turn of the chest, and how fast it turns
var jar_v := Vector3.ZERO
var nod := Vector3.ZERO # the head on its own, when that is what was hit
var nod_v := Vector3.ZERO
var shoved := Vector3.ZERO # the whole body pushed off its line (metres), feet planted
var shoved_v := Vector3.ZERO
var dents: Array = [] # [mark, heat]
const DENTS := 14
static var solid := {} # mesh -> TriangleMesh, to find where on the plating a round lands
static var dent_skin: ShaderMaterial
var rack: Node3D # the rockets in the back
var lids: Array[Node3D] = []
var rack_out := 0.0
var rack_for := 0.0 # stays out this long
var guard: Node3D # the shield, and its wings
var wings: Array[Node3D] = []
var folded: Node3D # the same thing packed away on the forearm
var guarding := false
var glance := 0.0 # the head turned aside to look around
var guard_out := 0.0
var gliding_now := false
var guard_give := Vector2.ZERO # pushed back by what it stops
var heat := 0.0 # of the barrel, see Shots
var clock := 0.0
var run := 0.0
var drive := Vector2.ZERO
var swerve := 0.0
var was_facing := 0.0
var doing := 0 # 1 pulling up over something, 2 on a ladder, 3 at the wheel of a car
var sit := 0.0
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
	dent_skin = ShaderMaterial.new()
	dent_skin.shader = load("res://world/shaders/dent.gdshader")
	for q in BODIES: for n in ["pelvis", "chest", "head", "thigh_l", "shin_l", "arm_l", "fore_l", "thigh_r", "shin_r", "arm_r", "fore_r"]: _solid(meshes.get("L1_%s_%s" % [q.name, n]))

static func _solid(m: Mesh) -> TriangleMesh:
	if m != null and not solid.has(m): solid[m] = m.generate_triangle_mesh()
	return solid.get(m)

# One moving part in all its detail levels. Close up, the middle level casts the shadow.
static func _part(to: Node3D, id: String, body: Color, trim: Color, lods := true) -> void:
	var fat: float = STOUT.get(id.get_slice("_", 1), 1.0) * (1.10 if id.begins_with("lantern_") and id.get_slice("_", 1) in ["thigh", "shin", "arm", "fore"] else 1.0)
	for l in 3:
		var m: Mesh = meshes.get("L%d_%s" % [l, id])
		if m == null or (not lods and l != 1): continue
		var mi := MeshInstance3D.new()
		mi.mesh = m
		mi.scale = Vector3(fat, 1.0, fat)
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
			s.scale = Vector3(fat, 1.0, fat)
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			s.visibility_range_end = RANGES[0][1]
			to.add_child(s)

static func gun_model(g: int) -> Node3D: # for loot on the ground
	prepare(null)
	var n := Node3D.new()
	_part(n, "g%d" % g, Color(0.30, 0.31, 0.29), Color(0.55, 0.34, 0.04), false)
	return n

# Golden plating: everybody can see who took it
var gilt := false
func gild(on: bool) -> void:
	if on == gilt: return
	gilt = on
	for mi: GeometryInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override == skin and not mount.is_ancestor_of(mi):
			mi.set_instance_shader_parameter("accent", GILT if on else accent)
			mi.set_instance_shader_parameter("finish", 5.0 if on else finish)
			mi.set_instance_shader_parameter("paint", paint.lerp(Color(0.95, 0.55, 0.12), 0.72) if on else paint)

var finish := 0.0
func repaint(c: Color, trim: Color) -> void:
	paint = c
	accent = trim
	sail.tint(trim)
	for mi: GeometryInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override == skin:
			mi.set_instance_shader_parameter("paint", c)
			mi.set_instance_shader_parameter("accent", trim)

func setup(look: int, id := 0, livery := -1, soldier := true) -> void:
	prepare(null)
	kind = look % 3
	body = BODIES[kind]
	if livery < 0: livery = id
	var coat: Array = PAINTS[livery % PAINTS.size()]
	paint = coat[0]
	accent = coat[1]
	finish = coat[2]
	add_child(rig)
	rig.scale = Vector3.ONE * SCALE
	rig.add_child(sail)
	sail.tint(accent)
	for n in ["pelvis", "chest", "head", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r", "arm_l", "fore_l", "hand_l", "arm_r", "fore_r", "hand_r"]:
		part[n] = Node3D.new()
		rig.add_child(part[n])
		_part(part[n], body.name + "_" + n, paint, accent)
	_outfit(soldier)
	if finish > 0.0: for mi: GeometryInstance3D in rig.find_children("*", "MeshInstance3D", true, false): if mi.material_override == skin: mi.set_instance_shader_parameter("finish", finish)
	# every robot wears its own number
	if not soldier: # townsfolk carry neither numbers nor guns
		return
	_number(part.chest, id, body.tag - CHEST, PI, body.tag_size)
	_number(part.chest, id, Vector3(-0.10 * [1.0, 0.80, 1.28][kind], 0.343, [0.215, 0.165, 0.275][kind] + 0.0955), 0.0, 0.062, true)
	_gadgetry()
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

# Plain solids joined into one mesh wearing the robot's own paint. pieces: [mesh, material number of longshore.gdshader, place, turn in degrees]
static func _forge(key: String, pieces: Array) -> ArrayMesh:
	if meshes.has(key): return meshes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in pieces:
		var src: Array = (p[0] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
		var nm: PackedVector3Array = src[Mesh.ARRAY_NORMAL]
		var t := Transform3D(Basis.from_euler((p[3] if p.size() > 3 else Vector3.ZERO) * PI / 180.0), p[2])
		for i in src[Mesh.ARRAY_INDEX]:
			var n := nm[i]
			var edge := 1.0 - maxf(absf(n.x), maxf(absf(n.y), absf(n.z)))
			st.set_color(Color(clampf(edge * 2.2, 0, 1), p[1] / 16.0, 0))
			st.set_normal(t.basis * n)
			st.add_vertex(t * v[i])
	meshes[key] = st.commit()
	return meshes[key]

# What makes them carry at a distance: a full waist, a pack with lamps and an aerial, knee guards, a heavier brow
func _outfit(soldier: bool) -> void:
	var w: float = [1.0, 0.80, 1.28][kind]
	var back: float = [0.215, 0.165, 0.275][kind] # behind the middle of the chest
	var b := Kit.block
	var things := [["chest", "waist", [[Kit.tube(0.125 * w, 0.145 * w, 0.30, 18), 5, Vector3(0, -0.10, 0.0)], [Kit.tube(0.150 * w, 0.150 * w, 0.035, 18), 2, Vector3(0, -0.02, 0)], [Kit.tube(0.155 * w, 0.155 * w, 0.035, 18), 2, Vector3(0, -0.10, 0)], [Kit.tube(0.162 * w, 0.162 * w, 0.035, 18), 2, Vector3(0, -0.18, 0)], [b.call(Vector3(0.13, 0.20, 0.05) * w, 0.015), 0, Vector3(0, -0.10, -0.145 * w)]]]]
	for s in ["_l", "_r"]:
		var side := -1.0 if s == "_l" else 1.0
		things.append(["shin" + s, "knee", [[b.call(Vector3(0.135 * w, 0.17, 0.07), 0.025), 1, Vector3(0, -0.02, -0.085 * w), Vector3(-6, 0, 0)], [b.call(Vector3(0.10 * w, 0.05, 0.05), 0.015), 2, Vector3(0, -0.125, -0.085 * w)]]])
		if soldier: things.append(["arm" + s, "cap" + s, [[b.call(Vector3(0.10, 0.20, 0.23) * lerpf(w, 1.0, 0.4), 0.035), 0, Vector3(side * 0.105 * w, -0.015, 0), Vector3(0, 0, side * 14)], [b.call(Vector3(0.04, 0.045, 0.235) * lerpf(w, 1.0, 0.4), 0.012), 1, Vector3(side * 0.150 * w, -0.085, 0), Vector3(0, 0, side * 14)]]])
	if soldier:
		things.append(["chest", "pack", [[b.call(Vector3(0.38 * w, 0.40, 0.17), 0.045), 0, Vector3(0, 0.26, back)], [b.call(Vector3(0.40 * w, 0.075, 0.18), 0.02), 1, Vector3(0, 0.345, back + 0.004)], [b.call(Vector3(0.20 * w, 0.16, 0.05), 0.02), 2, Vector3(0, 0.20, back + 0.085)],
			[b.call(Vector3(0.16 * w, 0.022, 0.02), 0.006), 11, Vector3(0, 0.235, back + 0.110)], [b.call(Vector3(0.16 * w, 0.022, 0.02), 0.006), 11, Vector3(0, 0.185, back + 0.110)],
			[Kit.tube(0.055, 0.055, 0.36, 14), 3, Vector3(-0.235 * w, 0.24, back)], [Kit.tube(0.055, 0.055, 0.36, 14), 3, Vector3(0.235 * w, 0.24, back)], [Kit.tube(0.060, 0.060, 0.05, 14), 1, Vector3(-0.235 * w, 0.36, back)], [Kit.tube(0.060, 0.060, 0.05, 14), 1, Vector3(0.235 * w, 0.36, back)],
			[Kit.tube(0.006, 0.010, 0.30, 6), 2, Vector3(0.15 * w, 0.58, back), Vector3(8, 0, 0)], [b.call(Vector3(0.006, 0.085, 0.17), 0.003), 1, Vector3(0.15 * w, 0.68, back + 0.105), Vector3(8, 0, 0)]]])
	for q in things:
		var mi := MeshInstance3D.new()
		mi.mesh = _forge("gear_%d_%s" % [kind, q[1]], q[2])
		mi.material_override = skin
		mi.set_instance_shader_parameter("paint", paint)
		mi.set_instance_shader_parameter("accent", accent)
		mi.visibility_range_end = 160.0
		(part[q[0]] as Node3D).add_child(mi)

# What folds out of a robot: rockets from the back, a shield from the left arm
func _gadgetry() -> void:
	var w: float = [1.0, 0.80, 1.28][kind]
	var back: float = [0.215, 0.165, 0.275][kind]
	var b := Kit.block
	var plate := func(to: Node3D, key: String, bits: Array) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = _forge("gear_%d_%s" % [kind, key], bits)
		mi.material_override = skin
		mi.set_instance_shader_parameter("paint", paint)
		mi.set_instance_shader_parameter("accent", accent)
		mi.visibility_range_end = 160.0
		to.add_child(mi)
		return mi
	rack = Node3D.new()
	part.chest.add_child(rack)
	var box := [[b.call(Vector3(0.31 * w, 0.22, 0.145), 0.018), 0, Vector3.ZERO], [b.call(Vector3(0.325 * w, 0.03, 0.155), 0.008), 1, Vector3(0, 0.05, 0)], [b.call(Vector3(0.10, 0.20, 0.06), 0.01), 3, Vector3(0, -0.19, 0)]]
	for i in 4:
		var x := (i - 1.5) * 0.072 * w
		box.append([Kit.tube(0.030 * w, 0.030 * w, 0.012, 16), 2, Vector3(x, 0.112, 0)])
		box.append([Kit.tube(0.024 * w, 0.024 * w, 0.014, 16), 5, Vector3(x, 0.114, 0)])
		box.append([Kit.tube(0.004, 0.019 * w, 0.030, 12), 10, Vector3(x, 0.126, 0)])
	plate.call(rack, "rack", box)
	rack.visible = false
	for s in [-1.0, 1.0]: # the top of the pack opens like a cupboard
		var lid := Node3D.new()
		part.chest.add_child(lid)
		lid.position = Vector3(s * 0.185 * w, 0.462, back)
		plate.call(lid, "lid%d" % s, [[b.call(Vector3(0.182 * w, 0.016, 0.158), 0.006), 1, Vector3(-s * 0.092 * w, 0.004, 0)]])
		lids.append(lid)
	guard = Node3D.new()
	rig.add_child(guard)
	plate.call(guard, "guard", [[b.call(Vector3(0.44, 0.80, 0.030), 0.012), 0, Vector3(0, -0.02, 0)], [b.call(Vector3(0.40, 0.34, 0.030), 0.012), 0, Vector3(0, 0.47, 0.012), Vector3(6, 0, 0)], [b.call(Vector3(0.40, 0.045, 0.012), 0.004), 1, Vector3(0, 0.335, -0.018)],
		[b.call(Vector3(0.26, 0.050, 0.036), 0.006), 6, Vector3(0, 0.50, 0.010), Vector3(6, 0, 0)], [b.call(Vector3(0.30, 0.09, 0.020), 0.008), 2, Vector3(0, -0.33, -0.016)], [b.call(Vector3(0.05, 0.60, 0.014), 0.005), 2, Vector3(0, -0.02, -0.018)], [b.call(Vector3(0.10, 0.16, 0.05), 0.012), 3, Vector3(0, 0.09, 0.035)], [b.call(Vector3(0.12, 0.018, 0.012), 0.004), 11, Vector3(0, 0.27, -0.020)]])
	for s in [-1.0, 1.0]:
		var wing := Node3D.new()
		guard.add_child(wing)
		wing.position = Vector3(s * 0.222, 0, 0)
		plate.call(wing, "wing%d" % s, [[b.call(Vector3(0.31, 0.74, 0.024), 0.010), 0, Vector3(s * 0.155, -0.03, 0)], [b.call(Vector3(0.27, 0.26, 0.024), 0.010), 0, Vector3(s * 0.135, 0.44, 0.012), Vector3(6, 0, 0)], [b.call(Vector3(0.026, 0.66, 0.034), 0.006), 1, Vector3(s * 0.296, -0.03, 0)], [b.call(Vector3(0.020, 0.10, 0.030), 0.005), 11, Vector3(s * 0.262, 0.42, 0.016)], [Kit.tube(0.014, 0.014, 0.62, 10), 3, Vector3(0, -0.02, 0.004)]])
		wings.append(wing)
	guard.visible = false
	folded = Node3D.new()
	part.fore_l.add_child(folded)
	plate.call(folded, "folded", [[b.call(Vector3(0.036, 0.25, 0.150), 0.010), 0, Vector3(-0.082 * lerpf(w, 1.0, 0.4), -0.15, 0)], [b.call(Vector3(0.020, 0.23, 0.130), 0.008), 2, Vector3(-0.106 * lerpf(w, 1.0, 0.4), -0.15, 0)], [b.call(Vector3(0.016, 0.21, 0.030), 0.005), 1, Vector3(-0.117 * lerpf(w, 1.0, 0.4), -0.15, 0)]])

func _gadgets(gliding: bool, alive: bool, dt: float) -> void:
	gliding_now = gliding
	if rack == null: return
	rack_for = maxf(0.0, rack_for - dt)
	rack_out = move_toward(rack_out, 1.0 if rack_for > 0 and alive and not gliding else 0.0, dt * (7.0 if rack_for > 0 else 3.0))
	var back: float = [0.215, 0.165, 0.275][kind]
	var up := smoothstep(0.25, 1.0, rack_out)
	rack.visible = rack_out > 0.05
	rack.transform = Transform3D(Basis(Vector3.RIGHT, -0.95 * smoothstep(0.55, 1.0, rack_out)), Vector3(0, lerpf(0.30, 0.70, up), back))
	for i in 2: lids[i].rotation.z = [1.0, -1.0][i] * 2.0 * smoothstep(0.0, 0.4, rack_out)
	guard_out = move_toward(guard_out, 1.0 if guarding and alive else 0.0, dt * 6.5)
	guard.visible = guard_out > 0.05
	folded.visible = not guard.visible

func _number(to: Node3D, id: int, at: Vector3, turn: float, size: float, on_band := false) -> void:
	var t := TextMesh.new()
	t.text = "%02d" % (posmod(id, 100))
	t.font_size = 32
	t.pixel_size = size / 32.0
	t.depth = 0.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.06, 0.063, 0.068) if paint.get_luminance() > 0.24 else Color(0.70, 0.69, 0.64)
	if on_band: m.albedo_color = Color(0.06, 0.063, 0.068) if accent.get_luminance() > 0.24 else Color(0.70, 0.69, 0.64)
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

# How hard a gun shoves, 0 to 1: Magpie 0.32, Anvil 0.58, Scatterbell 0.89, Needle 1
static func shove(gun: Dictionary) -> float: return clampf(sqrt(gun.kick / 4.0), 0.0, 1.0)

# Hit by a round flying along dir: the chest jerks away from it
# at: about where. Returns [where on the plating, which way that faces], or nothing if it only grazed the outline.
func struck(dir: Vector3, hard: float, at := Vector3.INF) -> Array:
	var turn := global_basis.orthonormalized().inverse()
	var local := turn * dir
	var arm := turn * (at - global_position) if at.is_finite() else Vector3(randf_range(-0.2, 0.2), 1.2, 0.0) # where it catches the body
	var side := clampf(arm.x * 3.5, -1.0, 1.0)
	var give := 1.0 / sqrt(body.weight)
	var much := (1.5 + 3.8 * hard) * give
	jar_v = (jar_v + (Vector3.UP.cross(local) * clampf((arm.y - 0.5) * 1.2, 0.15, 1.0) + Vector3.UP * (-side * local.z * 0.9 + randf_range(-0.15, 0.15))) * much).limit_length(7.0)
	if arm.y > 1.38: nod_v = (nod_v + (Vector3.UP.cross(local) + Vector3.UP * randf_range(-0.6, 0.6)) * (3.0 + 5.0 * hard) * give).limit_length(9.0)
	shoved_v = (shoved_v + (Vector3(local.x, 0, local.z) * (0.30 + 0.75 * hard) + Vector3.DOWN * (0.25 + 0.45 * hard) * (1.0 if arm.y < 0.8 else 0.35)) * give).limit_length(1.5)
	gun_side.y += side * (0.5 + 1.2 * hard) * give + randf_range(-0.25, 0.25)
	gun_up.y += (0.35 + 0.9 * hard) * give
	return _dent(at, dir, hard) if at.is_finite() else []

# The shield takes a knock
func parried(hard: float) -> void:
	guard_give.y += 0.5 + 1.3 * hard
	rock.y += 0.25 + 0.8 * hard

func _dent(at: Vector3, dir: Vector3, hard: float) -> Array:
	var best: Array = []
	var near := INF
	var from := at - dir * 0.7
	var to := at + dir * 1.0
	var plates: Array = []
	if guard_out > 0.6: for n in [guard] + wings: plates.append(n.get_child(0))
	else: for n in part: for c in (part[n] as Node3D).get_children(): if c is MeshInstance3D and c.get_meta("lod", -1) == 1: plates.append(c)
	for mi: MeshInstance3D in plates:
		var tm := _solid(mi.mesh)
		if tm == null: continue
		var into := mi.global_transform.affine_inverse()
		var hit: Dictionary = tm.intersect_segment(into * from, into * to)
		if hit.is_empty(): continue
		var p: Vector3 = mi.global_transform * (hit.position as Vector3)
		if p.distance_squared_to(from) >= near: continue
		near = p.distance_squared_to(from)
		var n: Vector3 = ((mi.global_basis.inverse().transposed()) * (hit.normal as Vector3)).normalized()
		best = [p, n if n.dot(dir) < 0.0 else -n, mi]
	if best.is_empty(): return []
	var q := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2.ONE * (randf_range(0.045, 0.060) + 0.055 * hard)
	q.mesh = card
	q.material_override = dent_skin
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	q.visibility_range_end = 45.0
	q.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	q.set_instance_shader_parameter("seed", randf() * 40.0)
	(best[2] as Node3D).get_parent().add_child(q)
	var up := Vector3.UP if absf(best[1].y) < 0.9 else Vector3.RIGHT
	q.global_transform = Transform3D(Basis.looking_at(-best[1], up), best[0] + best[1] * 0.006)
	dents.append([q, 1.0])
	if dents.size() > DENTS: dents.pop_front()[0].queue_free()
	return best

static func _spring(q: Vector2, stiff: float, damp: float, dt: float) -> Vector2:
	for i in 3:
		q.y += (-q.x * stiff - q.y * damp) * dt / 3.0
		q.x += q.y * dt / 3.0
	return q

func fired(gun: Dictionary) -> void:
	var p := shove(gun)
	var give: float = 1.0 / sqrt(body.weight) # the light robot is thrown about more than the heavy one
	flash.light_energy = (4.0 + 9.0 * p) * lerpf(0.25, 1.0, gun.loud)
	gun_back.y += 2.3 + 5.4 * p * p # metres a second
	gun_up.y += (1.7 + 8.6 * p * p) * lerpf(1.0, give, 0.5)
	gun_side.y += randf_range(-1.0, 1.0) * (1.3 + 1.8 * p)
	rock.y += (1.0 + 6.0 * p * p) * give
	bracing = 1.0 if gun.auto else 0.0
	heat = minf(heat + 0.05 + 0.5 * p * p, 1.6)
	hot = 1.4
	ready_amt = maxf(ready_amt, 0.75)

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

const MOVES := "res://assets/motion/human.res"
const ARM_DOWN := [Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))] # hanging arm to T-pose, left and right
static var moves: Motion
var pose := Motion.Pose.new()
var mix_a := Motion.Pose.new()
var stride_u := 0.0 # where in the stride, 0 to 1: left foot lands at 0, right at a half
var hips_yaw := 0.0 # the legs go where the feet go, the chest looks where the gun looks
var backwards := false
var shuffle := 0.0 # small steps while turning on the spot
var turning_feet := false
var aiming := true # gun up; otherwise it hangs in a relaxed hold
var ready_amt := 1.0
var hot := 0.0 # keeps the gun up a moment after a shot
var dropping := 0.0 # fastest fall of this jump
var land_t := 99.0
var land_len := 0.4
var land_deep := 0.0
var lived := 0.0
var idle_clip := "Idle"
var heft := 2 # which of Rules.WEIGHTS; the last one is the light way of running, straight from the clips
var gait := Stride.new()
var amble := 0.0 # how much a walk borrows from the clips: hips, rise and fall, the leg swinging through
var trudge := 0.0 # how much of the heavy gait is showing
var was_at := Vector3.INF
var treadmill := false # for tests: the robot stays put and the ground moves
var act := "" # for townsfolk: a clip to play instead of standing
signal landed(force: float)
signal leapt # off the ground by its own legs
signal heaved(on_top: bool) # got hold of an edge, then got onto it
var haul := 0.0 # how far through a climb, 0 to 1
var ledge_up := 1.4 # how far above the feet the edge still is, metres
var was_hauling := false
var settle := 0.0 # still straightening up after a climb
var was_down := true
var rising := 0.0 # upward speed, for the legs in the air

# How deep into the knees a landing goes, 0 to 1, over its length
static func squat(u: float) -> float:
	if u >= 1.0: return 0.0
	if u < 0.13: return sin(u / 0.13 * PI / 2)
	if u < 0.42: return 1.0 - 0.06 * sin((u - 0.13) / 0.29 * PI)
	return 1.0 - smoothstep(0.42, 1.0, u)

func show_state(vel: Vector3, facing: float, tilt: float, grounded: bool, gliding: bool, low: bool, gun: int, alive: bool, _depth: float, dt: float) -> void:
	if moves == null: moves = load(MOVES)
	var fits := maxi(gun, 0) / 16
	if gun >= 0: gun = gun % 16
	var spin := angle_difference(was_facing, facing)
	was_facing = facing
	rotation.y = facing
	clock += dt
	var local := Basis(Vector3.UP, -facing) * vel
	var flat := Vector2(local.x, local.z)
	var before := stride
	stride = stride.lerp(flat if grounded else Vector2.ZERO, 1 - exp(-dt * 13))
	var pace := stride.length()
	run = lerpf(run, smoothstep(2.4, 6.6, pace), 1 - exp(-dt * 7))
	if doing == 2: climb_beat += vel.y * dt * 3.4
	pull = haul if doing == 1 else 0.0
	if (doing == 1) != was_hauling:
		was_hauling = doing == 1
		if visible: heaved.emit(not was_hauling)
		if not was_hauling: settle = 1.0
	settle = move_toward(settle, 0.0, dt * 3.2)
	rising = lerpf(rising, vel.y, 1 - exp(-dt * 20))
	if was_down and not grounded and vel.y > 3.0 and doing == 0 and alive and visible: leapt.emit()
	was_down = grounded
	low_amt = lerpf(low_amt, 1.0 if (low and land_t > land_len) or doing == 3 else 0.0, 1 - exp(-dt * 11))
	sit = 1.0 if doing == 3 and alive else 0.0
	air = move_toward(air, 0.0 if grounded or not alive or doing > 0 else 1.0, dt * (12.0 if grounded else 5.0))
	fall = move_toward(fall, 0.0 if alive else 1.0, dt * 8)
	lived = 0.0 if alive else lived + dt
	gun_back = _spring(gun_back, 620.0, 30.0, dt)
	gun_up = _spring(gun_up, 330.0, 20.0, dt)
	gun_side = _spring(gun_side, 420.0, 18.0, dt)
	rock = _spring(rock, 210.0, 17.0, dt)
	for i in 3:
		jar_v += (-jar * 260.0 - jar_v * 15.0) * dt / 3.0
		jar += jar_v * dt / 3.0
		nod_v += (-nod * 230.0 - nod_v * 14.0) * dt / 3.0
		nod += nod_v * dt / 3.0
		shoved_v += (-shoved * 190.0 - shoved_v * 17.0) * dt / 3.0
		shoved += shoved_v * dt / 3.0
	guard_give = _spring(guard_give, 380.0, 22.0, dt)
	for d in dents:
		if d[1] <= 0.0: continue
		d[1] = maxf(0.0, d[1] - dt * 1.3)
		d[0].set_instance_shader_parameter("heat", d[1])
	_gadgets(gliding, alive, dt)
	brace = move_toward(brace, bracing if hot > 1.1 and alive else 0.0, dt * (7.0 if hot > 1.1 else 2.5))
	heat = maxf(0.0, heat - dt * 0.35)
	hot = maxf(0, hot - dt)
	var top: Dictionary = Rules.GAIT
	lean = lerpf(lean, 1.0 if alive and pace > lerpf(top.walk, top.run, 0.5) and not low else 0.0, 1 - exp(-dt * 6))
	busy = move_toward(busy, 1.0 if (doing == 1 or doing == 2) and alive else 0.0, dt * 9)
	sail.show_state(gliding and alive and not grounded, local, dt)
	var armed := alive and not gliding and gun >= 0
	ready_amt = lerpf(ready_amt, 1.0 if aiming or hot > 0 or low else 0.0, 1 - exp(-dt * (16.0 if aiming or hot > 0 else 5.0)))
	# --- coming down
	if doing > 0 or gliding and not grounded: dropping = minf(dropping, 6.0)
	if not grounded and alive: dropping = maxf(dropping, -vel.y)
	elif dropping > 0.0:
		if alive and doing == 0 and dropping > 3.0:
			land_t = 0.0
			land_len = maxf(0.34, Pawn.recovery(dropping))
			land_deep = clampf(remap(dropping, 4.0, 30.0, 0.15, 0.62), 0.12, 0.62) # deeper the further it fell
			landed.emit(dropping)
		dropping = 0.0
	land_t += dt
	var knees := squat(land_t / land_len) * land_deep if doing == 0 and alive else 0.0
	var strain := 0.0 # knees bent for a climb: gathering itself, then getting up on top
	if doing == 1: strain = maxf(0.20 * sin(clampf(haul / 0.18, 0, 1) * PI), 0.42 * smoothstep(0.66, 0.90, haul))
	elif settle > 0.0: strain = 0.40 * smoothstep(0.0, 1.0, settle)
	if alive and sit == 0.0: knees = maxf(knees, strain)
	var slam := knees * smoothstep(0.36, 0.5, land_deep) * (1.0 if strain == 0.0 else 0.0) / 0.6 # 1 when it takes a hand to stop the fall
	# --- which way the legs are going
	if pace > 0.5 and grounded:
		var way := atan2(stride.x, -stride.y)
		if absf(way) > (1.95 if not backwards else 1.35): backwards = true
		elif absf(way) < 1.35: backwards = false
		if backwards: way -= signf(way) * PI
		hips_yaw = lerp_angle(hips_yaw, -way * 0.92, 1 - exp(-dt * 11))
		turning_feet = false
	else: # standing: the feet stay put while the body turns, until it is too far
		hips_yaw = clampf(hips_yaw - spin, -1.15, 1.15)
		if absf(hips_yaw) > 0.70: turning_feet = true
		if turning_feet or (ready_amt > 0.5 and absf(hips_yaw) > 0.45):
			hips_yaw = move_toward(hips_yaw, 0.0, dt * 4.5)
			shuffle += dt * 2.6
			if absf(hips_yaw) < 0.05: turning_feet = false
	var stepping := smoothstep(0.15, 1.1, pace)
	# --- a person's stride for this speed
	var walk: Dictionary = moves.clips.Walk
	var jog: Dictionary = moves.clips.Jog_Fwd
	var dash: Dictionary = moves.clips.Sprint
	var to_jog := smoothstep(1.2, 4.4, pace)
	var to_dash := smoothstep(4.9, 7.4, pace)
	var length: float = lerpf(lerpf(walk.speed * walk.secs, jog.speed * jog.secs, to_jog), dash.speed * dash.secs, to_dash)
	length = lerpf(length, moves.clips.Crouch_Fwd.speed * moves.clips.Crouch_Fwd.secs * 1.5, low_amt)
	var was_u := stride_u
	stride_u = fposmod(stride_u + dt * pace / length * (-1.0 if backwards else 1.0), 1.0)
	# the heavy gait: feet that stay where they land
	var plod := heft < 2 and grounded and alive and doing == 0 and sit == 0.0 and not gliding
	var bulk := 1.0 if heft == 1 else 0.0
	var over_ground := vel
	if not treadmill and was_at.is_finite() and position.distance_to(was_at) < 0.6: over_ground = (position - was_at) / maxf(dt, 0.0001)
	was_at = position
	if plod:
		if trudge <= 0.0:
			gait.plant(facing, body.stance)
			gait.sink = Vector2.ZERO
		gait.advance(over_ground / SCALE, facing, bulk, body.stance, low_amt, dt)
		if pace > 0.6: stride_u = gait.u
		if gait.fell > 0.0 and pace > 0.8: stepped.emit(pace, low)
	elif pace > 1.0 and grounded and alive and int(was_u * 2.0) != int(stride_u * 2.0): stepped.emit(pace, low)
	amble = lerpf(amble, (1.0 - smoothstep(4.7, 6.3, pace)) * smoothstep(0.3, 1.2, pace) * (1.0 - low_amt) * (1.0 - 0.6 * bulk) * (0.0 if backwards else pow(maxf(cos(hips_yaw), 0.0), 2.0)), 1 - exp(-dt * 9))
	trudge = move_toward(trudge, 1.0 if plod else 0.0, dt * 9.0)
	var secs: float = moves.clips[idle_clip].secs
	var beat := clock / (secs if act == "" else float(moves.clips[act].secs)) + kind * 0.31
	moves.sample(idle_clip if act == "" else act, beat if moves.clips[idle_clip if act == "" else act].loop else 1.0 - absf(fposmod(beat * 0.5, 1.0) * 2.0 - 1.0), pose) # clips without a loop go there and back
	if stepping > 0.0:
		moves.sample("Walk", stride_u, mix_a)
		pose.blend(mix_a, stepping)
		moves.sample("Jog_Fwd", stride_u + 0.09 * trudge, mix_a) # the clips put the left foot down a little later
		pose.blend(mix_a, to_jog)
		if to_dash > 0.0:
			moves.sample("Sprint", stride_u + 0.17 * trudge, mix_a)
			pose.blend(mix_a, to_dash)
	if low_amt > 0.01 and sit == 0.0:
		moves.sample("Crouch_Idle", clock / float(moves.clips.Crouch_Idle.secs), mix_a)
		var still := low_amt * (1.0 - stepping)
		pose.blend(mix_a, still)
		if stepping > 0.0:
			moves.sample("Crouch_Fwd", stride_u, mix_a)
			pose.blend(mix_a, low_amt * stepping)
	if air > 0.01:
		moves.sample("Jump", clock * 0.4, mix_a)
		pose.blend(mix_a, air * 0.9)
	if fall > 0.0:
		moves.sample("Death01", clampf(lived / 1.7, 0, 1), mix_a)
		pose.blend(mix_a, fall)
	var down := clampf(lived / 1.7, 0, 1) if not alive else 0.0
	# --- pelvis
	var k: float = body.pelvis / 0.92
	var hip_turn := Basis(Vector3.UP, hips_yaw * (1.0 - fall))
	var drive_now := (stride - before) / maxf(dt, 0.001) if grounded else Vector2.ZERO # speeding up, braking, turning
	drive = drive.lerp(drive_now.limit_length(26.0), 1 - exp(-dt * 7))
	swerve = lerpf(swerve, clampf(spin / maxf(dt, 0.001), -4, 4) * pace * 0.012, 1 - exp(-dt * 5))
	var throw := lerpf(0.0080, 0.0095 + 0.0030 * bulk, trudge)
	var tip := Basis.from_euler(Vector3(drive.y * throw, 0, -drive.x * throw + swerve * lerpf(0.8, 1.0 + 0.5 * bulk, trudge))) # the whole body leans into it, from the feet up
	if doing == 1: tip = Basis(Vector3.RIGHT, 0.14 * sin(clampf(pull / 0.36, 0, 1) * PI) - 0.42 * sin(clampf((pull - 0.34) / 0.56, 0, 1) * PI)) # hangs back, then throws its weight over
	var shift := pose.shift * k
	shift.y *= lerpf(1.0, 0.72, to_jog * (1.0 - low_amt)) # a machine this heavy bounces a little less
	var hips := hip_turn * shift + Vector3(0, body.pelvis - 0.030 - knees * body.pelvis * 0.98, knees * 0.16)
	if trudge > 0.0: # sunk into bent knees, dropping onto every step, weight over the leg that carries it
		var gone := smoothstep(0.5, 4.0, pace)
		var spread := (gait.ankle[0] + gait.ankle[1]) * 0.5
		var heavy := Vector3(gait.side * (0.026 + 0.024 * bulk) * lerpf(0.35, 1.0, gone) + spread.x * 0.35 * (1.0 - gone), 0, spread.z * 0.35 * (1.0 - gone) + 0.03 * lean)
		heavy.y = body.pelvis - 0.035 - 0.020 * bulk - (0.050 + 0.020 * bulk) * gone - 0.020 * lean + gait.sink.x + low_amt * pose.shift.y * k * 0.94 - knees * body.pelvis * 0.98
		var easy := Vector3(shift.x + spread.x * 0.35 * (1.0 - gone), body.pelvis - 0.038 + shift.y + gait.sink.x * 0.45 - knees * body.pelvis * 0.98, heavy.z) # over a nearly straight leg and down again
		heavy = heavy.lerp(easy, amble)
		heavy.z += knees * 0.16 + low_amt * 0.06
		hips = hips.lerp(heavy, trudge)
	if sit > 0: hips = Vector3(0, body.pelvis - 0.50 + sin(clock * 1.7) * 0.003, 0.10)
	var pelvis_turn := hip_turn * Basis(pose.turn[Motion.PELVIS])
	if trudge > 0.0:
		var ahead := (gait.ankle[1].z - gait.ankle[0].z) # which foot leads, so the hips turn with it
		var hip_bones := Basis.from_euler(Vector3(-0.10 * to_jog - 0.06 * lean - low_amt * 0.25 + gait.bow.x * 0.35, clampf(ahead * 0.20, -0.25, 0.25) + (gait.yaw[0] + gait.yaw[1]) * 0.25, gait.side * (0.035 + 0.025 * bulk)))
		pelvis_turn = Basis(Quaternion(pelvis_turn.orthonormalized()).slerp(Quaternion(hip_bones), trudge * lerpf(0.65, 1.0, bulk) * (1.0 - 0.75 * amble)))
	if alive and sit <= 0.0: # recoil goes through the hips into the legs; feet stay where they are
		hips += Vector3(0, -0.05 * brace - 0.16 * maxf(rock.x, 0.0), 0.42 * rock.x - 0.02 * brace) * ready_amt
	if alive and sit <= 0.0 and busy <= 0.0: hips += shoved + Vector3(0, -0.10 * (1.0 - low_amt), 0.02) * smoothstep(0.0, 1.0, guard_out) # down behind the shield
	if sit > 0: pelvis_turn = Basis(Vector3.RIGHT, 0.12)
	pelvis_turn = tip * pelvis_turn * Basis(Vector3.RIGHT, -knees * 0.35)
	hips = tip * hips
	var pelvis := Transform3D(pelvis_turn, hips)
	part.pelvis.transform = pelvis
	# --- chest: follows the clip, but keeps the gun side steady while aiming
	var up_yaw := Basis(Vector3.UP, hips_yaw * 0.22 * (1.0 - fall))
	var human := Quaternion(up_yaw * Basis(pose.turn[Motion.CHEST]))
	var hold := ready_amt * (1.0 - lean) if armed else 0.0
	var pump := armed and (gun == 0 or gun == 5 or gun == 10) # light guns are carried in one hand at a run
	var bladed := Basis.from_euler(Vector3(-0.10 - 0.05 * to_jog - low_amt * 0.22 + clampf(tilt, -0.7, 0.7) * 0.32, -0.52, 0))
	var trunk := human.slerp(Quaternion(bladed), hold * 0.72)
	if armed and hold < 1.0 and not pump: trunk = trunk * Quaternion(Vector3.UP, -0.20 * (1.0 - hold))
	trunk = trunk * Quaternion(Vector3.RIGHT, 0.24 * to_jog * (1.0 - hold) * (1.0 - fall)) # a little more upright than the clips
	if trudge > 0.0: # thrown forward by each step and hauled back, shoulders dipping towards the loaded side
		var heave := Quaternion(Basis.from_euler(Vector3(gait.bow.x * (1.0 - 0.6 * amble) - 0.10 * lean, 0, gait.side * -(0.030 + 0.040 * bulk) * smoothstep(0.5, 4.0, pace) * (1.0 - hold * 0.6))))
		trunk = trunk.slerp(trunk * heave, trudge)
	trunk = trunk * Quaternion(Vector3.UP, -1.0 * rock.x) * Quaternion(Vector3.RIGHT, 0.85 * rock.x - 0.13 * brace) # right shoulder driven back, chest after it
	if guard_out > 0.0 and alive: trunk = trunk * Quaternion(Vector3.RIGHT, -0.22 * guard_out)
	if sit > 0: trunk = Quaternion(Vector3.RIGHT, -0.04)
	if jar.length() > 0.002: trunk = Quaternion(jar.normalized(), minf(jar.length(), 0.6)) * trunk
	if gliding: trunk = trunk.slerp(Quaternion(Vector3.RIGHT, -0.40), air)
	if doing == 1: trunk = trunk * Quaternion(Vector3.RIGHT, -0.62 * sin(clampf((pull - 0.30) / 0.62, 0, 1) * PI)) # folds over the edge
	elif air > 0.0 and not gliding: trunk = trunk * Quaternion(Vector3.RIGHT, (-0.22 * smoothstep(1.0, -1.0, absf(rising) - 2.0) + 0.10 * smoothstep(3.0, 5.5, rising)) * air)
	var chest_basis := tip * Basis(trunk) * Basis(Vector3.RIGHT, -knees * 0.80)
	var spine := pelvis_turn.slerp(chest_basis, 0.45)
	var chest := Transform3D(chest_basis, hips + spine * (CHEST - Vector3(0, body.pelvis, 0)))
	part.chest.transform = chest
	var neck := chest * (HEAD - CHEST + Vector3(0, -0.026, 0))
	var gaze := Quaternion(pose.turn[Motion.HEAD]).slerp(Quaternion.IDENTITY, 0.65 if armed else 0.25) * Quaternion(Vector3.RIGHT, clampf(tilt, -0.7, 0.7) * 0.85 - knees * 0.7 * squat(land_t / land_len * 1.35))
	gaze = gaze * Quaternion(Vector3.RIGHT, 0.45 * rock.x - 0.05 * brace)
	if jar.length() > 0.002: gaze = Quaternion(jar.normalized(), minf(jar.length() * 1.3, 0.7)) * gaze
	if nod.length() > 0.002: gaze = Quaternion(nod.normalized(), minf(nod.length(), 0.6)) * gaze
	if absf(glance) > 0.01: gaze = Quaternion(Vector3.UP, glance) * gaze
	if not alive: gaze = pose.turn[Motion.HEAD]
	part.head.transform = Transform3D(Basis(gaze), neck)
	# --- legs
	for i in 2:
		var side: float = [-1.0, 1.0][i]
		var s: String = ["_l", "_r"][i]
		var ankle: Vector3 = pose.joint[1 + i * 2] * k
		ankle.y = (pose.joint[1 + i * 2].y - 0.10) * k + body.ankle
		ankle.x += side * (body.hx - 0.10) * 0.85
		var knee: Vector3 = pose.joint[i * 2] * k
		knee.x += side * (body.hx - 0.10) * 0.85
		if turning_feet and trudge <= 0.0: ankle.y += maxf(0.0, sin((shuffle + i * 0.5) * TAU)) * 0.07 # picks its feet up to turn
		if air > 0.0 and gliding: ankle += Vector3(0, 0.05, 0.28 + side * 0.05) * air
		ankle = hip_turn * ankle
		knee = hip_turn * knee
		var sole := hip_turn * Basis(pose.turn[Motion.FOOT_L + i])
		if trudge > 0.0:
			var planted: Vector3 = gait.ankle[i] + Vector3(0, body.ankle, 0)
			var through := clampf(gait.up[i], 0.0, 1.0) # the swinging leg moves like a person's, but leaves and lands where the gait says
			var free := amble * smoothstep(0.0, 0.30, through) * (1.0 - smoothstep(0.60, 0.97, through)) * lerpf(0.8, 0.5, smoothstep(1.8, 3.2, pace))
			planted = planted.lerp(ankle, free)
			var clip_sole := Quaternion(sole.orthonormalized())
			var clip_knee := knee
			ankle = ankle.lerp(planted, trudge)
			knee = knee.lerp((hips + planted) * 0.5 + Vector3(side * (0.10 + 0.04 * bulk), 0, -0.55), trudge)
			sole = Basis(Quaternion(sole.orthonormalized()).slerp(Quaternion(Basis.from_euler(Vector3(gait.pitch[i], gait.yaw[i] - side * 0.13 * (1.0 - to_jog), 0))), trudge))
			knee = knee.lerp(clip_knee + Vector3(0, 0, -0.30), free * trudge)
			sole = Basis(Quaternion(sole).slerp(clip_sole, free * trudge))
		if knees > 0.0: # one foot ahead, knees out
			ankle += Vector3(side * 0.13, 0, -0.20 if i == 0 else 0.10) * minf(knees * 2.2, 1.0)
			knee += Vector3(side * 0.20, 0, -0.45) * minf(knees * 2.2, 1.0)
		if sit > 0:
			ankle = Vector3(side * 0.12, 0.10 + body.ankle, -0.62 + 0.04 * side)
			knee = Vector3(side * 0.20, 0.7, -0.5)
			sole = Basis(Vector3.RIGHT, 0.35)
		if air > 0.0 and not gliding and busy == 0.0: # legs of a jump: drive off, tuck, reach for the ground
			var off := smoothstep(2.5, 5.5, rising)
			var reach := smoothstep(-1.5, -5.5, rising)
			var tuck := (1.0 - off) * (1.0 - reach)
			var lead := 1.0 if i == 0 else 0.0
			var spot := Vector3(side * 0.15, 0.02, 0.10 + 0.26 * (1.0 - lead)) * off + Vector3(side * 0.16, 0.30 + 0.16 * lead, -0.10 + 0.24 * (1.0 - lead)) * tuck + Vector3(side * 0.18, 0.06 + 0.05 * lead, -0.20 * lead + 0.05) * reach
			ankle = ankle.lerp(spot + Vector3(0, body.ankle, 0), air)
			knee = knee.lerp(Vector3(side * 0.22, 0.75 + 0.25 * tuck, -0.55), air)
			sole = Basis(Quaternion(sole.orthonormalized()).slerp(Quaternion(Vector3.RIGHT, -0.75 * off - 0.35 * tuck + 0.12 * reach), air))
		if busy > 0 and doing != 2: # over an edge: drive off both feet, scrabble at the wall, one foot up on top, then the other
			var rim: float = ledge_up / SCALE + body.ankle
			var climbed := smoothstep(0.50, 0.68, pull) if i == 1 else smoothstep(0.72, 0.92, pull)
			var kick := sin(clampf((pull - 0.18) / 0.36, 0, 1) * TAU * 1.5 + i * PI)
			var hanging := Vector3(side * 0.17, body.ankle + 0.10 + 0.13 * kick * smoothstep(0.16, 0.26, pull), lerpf(0.12, -0.24, smoothstep(0.10, 0.30, pull)))
			ankle = ankle.lerp(hanging.lerp(Vector3(side * 0.17, clampf(rim, body.ankle, 1.0), -0.34 if i == 1 else -0.05), climbed), busy)
			knee = knee.lerp(Vector3(side * 0.38, 0.95, -0.7), busy)
			sole = Basis(Quaternion(sole.orthonormalized()).slerp(Quaternion(Vector3.RIGHT, lerpf(-0.55, 0.0, climbed)), busy))
		elif busy > 0: # knees up in turn, soles against the wall
			var step := sin(climb_beat + i * PI)
			ankle = ankle.lerp(Vector3(side * 0.17, 0.32 + step * 0.20 + body.ankle, -0.20 - step * 0.05), busy)
			knee = knee.lerp(Vector3(side * 0.35, 0.85, -0.6), busy)
			sole = Basis(Quaternion(sole.orthonormalized()).slerp(Quaternion(Vector3.RIGHT, 0.15), busy))
		if grounded or not alive: ankle.y = maxf(ankle.y, body.ankle - 0.01)
		var hip := pelvis * Vector3(side * body.hx, 0, 0)
		var landed_at := _reach("thigh" + s, "shin" + s, hip, ankle, body.thigh, body.shin, (knee - hip.lerp(ankle, 0.5)) + Vector3(0, 0, -0.10) * (1.0 - fall))
		part["foot" + s].transform = Transform3D(sole, landed_at)
	# --- arms as in the clip
	var ends: Array[Transform3D] = [] # hands, left then right
	var tops: Array = []
	for i in 2:
		var side: float = [-1.0, 1.0][i]
		var arm_yaw := tip * up_yaw * Basis(Vector3.RIGHT, -knees * 0.6)
		var spread := Basis(Vector3.BACK, side * 0.13 * (1.0 - fall))
		var upper := arm_yaw * spread * Basis(pose.turn[Motion.ARM_L + i * 3]) * (ARM_DOWN[i] as Basis)
		var lower := arm_yaw * spread * Basis(pose.turn[Motion.FORE_L + i * 3]) * (ARM_DOWN[i] as Basis)
		var hand := arm_yaw * spread * Basis(pose.turn[Motion.HAND_L + i * 3]) * (ARM_DOWN[i] as Basis)
		var sh := chest * (Vector3(body.sh.x * side, body.sh.y, body.sh.z) - CHEST)
		var elbow: Vector3 = sh + upper * Vector3(0, -body.arm, 0)
		var wrist: Vector3 = elbow + lower * Vector3(0, -body.arm, 0)
		tops.append([sh, elbow - sh.lerp(wrist, 0.5)])
		ends.append(Transform3D(hand, wrist))
	# --- the gun: up at the shoulder, relaxed across the chest, or swinging along at a sprint
	var grip_r := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.030, -0.015, 0.112))
	var sink := hips - Vector3(0, body.pelvis - 0.030, 0)
	var hold_at := Vector3(0.135, 1.425, -0.440 + (0.05 if gun == 0 else 0.0) * -1.6)
	var aim := Transform3D(Basis.from_euler(Vector3(tilt + clampf(gun_up.x, -0.05, 0.40), gun_side.x, gun_side.x * 1.4)), Vector3(0, 1.50, 0)) * Transform3D(Basis.IDENTITY, hold_at - Vector3(0, 1.50, 0) + Vector3(0, gun_up.x * 0.06, clampf(gun_back.x, -0.03, 0.17)))
	aim.origin += Vector3(sink.x * 0.6, sink.y * lerpf(1.0, 0.75, to_jog) - low_amt * 0.02, sink.z - low_amt * 0.03)
	var level := chest_basis.orthonormalized().slerp(Basis(Vector3.UP, chest_basis.get_euler().y), 0.65) # the arms make up for most of the stoop
	var hang := Transform3D(level * Basis.from_euler(Vector3(-0.34, 0.55, 0.10)), chest * (Vector3(0.150, 1.270, -0.345) - CHEST)) # both hands on it, muzzle low
	if gun == 0: hang = Transform3D(level * Basis.from_euler(Vector3(-0.60, 0.10, 0.0)), chest * (Vector3(0.10, 1.22, -0.38) - CHEST))
	var sway := cos(stride_u * TAU)
	var carry := Transform3D(level * Basis.from_euler(Vector3(0.12 + sway * 0.10, 0.95 + sway * 0.16, 0.16)), chest * (Vector3(0.15 + sway * 0.05, 1.27 + absf(sway) * 0.02, -0.35 - sway * 0.03) - CHEST))
	if pump: carry = ends[1] * grip_r.affine_inverse()
	if trudge > 0.0: # the gun has weight too
		hang.origin += Vector3(shift.x * 0.35, gait.tote.x * 0.55 * lerpf(1.0, 0.6, amble), 0) * trudge
		hang.basis = Basis.from_euler(Vector3(absf(sway) * 0.035, sway * 0.05, sway * 0.03) * amble * trudge) * hang.basis # swings a little with the hips
		carry.origin.y += gait.tote.x * 0.75 * trudge
		aim.origin.y += gait.tote.x * 0.10 * trudge
	mount.transform = hang.interpolate_with(aim, ready_amt).interpolate_with(carry, lean)
	if slam > 0.0: mount.transform = mount.transform.interpolate_with(Transform3D(Basis.from_euler(Vector3(-0.2, -0.9, -0.3)), chest * (Vector3(0.52, 1.10, -0.10) - CHEST)), minf(slam, 1.0))
	var cover := smoothstep(0.0, 1.0, guard_out) if guard and alive else 0.0
	if cover > 0.0: # gun up out of the way beside it, both knees soft
		mount.transform = mount.transform.interpolate_with(Transform3D(Basis.from_euler(Vector3(1.05, -0.10, -0.12)), hips + Vector3(0.30, 0.20, -0.16)), cover)
		guard.transform = Transform3D(Basis(Vector3.RIGHT, clampf(tilt, -0.5, 0.5) * 0.5 - 0.05 + guard_give.x * 1.6), hips + Vector3(-0.03, 0.17, -0.58 - 0.07 * float(kind == 2) + guard_give.x * 0.9)) * Transform3D(Basis.from_scale(Vector3(lerpf(0.35, 1.0, cover), lerpf(0.30, 1.0, cover), 1.0)), Vector3.ZERO)
		for i in 2: wings[i].rotation.y = [1.0, -1.0][i] * lerpf(2.9, 0.42, smoothstep(0.35, 1.0, guard_out))
	mount.visible = armed and doing == 0
	var free_l := 1.0 if not armed else (lean if pump else 0.0) # how far each arm swings freely
	var free_r := 1.0 if not armed else 0.0
	var fore: Vector3 = FORES[maxi(gun, 0)]
	var left := (mount.transform * Transform3D(Basis(Vector3.BACK, PI / 2), fore + Vector3(-0.075, -0.034, 0))).interpolate_with(ends[0], free_l)
	var right := (mount.transform * grip_r).interpolate_with(ends[1], free_r)
	if gliding:
		left = left.interpolate_with(Transform3D(Basis(Vector3.BACK, -PI * 0.92), chest * (Vector3(-0.50, 2.08, -0.08) - CHEST)), air)
		right = right.interpolate_with(Transform3D(Basis(Vector3.BACK, PI * 0.92), chest * (Vector3(0.50, 2.08, -0.08) - CHEST)), air)
	if cover > 0.0: left = left.interpolate_with(Transform3D(Basis(Vector3.RIGHT, PI / 2), hips + Vector3(-0.03, 0.26, -0.47 - 0.07 * float(kind == 2) + guard_give.x * 0.9)), cover)
	if slam > 0.0: left = left.interpolate_with(Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(-0.26, 0.10, -0.44)), minf(slam * 1.2, 1.0)) # one hand on the ground
	if busy > 0: # hands on the edge, or one over the other up a ladder
		for i in 2:
			var side: float = [-1.0, 1.0][i]
			var up := sin(climb_beat + i * PI) if doing == 2 else 0.0
			var grip := Transform3D(Basis(Vector3.RIGHT, PI * 0.95), Vector3(side * 0.20, clampf(1.95 + up * 0.22, 0.75, 2.2), -0.40))
			if doing != 2: # hands stay on the edge while the body goes up past them, then push it down
				var edge_y := clampf(ledge_up / SCALE + 0.05, 0.45, 2.25)
				grip = Transform3D(Basis(Vector3.RIGHT, lerpf(PI * 0.95, PI * 0.5, smoothstep(1.5, 0.9, edge_y))), Vector3(side * 0.27, edge_y, -0.46))
			if i == 0: left = left.interpolate_with(grip, busy)
			else: right = right.interpolate_with(grip, busy)
	if sit > 0: # hands on the wheel
		right = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.15, 1.02, -0.36))
		left = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.15, 1.02, -0.36))
	for i in 2:
		var side: float = [-1.0, 1.0][i]
		var s: String = ["_l", "_r"][i]
		var hand: Transform3D = [left, right][i]
		var loose: float = [free_l, free_r][i] * (1.0 - busy) * (1.0 - sit) * (1.0 - air if gliding else 1.0)
		var bend := Vector3(0.75 * side, -1, 0.35).lerp((tops[i][1] as Vector3).normalized() * 1.2, loose)
		hand.origin = _reach("arm" + s, "fore" + s, tops[i][0], hand.origin, body.arm, body.arm, bend)
		part["hand" + s].transform = hand
	var both := gun + fits * 16 if gun >= 0 else -1
	if both != shown_gun:
		for i in guns.size(): guns[i].visible = i == gun
		if guns.is_empty(): return
		shown_gun = both
		if gun >= 0:
			muzzle.position = MUZZLES[gun]
			add_on.visible = fits & Rules.SCOPE != 0
			add_on.position = Vector3(0, [0.125, 0.15, 0.20, 0.15, 0.15, 0.135, 0.165, 0.16, 0.225, 0.16, 0.13, 0.165][gun], -0.02)
			can.visible = fits & Rules.QUIET != 0
			can.position = muzzle.position + Vector3(0, 0, -0.07)
			if can.visible: muzzle.position.z -= 0.17
	flash.light_energy = move_toward(flash.light_energy, 0, dt * 130)
