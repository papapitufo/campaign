class_name Loot
extends RefCounted
# Small models for everything that is not a gun. Faces -Z, sits on the floor.
static var made := {}

static func model(type: int) -> Node3D:
	if not made.has(type): made[type] = _build(type)
	var n := Node3D.new()
	Kit.node(n, made[type])
	return n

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
