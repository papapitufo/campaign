class_name Loot
extends RefCounted
# Small models for everything that is not a gun. Faces -Z, sits on the floor.
static var made := {}

static func model(type: int) -> Node3D:
	if not made.has(type): made[type] = _build(type)
	var n := Node3D.new()
	Kit.node(n, made[type])
	return n

# A soft upright light that marks something worth walking to
static func beam(c: Color, tall: bool) -> MeshInstance3D:
	var k := "beam%s" % c.to_html()
	if not made.has(k):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.albedo_color = Color(c, 0.75)
		m.disable_receive_shadows = true
		var img := Image.create(32, 64, false, Image.FORMAT_RGBA8)
		for y in 64: for x in 32: img.set_pixel(x, y, Color(1, 1, 1, pow(1.0 - absf(x - 15.5) / 16.0, 2.2) * pow(y / 63.0, 1.3)))
		m.albedo_texture = ImageTexture.create_from_image(img)
		made[k] = m
	var q := QuadMesh.new()
	q.size = Vector2(0.55, 7.0 if tall else 3.6)
	q.center_offset.y = q.size.y / 2
	q.material = made[k]
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.visibility_range_end = 160.0 if tall else 95.0
	return mi

static func _build(type: int) -> ArrayMesh:
	var k := Kit.new()
	var steel := Kit.shell(Color(0.22, 0.23, 0.24), 0.4, 0.8)
	var dark := Kit.shell(Color(0.05, 0.052, 0.056), 0.5, 0.4)
	var side := Vector3(0, 0, 90)
	match type:
		Rules.AMMO: # steel ammunition box with a band and rounds on top
			var olive := Kit.shell(Color(0.20, 0.21, 0.14), 0.55, 0.3)
			k.add(Kit.block(Vector3(0.40, 0.24, 0.20), 0.015), olive, Vector3(0, 0.12, 0)).add(Kit.block(Vector3(0.42, 0.035, 0.215), 0.01), olive, Vector3(0, 0.245, 0))
			k.add(Kit.block(Vector3(0.41, 0.05, 0.205), 0.004), Kit.shell(Color(0.85, 0.35, 0.08), 0.5, 0.0), Vector3(0, 0.13, 0)).add(Kit.block(Vector3(0.16, 0.02, 0.03), 0.008), steel, Vector3(0, 0.285, 0))
			for x in [-0.07, 0.07]: k.add(Kit.tube(0.007, 0.007, 0.03, 8), steel, Vector3(x, 0.27, 0))
			for i in 5: k.add(Kit.tube(0.002, 0.013, 0.08, 10), Kit.shell(Color(0.70, 0.47, 0.18), 0.3, 0.9), Vector3(-0.14 + i * 0.035, 0.04, 0.16), Vector3(90, i * 14.0, 0))
		Rules.BALM: # repair cell: glass tube in a metal cage
			k.add(Kit.tube(0.055, 0.055, 0.20, 20), Kit.glow(Color(0.25, 1.0, 0.45), 1.6), Vector3(0, 0.17, 0))
			for y in [0.05, 0.29]: k.add(Kit.tube(0.075, 0.075, 0.06, 20), steel, Vector3(0, y, 0))
			for i in 4: k.add(Kit.tube(0.008, 0.008, 0.24, 8), steel, Vector3(cos(i * PI / 2) * 0.066, 0.17, sin(i * PI / 2) * 0.066))
			k.add(Kit.tube(0.03, 0.03, 0.04, 12), dark, Vector3(0, 0.335, 0))
		Rules.PLATE: # armour plate leaning on its carry frame
			var pale := Kit.shell(Color(0.38, 0.42, 0.44), 0.42, 0.5)
			k.add(Kit.block(Vector3(0.36, 0.40, 0.04), 0.015), pale, Vector3(0, 0.23, 0), Vector3(-14, 0, 0)).add(Kit.block(Vector3(0.24, 0.26, 0.04), 0.012), pale, Vector3(0, 0.245, 0.028), Vector3(-14, 0, 0))
			k.add(Kit.block(Vector3(0.20, 0.022, 0.05), 0.006), Kit.glow(Color(0.3, 0.75, 1.0), 2.0), Vector3(0, 0.33, 0.032), Vector3(-14, 0, 0))
			for x in [-0.14, 0.14]: k.add(Kit.tube(0.012, 0.012, 0.05, 6), steel, Vector3(x, 0.38, 0.03), Vector3(76, 0, 0))
		Rules.FRAGS:
			k.add(Kit.tube(0.042, 0.042, 0.11, 16), Kit.shell(Color(0.35, 0.09, 0.05), 0.5, 0.3), Vector3.ZERO)
			for y in [-0.05, -0.017, 0.017, 0.05]: k.add(Kit.tube(0.047, 0.047, 0.014, 16), dark, Vector3(0, y, 0))
			k.add(Kit.tube(0.018, 0.026, 0.05, 12), steel, Vector3(0, 0.08, 0)).add(Kit.block(Vector3(0.012, 0.09, 0.02), 0.004), steel, Vector3(0.045, 0.06, 0), Vector3(0, 0, -14))
		Rules.SMOKES:
			k.add(Kit.tube(0.036, 0.036, 0.15, 16), Kit.shell(Color(0.55, 0.56, 0.55), 0.5, 0.3), Vector3.ZERO).add(Kit.tube(0.038, 0.038, 0.025, 16), Kit.shell(Color(0.75, 0.5, 0.08), 0.5, 0.0), Vector3(0, 0.03, 0))
			for y in [-0.075, 0.075]: k.add(Kit.tube(0.038, 0.038, 0.014, 16), dark, Vector3(0, y, 0))
			k.add(Kit.tube(0.016, 0.022, 0.04, 12), steel, Vector3(0, 0.10, 0))
		Rules.SKIPS: # slim finned dart with a contact cap
			var orange := Kit.shell(Color(0.62, 0.24, 0.04), 0.45, 0.2)
			k.add(Kit.tube(0.030, 0.030, 0.13, 16), orange, Vector3.ZERO).add(Kit.tube(0.008, 0.030, 0.05, 16), steel, Vector3(0, 0.09, 0)).add(Kit.tube(0.011, 0.011, 0.02, 10), Kit.glow(Color(1.0, 0.35, 0.05), 2.0), Vector3(0, 0.12, 0))
			for i in 4: k.add(Kit.block(Vector3(0.045, 0.05, 0.005), 0.002), dark, Vector3(cos(i * PI / 2) * 0.042, -0.065, sin(i * PI / 2) * 0.042), Vector3(0, -i * 90, 0))
			for y in [-0.03, 0.03]: k.add(Kit.tube(0.032, 0.032, 0.01, 16), dark, Vector3(0, y, 0))
		Rules.KETTLES: # a fat drum of trouble with a handle
			k.add(Kit.tube(0.10, 0.11, 0.17, 24), Kit.shell(Color(0.30, 0.05, 0.035), 0.5, 0.35), Vector3(0, 0.09, 0)).add(Kit.tube(0.055, 0.10, 0.035, 24), steel, Vector3(0, 0.19, 0))
			for y in [0.02, 0.09, 0.16]: k.add(Kit.tube(0.113, 0.113, 0.018, 24), dark, Vector3(0, y, 0))
			k.add(Kit.hoop(0.045, 0.058), steel, Vector3(0, 0.235, 0), Vector3(90, 0, 0)).add(Kit.block(Vector3(0.07, 0.05, 0.012), 0.004), Kit.glow(Color(1.0, 0.25, 0.05), 2.4), Vector3(0, 0.125, -0.108))
		Rules.HORNETS: # four little rockets in a clip
			for i in 4:
				var x := (i - 1.5) * 0.072
				k.add(Kit.tube(0.024, 0.024, 0.20, 14), Kit.shell(Color(0.42, 0.43, 0.38), 0.45, 0.3), Vector3(x, 0.15, 0)).add(Kit.tube(0.004, 0.024, 0.06, 14), Kit.shell(Color(0.70, 0.10, 0.03), 0.4, 0.1), Vector3(x, 0.28, 0)).add(Kit.tube(0.026, 0.026, 0.02, 14), Kit.shell(Color(0.85, 0.50, 0.03), 0.5, 0.0), Vector3(x, 0.215, 0))
				k.add(Kit.tube(0.018, 0.013, 0.03, 12), dark, Vector3(x, 0.035, 0))
			for y in [0.09, 0.18]: k.add(Kit.block(Vector3(0.31, 0.030, 0.070), 0.008), dark, Vector3(0, y, 0))
		-1: # one of them, on its way: nose along -Z
			var fwd := Vector3(-90, 0, 0)
			k.add(Kit.tube(0.028, 0.028, 0.24, 12), Kit.shell(Color(0.42, 0.43, 0.38), 0.45, 0.3), Vector3.ZERO, fwd).add(Kit.tube(0.004, 0.028, 0.07, 12), Kit.shell(Color(0.70, 0.10, 0.03), 0.4, 0.1), Vector3(0, 0, -0.155), fwd)
			for i in 4: k.add(Kit.block(Vector3(0.060, 0.005, 0.06), 0.002), dark, Vector3(cos(i * PI / 2) * 0.045, sin(i * PI / 2) * 0.045, 0.10), Vector3(0, 0, i * 90))
			k.add(Kit.tube(0.020, 0.012, 0.05, 10), Kit.glow(Color(1.0, 0.55, 0.15), 6.0), Vector3(0, 0, 0.145), fwd)
		Rules.KIT: # repair kit: a white case with a green cross
			var white := Kit.shell(Color(0.78, 0.80, 0.78), 0.42, 0.05)
			var cross := Kit.glow(Color(0.15, 1.0, 0.40), 1.5)
			k.add(Kit.block(Vector3(0.46, 0.32, 0.20), 0.03), white, Vector3(0, 0.18, 0)).add(Kit.block(Vector3(0.47, 0.02, 0.21), 0.006), dark, Vector3(0, 0.24, 0))
			for z in [-1, 1]: k.add(Kit.block(Vector3(0.17, 0.05, 0.01), 0.003), cross, Vector3(0, 0.15, z * 0.102)).add(Kit.block(Vector3(0.05, 0.17, 0.01), 0.003), cross, Vector3(0, 0.15, z * 0.102))
			k.add(Kit.block(Vector3(0.18, 0.025, 0.035), 0.01), dark, Vector3(0, 0.385, 0))
			for x in [-0.08, 0.08]: k.add(Kit.block(Vector3(0.02, 0.05, 0.03), 0.005), steel, Vector3(x, 0.355, 0)).add(Kit.block(Vector3(0.04, 0.05, 0.02), 0.005), steel, Vector3(x * 1.8, 0.24, -0.105))
		Rules.CORE: # the power core of a beaten robot, still warm
			k.add(Kit.tube(0.09, 0.09, 0.20, 6), Kit.glow(Color(1.0, 0.62, 0.12), 2.2), Vector3(0, 0.22, 0))
			for y in [0.09, 0.35]: k.add(Kit.tube(0.14, 0.14, 0.06, 6), steel, Vector3(0, y, 0))
			for i in 3: k.add(Kit.block(Vector3(0.035, 0.32, 0.035), 0.008), dark, Vector3(cos(i * TAU / 3) * 0.12, 0.22, sin(i * TAU / 3) * 0.12))
			for i in 5: k.add(Kit.tube(0.008, 0.008, 0.22, 6), Kit.shell(Color(0.25, 0.03, 0.02), 0.6, 0.0), Vector3(cos(i * 1.3) * 0.2, 0.03, sin(i * 1.3) * 0.2), Vector3(88, i * 70, 0))
		Rules.GOLD: # a breastplate nobody could overlook, on a velvet stand
			var gold := Kit.shell(Color(1.0, 0.62, 0.14), 0.18, 0.95)
			k.add(Kit.block(Vector3(0.52, 0.10, 0.34), 0.03), Kit.shell(Color(0.24, 0.02, 0.04), 0.9, 0.0), Vector3(0, 0.05, 0))
			k.add(Kit.block(Vector3(0.46, 0.44, 0.10), 0.05), gold, Vector3(0, 0.36, 0), Vector3(-10, 0, 0)).add(Kit.block(Vector3(0.30, 0.30, 0.10), 0.04), gold, Vector3(0, 0.37, 0.035), Vector3(-10, 0, 0))
			for x in [-0.27, 0.27]: k.add(Kit.block(Vector3(0.16, 0.14, 0.16), 0.05), gold, Vector3(x, 0.56, -0.02), Vector3(0, 0, -x * 70))
			k.add(Kit.tube(0.055, 0.055, 0.03, 6), Kit.glow(Color(1.0, 0.85, 0.5), 3.0), Vector3(0, 0.40, 0.095), Vector3(80, 0, 0))
		Rules.FIT: # scope
			k.add(Kit.tube(0.017, 0.017, 0.17, 18), dark, Vector3(0, 0.035, 0), Vector3(90, 0, 0)).add(Kit.tube(0.027, 0.020, 0.05, 18), dark, Vector3(0, 0.035, -0.105), Vector3(-90, 0, 0)).add(Kit.tube(0.024, 0.019, 0.04, 18), dark, Vector3(0, 0.035, 0.095), Vector3(90, 0, 0))
			k.add(Kit.tube(0.022, 0.022, 0.003, 18), Kit.shell(Color(0.02, 0.05, 0.09), 0.04, 0.6), Vector3(0, 0.035, -0.1305), Vector3(90, 0, 0)).add(Kit.tube(0.011, 0.011, 0.03, 12), steel, Vector3(0, 0.06, 0)).add(Kit.tube(0.011, 0.011, 0.03, 12), steel, Vector3(0.025, 0.035, 0), side)
			for z in [-0.045, 0.045]: k.add(Kit.block(Vector3(0.02, 0.04, 0.016), 0.003), steel, Vector3(0, 0.012, z))
		Rules.FIT + 1: # grip
			k.add(Kit.block(Vector3(0.034, 0.12, 0.042), 0.014), dark, Vector3(0, 0.07, 0), Vector3(12, 0, 0)).add(Kit.block(Vector3(0.038, 0.02, 0.09), 0.005), steel, Vector3(0, 0.135, 0))
			for i in 4: k.add(Kit.block(Vector3(0.037, 0.006, 0.046), 0.002), steel, Vector3(0, 0.03 + i * 0.022, -0.014 + i * 0.005), Vector3(12, 0, 0))
		Rules.FIT + 2: # long magazine
			for i in 7: k.add(Kit.block(Vector3(0.026, 0.036, 0.062), 0.005), dark if i % 2 else steel, Vector3(0, 0.02 + i * 0.031, -0.002 * i * i))
			k.add(Kit.tube(0.002, 0.009, 0.05, 8), Kit.shell(Color(0.70, 0.47, 0.18), 0.3, 0.9), Vector3(0, 0.235, -0.075), Vector3(-90, 0, 0))
		Rules.FIT + 3: # silencer
			k.add(Kit.tube(0.021, 0.021, 0.19, 20), dark, Vector3.ZERO, Vector3(90, 0, 0))
			for z in [-0.09, -0.05, 0.05, 0.09]: k.add(Kit.tube(0.0225, 0.0225, 0.01, 20), steel, Vector3(0, 0, z), Vector3(90, 0, 0))
	return k.build()
