class_name Person
extends Node3D
# The people of Meridian. Robots run this town, and people do the chores: they sweep, cook, carry and mind the till.
# Bodies: assets/people (art/blender/humans.py); movement: art/motion/people.gd. Nothing can hurt them; they duck when shooting starts.
const CREW := {"clerk": ["raj", "mina", "kenji", "dot"], "cook": ["gus", "marco", "rosa"], "waiter": ["theo", "ines", "marco", "kenji"], "porter": ["li", "kofi", "li"], "cleaner": ["walt", "june", "tess", "grace", "walt", "boris", "june"], "typist": ["vera", "nils", "raj"],
	"busker": ["pavel"], "walker": ["sofia", "nils"], "courier": ["omar", "tess"], "builder": ["boris", "grace"], "gardener": ["ada"]}
const TALL := {"walt": 1.70, "june": 1.60, "tess": 1.68, "omar": 1.80, "gus": 1.72, "marco": 1.75, "rosa": 1.56, "theo": 1.84, "kenji": 1.67, "ines": 1.63, "vera": 1.64, "raj": 1.70, "mina": 1.55, "dot": 1.50, "li": 1.62, "kofi": 1.83, "pavel": 1.82, "sofia": 1.71, "boris": 1.88, "grace": 1.73, "ada": 1.58, "nils": 1.81}
const BARE := {"walt": 1.73, "june": 1.64, "tess": 1.65, "omar": 1.96, "gus": 1.72, "marco": 1.74, "rosa": 1.53, "theo": 2.05, "kenji": 1.62, "ines": 1.63, "vera": 1.63, "raj": 1.72, "mina": 1.42, "dot": 1.38, "li": 1.61, "kofi": 2.02, "pavel": 1.93, "sofia": 1.77, "boris": 2.07, "grace": 1.75, "ada": 1.56, "nils": 1.96}
const PACE := {"Push": 0.72, "Walk": 1.15, "Lead": 1.0, "Carry": 0.95} # metres a second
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
			mi.set_surface_override_material(k, _tune(m, n.get_slice(".", 0)))
	_dress(r)
	visible = false

static func _tune(m: BaseMaterial3D, n: String) -> Material:
	var key := "%s %s %s" % [m.albedo_texture.resource_path if m.albedo_texture else "", n, m.albedo_color]
	if tuned.has(key): return tuned[key]
	var c := m.duplicate() as StandardMaterial3D
	c.albedo_color = {"skin": Color(0.86, 0.78, 0.73), "vest": Color(0.86, 0.86, 0.86), "eyes": Color.WHITE}.get(n, Color(0.80, 0.80, 0.80)) * (m.albedo_color if m.albedo_texture == null else Color.WHITE) # nothing worn outdoors is as white as paper
	c.metallic = 0.0
	c.roughness = {"skin": 0.55, "eyes": 0.12, "hair": 0.60, "beard": 0.75, "shoes": 0.55, "glasses": 0.25, "vest": 0.7}.get(n, 0.90)
	c.metallic_specular = {"skin": 0.40, "eyes": 0.6, "glasses": 0.6, "shoes": 0.4}.get(n, 0.25)
	c.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if n == "skin": # light bleeds through ears and fingers a little
		c.rim_enabled = true
		c.rim = 0.12
		c.rim_tint = 0.8
		c.backlight_enabled = true
		c.backlight = Color(0.10, 0.028, 0.018)
	if n in ["cloth", "lace", "plain", "hat"]:
		c.rim_enabled = true # the nap of the cloth
		c.rim = 0.18
		c.rim_tint = 1.0
	if n in ["hair", "brows", "beard", "lace"] or m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		c.alpha_scissor_threshold = {"hair": 0.40, "beard": 0.30, "brows": 0.30}.get(n, 0.5)
	if n != "skin" and n != "eyes": c.cull_mode = BaseMaterial3D.CULL_DISABLED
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

static var fronts := {} # how far the chest and the back stand out, by person and height
func _skin_at(x: float, y: float, back: bool) -> float: # y from the chest bone up, in the body's own metres
	var key := "%s %.2f %.2f %s" % [who, x, y, back]
	if not fronts.has(key):
		var at: Vector3 = sk.get_bone_global_rest(sk.find_bone("spine_03")).origin + Vector3(x, y, 0)
		var best := 0.0
		var mi: MeshInstance3D = body.find_children("*", "MeshInstance3D", true, false)[0]
		for k in mi.mesh.get_surface_count(): for v: Vector3 in mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
			if absf(v.x - at.x) < 0.035 and absf(v.y - at.y) < 0.035: best = minf(best, v.z - at.z) if back else maxf(best, v.z - at.z)
		fronts[key] = best
	return fronts[key]

func _dress(r: RandomNumberGenerator) -> void:
	var c: Color = APRONS[r.randi() % APRONS.size()]
	var number := "%04d" % (r.randi() % 9000 + 400)
	var chest := _on("spine_03")
	var head := _on("head")
	var ink := Color(0.05, 0.05, 0.06)
	if trade in ["cleaner", "builder"]: # stencilled on the back, for robots who cannot tell people apart
		_text(chest, "HUMAN", Vector3(0, -0.02, _skin_at(0, -0.02, true) - 0.006), true, 0.0009, ink)
		_text(chest, number, Vector3(0, -0.10, _skin_at(0, -0.10, true) - 0.008), true, 0.0006, ink)
	else:
		var tag := Kit.new().add(Kit.block(Vector3(0.062, 0.034, 0.006), 0.003), Kit.shell(Color(0.80, 0.80, 0.77), 0.4, 0.0), Vector3(0.085, 0.0, _skin_at(0.085, 0.0, false) + 0.004), Vector3(-6, 18, 0))
		Kit.node(chest, tag.build()).visibility_range_end = 25
	if trade == "builder":
		var hard := Kit.shell(Color(0.86, 0.66, 0.06), 0.35, 0.0)
		var dome := SphereMesh.new()
		dome.radius = 0.122
		dome.height = 0.122
		dome.is_hemisphere = true
		dome.radial_segments = 28
		dome.rings = 10
		var hat := Kit.new().add(dome, hard, Vector3(0, 0.118, 0.012), Vector3(-6, 0, 0), Vector3(0.94, 1.12, 1.10)).add(Kit.tube(0.126, 0.130, 0.012, 28), hard, Vector3(0, 0.120, 0.026), Vector3(-2, 0, 0), Vector3(0.98, 1, 1.20))
		hat.add(Kit.block(Vector3(0.035, 0.03, 0.20), 0.012), hard, Vector3(0, 0.246, 0.0), Vector3(-6, 0, 0))
		Kit.node(head, hat.build()).visibility_range_end = 62
	if trade == "courier": # the big cube
		var bag := Kit.shell(Color(0.05, 0.42, 0.40), 0.75, 0.0)
		var z := _skin_at(0, -0.10, true)
		var cube := Kit.new().add(Kit.block(Vector3(0.44, 0.46, 0.36), 0.03), bag, Vector3(0, -0.10, z - 0.19)).add(Kit.block(Vector3(0.45, 0.03, 0.37), 0.01), Kit.shell(Color(0.75, 0.76, 0.74), 0.5, 0.0), Vector3(0, 0.02, z - 0.19))
		for x in [-1, 1]: cube.add(Kit.block(Vector3(0.045, 0.30, 0.012), 0.005), Kit.shell(Color(0.04, 0.04, 0.045), 0.8, 0.0), Vector3(x * 0.12, 0.01, _skin_at(0.12, 0.0, false) + 0.008), Vector3(-8, 0, 0))
		Kit.node(chest, cube.build()).visibility_range_end = 62
		for y in [0.0]: _text(chest, "SPARKS\nIN 30 MIN", Vector3(0, -0.12, z - 0.374), true, 0.0011, Color(0.85, 0.85, 0.80))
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
	var hands := [["Push", cart], ["Sweep", broom], ["Tray", tray], ["Hold", sign_]]
	if trade == "busker": hands.append(["Strum", _guitar()])
	if trade in ["courier", "clerk", "porter"]: hands.append(["Carry", Kit.new().add(Kit.block(Vector3(0.42, 0.24, 0.32), 0.012), Kit.shell(Color(0.50, 0.36, 0.21), 0.95, 0.0), Vector3(0, 0.05, 0.20)).add(Kit.block(Vector3(0.425, 0.05, 0.325), 0.004), Kit.shell(Color(0.62, 0.54, 0.38), 0.5, 0.0), Vector3(0, 0.05, 0.20)).add(Kit.block(Vector3(0.30, 0.16, 0.24), 0.012), Kit.shell(Color(0.56, 0.42, 0.26), 0.95, 0.0), Vector3(0.02, 0.255, 0.20), Vector3(0, 8, 0))])
	if trade == "gardener":
		var tin := Kit.shell(Color(0.10, 0.30, 0.22), 0.4, 0.4)
		hands.append(["Water", Kit.new().add(Kit.tube(0.085, 0.095, 0.20, 18), tin, Vector3(0, -0.16, 0.0)).add(Kit.tube(0.012, 0.020, 0.34, 10), tin, Vector3(0, -0.13, 0.22), Vector3(58, 0, 0)).add(Kit.tube(0.035, 0.014, 0.05, 14), tin, Vector3(0, -0.04, 0.375), Vector3(58, 0, 0)).add(Kit.hoop(0.070, 0.086), tin, Vector3(0, -0.055, 0.0), Vector3(0, 0, 90))])
	hands.append(["Phone", Kit.new().add(Kit.block(Vector3(0.072, 0.145, 0.009), 0.004), Kit.shell(Color(0.02, 0.02, 0.025), 0.2, 0.2)).add(Kit.block(Vector3(0.064, 0.130, 0.002), 0.0009), Kit.glow(Color(0.55, 0.75, 1.0), 0.7), Vector3(0, 0, -0.0045))])
	if trade == "walker":
		hands.append(["Lead", Kit.new().add(Kit.block(Vector3(0.03, 0.03, 0.12), 0.012), Kit.shell(Color(0.10, 0.10, 0.11), 0.5, 0.0))])
	for q in hands:
		var n := Node3D.new()
		body.add_child(n)
		Kit.node(n, q[1].build()).visibility_range_end = 50
		n.visible = false
		props[q[0]] = n
	if trade == "walker": _dogs(r)
	var line: String = ["GOOD OIL\nTHIS WAY", "SALE!\nBOLTS 2 FOR 1", "WILL COMPUTE\nFOR LUNCH", "FEET POLISHED\nWHILE U WAIT"][r.randi() % 4] if trade != "builder" else "SLOW!\nHUMANS\nAT WORK"
	for back in [false, true]: _text(props.Hold, line, Vector3(0, 1.55, -0.02 if back else 0.02), back, 0.0013, Color(0.05, 0.05, 0.06))

# --- a street guitar, held across the body: +X along the neck, +Z away from the player
static func _guitar() -> Kit:
	var top := Kit.shell(Color(0.62, 0.34, 0.12), 0.25, 0.0)
	var side := Kit.shell(Color(0.20, 0.08, 0.035), 0.3, 0.0)
	var neck := Kit.shell(Color(0.09, 0.055, 0.04), 0.5, 0.0)
	var pale := Kit.shell(Color(0.75, 0.73, 0.66), 0.4, 0.3)
	var k := Kit.new()
	for q in [[-0.12, 0.185], [0.12, 0.145], [0.0, 0.135]]:
		k.add(Kit.tube(q[1], q[1], 0.088, 30), side, Vector3(q[0], 0, 0), Vector3(90, 0, 0)).add(Kit.tube(q[1] - 0.006, q[1] - 0.006, 0.094, 30), top, Vector3(q[0], 0, 0), Vector3(90, 0, 0))
	k.add(Kit.tube(0.048, 0.048, 0.098, 24), Kit.shell(Color(0.012, 0.010, 0.010), 0.9, 0.0), Vector3(0.065, 0, 0), Vector3(90, 0, 0))
	k.add(Kit.block(Vector3(0.52, 0.050, 0.024), 0.008), neck, Vector3(0.45, 0, 0.040)).add(Kit.block(Vector3(0.15, 0.072, 0.020), 0.006), neck, Vector3(0.755, 0, 0.030), Vector3(0, 8, 0))
	k.add(Kit.block(Vector3(0.020, 0.13, 0.014), 0.004), neck, Vector3(-0.13, 0, 0.052))
	for i in 6: k.add(Kit.block(Vector3(0.83, 0.0016, 0.0016), 0.0006), pale, Vector3(0.285, -0.019 + i * 0.0076, 0.056))
	for i in 6: k.add(Kit.tube(0.006, 0.006, 0.03, 8), pale, Vector3(0.71 + (i / 2) * 0.04, 0.046 * (1 if i % 2 else -1), 0.03))
	return k

# --- little robot dogs, out for their walk. The person is on the lead.
var dogs: Array = [] # {body, legs, tail, at, beat, big, line}
func _dogs(r: RandomNumberGenerator) -> void:
	for n in 2:
		var big: float = [1.0, 0.62][n]
		var coat := Kit.shell([Color(0.62, 0.36, 0.12), Color(0.70, 0.70, 0.66), Color(0.12, 0.13, 0.15), Color(0.16, 0.34, 0.42)][(r.randi() + n) % 4], 0.45, 0.35)
		var dark := Kit.shell(Color(0.05, 0.05, 0.055), 0.5, 0.5)
		var d := {"body": Node3D.new(), "legs": [], "at": Vector3(0.26 - n * 0.42, 0, 1.15 - n * 0.42), "beat": r.randf() * TAU, "big": big, "line": Node3D.new()}
		add_child(d.body)
		(d.body as Node3D).scale = Vector3.ONE * big
		var k := Kit.new().add(Kit.block(Vector3(0.20, 0.19, 0.30), 0.06), coat, Vector3(0, 0.37, -0.13)).add(Kit.block(Vector3(0.17, 0.16, 0.24), 0.05), coat, Vector3(0, 0.36, 0.14)).add(Kit.tube(0.075, 0.075, 0.12, 16), dark, Vector3(0, 0.36, 0.02), Vector3(90, 0, 0))
		k.add(Kit.tube(0.045, 0.055, 0.14, 12), dark, Vector3(0, 0.47, -0.27), Vector3(-42, 0, 0)).add(Kit.hoop(0.052, 0.072), Kit.shell(Color(0.75, 0.08, 0.05), 0.5, 0.0), Vector3(0, 0.47, -0.27), Vector3(-42, 0, 0))
		k.add(Kit.block(Vector3(0.17, 0.15, 0.19), 0.05), coat, Vector3(0, 0.575, -0.35)).add(Kit.block(Vector3(0.095, 0.08, 0.14), 0.03), coat, Vector3(0, 0.545, -0.49)).add(Kit.block(Vector3(0.045, 0.035, 0.03), 0.012), dark, Vector3(0, 0.570, -0.565))
		for x in [-1, 1]:
			k.add(Kit.block(Vector3(0.035, 0.13, 0.075), 0.016), dark, Vector3(x * 0.092, 0.60, -0.30), Vector3(0, 0, x * -14))
			k.add(Kit.tube(0.020, 0.020, 0.012, 12), Kit.glow(Color(0.45, 0.85, 1.0), 1.6), Vector3(x * 0.045, 0.605, -0.448), Vector3(90, 0, 0))
		Kit.node(d.body, k.build()).visibility_range_end = 50
		for q in [[-0.075, -0.20], [0.075, -0.20], [-0.075, 0.18], [0.075, 0.18]]:
			var leg := Node3D.new()
			d.body.add_child(leg)
			leg.position = Vector3(q[0], 0.33, q[1])
			Kit.node(leg, Kit.new().add(Kit.block(Vector3(0.048, 0.18, 0.062), 0.02), coat, Vector3(0, -0.075, 0.012), Vector3(-10, 0, 0)).add(Kit.tube(0.017, 0.017, 0.16, 10), dark, Vector3(0, -0.225, 0.012), Vector3(9, 0, 0)).add(Kit.block(Vector3(0.05, 0.03, 0.075), 0.013), dark, Vector3(0, -0.312, -0.008)).build()).visibility_range_end = 40
			d.legs.append(leg)
		var tail := Node3D.new()
		d.body.add_child(tail)
		tail.position = Vector3(0, 0.43, 0.25)
		Kit.node(tail, Kit.new().add(Kit.tube(0.006, 0.014, 0.20, 8), dark, Vector3(0, 0.085, 0.04), Vector3(28, 0, 0)).build()).visibility_range_end = 30
		d.tail = tail
		add_child(d.line)
		Kit.node(d.line, Kit.new().add(Kit.tube(0.005, 0.005, 1.0, 6), Kit.shell(Color(0.60, 0.08, 0.05), 0.7, 0.0)).build()).visibility_range_end = 30
		dogs.append(d)

func _trot(dt: float) -> void:
	var held := body.transform * _bone("middle_01_r")
	for d in dogs:
		d.beat += dt * (4.2 / d.big if pace > 0.1 else 0.0)
		var wander := Vector3(0.09 * sin(d.beat * 0.17), 0, 0.12 * sin(d.beat * 0.11 + 1.0))
		var b: Node3D = d.body
		b.position = Vector3(d.at.x, 0.012 * absf(sin(d.beat)) if pace > 0.1 else 0.0, -d.at.z) + wander
		b.rotation.y = 0.18 * cos(d.beat * 0.17)
		for i in 4: (d.legs[i] as Node3D).rotation.x = (0.55 * sin(d.beat + (PI if i in [1, 2] else 0.0))) if pace > 0.1 else 0.0
		(d.tail as Node3D).rotation.z = 0.6 * sin(Time.get_ticks_msec() * 0.016 + d.big * 5.0)
		var collar := b.transform * Vector3(0, 0.50, -0.27)
		var way := collar - held
		(d.line as Node3D).transform = Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1)), (held + collar) / 2)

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

func _belly() -> float: return _skin_at(0.0, -0.22, false)
func _bone(n: String) -> Vector3: return sk.get_bone_global_pose(sk.find_bone(n)).origin

func _hands() -> void: # props follow the hands that hold them
	match act:
		"Sweep":
			var a := _bone("middle_01_r")
			var b := _bone("middle_01_l")
			var up := (a - b).normalized()
			(props.Sweep as Node3D).transform = Transform3D(Basis(Quaternion(Vector3.UP, up)), a + up * 0.08)
		"Tray": (props.Tray as Node3D).transform = Transform3D(Basis.IDENTITY, _bone("middle_01_l") + Vector3(0.0, 0.035, 0.02))
		"Strum":
			var hip := _bone("pelvis")
			var fret := _bone("middle_01_l")
			var hole := hip + Vector3(-0.04, 0.16, 0.0)
			hole.z = maxf(_bone("spine_02").z + _belly() + 0.055, hip.z + 0.12)
			var along := (fret + Vector3(0, 0, -0.02) - hole).normalized()
			var out := (Vector3(0, 0.12, 1) - along * along.dot(Vector3(0, 0.12, 1))).normalized()
			(props.Strum as Node3D).transform = Transform3D(Basis(along, out.cross(along), out), hole)
		"Carry": (props.Carry as Node3D).transform = Transform3D(Basis.IDENTITY, (_bone("hand_r") + _bone("hand_l")) / 2)
		"Water": (props.Water as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.45), _bone("middle_01_r"))
		"Phone":
			var h := _bone("middle_01_l")
			(props.Phone as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.55), h + Vector3(-0.01, 0.045, 0.0))
		"Lead": (props.Lead as Node3D).transform = Transform3D(Basis.IDENTITY, _bone("middle_01_r"))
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
	if want != act: pace = 0.0
	if beat > 0 and want == act: # to the end of the beat, turn round, and back
		pace = move_toward(pace, PACE.get(act, 0.0), dt * 1.4)
		gone += pace * dt
		var leg := fposmod(gone, beat * 2)
		var back := leg > beat
		turn = rotate_toward(turn, PI if back else 0.0, dt * 2.4)
		transform = home * Transform3D(Basis(Vector3.UP, turn), Vector3(0, 0, -(beat * 2 - leg if back else leg)))
	lag += dt
	if lag < clampf((far - 10.0) * 0.0024, 0.0, 0.10): return # further off, fewer frames
	play.advance(lag * (PACE[act] / 1.15 if PACE.has(act) and want == act else 1.0))
	if not dogs.is_empty(): _trot(lag)
	_hands()
	lag = 0.0

func hear(at: Vector3, reach: float) -> void:
	if global_position.distance_to(at) < reach: afraid = maxf(afraid, randf_range(5.0, 8.0))
