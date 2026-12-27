class_name Kit
extends RefCounted
# Builds hard-surface models from simple solids, merged into one mesh per moving part.
var tools := {}
static var mats := {}
static var solids := {}

static func shell(c: Color, rough := 0.38, metal := 0.25) -> StandardMaterial3D:
	var k := "s%s%.2f%.2f" % [c.to_html(), rough, metal]
	if not mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		mats[k] = m
	return mats[k]

static func glow(c: Color, power := 3.0) -> StandardMaterial3D:
	var k := "g%s%.1f" % [c.to_html(), power]
	if not mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = power
		mats[k] = m
	return mats[k]

# Rounded box: a sphere whose octants are pushed apart.
static func block(size: Vector3, r: float) -> ArrayMesh:
	var key := "b%s%.3f" % [size, r]
	if solids.has(key): return solids[key]
	r = minf(r, minf(size.x, minf(size.y, size.z)) * 0.499)
	var core := size * 0.5 - Vector3.ONE * r
	var seg := 16
	var rings := 8
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings:
		var v := (j + 0.5) / rings * PI
		for i in seg:
			var u := (i + 0.5) / seg * TAU
			var n := Vector3(sin(v) * cos(u), cos(v), sin(v) * sin(u))
			st.set_normal(n)
			st.add_vertex(n * r + Vector3(signf(n.x) * core.x, signf(n.y) * core.y, signf(n.z) * core.z))
	st.set_normal(Vector3.UP)
	st.add_vertex(Vector3(0, core.y + r, 0))
	st.set_normal(Vector3.DOWN)
	st.add_vertex(Vector3(0, -core.y - r, 0))
	for i in seg:
		var n := (i + 1) % seg
		for q in [seg * rings, i, n]: st.add_index(q)
		for j in rings - 1:
			var a := j * seg + i
			var b := j * seg + n
			for q in [a, a + seg, b, b, a + seg, b + seg]: st.add_index(q)
		for q in [seg * rings + 1, (rings - 1) * seg + n, (rings - 1) * seg + i]: st.add_index(q)
	solids[key] = st.commit()
	return solids[key]

static func tube(r0: float, r1: float, h: float, seg := 18) -> CylinderMesh:
	var k := "t%.4f %.4f %.4f %d" % [r0, r1, h, seg] # one mesh for all of a size, so they can be drawn together
	if solids.has(k): return solids[k]
	var c := CylinderMesh.new()
	solids[k] = c
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

static func hoop(inner: float, outer: float) -> TorusMesh:
	var k := "h%.4f %.4f" % [inner, outer]
	if solids.has(k): return solids[k]
	var t := TorusMesh.new()
	solids[k] = t
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = 24
	t.ring_segments = 8
	return t

func add(mesh: Mesh, mat: Material, at := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> Kit:
	if not tools.has(mat):
		tools[mat] = SurfaceTool.new()
		tools[mat].begin(Mesh.PRIMITIVE_TRIANGLES)
	var clean := ArrayMesh.new() # keep only position + normal so all solids can merge
	var src := mesh.surface_get_arrays(0)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = src[Mesh.ARRAY_VERTEX]
	arr[Mesh.ARRAY_NORMAL] = src[Mesh.ARRAY_NORMAL]
	arr[Mesh.ARRAY_INDEX] = src[Mesh.ARRAY_INDEX]
	clean.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var b := Basis.from_euler(rot * PI / 180.0) * Basis.from_scale(sc)
	tools[mat].append_from(clean, 0, Transform3D(b, at))
	return self

func build() -> ArrayMesh:
	var out := ArrayMesh.new()
	for m in tools:
		tools[m].commit(out)
		out.surface_set_material(out.get_surface_count() - 1, m)
	return out

static func node(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	parent.add_child(mi)
	return mi
