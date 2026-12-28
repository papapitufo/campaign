class_name Crater
extends Node3D
# Ground broken by something heavy coming down. The surface itself is cut into slabs that keep the look of the street,
# lawn or roof they came from, heaved up round a crushed middle. The middle stays level with the ground, because
# that is where feet stand: the server knows nothing of this, it is only for the eye.
var wide := 0.0 # radius of the broken part
var arena: Arena
var level := 0.0 # height of a flat floor, when not on the land itself
var on_land := false
var reach := PackedFloat32Array() # how far the floor goes on each way before a wall or an edge
const WAYS := 16
const RINGS := [0.40, 0.60, 0.80, 1.0]
static var grit: StandardMaterial3D
static var seam: StandardMaterial3D

# What the broken faces and the crack lines are made of; made while loading
static func prepare() -> void:
	if grit: return
	grit = StandardMaterial3D.new()
	grit.albedo_texture = load("res://assets/textures/low_tide_rocks/diffuse.jpg")
	grit.normal_enabled = true
	grit.normal_texture = load("res://assets/textures/low_tide_rocks/nor_gl.jpg")
	grit.normal_scale = 1.4
	grit.roughness = 0.95
	grit.uv1_triplanar = true
	grit.uv1_world_triplanar = true
	grit.uv1_scale = Vector3.ONE * 0.6
	grit.vertex_color_use_as_albedo = true
	seam = StandardMaterial3D.new()
	seam.albedo_texture = _lines()
	seam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	seam.roughness = 1.0
	seam.cull_mode = BaseMaterial3D.CULL_DISABLED
	seam.metallic_specular = 0.1

# hard: 0 to 1. top: what the ground here is made of; soil: colour of what is underneath
func setup(at: Vector3, hard: float, a: Arena, top: Material, soil: Color) -> void:
	arena = a
	level = at.y
	on_land = arena != null and absf(arena.height(at.x, at.z) - at.y) < 0.25
	wide = lerpf(0.55, 2.9, hard)
	position = at
	_feel(at)
	var mesh := ArrayMesh.new()
	_seams(mesh, at)
	if hard > 0.10:
		_break(mesh, at, hard, top, soil)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 110
	add_child(mi)

# Height of the ground as it is drawn: two triangles to a square
func _lie(x: float, z: float) -> float:
	if not on_land: return level
	var fx := clampf((x + Rules.HALF) / Arena.STEP, 0, Arena.N - 1.001)
	var fz := clampf((z + Rules.HALF) / Arena.STEP, 0, Arena.N - 1.001)
	var i := int(fx)
	var j := int(fz)
	fx -= i
	fz -= j
	var h := arena.heights
	var b := h[j * Arena.N + i + 1]
	var c := h[(j + 1) * Arena.N + i]
	if fx + fz < 1.0:
		var p := h[j * Arena.N + i]
		return p + (b - p) * fx + (c - p) * fz
	var d := h[(j + 1) * Arena.N + i + 1]
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)

func _feel(at: Vector3) -> void:
	reach.resize(WAYS)
	reach.fill(wide * 1.7)
	if not is_inside_tree(): return
	var space := get_world_3d().direct_space_state
	for i in WAYS:
		var way := Vector3(cos(i * TAU / WAYS), 0, sin(i * TAU / WAYS))
		var from := at + Vector3.UP * 0.35
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * reach[i], 1))
		if hit and hit.normal.y < 0.7: reach[i] = maxf(from.distance_to(hit.position) - 0.05, 0.0)
		var good := 0.0
		for k in 7:
			var r := wide * 1.7 * (k + 1) / 7.0
			if r > reach[i]: break
			var p := at + way * r
			p.y = _lie(p.x, p.z)
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.35, p + Vector3.DOWN * 0.35, 1))
			if down.is_empty() or absf(down.position.y - p.y) > 0.12:
				reach[i] = good
				break
			good = r

func _limit(angle: float) -> float:
	var f := fposmod(angle / TAU, 1.0) * WAYS
	return minf(reach[int(f) % WAYS], reach[(int(f) + 1) % WAYS])

# --- building
class Pieces:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var t := PackedFloat32Array()
	var uv := PackedVector2Array()
	func tri(a: Vector3, b: Vector3, d: Vector3, out: Vector3, ca: Color, cb: Color, cd: Color) -> void:
		var face := (b - a).cross(d - a)
		if face.length_squared() < 1e-12: return
		if face.dot(out) > 0.0: # clockwise from outside
			v.append(a); v.append(d); v.append(b)
			c.append(ca); c.append(cd); c.append(cb)
			face = -face
		else:
			v.append(a); v.append(b); v.append(d)
			c.append(ca); c.append(cb); c.append(cd)
		face = -face.normalized()
		for k in 3: n.append(face)
	func put(mesh: ArrayMesh, m: Material, land: Vector3) -> void:
		if v.is_empty(): return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = c
		uv.resize(v.size())
		t.resize(v.size() * 4)
		for i in v.size():
			uv[i] = Vector2(v[i].x + land.x, v[i].z + land.z) / 3.5
			var x := (Vector3.RIGHT - n[i] * n[i].x).normalized() if absf(n[i].x) < 0.99 else Vector3.BACK
			t[i * 4] = x.x
			t[i * 4 + 1] = x.y
			t[i * 4 + 2] = x.z
			t[i * 4 + 3] = 1.0
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TANGENT] = t
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)

# How the crushed ground rises towards the slabs, and drops away beneath them
static func _bank(f: float) -> float: return 0.26 * smoothstep(0.34, 0.56, f) * (1.0 - smoothstep(0.58, 0.74, f))

func _break(mesh: ArrayMesh, at: Vector3, hard: float, top: Material, soil: Color) -> void:
	var high := lerpf(0.14, 0.52, hard) # of the lip
	var thick := lerpf(0.05, 0.13, hard)
	var count := int(lerpf(8, 14, hard))
	var turn := randf() * TAU
	var skin := Pieces.new()
	var raw := Pieces.new()
	# crushed ground: level in the middle, banked up under the slabs, gone at the edge
	var rows := 13
	var cols := 40
	var pts := PackedVector3Array()
	var tone := PackedColorArray()
	for j in rows + 1:
		for i in cols:
			var f := float(j) / rows
			var ang := i * TAU / cols
			var r := minf(f * wide * 1.02, _limit(ang))
			var bank := _bank(f)
			var y := 0.014 + bank * high - smoothstep(0.88, 1.0, f) * 0.05
			if j > 1 and f < 0.66: y += randf_range(-0.2, 1.0) * lerpf(0.02, 0.07, hard) * smoothstep(0.1, 0.4, f)
			var x := cos(ang) * r
			var z := sin(ang) * r
			pts.append(Vector3(x, _lie(at.x + x, at.z + z) - at.y + y, z))
			tone.append(soil * ((lerpf(0.42, 0.55, smoothstep(0.05, 0.35, f)) * lerpf(1.0, 0.45, smoothstep(0.42, 0.60, f)) if f < 0.62 else 0.22) * randf_range(0.7, 1.2)))
	for j in rows:
		for i in cols:
			var a := j * cols + i
			var b := j * cols + (i + 1) % cols
			raw.tri(pts[a], pts[b], pts[a + cols], Vector3.UP, tone[a], tone[b], tone[a + cols])
			raw.tri(pts[b], pts[b + cols], pts[a + cols], Vector3.UP, tone[b], tone[b + cols], tone[a + cols])
	# slabs of the surface: neighbours share their corners, so the pieces look as if they would fit together again
	var corner := []
	for j in RINGS.size():
		var row := []
		for i in count: row.append(Vector2(turn + (i + randf_range(-0.30, 0.30)) * TAU / count, wide * (RINGS[j] + randf_range(-0.07, 0.07))))
		corner.append(row)
	for j in RINGS.size() - 1:
		for i in count:
			if randf() < [0.55, 0.04, 0.10][j]: continue
			var q: Array = [corner[j][i], corner[j][(i + 1) % count], corner[j + 1][(i + 1) % count], corner[j + 1][i]]
			var lift := randf_range(0.65, 1.2)
			var inner: float = high * [0.16, 1.0, 0.36][j] * lift
			var outer: float = high * [0.62, 0.42, 0.015][j] * lerpf(lift, 1.0, 0.5)
			var skew: float = randf_range(-0.16, 0.16) * high * [1.0, 1.0, 0.4][j]
			if randf() < 0.4 and j > 0: # snapped across
				var m := randf_range(0.35, 0.65)
				var a := _between(q[0], q[1], m)
				var b := _between(q[3], q[2], clampf(m + randf_range(-0.15, 0.15), 0.2, 0.8))
				_slab(skin, raw, at, [q[0], a, b, q[3]], inner, outer, skew, thick, soil)
				_slab(skin, raw, at, [a, q[1], q[2], b], inner * randf_range(0.55, 0.95), outer, -skew, thick, soil)
			else: _slab(skin, raw, at, q, inner, outer, skew, thick, soil)
	# loose lumps: most lie at the foot of the bank, a few were thrown clear
	for k in int(lerpf(26, 170, hard)):
		var ang := randf() * TAU
		var clear := randf() < 0.22
		var f := randf_range(1.0, 1.65) if clear else clampf(randfn(0.42, 0.13), 0.17, 0.95)
		if f * wide > _limit(ang) - 0.1: continue
		var p := Vector3(cos(ang), 0, sin(ang)) * f * wide
		var size := lerpf(0.02, 0.10, pow(randf(), 2.0)) * lerpf(0.7, 1.35, hard) * (0.7 if clear else 1.0)
		var bank := _bank(f) * high
		p.y = _lie(at.x + p.x, at.z + p.z) - at.y + bank + size * 0.45
		_lump(raw, p, size, soil * randf_range(0.45, 0.95))
	skin.put(mesh, top, at)
	raw.put(mesh, grit, at)

# Angle and distance half way round between two corners
static func _between(a: Vector2, b: Vector2, m: float) -> Vector2:
	return Vector2(a.x + fposmod(b.x - a.x + PI, TAU) * m - PI * m, lerpf(a.y, b.y, m))

func _slab(skin: Pieces, raw: Pieces, at: Vector3, q: Array, inner: float, outer: float, skew: float, thick: float, soil: Color) -> void:
	for p in q: if p.y > _limit(p.x): return
	var up := [inner + skew, inner - skew, maxf(outer - skew, 0.012), maxf(outer + skew, 0.012)]
	var rim := PackedVector3Array()
	var mid := Vector3.ZERO
	for i in 4: # a point part way along each side, pushed in or out: nothing breaks in straight lines
		var a: Vector2 = q[i]
		var b: Vector2 = q[(i + 1) % 4]
		var pa := Vector3(cos(a.x) * a.y, up[i], sin(a.x) * a.y)
		var pb := Vector3(cos(b.x) * b.y, up[(i + 1) % 4], sin(b.x) * b.y)
		rim.append(pa)
		var side := (pb - pa).cross(Vector3.UP).normalized()
		var long := pa.distance_to(pb)
		for m in [0.33, 0.68]:
			var p := pa.lerp(pb, m + randf_range(-0.08, 0.08)) + side * long * randf_range(-0.07, 0.07)
			rim.append(p)
	for p in rim: mid += p / rim.size()
	for i in rim.size():
		rim[i] = mid + (rim[i] - mid) * 0.955
		rim[i].y += _lie(at.x + rim[i].x, at.z + rim[i].z) - at.y
	mid.y += _lie(at.x + mid.x, at.z + mid.z) - at.y + 0.004
	var light := soil * 0.95
	var dark := soil * 0.35
	for i in rim.size():
		var a := rim[i]
		var b := rim[(i + 1) % rim.size()]
		skin.tri(mid, a, b, Vector3.UP, Color.WHITE, Color.WHITE, Color.WHITE)
		var out := (b - a).cross(Vector3.UP)
		if out.dot(a - mid) < 0: out = -out
		var under_a := a.lerp(mid, randf_range(0.02, 0.10)) + Vector3.DOWN * thick
		var under_b := b.lerp(mid, 0.06) + Vector3.DOWN * thick
		raw.tri(a, b, under_b, out, light, light, dark)
		raw.tri(a, under_b, under_a, out, light, dark, dark)
		raw.tri(mid + Vector3.DOWN * thick, under_a, under_b, Vector3.DOWN, dark, dark, dark)

static func _lump(raw: Pieces, p: Vector3, size: float, c: Color) -> void:
	var b := Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU) * Basis.from_scale(Vector3(randf_range(0.8, 1.5), randf_range(0.5, 0.9), randf_range(0.7, 1.2)) * size)
	var k := PackedVector3Array()
	for d in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]: k.append(p + b * (d + Vector3(randf_range(-0.35, 0.35), randf_range(-0.35, 0.35), randf_range(-0.35, 0.35))))
	for x in [0, 1]: for y in [2, 3]: for z in [4, 5]: raw.tri(k[x], k[y], k[z], (k[x] + k[y] + k[z]) / 3.0 - p, c, c, c)

# Hairline cracks running on past the broken part, laid along the ground so that they never paint anyone's feet
func _seams(mesh: ArrayMesh, at: Vector3) -> void:
	var rows := 8
	var cols := 32
	var far := wide * 1.7
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var turn := randf() * TAU
	for j in rows + 1:
		for i in cols:
			var ang := i * TAU / cols
			var r := minf(far * j / rows, _limit(ang))
			var x := cos(ang) * r
			var z := sin(ang) * r
			v.append(Vector3(x, _lie(at.x + x, at.z + z) - at.y + 0.012, z))
			n.append(Vector3.UP)
			uv.append(Vector2(0.5, 0.5) + Vector2.from_angle(ang + turn) * r / far * 0.5)
	for j in rows:
		for i in cols:
			var a := j * cols + i
			var b := j * cols + (i + 1) % cols
			idx.append_array([a, b, a + cols, b, b + cols, a + cols])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(mesh.get_surface_count() - 1, seam)

static func _lines() -> ImageTexture:
	var n := 512
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.035, 0.032, 0.030, 0.0))
	for k in 17: # they run outwards in short straight bits, kink and fork
		var walkers := [[Vector2(n / 2, n / 2), k * TAU / 17 + r.randf_range(-0.15, 0.15), 3.0, r.randf_range(150, 250)]]
		while not walkers.is_empty():
			var w: Array = walkers.pop_back()
			var gone := 0.0
			var bend := 0.0
			var way: float = w[1]
			while gone < w[3]:
				if fmod(gone, 9.0) < 1.0: bend = r.randf_range(-0.55, 0.55)
				w[0] += Vector2.from_angle(way + bend)
				gone += 1.0
				if r.randf() < 0.014 and w[2] > 1.0: walkers.append([w[0], way + r.randf_range(0.5, 1.0) * (1 if r.randf() < 0.5 else -1), w[2] * 0.6, (w[3] - gone) * 0.55])
				var thick: float = w[2] * (1.0 - gone / w[3]) * 0.75 + 0.35
				for y in range(-3, 4):
					for x in range(-3, 4):
						var p := Vector2i(w[0]) + Vector2i(x, y)
						if p.x < 1 or p.y < 1 or p.x >= n - 1 or p.y >= n - 1: continue
						var a := clampf(thick - Vector2(x, y).length() + 0.6, 0, 1) * 0.92
						if a > img.get_pixelv(p).a: img.set_pixelv(p, Color(0.035, 0.032, 0.030, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
