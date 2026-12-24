# solid-block harbour
extends Node3D
# The whole map from one seed: heights, colliders, loot spots. The server builds only this;
# the client adds visuals on top (client/scenery.gd).
const STEP := 2.0
const N := int(Rules.HALF * 2 / STEP) + 1
var rng := RandomNumberGenerator.new()
var heights := PackedFloat32Array()
var hills: Array[Vector4] = [] # x, z, height, radius
var boxes: Array = [] # [Transform3D with scale, material index]
var rocks: Array = [] # Transform3D
var ships: Array = [] # [Transform3D, variant]
var trees: Array = [] # [base, height, trunk radius]
var spires: Array = [] # [Transform3D, height, radius]
var blocks: Array = [] # [centre on the ground, size]
var decks: Array = [] # [Transform3D with scale] walkways between blocks
const YARD := Vector2(41, 48) # half-size of the harbour district
const YARD_H := 3.4
var loot_spots: Array[Vector3] = []
var taken: Array[Vector3] = [] # x, z, radius

func build(sd: int) -> void:
	rng.seed = sd
	var noise := FastNoiseLite.new()
	noise.seed = sd
	noise.frequency = 0.012
	noise.fractal_octaves = 4
	var turn := rng.randf() * TAU
	for i in 4:
		var a := turn + i * TAU / 4 + rng.randf_range(-0.3, 0.3)
		var r := rng.randf_range(70, 135)
		hills.append(Vector4(cos(a) * r, sin(a) * r, [15.5, 10.0, 8.5, 6.5][i], [58, 50, 44, 40][i]))
	heights.resize(N * N)
	for j in N:
		for i in N:
			var x := i * STEP - Rules.HALF
			var z := j * STEP - Rules.HALF
			var h := 2.0 + noise.get_noise_2d(x, z) * 3.2
			var top := 0.0
			for k in hills:
				var d := Vector2(x - k.x, z - k.y).length() / k.w
				top = maxf(top, k.z * exp(-d * d * 1.6))
			h += top
			h = lerpf(YARD_H, h, smoothstep(0.0, 22.0, yard_gap(x, z)))
			h = lerpf(h, -3.0, smoothstep(Rules.HALF * 0.82, Rules.HALF, Vector2(x, z).length()))
			heights[j * N + i] = h
	_place()
	_collide()

# Distance outside the district, 0 within it
static func yard_gap(x: float, z: float) -> float:
	return Vector2(maxf(absf(x) - YARD.x, 0), maxf(absf(z) - YARD.y, 0)).length()

func height(x: float, z: float) -> float:
	var fx := clampf((x + Rules.HALF) / STEP, 0, N - 1.001)
	var fz := clampf((z + Rules.HALF) / STEP, 0, N - 1.001)
	var i := int(fx)
	var j := int(fz)
	return lerpf(lerpf(heights[j * N + i], heights[j * N + i + 1], fx - i), lerpf(heights[(j + 1) * N + i], heights[(j + 1) * N + i + 1], fx - i), fz - j)

func _spot(radius: float, reach := 195.0) -> Vector3:
	for t in 60:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * reach
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		p.y = height(p.x, p.z)
		var ok := p.y > 0.6
		for q in taken: ok = ok and Vector2(q.x - p.x, q.y - p.z).length() > q.z + radius
		var slope := absf(height(p.x + radius, p.z) - height(p.x - radius, p.z)) + absf(height(p.x, p.z + radius) - height(p.x, p.z - radius))
		if ok and slope < radius * 0.55:
			taken.append(Vector3(p.x, p.z, radius))
			return p
	return Vector3.INF

func _box(base: Transform3D, at: Vector3, size: Vector3, mat: int) -> void:
	boxes.append([base * Transform3D(Basis.from_scale(size), at), mat])

func _yard() -> void:
	taken.append(Vector3(0, 0, 64))
	for c in 4:
		for r in 5:
			var at := Vector3(-28.5 + c * 19, YARD_H, -38 + r * 19)
			if rng.randf() < 0.24: # open yard with cargo to hide behind
				for k in 3:
					var t := Transform3D(Basis(Vector3.UP, rng.randf_range(-0.25, 0.25)), at + Vector3(-3 + k * 3.1, 0, rng.randf_range(-3, 3)))
					_box(t, Vector3(0, 1.22, 0), Vector3(2.45, 2.5, 6.2), 2)
					if k == 1 and rng.randf() < 0.6: _box(t, Vector3(0.2, 3.7, 0.3), Vector3(2.45, 2.45, 6.2), 2)
				for k in 2: loot_spots.append(at + Vector3(-4.8 + k * 9.6, 0, 5.2))
				continue
			blocks.append([at, Vector3(rng.randf_range(8.8, 10.2), rng.randf_range(6.4, 9.4), rng.randf_range(11.5, 13.5))])
			loot_spots.append(at + Vector3(6.4, 0, rng.randf_range(-4, 4)))
			if rng.randf() < 0.5: loot_spots.append(at + Vector3(rng.randf_range(-3, 3), 0, 8.2))
	for i in 3: # walkways over the streets
		decks.append(Transform3D(Basis.from_scale(Vector3(11.5, 0.35, 2.4)), Vector3(-19 + i * 19, YARD_H + 5.0, [-38, 0, 19][i] + rng.randf_range(-2, 2))))
	for i in 10: # street barriers
		var x: float = [-19, 0, 19][i % 3] + rng.randf_range(-2.6, 2.6)
		_box(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3) + (PI / 2 if i % 2 else 0.0)), Vector3(x, YARD_H, rng.randf_range(-44, 44))), Vector3(0, 0.42, 0), Vector3(2.2, 0.95, 0.45), 0)

func _place() -> void:
	_yard()
	for i in 4:
		var p := _spot(17)
		if p == Vector3.INF: continue
		ships.append([Transform3D(Basis.from_euler(Vector3(rng.randf_range(0.10, 0.26) * (1 if i % 2 else -1), rng.randf() * TAU, 0)), p + Vector3(0, 0.6, 0)), i % 2])
		for k in 3:
			var a := rng.randf() * TAU
			loot_spots.append(p + Vector3(cos(a), 0, sin(a)) * 13)
	# one lookout on each hill, then huts everywhere
	for i in 30:
		var p: Vector3
		if i < hills.size():
			var hx := hills[i].x + rng.randf_range(-6, 6)
			var hz := hills[i].y + rng.randf_range(-6, 6)
			p = Vector3(hx, height(hx, hz), hz)
			taken.append(Vector3(hx, hz, 6))
		else: p = _spot(5.5)
		if p == Vector3.INF: continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)
		var m := rng.randi() % 2
		_box(t, Vector3(0, 0.5, -2.5), Vector3(6, 5, 0.18), m)
		_box(t, Vector3(3, 0.5, 0), Vector3(0.18, 5, 5), m)
		_box(t, Vector3(-3, -0.4, 0), Vector3(0.18, 3.0, 5), m) # window side
		_box(t, Vector3(-3, 2.7, 0), Vector3(0.18, 0.6, 5), m)
		_box(t, Vector3(-1.95, 0.5, 2.5), Vector3(2.1, 5, 0.18), m)
		_box(t, Vector3(1.95, 0.5, 2.5), Vector3(2.1, 5, 0.18), m)
		_box(t, Vector3(0, 2.75, 2.5), Vector3(1.8, 0.5, 0.18), m)
		_box(t, Vector3(0, 3.08, 0), Vector3(6.6, 0.16, 5.8), 1 - m)
		loot_spots.append(t * Vector3(1.6, 0, -1.2))
		loot_spots.append(t * Vector3(-1.6, 0, -1.0))
	for i in 46: # loose barricades and crate stacks
		var p := _spot(2.6)
		if p == Vector3.INF: continue
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p)
		if i % 3 == 0:
			_box(t, Vector3(0, 0.3, 0), Vector3(4.2, 2.4, 0.22), 0)
		else:
			_box(t, Vector3(0, 0.4, 0), Vector3(1.5, 1.8, 1.5), 1)
			_box(t, Vector3(1.6, 0.1, 0.2), Vector3(1.3, 1.6, 1.3), 1)
			if i % 3 == 1: _box(t, Vector3(0.2, 1.8, 0), Vector3(1.1, 1.0, 1.1), 1)
		if i % 4 == 0: loot_spots.append(t * Vector3(0, 0, 1.7))
	for i in 60:
		var s := rng.randf_range(1.6, 4.2)
		var p := _spot(s * 1.1)
		if p == Vector3.INF: continue
		rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), p - Vector3(0, 0.12 * s, 0)))
	for i in 34:
		var p := _spot(1.4)
		if p == Vector3.INF: continue
		trees.append([p, rng.randf_range(7, 14), rng.randf_range(0.28, 0.5)])
	for i in 26:
		var p := _spot(1.8)
		if p == Vector3.INF: continue
		for k in rng.randi_range(2, 4):
			var h := rng.randf_range(1.6, 5.0) / (1.0 + k * 0.35)
			var tip := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
			spires.append([Transform3D(tip, p + Vector3(rng.randf_range(-0.8, 0.8), -0.3, rng.randf_range(-0.8, 0.8))), h, h * 0.13 + 0.12])

func _collide() -> void:
	var body := StaticBody3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = N
	hm.map_depth = N
	var data := heights.duplicate()
	for i in data.size(): data[i] /= STEP
	hm.map_data = data
	_shape(body, hm, Transform3D(Basis.from_scale(Vector3.ONE * STEP), Vector3.ZERO))
	for b in boxes:
		var bs := BoxShape3D.new()
		var t: Transform3D = b[0]
		bs.size = t.basis.get_scale()
		_shape(body, bs, Transform3D(t.basis.orthonormalized(), t.origin))
	for b in blocks:
		var bs := BoxShape3D.new()
		bs.size = Vector3(b[1].x, b[1].y + 2, b[1].z)
		_shape(body, bs, Transform3D(Basis.IDENTITY, b[0] + Vector3(0, b[1].y / 2 - 1, 0)))
	for d: Transform3D in decks:
		var bs := BoxShape3D.new()
		bs.size = d.basis.get_scale()
		_shape(body, bs, Transform3D(Basis.IDENTITY, d.origin))
	for s in ships:
		var bs := BoxShape3D.new()
		var t: Transform3D = s[0]
		bs.size = Vector3(28, 7.4, 6.4)
		_shape(body, bs, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0)))
	var rock := _mesh_points("res://assets/models/namaqualand_boulder_02/namaqualand_boulder_02.gltf")
	for r: Transform3D in rocks:
		var cv := ConvexPolygonShape3D.new()
		var s := r.basis.get_scale().x
		var pts := PackedVector3Array()
		for p in rock: pts.append(p * s)
		cv.points = pts
		_shape(body, cv, Transform3D(r.basis.orthonormalized(), r.origin))
	for t in trees:
		var cy := CylinderShape3D.new()
		cy.radius = t[2]
		cy.height = t[1]
		_shape(body, cy, Transform3D(Basis.IDENTITY, t[0] + Vector3(0, t[1] / 2 - 0.5, 0)))
	for s in spires:
		var cy := CylinderShape3D.new()
		cy.radius = s[2] * 0.85
		cy.height = s[1]
		_shape(body, cy, s[0] * Transform3D(Basis.IDENTITY, Vector3(0, s[1] / 2, 0)))
	add_child(body)

func _shape(body: StaticBody3D, sh: Shape3D, t: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = sh
	cs.transform = t
	body.add_child(cs)

static var _rock_cache := PackedVector3Array()
func _mesh_points(path: String) -> PackedVector3Array:
	if _rock_cache.is_empty():
		var n: Node = (load(path) as PackedScene).instantiate()
		var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
		_rock_cache = mi.mesh.create_convex_shape(true, true).points
		n.free()
	return _rock_cache
