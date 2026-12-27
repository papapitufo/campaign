class_name Doors
extends Node3D
# How the doors of the arena look and swing. Whether one is open, and that a shut one stops robots and bullets, is decided in
# shared/arena.gd (doors) and server/server.gd (_use_door); open leaves are only for the eye, so nobody snags on them.
const PAINT := [Color(0.20, 0.022, 0.022), Color(0.018, 0.045, 0.12), Color(0.014, 0.075, 0.045), Color(0.022, 0.023, 0.026), Color(0.30, 0.15, 0.06), Color(0.42, 0.26, 0.04), Color(0.02, 0.13, 0.14), Color(0.52, 0.49, 0.41)]
const FAR := 75.0
var list: Array = [] # {frame, wide, kind, leaves, open, way}
var near: Array = []
var look := 0.0
static var made := {}
signal moved(at: Vector3, kind: String, opening: bool)

func setup(a: Arena) -> void:
	var glass := PlacesLook._glass()
	var i := 0
	for door in a.doors:
		var q := [door.o, door.wide, door.high, door.kind]
		var o: Transform3D = q[0]
		var kind: String = q[3]
		var high := minf(q[2] - 0.08, 2.2 if q[2] < 2.6 else 2.34)
		var d := {"frame": o, "wide": q[1], "kind": kind, "leaves": [], "open": 0.0, "way": 1.0, "was": false, "door": door}
		var root := Node3D.new()
		add_child(root)
		root.transform = o
		var leaf: float = q[1] / 2.0 - 0.07 if kind != "room" else q[1] - 0.13
		for s in [-1.0, 1.0] if kind != "room" else [-1.0]:
			var m := Kit.node(root, _leaf(kind, leaf, high, i % PAINT.size(), glass, s))
			m.position = Vector3(s * (q[1] / 2.0 - 0.065), 0.02, 0)
			m.visibility_range_end = FAR
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			d.leaves.append(m)
		var top := Kit.node(root, _top(kind, q[1], high, q[2], i % PAINT.size(), glass))
		top.visibility_range_end = FAR
		top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		list.append(d)
		i += 1

# One leaf, hung at its outer edge (x = 0) and reaching towards the middle
static func _leaf(kind: String, w: float, h: float, c: int, glass: Material, s: float) -> ArrayMesh:
	var k := "%s %.2f %.2f %d %d" % [kind, w, h, c if kind == "wood" else 0, s]
	if made.has(k): return made[k]
	var kit := Kit.new()
	var brass := Kit.shell(Color(0.62, 0.42, 0.14), 0.28, 0.9)
	var steel := Kit.shell(Color(0.45, 0.46, 0.47), 0.3, 0.85)
	var body: Material = {"wood": Kit.shell(PAINT[c], 0.42, 0.0), "steel": Kit.shell(Color(0.13, 0.15, 0.15), 0.5, 0.35), "glass": Kit.shell(Color(0.16, 0.12, 0.075), 0.35, 0.7), "slide": Kit.shell(Color(0.03, 0.032, 0.035), 0.4, 0.5), "room": Kit.shell(Color(0.26, 0.13, 0.055), 0.45, 0.0)}[kind]
	var bar := func(x0: float, x1: float, y0: float, y1: float, deep: float, m: Material) -> void:
		kit.add(BoxMesh.new(), m, Vector3(-s * (x0 + x1) / 2, (y0 + y1) / 2, 0), Vector3.ZERO, Vector3(x1 - x0, y1 - y0, deep))
	var solid := kind == "room"
	if solid: kind = "wood"
	var rim: float = {"wood": 0.115, "steel": 0.16, "glass": 0.07, "slide": 0.045}[kind]
	var sill: float = {"wood": 0.98, "steel": 1.30, "glass": 0.24, "slide": 0.09}[kind]
	bar.call(0.0, rim, 0.0, h, 0.05, body)
	bar.call(w - rim, w, 0.0, h, 0.05, body)
	bar.call(rim, w - rim, h - rim, h, 0.05, body)
	bar.call(rim, w - rim, 0.0, sill, 0.05 if kind != "wood" else 0.03, body)
	if kind == "wood": # raised panels, a rail between them, a glazing bar, a brass plate along the foot
		bar.call(rim, w - rim, 0.0, 0.16, 0.05, body)
		bar.call(rim, w - rim, sill - 0.12, sill, 0.05, body)
		bar.call(rim + 0.05, w - rim - 0.05, 0.22, sill - 0.18, 0.048, body)
		bar.call(rim, w - rim, (sill + h) / 2 - 0.018, (sill + h) / 2 + 0.018, 0.04, body)
		bar.call(rim * 0.4, w - rim * 0.4, 0.02, 0.14, 0.056, brass)
	for z in [-1, 1]: # handles both sides
		var x := -s * (w - rim * 0.5)
		if kind in ["wood", "steel"]:
			kit.add(Kit.tube(0.018, 0.018, 0.10, 12), brass if kind == "wood" else steel, Vector3(x, 1.04, z * 0.055), Vector3(90, 0, 0), Vector3(1, 0.6, 1))
			kit.add(Kit.tube(0.013, 0.013, 0.13, 12), brass if kind == "wood" else steel, Vector3(x + s * 0.05, 1.04, z * 0.080), Vector3(0, 0, 90))
			kit.add(BoxMesh.new(), brass if kind == "wood" else steel, Vector3(x, 1.02, z * 0.027), Vector3.ZERO, Vector3(0.05, 0.20, 0.006))
		else:
			kit.add(Kit.tube(0.014, 0.014, 0.95, 12), steel, Vector3(x + s * 0.02, 1.15, z * 0.075))
			for y in [0.78, 1.52]: kit.add(Kit.tube(0.010, 0.010, 0.05, 8), steel, Vector3(x + s * 0.02, y, z * 0.048), Vector3(90, 0, 0))
	kit.add(BoxMesh.new(), body if solid else glass, Vector3(-s * w / 2, (sill + h - rim) / 2, 0), Vector3.ZERO, Vector3(w - rim * 2, h - rim - sill, 0.012))
	made[k] = kit.build()
	return made[k]

# Frame round the leaves and the light above them
static func _top(kind: String, w: float, h: float, high: float, c: int, glass: Material) -> ArrayMesh:
	var k := "top %s %.2f %.2f %.2f %d" % [kind, w, h, high, c if kind == "wood" else 0]
	if made.has(k): return made[k]
	var kit := Kit.new()
	var body: Material = {"wood": Kit.shell(PAINT[c], 0.42, 0.0), "steel": Kit.shell(Color(0.13, 0.15, 0.15), 0.5, 0.35), "glass": Kit.shell(Color(0.16, 0.12, 0.075), 0.35, 0.7), "slide": Kit.shell(Color(0.03, 0.032, 0.035), 0.4, 0.5), "room": Kit.shell(Color(0.26, 0.13, 0.055), 0.45, 0.0)}[kind]
	for x in [-1, 1]: kit.add(BoxMesh.new(), body, Vector3(x * (w / 2 - 0.03), high / 2, 0), Vector3.ZERO, Vector3(0.07, high, 0.13))
	kit.add(BoxMesh.new(), body, Vector3(0, h + 0.05, 0), Vector3.ZERO, Vector3(w, 0.07 if kind != "slide" else 0.13, 0.13 if kind != "slide" else 0.20))
	if high - h > 0.2:
		kit.add(BoxMesh.new(), body, Vector3(0, high - 0.03, 0), Vector3.ZERO, Vector3(w, 0.06, 0.12))
		kit.add(BoxMesh.new(), glass, Vector3(0, (h + high) / 2, 0), Vector3.ZERO, Vector3(w - 0.12, high - h - 0.1, 0.012))
		if kind == "wood": kit.add(BoxMesh.new(), body, Vector3(0, (h + high) / 2, 0), Vector3.ZERO, Vector3(0.04, high - h, 0.05))
	kit.add(BoxMesh.new(), Kit.shell(Color(0.20, 0.20, 0.20), 0.6, 0.4), Vector3(0, 0.055, 0), Vector3.ZERO, Vector3(w, 0.02, 0.34)) # threshold
	made[k] = kit.build()
	return made[k]

func show_state(eye: Vector3, dt: float) -> void: # follows what the arena says
	look -= dt
	if look <= 0:
		look = 0.4
		near = list.filter(func(d): return d.frame.origin.distance_squared_to(eye) < FAR * FAR or d.open > 0)
	for d in near:
		var o: Transform3D = d.frame
		var want: bool = d.door.state != 0
		if want: d.way = 1.0 if d.door.state == 1 else -1.0
		if want != d.was:
			d.was = want
			if o.origin.distance_squared_to(eye) < 1200.0: moved.emit(o.origin, d.kind, want)
		if d.open == (1.0 if want else 0.0): continue
		d.open = move_toward(d.open, 1.0 if want else 0.0, dt * 3.6)
		var e := smoothstep(0.0, 1.0, d.open)
		for i in d.leaves.size():
			var s := -1.0 if i == 0 else 1.0
			var m: MeshInstance3D = d.leaves[i]
			if d.kind == "slide": m.position.x = s * (d.wide / 2.0 - 0.065 + e * (d.wide / 2.0 - 0.20))
			else: m.rotation.y = -s * d.way * e * 1.62
