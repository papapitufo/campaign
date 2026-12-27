class_name Person
extends Node3D
# The people of Meridian. Robots run this town, and people do the chores: they sweep, cook, carry and mind the till.
# Bodies: assets/people (art/blender/humans.py); movement: art/motion/people.gd. Nothing can hurt them; they duck when shooting starts.
const CREW := {"clerk": ["mina", "kenji", "rosa", "li"], "cook": ["gus", "omar", "rosa"], "waiter": ["theo", "vera", "kenji"], "porter": ["li", "theo", "omar"], "cleaner": ["walt", "june", "omar", "gus"], "typist": ["vera", "kenji", "mina"]}
const TALL := {"walt": 1.68, "june": 1.62, "omar": 1.74, "mina": 1.56, "gus": 1.70, "theo": 1.74, "vera": 1.62, "kenji": 1.65, "rosa": 1.58, "li": 1.61}
const BARE := {"walt": 1.73, "june": 1.66, "omar": 1.87, "mina": 1.50, "gus": 1.74, "theo": 1.83, "vera": 1.62, "kenji": 1.65, "rosa": 1.59, "li": 1.61}
const OVERALLS := [Color(1.0, 0.62, 0.22), Color(0.55, 0.85, 1.0), Color(0.72, 1.0, 0.60), Color(1.0, 0.92, 0.45)]
const APRONS := [Color(0.60, 0.07, 0.05), Color(0.05, 0.22, 0.42), Color(0.05, 0.28, 0.18), Color(0.12, 0.12, 0.13)]
static var tuned := {}
var who := ""
var trade := ""
var act := "Idle"
var afraid := 0.0
var lag := 0.0
var play: AnimationPlayer
var sk: Skeleton3D
var body: Node3D
var props := {} # what is in the hands, by movement
var beat := 0.0 # metres walked to and fro, 0 for standing still
var home := Transform3D.IDENTITY
var pace := 0.0
var gone := 0.0
var turn := 0.0

func setup(what: String, die: int) -> void:
	trade = what
	who = CREW[trade][die % CREW[trade].size()]
	body = (load("res://assets/people/%s.gltf" % who) as PackedScene).instantiate()
	add_child(body)
	body.rotation.y = PI # everybody else here faces -Z
	body.scale = Vector3.ONE * (TALL[who] / BARE[who])
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	play = AnimationPlayer.new()
	body.add_child(play)
	play.add_animation_library("", load("res://assets/people/%s.res" % who))
	play.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var r := RandomNumberGenerator.new()
	r.seed = die * 77 + 5 + what.hash()
	for mi: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = 62.0
		mi.extra_cull_margin = 0.6
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k) as BaseMaterial3D
			var n := String(m.resource_name)
			var tint := Color.WHITE
			if n == "cloth" and trade in ["cleaner"]: tint = OVERALLS[r.randi() % OVERALLS.size()]
			mi.set_surface_override_material(k, _tune(m, n, tint))
	_dress(r)
	visible = false

static func _tune(m: BaseMaterial3D, n: String, tint: Color) -> Material:
	var key := "%s %s %s" % [m.albedo_texture.resource_path if m.albedo_texture else "", n, tint]
	if tuned.has(key): return tuned[key]
	var c := m.duplicate() as StandardMaterial3D
	c.albedo_color = tint if n != "skin" else Color(0.88, 0.80, 0.75)
	c.metallic = 0.0
	c.roughness = {"skin": 0.58, "eyes": 0.12, "hair": 0.62}.get(n, 0.88)
	c.metallic_specular = {"skin": 0.35, "eyes": 0.6}.get(n, 0.3)
	if n in ["hair", "brows"]:
		c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		c.alpha_scissor_threshold = 0.42 if n == "hair" else 0.3
		c.cull_mode = BaseMaterial3D.CULL_DISABLED
	tuned[key] = c
	return c

func _on(bone: String) -> Node3D: # a holder on a bone that stands square to the resting body: +Z ahead, +X its left
	var at := BoneAttachment3D.new()
	sk.add_child(at)
	at.bone_name = bone
	var hold := Node3D.new()
	at.add_child(hold)
	hold.transform = Transform3D(sk.get_bone_global_rest(sk.find_bone(bone)).basis.orthonormalized().inverse(), Vector3.ZERO)
	return hold

func _text(to: Node3D, words: String, at: Vector3, back: bool, size: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = words
	l.font_size = 64
	l.pixel_size = size
	l.outline_size = 0
	l.modulate = c
	l.shaded = true
	l.double_sided = false
	l.visibility_range_end = 22.0
	to.add_child(l)
	l.position = at
	if back: l.rotation.y = PI

func _dress(r: RandomNumberGenerator) -> void:
	var c: Color = APRONS[r.randi() % APRONS.size()]
	var cloth := Kit.shell(c, 0.95, 0.0)
	var pale := Kit.shell(Color(0.86, 0.85, 0.80), 0.95, 0.0)
	var number := "%04d" % (r.randi() % 9000 + 400)
	var chest := _on("spine_03")
	var head := _on("head")
	var hips := _on("pelvis")
	var s: float = BARE[who] / TALL[who]
	var hat := Kit.new()
	var bib := Kit.new()
	var skirt := Kit.new()
	if trade in ["cook", "waiter"]:
		var m := pale if trade == "cook" else cloth
		skirt.add(Kit.block(Vector3(0.31, 0.42, 0.02), 0.008), m, Vector3(0, -0.20, 0.155), Vector3(-4, 0, 0))
		skirt.add(Kit.block(Vector3(0.35, 0.04, 0.27), 0.018), m, Vector3(0, 0.02, 0.0))
		if trade == "cook": bib.add(Kit.block(Vector3(0.25, 0.30, 0.02), 0.008), m, Vector3(0, -0.10, 0.165), Vector3(4, 0, 0))
	match trade:
		"cook":
			hat.add(Kit.tube(0.108, 0.098, 0.10, 24), pale, Vector3(0, 0.185, 0.0))
			hat.add(Kit.block(Vector3(0.27, 0.11, 0.27), 0.05), pale, Vector3(0, 0.265, 0.0))
		"porter":
			hat.add(Kit.tube(0.104, 0.100, 0.075, 24), cloth, Vector3(0, 0.185, 0.005))
			hat.add(Kit.tube(0.106, 0.106, 0.014, 24), Kit.shell(Color(0.85, 0.60, 0.22), 0.3, 0.9), Vector3(0, 0.160, 0.005))
		"cleaner":
			if r.randf() < 0.6:
				hat.add(Kit.tube(0.085, 0.102, 0.085, 24), cloth, Vector3(0, 0.172, 0.0))
				hat.add(Kit.block(Vector3(0.15, 0.012, 0.10), 0.005), cloth, Vector3(0, 0.138, 0.135), Vector3(8, 0, 0))
			_text(chest, "HUMAN", Vector3(0, 0.02, -0.135), true, 0.0009, Color(0.05, 0.05, 0.06))
			_text(chest, number, Vector3(0, -0.06, -0.135), true, 0.0006, Color(0.05, 0.05, 0.06))
	for q in [[hat, head], [bib, chest], [skirt, hips]]:
		if not q[0].tools.is_empty(): Kit.node(q[1], q[0].build()).visibility_range_end = 60
	if trade not in ["cleaner"]: # a name badge, for robots who cannot tell people apart
		var tag := Kit.new().add(Kit.block(Vector3(0.075, 0.040, 0.008), 0.003), Kit.shell(Color(0.92, 0.92, 0.90), 0.4, 0.0), Vector3(0.075, 0.0, 0.150), Vector3(0, 12, 0))
		Kit.node(chest, tag.build()).visibility_range_end = 25
	# things in hand. The holder of a hand is square to the resting body, so each is laid out by the pose it is used in
	var wood := Kit.shell(Color(0.55, 0.36, 0.18), 0.8, 0.0)
	var broom := Kit.new().add(Kit.tube(0.013, 0.013, 1.35, 10), wood, Vector3(0, -0.55, 0)).add(Kit.block(Vector3(0.30, 0.05, 0.07), 0.012), Kit.shell(c, 0.6, 0.0), Vector3(0, -1.22, 0)).add(Kit.block(Vector3(0.29, 0.10, 0.05), 0.01), Kit.shell(Color(0.78, 0.62, 0.30), 1.0, 0.0), Vector3(0, -1.29, 0))
	var tray := Kit.new().add(Kit.tube(0.17, 0.16, 0.016, 28), Kit.shell(Color(0.75, 0.76, 0.78), 0.25, 0.9), Vector3.ZERO)
	for k in 3: tray.add(Kit.tube(0.028, 0.024, 0.10, 14), Kit.shell([Color(0.80, 0.42, 0.04), Color(0.07, 0.07, 0.08), Color(0.10, 0.42, 0.50)][k], 0.15, 0.1), Vector3(0.08 * cos(k * 2.1), 0.058, 0.08 * sin(k * 2.1)))
	var sign_ := Kit.new().add(Kit.tube(0.014, 0.014, 1.9, 10), wood, Vector3(0, 0.55, 0)).add(Kit.block(Vector3(0.72, 0.50, 0.03), 0.01), Kit.shell(Color(0.93, 0.80, 0.16), 0.8, 0.0), Vector3(0, 1.55, 0))
	var cart := Kit.new().add(Kit.block(Vector3(0.62, 0.05, 0.95), 0.02), Kit.shell(Color(0.30, 0.32, 0.34), 0.5, 0.5), Vector3(0, 0.22, 0.95)) # boxes for some robot upstairs
	for x in [-1, 1]:
		cart.add(Kit.tube(0.014, 0.014, 0.82, 8), Kit.shell(Color(0.70, 0.72, 0.74), 0.3, 0.8), Vector3(x * 0.27, 0.60, 0.48))
		for w in [0.6, 1.3]: cart.add(Kit.tube(0.09, 0.09, 0.05, 14), Kit.shell(Color(0.03, 0.03, 0.03), 0.9, 0.0), Vector3(x * 0.26, 0.09, w), Vector3(0, 0, 90))
	cart.add(Kit.tube(0.016, 0.016, 0.56, 8), Kit.shell(Color(0.70, 0.72, 0.74), 0.3, 0.8), Vector3(0, 1.0, 0.48), Vector3(0, 0, 90))
	for k in 4: cart.add(Kit.block(Vector3(0.50 - 0.06 * k, 0.26, 0.62 - 0.12 * k), 0.012), Kit.shell([Color(0.58, 0.42, 0.26), Color(0.66, 0.50, 0.32), Color(0.20, 0.36, 0.44), Color(0.62, 0.46, 0.28)][k], 0.95, 0.0), Vector3(0.02 * (k % 2), 0.38 + k * 0.265, 0.95), Vector3(0, 5 * (k - 1), 0))
	for q in [["Push", cart], ["Sweep", broom], ["Tray", tray], ["Hold", sign_]]:
		var n := Node3D.new()
		body.add_child(n)
		Kit.node(n, q[1].build()).visibility_range_end = 50
		n.visible = false
		props[q[0]] = n
	var line: String = ["GOOD OIL\nTHIS WAY", "SALE!\nBOLTS 2 FOR 1", "WILL COMPUTE\nFOR LUNCH", "FEET POLISHED\nWHILE U WAIT"][r.randi() % 4]
	for back in [false, true]: _text(props.Hold, line, Vector3(0, 1.55, -0.02 if back else 0.02), back, 0.0013, Color(0.05, 0.05, 0.06))

func enter(at: Transform3D, doing: String, walk := 0.0) -> void:
	home = at
	act = doing
	beat = walk
	pace = 0.0
	gone = fposmod(at.origin.x * 3.1 + at.origin.z, maxf(walk, 0.1))
	turn = 0.0
	transform = at
	afraid = 0.0
	visible = true
	for p in props: props[p].visible = p == act
	play.play(act)
	play.seek(fposmod(at.origin.x + at.origin.z, 1.0) * play.current_animation_length, true)
	_hands()

func _bone(n: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(n)).origin

func _hands() -> void: # props follow the hands that hold them
	match act:
		"Sweep":
			var a := _bone("middle_01_r")
			var b := _bone("middle_01_l")
			var up := (a - b).normalized()
			(props.Sweep as Node3D).transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), a + up * 0.08)
		"Tray": (props.Tray as Node3D).transform = Transform3D(Basis.IDENTITY, _bone("middle_01_l") + Vector3(0.0, 0.035, 0.02))
		"Hold": (props.Hold as Node3D).transform = Transform3D(Basis.IDENTITY, (_bone("middle_01_r") + _bone("middle_01_l")) / 2)

func show_state(dt: float, eye: Vector3) -> void:
	var far := eye.distance_to(global_position)
	var was := afraid
	afraid = maxf(0, afraid - dt)
	var sits := act.begins_with("Sit") or act == "Type"
	if afraid > 0 and was <= 0 or afraid <= 0 and was > 0: pass
	var want := act
	if afraid > 0 and not sits:
		want = "Cower"
	if play.current_animation != want:
		play.play(want, 0.35)
		for p in props: props[p].visible = p == want
	if beat > 0 and want == act: # to the end of the beat, turn round, and back
		pace = move_toward(pace, 0.72 if act == "Push" else 0.0, dt)
		gone += pace * dt
		var leg := fposmod(gone, beat * 2)
		var back := leg > beat
		turn = rotate_toward(turn, PI if back else 0.0, dt * 2.4)
		transform = home * Transform3D(Basis(Vector3.UP, turn), Vector3(0, 0, -(beat * 2 - leg if back else leg)))
	lag += dt
	if lag < clampf((far - 10.0) * 0.0024, 0.0, 0.10): return # further off, fewer frames
	play.advance(lag * ((0.72 / 1.15) if act == "Push" and want == act else 1.0))
	_hands()
	lag = 0.0

func hear(at: Vector3, reach: float) -> void:
	if global_position.distance_to(at) < reach: afraid = maxf(afraid, randf_range(5.0, 8.0))
