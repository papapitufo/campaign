class_name ParcelLook
extends Node3D
# How the deliveries of shared/parcels.gd arrive: a cargo drone, a crate under a canopy, a painted cross on the ground, and four
# sides falling open. Everything follows the match clock; what was in the crate is loot from the server.
var parcels: Parcels
var shows: Array = [] # one for each delivery
var hum: AudioStreamPlayer3D
signal landed(at: Vector3)
const GOLD := Color(1.0, 0.70, 0.16)

func setup(p: Parcels) -> void:
	parcels = p
	for q in p.list:
		var s := {"q": q, "drone": _drone(), "crate": Node3D.new(), "sides": [], "sail": _sail(), "mark": _mark(), "beam": _beam(), "down": false}
		for n in [s.drone, s.crate, s.mark, s.beam]:
			add_child(n)
			n.visible = false
		s.crate.add_child(s.sail)
		var wood := Kit.shell(Color(0.42, 0.28, 0.13), 0.85, 0.0)
		var band := Kit.shell(Color(0.75, 0.42, 0.03), 0.4, 0.3)
		var steel := Kit.shell(Color(0.30, 0.31, 0.33), 0.4, 0.8)
		var floor_ := Kit.new()
		for k in 5: floor_.add(BoxMesh.new(), wood, Vector3((k - 2) * 0.35, 0.05, 0), Vector3.ZERO, Vector3(0.31, 0.05, 1.7))
		for k in [-0.6, 0.0, 0.6]: floor_.add(BoxMesh.new(), wood, Vector3(0, 0.0, k), Vector3.ZERO, Vector3(1.7, 0.07, 0.12))
		Kit.node(s.crate, floor_.build())
		for i in 4: # hinged at the foot
			var hinge := Node3D.new()
			s.crate.add_child(hinge)
			hinge.position = Basis(Vector3.UP, i * PI / 2) * Vector3(0, 0.08, 0.86)
			hinge.rotation.y = i * PI / 2
			var leaf := Node3D.new()
			hinge.add_child(leaf)
			var kit := Kit.new()
			for k in 5: kit.add(BoxMesh.new(), wood, Vector3((k - 2) * 0.345, 0.85, 0), Vector3.ZERO, Vector3(0.325, 1.66, 0.05))
			for y in [0.10, 1.60]: kit.add(BoxMesh.new(), band, Vector3(0, y, 0.035), Vector3.ZERO, Vector3(1.76, 0.16, 0.04))
			for x in [-0.80, 0.80]: kit.add(BoxMesh.new(), steel, Vector3(x, 0.85, 0.035), Vector3.ZERO, Vector3(0.12, 1.66, 0.05))
			Kit.node(leaf, kit.build())
			var l := Label3D.new()
			l.text = ["SPECIAL\nDELIVERY", "THIS WAY\nUP", "MIND\nYOUR HEAD", "ACME\nExpress"][i]
			l.font_size = 64
			l.pixel_size = 0.0045
			l.outline_size = 0
			l.modulate = Color(0.10, 0.07, 0.04)
			l.position = Vector3(0, 0.86, 0.034)
			l.visibility_range_end = 60.0
			leaf.add_child(l)
			s.sides.append(leaf)
		shows.append(s)
	Scenery.loose(self)
	hum = AudioStreamPlayer3D.new()
	hum.stream = Sounds.bank["motor"]
	hum.unit_size = 26
	hum.max_distance = 260
	hum.pitch_scale = 1.7
	hum.volume_db = -60
	add_child(hum)

func _drone() -> Node3D: # "the mule": a flat body, six arms with spinning blades, lamps underneath
	var n := Node3D.new()
	var k := Kit.new()
	var body := Kit.shell(Color(0.62, 0.61, 0.56), 0.45, 0.2)
	var dark := Kit.shell(Color(0.05, 0.052, 0.056), 0.5, 0.4)
	var band := Kit.shell(Color(0.75, 0.42, 0.03), 0.4, 0.3)
	k.add(Kit.block(Vector3(2.6, 0.7, 4.2), 0.3), body, Vector3.ZERO).add(Kit.block(Vector3(2.66, 0.18, 1.0), 0.08), band, Vector3(0, 0.05, 0.6)).add(Kit.block(Vector3(1.6, 0.4, 1.0), 0.16), dark, Vector3(0, 0.05, -1.75))
	for z in [-1.7, 0.0, 1.7]:
		for x in [-1, 1]:
			k.add(Kit.block(Vector3(1.9, 0.14, 0.22), 0.05), dark, Vector3(x * 2.0, 0.2, z)).add(Kit.tube(0.16, 0.20, 0.5, 12), body, Vector3(x * 2.9, 0.35, z)).add(Kit.hoop(1.02, 1.10), band, Vector3(x * 2.9, 0.62, z))
			k.add(Kit.block(Vector3(0.14, 0.08, 0.06), 0.02), Kit.glow(Color(1.0, 0.15, 0.05) if x < 0 else Color(0.2, 1.0, 0.3), 5.0), Vector3(x * 2.9, 0.05, z))
	for z in [-0.9, 0.9]: k.add(Kit.block(Vector3(0.3, 0.06, 0.3), 0.02), Kit.glow(Color(1.0, 0.9, 0.7), 6.0), Vector3(0, -0.36, z))
	Kit.node(n, k.build())
	for z in [-1.7, 0.0, 1.7]:
		for x in [-1, 1]:
			var b := Kit.node(n, Kit.block(Vector3(1.95, 0.02, 0.13), 0.01), Vector3(x * 2.9, 0.63, z))
			b.material_override = dark
			b.set_meta("spin", x)
	n.scale = Vector3.ONE * 1.25
	return n

func _sail() -> Node3D: # striped dome and its lines
	var n := Node3D.new()
	var st := {}
	for c in 2:
		st[c] = SurfaceTool.new()
		st[c].begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var a := i * TAU / 24.0
		var u := j / 6.0
		var r := 2.9 * sin(u * PI * 0.5) * (1.0 + 0.04 * cos(a * 12.0) * u)
		return Vector3(cos(a) * r, 5.4 + 1.7 * cos(u * PI * 0.5), sin(a) * r)
	for i in 24: for j in 6:
		for q in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]: st[(i / 2) % 2].add_vertex(at.call(q[0], q[1]))
	for c in 2:
		st[c].generate_normals()
		var m := StandardMaterial3D.new()
		m.albedo_color = [Color(0.85, 0.20, 0.04), Color(0.88, 0.85, 0.76)][c]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.85
		m.backlight_enabled = true
		m.backlight = m.albedo_color * 0.5
		Kit.node(n, st[c].commit()).material_override = m
	var lines := Kit.new()
	for i in 8:
		var a := i * TAU / 8 + 0.13
		var top := Vector3(cos(a) * 2.85, 5.4, sin(a) * 2.85)
		var foot := Vector3(signf(cos(a)) * 0.8, 1.75, signf(sin(a)) * 0.8)
		var d := top - foot
		var turn := Basis(Quaternion(Vector3.UP, d.normalized())).get_euler() * 180.0 / PI
		lines.add(Kit.tube(0.012, 0.012, 1.0, 5), Kit.shell(Color(0.1, 0.1, 0.1), 0.9, 0.0), (top + foot) / 2, turn, Vector3(1, d.length(), 1))
	Kit.node(n, lines.build())
	return n

func _mark() -> MeshInstance3D: # where not to stand
	var mi := MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(5, 5)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(GOLD, 0.8)
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128: for x in 128:
		var p := Vector2(x - 63.5, y - 63.5) / 63.5
		var ring := absf(p.length() - 0.85) < 0.06
		var cross := (absf(p.x) < 0.07 or absf(p.y) < 0.07) and p.length() < 0.62 and p.length() > 0.2
		img.set_pixel(x, y, Color(1, 1, 1, 1.0 if ring or cross else 0.0))
	img.generate_mipmaps()
	m.albedo_texture = ImageTexture.create_from_image(img)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _beam() -> MeshInstance3D: # seen over the rooftops
	var mi := Loot.beam(GOLD, true)
	var q := QuadMesh.new()
	q.size = Vector2(3.6, 110)
	q.center_offset.y = 55
	q.material = (mi.mesh as QuadMesh).material
	mi.mesh = q
	mi.visibility_range_end = 0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func show_state(t: float, dt: float) -> void:
	var flying := false
	for s in shows:
		var q: Dictionary = s.q
		var let_go: float = q.lands - Parcels.FALL
		var way := Basis(Vector3.UP, q.way)
		var gone: float = t - let_go
		var known: bool = t >= q.called
		s.mark.visible = known and t < q.lands
		s.mark.position = q.at + Vector3(0, 0.06, 0)
		s.mark.rotation.y = t * 0.6
		s.mark.scale = Vector3.ONE * (1.0 + 0.08 * sin(t * 6.0))
		s.beam.visible = known and t < q.lands + 45.0
		s.beam.position = q.at
		s.drone.visible = known and gone < 16.0
		if s.drone.visible: # slows down over the spot, then hurries off
			var along: float = -absf(gone) * 13.0 - 0.0 if gone < 0 else gone * gone * 1.1 + gone * 4.0
			if gone < 0: along = -(pow(-gone, 1.25) * 11.0)
			var bank: float = clampf(-gone * 0.03, -0.25, 0.12)
			s.drone.transform = Transform3D(way * Basis(Vector3.RIGHT, -bank) * Basis.from_scale(Vector3.ONE * 1.25), q.at + Vector3(0, Parcels.HIGH + 3.4 + maxf(gone, 0.0) * 1.6 + sin(t * 1.7) * 0.4, 0) + way * Vector3(0, 0, -along))
			for b in s.drone.get_children(): if b.has_meta("spin"): b.rotation.y += dt * 38.0 * b.get_meta("spin")
			hum.position = s.drone.position
			hum.volume_db = -2.0
			flying = true
		s.crate.visible = known and (t < q.lands + 200.0)
		if not s.crate.visible: continue
		if gone < 0: # slung under the drone
			s.crate.transform = Transform3D(way, s.drone.position - Vector3(0, 2.6, 0))
			s.sail.visible = false
			_open(s, 0.0)
		elif t < q.lands:
			var u: float = gone / Parcels.FALL
			var high: float = Parcels.HIGH * (1.0 - (u * 1.12 - 0.12 * (1.0 - exp(-u * 12.0)) if u > 0.0 else 0.0))
			high = maxf(high, 0.0) * smoothstep(1.0, 0.97, u) + (1.0 - u) * 2.0 * (1.0 - smoothstep(1.0, 0.97, u))
			var swing := sin(gone * 1.9) * 0.10 * (1.0 - u)
			s.crate.transform = Transform3D(way * Basis.from_euler(Vector3(swing, gone * 0.10, swing * 0.6)), q.at + Vector3(0, high, 0))
			s.sail.visible = true
			var full := smoothstep(0.1, 1.0, gone)
			s.sail.scale = Vector3(lerpf(0.12, 1.0, full), lerpf(0.7, 1.0, full), lerpf(0.12, 1.0, full))
			s.sail.position = Vector3.ZERO
			s.sail.rotation = Vector3.ZERO
			_open(s, 0.0)
		else:
			var since: float = t - q.lands
			s.crate.transform = Transform3D(way, q.at + Vector3(0, 0.05, 0))
			_open(s, clampf((since - 0.15) / 0.55, 0.0, 1.0))
			s.sail.visible = since < 5.0 # slides off and folds up beside it
			var flop := smoothstep(0.0, 1.6, since)
			s.sail.position = Vector3(3.4, -4.6, 0.6) * flop
			s.sail.rotation = Vector3(0.0, 0.0, -0.5 * flop)
			s.sail.scale = Vector3(1.0 + 0.15 * flop, lerpf(1.0, 0.10, flop), 1.0) if since < 4.0 else Vector3(1.15, 0.10, 1.0) * maxf(0.02, 5.0 - since)
			if not s.down:
				s.down = true
				if since < 1.5: landed.emit(q.at)
	if flying != hum.playing:
		if flying: hum.play()
		else: hum.stop()

func _open(s: Dictionary, u: float) -> void:
	for i in 4: s.sides[i].rotation.x = u * u * (PI / 2 + 0.02) if u < 1.0 else PI / 2 + 0.02
