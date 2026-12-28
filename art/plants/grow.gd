extends SceneTree
# Grows the trees and bushes of Meridian and saves them to assets/plants, in three levels of detail. Run: Godot --headless --path . -s res://art/plants/grow.gd
# Branches reach for points of light scattered through the crown ("space colonisation"); twigs from assets/plants/twigs.png sit on the thin ends.
# Leaf vertices: COLOR r = how much it sways, g = a number of its own, b = how much sky it sees. Bark: UV in metres.
# row = which twigs; clear = bare trunk; crown = middle and radii (+X is the street side); thick = trunk radius; card = size of a twig; count = twigs
const KINDS := {
	"plane_a": {"h": 10.0, "row": 0, "clear": 3.3, "mid": Vector3(0.55, 6.6, 0), "r": Vector3(2.9, 3.5, 3.3), "wall": 0.62, "thick": 0.165, "card": 1.12, "count": 400, "seed": 3},
	"plane_b": {"h": 10.0, "row": 0, "clear": 3.6, "mid": Vector3(0.7, 6.9, 0.2), "r": Vector3(2.7, 3.2, 2.9), "wall": 0.62, "thick": 0.15, "card": 1.08, "count": 350, "seed": 14},
	"locust_a": {"h": 9.0, "row": 1, "clear": 3.2, "mid": Vector3(0.4, 6.1, 0), "r": Vector3(2.2, 3.1, 2.3), "wall": 0.72, "thick": 0.12, "card": 0.98, "count": 330, "seed": 5},
	"locust_b": {"h": 9.0, "row": 1, "clear": 2.9, "mid": Vector3(0.45, 5.8, 0), "r": Vector3(2.4, 2.9, 2.6), "wall": 0.66, "thick": 0.125, "card": 1.0, "count": 340, "seed": 26},
	"elm_a": {"h": 12.0, "row": 1, "clear": 3.0, "mid": Vector3(0, 8.0, 0), "r": Vector3(4.9, 4.2, 4.7), "wall": 1.0, "thick": 0.27, "card": 1.30, "count": 620, "seed": 7},
	"oak_a": {"h": 11.0, "row": 0, "clear": 2.3, "mid": Vector3(0.3, 6.8, 0), "r": Vector3(5.0, 4.3, 4.8), "wall": 1.0, "thick": 0.31, "card": 1.35, "count": 640, "seed": 18},
	"cherry_a": {"h": 6.5, "row": 2, "clear": 1.7, "mid": Vector3(0, 4.3, 0), "r": Vector3(3.1, 2.2, 2.9), "wall": 1.0, "thick": 0.14, "card": 0.92, "count": 400, "seed": 9},
	"cherry_s": {"h": 6.5, "row": 2, "clear": 2.6, "mid": Vector3(0.4, 4.7, 0), "r": Vector3(2.2, 1.9, 2.2), "wall": 0.72, "thick": 0.11, "card": 0.86, "count": 290, "seed": 31},
	"birch_a": {"h": 5.0, "row": 1, "clear": 1.0, "mid": Vector3(0, 3.1, 0), "r": Vector3(1.35, 2.0, 1.35), "wall": 1.0, "thick": 0.06, "card": 0.72, "count": 170, "seed": 12},
}
var r := RandomNumberGenerator.new()
func _init() -> void:
	for k in KINDS: _tree(k, KINDS[k])
	_pine()
	_bush("bush_a", Vector3(0.75, 0.62, 0.75), 1, 0.52, 74, 4)
	_bush("bush_b", Vector3(0.95, 0.50, 0.85), 0, 0.50, 70, 8)
	_bush("bush_pink", Vector3(0.70, 0.60, 0.70), 2, 0.46, 64, 6)
	_hedge()
	_grass()
	quit()

func _inside(p: Vector3, k: Dictionary) -> float:
	var q: Vector3 = p - k.mid
	var rx: float = k.r.x * (k.wall if q.x < 0 else 1.0)
	return Vector3(q.x / rx, q.y / k.r.y, q.z / k.r.z).length()

func _tree(name_: String, k: Dictionary) -> void:
	r.seed = k.seed
	var lights: Array[Vector3] = []
	while lights.size() < 900:
		var p: Vector3 = k.mid + Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)) * k.r
		var d := _inside(p, k)
		if d < 1.0 and r.randf() < 0.25 + 0.75 * d * d and p.y > k.clear + 0.2: lights.append(p)
	var at: Array[Vector3] = [Vector3.ZERO]
	var from: Array[int] = [-1]
	var step: float = 0.034 * k.h
	var lean := Vector3(r.randf_range(-0.05, 0.05), 1, r.randf_range(-0.05, 0.05))
	while at[-1].y < k.clear: # the trunk
		lean = (lean + Vector3(r.randf_range(-0.05, 0.05), 0.02, r.randf_range(-0.05, 0.05))).normalized()
		at.append(at[-1] + lean * step)
		from.append(at.size() - 2)
	for round_ in 90:
		var pull := {}
		for l in lights:
			var best := -1
			var near := 4.2 if round_ < 14 else 2.0
			for i in at.size():
				var d := at[i].distance_to(l)
				if d < near:
					near = d
					best = i
			if best >= 0: pull[best] = pull.get(best, Vector3.ZERO) + (l - at[best]).normalized()
		if pull.is_empty(): break
		var grown := 0
		for i in pull:
			var dir: Vector3 = (pull[i].normalized() + Vector3(r.randf_range(-0.22, 0.22), 0.12, r.randf_range(-0.22, 0.22))).normalized()
			var p: Vector3 = at[i] + dir * step
			if at.any(func(q): return q.distance_to(p) < step * 0.45): continue
			at.append(p)
			from.append(i)
			grown += 1
		lights = lights.filter(func(l): return not at.any(func(q): return q.distance_to(l) < step * 1.6))
		if grown == 0 or at.size() > 1500: break
	# thickness: every branch carries what grows on it
	var load_: Array[float] = []
	load_.resize(at.size())
	load_.fill(0.0)
	var kids: Array = []
	for i in at.size(): kids.append([])
	for i in range(at.size() - 1, 0, -1):
		if load_[i] == 0.0: load_[i] = 1.0
		load_[from[i]] += load_[i]
		kids[from[i]].append(i)
	var thick: Array[float] = []
	for i in at.size(): thick.append(maxf(0.007, k.thick * pow(load_[i] / load_[0], 0.46)))
	var ends: Array[int] = []
	for i in range(1, at.size()): if thick[i] < k.thick * 0.20 and at[i].y > k.clear * 0.92: ends.append(i)
	for detail in 3:
		var mesh := ArrayMesh.new()
		_bark(mesh, at, kids, thick, [0.009, 0.030, 0.065][detail], [10, 7, 5][detail])
		_leaves(mesh, k, at, from, ends, roundi(k.count * [1.0, 0.46, 0.17][detail]), k.card * [1.0, 1.42, 2.15][detail], detail)
		_save(mesh, "%s_%d" % [name_, detail])
	print("TREE %s: %d joints, %d ends" % [name_, at.size(), ends.size()])

func _save(mesh: ArrayMesh, n: String) -> void:
	var tris := 0
	for i in mesh.get_surface_count(): tris += (mesh.surface_get_array_index_len(i) if mesh.surface_get_array_index_len(i) > 0 else mesh.surface_get_array_len(i)) / 3
	print("  %s %d triangles, saved %d" % [n, tris, ResourceSaver.save(mesh, "res://assets/plants/%s.res" % n, ResourceSaver.FLAG_COMPRESS)])

func _bark(mesh: ArrayMesh, at: Array[Vector3], kids: Array, thick: Array[float], least: float, most: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var open: Array = [[0, -1]] # chains: first joint, the one it grows out of
	while not open.is_empty():
		var q: Array = open.pop_back()
		var line: Array[int] = []
		if q[1] >= 0: line.append(q[1])
		var i: int = q[0]
		while i >= 0:
			line.append(i)
			var next := -1
			for c in kids[i]: if next < 0 or thick[c] > thick[next]: next = c
			for c in kids[i]: if c != next and thick[c] >= least: open.append([c, i])
			i = next if next >= 0 and thick[next] >= least else -1
		if line.size() < 2: continue
		var wide: float = thick[line[1]]
		var sides := clampi(roundi(3 + wide * 55.0), 3, most)
		var along := 0.0
		var up := Vector3(1, 0, 0.01).normalized()
		for j in line.size():
			var p: Vector3 = at[line[j]]
			var dir := (at[line[mini(j + 1, line.size() - 1)]] - at[line[maxi(j - 1, 0)]]).normalized()
			up = (up - dir * up.dot(dir)).normalized()
			var side := dir.cross(up)
			var w: float = minf(thick[line[j]], wide * 1.1) if q[1] >= 0 else thick[line[j]]
			if q[1] < 0: w *= 1.0 + 0.75 * exp(-p.y * 3.2) # roots flare
			if j == line.size() - 1: w *= 0.35
			if j > 0: along += p.distance_to(at[line[j - 1]])
			for s in sides + 1:
				var a := TAU * s / sides
				var out := up * cos(a) + side * sin(a)
				if q[1] < 0 and p.y < 0.7: out *= 1.0 + 0.16 * sin(a * 4.0 + 1.0) * exp(-p.y * 4.0)
				st.set_normal(out.normalized())
				st.set_uv(Vector2(float(s) / sides * maxf(1.0, roundf(wide * 9.0)) * 0.5, along * 0.5))
				st.set_color(Color(clampf(1.0 - wide * 9.0, 0, 1) * clampf(p.y * 0.1, 0, 1), 0, 1))
				st.add_vertex(p + out * w)
			if j > 0:
				for s in sides:
					var a0 := n + (j - 1) * (sides + 1) + s
					var b0 := a0 + sides + 1
					for v in [a0, a0 + 1, b0, b0, a0 + 1, b0 + 1]: st.add_index(v)
		n += line.size() * (sides + 1)
	st.generate_tangents()
	st.commit(mesh)

func _card(st: SurfaceTool, foot: Vector3, up: Vector3, face: Vector3, size: float, cell: Vector2i, light: Vector3, c: Color, folded: bool) -> void:
	face = (face - up * face.dot(up)).normalized()
	var side := up.cross(face)
	var flip := -1.0 if r.randf() < 0.5 else 1.0
	var u := func(x: float, y: float) -> Vector2: return Vector2((cell.x + 0.5 + x * flip * 0.485) / 4.0, (cell.y + 0.995 - y * 0.985) / 4.0)
	var droop := up * size - Vector3(0, 0.16 * size, 0)
	var lift := face * size * (0.13 if folded else 0.0)
	var strips := [[-0.5, 0.0], [0.0, 0.5]] if folded else [[-0.5, 0.5]]
	for q in strips:
		var pts := [[q[0], 0.0], [q[1], 0.0], [q[1], 1.0], [q[0], 0.0], [q[1], 1.0], [q[0], 1.0]]
		for v in pts:
			var p: Vector3 = foot + side * v[0] * size + (droop if v[1] > 0 else Vector3.ZERO) - lift * absf(v[0]) * 2.0
			st.set_color(Color(c.r * (0.4 + 0.6 * v[1]), c.g, c.b))
			st.set_normal((light + face * 0.25 + side * v[0] * 0.5).normalized())
			st.set_uv(u.call(v[0], v[1]))
			st.add_vertex(p)

func _leaves(mesh: ArrayMesh, k: Dictionary, at: Array[Vector3], from: Array[int], ends: Array[int], count: int, card: float, detail: int) -> void:
	r.seed = k.seed + 100 + detail
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var order := ends.duplicate()
	for i in order.size(): # shuffled, the same way every time
		var j := r.randi() % order.size()
		var t: int = order[i]
		order[i] = order[j]
		order[j] = t
	for i in count:
		var e: int = order[i % order.size()]
		var p: Vector3 = at[e]
		var dir := (p - at[from[e]]).normalized()
		var out: Vector3 = ((p - k.mid) / k.r).normalized()
		dir = (dir * 0.7 + out * 0.5 + Vector3(r.randfn(), r.randfn() * 0.6 + 0.12, r.randfn()) * 0.42).normalized()
		var face: Vector3 = (out * 0.6 + Vector3(0, 0.65, 0) + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.45).normalized()
		var deep := clampf(_inside(p + dir * card * 0.5, k), 0, 1.1)
		var sky := clampf(0.10 + 0.62 * deep * deep + 0.28 * (p.y - k.mid.y) / k.r.y, 0.05, 1.0)
		_card(st, p - dir * card * 0.12, dir, face, card * r.randf_range(0.78, 1.18), Vector2i(r.randi() % 4, k.row), (out * 0.9 + Vector3(0, 0.25, 0)).normalized(), Color(0.4 + 0.6 * deep, r.randf(), sky), detail == 0)
	st.generate_tangents()
	st.commit(mesh)

func _pine() -> void: # rings of drooping boughs, shorter towards the top
	for detail in 3:
		r.seed = 77
		var mesh := ArrayMesh.new()
		var at: Array[Vector3] = []
		var kids: Array = []
		var thick: Array[float] = []
		for i in 24:
			at.append(Vector3(0.04 * sin(i * 0.7), i * 0.565, 0.04 * cos(i * 0.9)))
			kids.append([i + 1] if i < 23 else [])
			thick.append(0.21 * (1.0 - i / 24.5))
		_bark(mesh, at, kids, thick, 0.0, [10, 7, 5][detail])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings: int = [30, 20, 11][detail]
		for i in rings:
			var t := (i + r.randf_range(-0.2, 0.2)) / rings
			var y := 1.5 + 11.6 * t
			var long := 2.9 * pow(1.0 - t, 0.82) + 0.28
			var arms := maxi(3, roundi((9 if detail == 0 else 7) * (1.0 - t * 0.6)))
			for j in arms:
				var a := TAU * (j + r.randf() * 0.7) / arms + i * 1.3
				var out := Vector3(cos(a), -0.24 + 0.55 * t, sin(a)).normalized()
				var n := maxi(1, roundi(long / (0.95 if detail == 0 else 1.7)))
				var size := long / n * 1.35
				for q in n:
					var foot := Vector3(0, y, 0) + out * long * (float(q) / n) + Vector3(0, -0.05 * q * q, 0)
					var d := float(q + 1) / n
					_card(st, foot, out + Vector3(0, -0.10 * q, 0), Vector3(r.randf_range(-0.3, 0.3), 1, r.randf_range(-0.3, 0.3)), size * (1.15 - 0.2 * d), Vector2i(r.randi() % 2, 3), (Vector3(cos(a), 0.7, sin(a))).normalized(), Color(0.5 * d, r.randf(), clampf(0.12 + 0.75 * d * d + 0.2 * t, 0, 1)), detail == 0)
		st.generate_tangents()
		st.commit(mesh)
		_save(mesh, "pine_a_%d" % detail)

func _bush(name_: String, size: Vector3, row: int, card: float, count: int, sd: int) -> void: # stands on the ground, about twice `size` across
	for detail in 2:
		r.seed = sd
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in roundi(count * [1.0, 0.42][detail]):
			var d := Vector3(r.randfn(), absf(r.randfn()) * 0.9 + 0.1, r.randfn()).normalized()
			var foot := d * size * r.randf_range(0.25, 0.72) * Vector3(1, 1.2, 1)
			var sky := clampf(0.18 + 0.8 * (foot / size).length() * (0.45 + 0.55 * d.y), 0.1, 1)
			_card(st, foot, (d + Vector3(r.randfn(), r.randfn() + 0.5, r.randfn()) * 0.35).normalized(), d + Vector3(0, 0.6, 0) + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.4, card * r.randf_range(0.8, 1.2) * [1.0, 1.5][detail], Vector2i(r.randi() % 4, row), (d + Vector3(0, 0.3, 0)).normalized(), Color(0.35 * d.y, r.randf(), sky), detail == 0)
		st.generate_tangents()
		var mesh := st.commit()
		_save(mesh, "%s_%d" % [name_, detail])

func _hedge() -> void: # clipped: one metre long, 0.6 deep, 0.75 high, for planters
	for detail in 2:
		r.seed = 21
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in [96, 36][detail]:
			var p := Vector3(r.randf_range(-0.5, 0.5), r.randf_range(0.0, 0.62), r.randf_range(-0.22, 0.22))
			var d := Vector3(0, 1, 0) if r.randf() < 0.45 else Vector3(0, 0, signf(p.z))
			if d.y > 0: p.y = 0.56
			else: p.z = 0.20 * d.z
			_card(st, p - d * 0.08, (d + Vector3(r.randfn(), r.randfn() + 0.6, r.randfn()) * 0.5).normalized(), d + Vector3(r.randfn(), r.randfn(), r.randfn()) * 0.4, [0.30, 0.48][detail] * r.randf_range(0.8, 1.2), Vector2i(r.randi() % 4, 1), (d + Vector3(0, 0.3, 0)).normalized(), Color(0.1, r.randf(), clampf(0.25 + p.y * 1.1, 0, 1)), false)
		st.generate_tangents()
		_save(st.commit(), "hedge_%d" % detail)

func _grass() -> void: # clumps of blades: COLOR b = how high up the blade
	for q in [["grass_low", 26, 0.20, 0.17, 0.0055], ["grass_tall", 60, 0.24, 0.72, 0.0075]]:
		r.seed = 40
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in q[1]:
			var a := r.randf() * TAU
			var foot: Vector3 = Vector3(cos(a), 0, sin(a)) * float(q[2]) * sqrt(r.randf())
			var out: Vector3 = (foot.normalized() * 0.55 + Vector3(r.randfn(), 0, r.randfn()) * 0.4) * q[3] * 0.5
			var h: float = q[3] * r.randf_range(0.55, 1.1)
			var side: Vector3 = out.cross(Vector3.UP).normalized() * float(q[4]) * r.randf_range(0.8, 1.3)
			var mid: Vector3 = foot + Vector3(0, h * 0.62, 0) + out * 0.35
			var tip: Vector3 = foot + Vector3(0, h * r.randf_range(0.8, 1.0), 0) + out
			var c := r.randf()
			for v in [[foot - side, 0.0], [foot + side, 0.0], [mid + side * 0.8, 0.6], [foot - side, 0.0], [mid + side * 0.8, 0.6], [mid - side * 0.8, 0.6], [mid - side * 0.8, 0.6], [mid + side * 0.8, 0.6], [tip, 1.0]]:
				st.set_normal((Vector3.UP + out * 0.6 + side * 14.0 * (1 if i % 2 else -1)).normalized())
				st.set_color(Color(v[1] * h, c, v[1]))
				st.add_vertex(v[0])
		_save(st.commit(), q[0])
