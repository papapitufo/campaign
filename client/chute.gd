class_name Chute
extends Node3D
# A ram-air parachute: nine cells inflated through their open noses, lines down to the shoulders. Opens with a snap, and
# blows away and crumples once its robot is down. Works in the avatar's frame (faces -Z).
const CELLS := 9
const SPAN := 0.66 # half the arc, radians
const ROUND := 3.35 # radius of that arc, metres
const CHORD := 1.75
const UP := 2.75 # canopy above the shoulders
const RISER := Vector3(0.36, 1.92, 0.02)
static var cloth: ArrayMesh
var mi := MeshInstance3D.new()
var mat := ShaderMaterial.new()
var open := 0.0
var gone := 9.0 # seconds since it was let go
var sway := Vector2.ZERO
var flying := false
signal opened

static func _spot(across: float, z: float, up: float, puff: float) -> Vector3: # across -1 to 1
	var a := across * SPAN
	var r := ROUND + up + puff
	return Vector3(sin(a) * r, cos(a) * r - ROUND + UP + 1.9 - absf(across) * 0.10, z * (1.0 - 0.16 * across * across) + 0.10 * across * across)

static func _make() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# profile from nose to tail: [share of the chord, top, bottom]
	var shape := [[0.0, 0.10, -0.06], [0.05, 0.20, -0.075], [0.15, 0.27, -0.06], [0.30, 0.29, -0.04], [0.50, 0.25, -0.02], [0.72, 0.16, 0.0], [0.90, 0.07, 0.01], [1.0, 0.025, 0.02]]
	var fine := 4
	for c in CELLS:
		var tone: float = [1.0, 1.0, 0.0, 1.0, 0.5, 1.0, 0.0, 1.0, 1.0][c]
		for layer in 2:
			for f in fine:
				for k in shape.size() - 1:
					var quad: Array = []
					for q in [[f, k], [f + 1, k], [f + 1, k + 1], [f, k + 1]]:
						var in_cell: float = q[0] / float(fine)
						var row: Array = shape[q[1]]
						var bulge: float = sin(in_cell * PI) * 0.075 * (1.0 if layer == 0 else -0.35) * (1.0 - row[0] * 0.5)
						quad.append([_spot(((c + in_cell) / CELLS) * 2.0 - 1.0, (row[0] - 0.42) * CHORD, row[1 + layer], bulge), Vector2(in_cell, row[0]), Color(tone if layer == 0 or c % 2 == 0 else 0.0, 0, 0.15 + row[0] * 0.85)])
					for v in ([0, 1, 2, 0, 2, 3] if layer == 0 else [0, 2, 1, 0, 3, 2]):
						st.set_color(quad[v][2])
						st.set_uv(quad[v][1])
						st.set_smooth_group(c * 2 + layer)
						st.add_vertex(quad[v][0])
	for c in CELLS + 1: # ribs, seen through the open noses and closing the tips
		var x := c / float(CELLS) * 2.0 - 1.0
		for k in shape.size() - 1:
			var p: Array = shape[k]
			var q: Array = shape[k + 1]
			var a := _spot(x, (p[0] - 0.42) * CHORD, p[1], 0)
			var b := _spot(x, (q[0] - 0.42) * CHORD, q[1], 0)
			var d := _spot(x, (q[0] - 0.42) * CHORD, q[2], 0)
			var e := _spot(x, (p[0] - 0.42) * CHORD, p[2], 0)
			for v in [a, b, d, a, d, e]:
				st.set_color(Color(1.0 if c in [0, CELLS] else 0.0, 0, 0))
				st.set_uv(Vector2(0.5, 0.013))
				st.set_smooth_group(100 + c)
				st.add_vertex(v)
	var line := func(a: Vector3, b: Vector3, w: float) -> void:
		var side := (b - a).cross(Vector3.BACK).normalized() * w
		var deep := (b - a).cross(side).normalized() * w
		for o: Vector3 in [side, deep]:
			for v in [a - o, a + o, b + o, a - o, b + o, b - o]:
				st.set_color(Color(0, 1, 0))
				st.set_uv(Vector2(0.5, 0.5))
				st.set_smooth_group(-1)
				st.add_vertex(v)
	for s in [-1.0, 1.0]:
		var hand := RISER * Vector3(s, 1, 1)
		for z in [0.10, 0.38, 0.66, 0.95]:
			var from := hand + Vector3(s * 0.05, 0.42, (z - 0.45) * 0.22)
			line.call(hand, from, 0.013) # riser strap
			for c in 5:
				var x: float = s * (1.0 - c * 2.0 / CELLS)
				if x * s < 0.05: continue
				var fork := from.lerp(_spot(x, (z - 0.42) * CHORD, -0.05, 0), 0.62)
				if c % 2 == 0: line.call(from, fork, 0.0045)
				line.call(fork if c % 2 == 0 else from.lerp(_spot(s * (1.0 - (c - 1) * 2.0 / CELLS), (z - 0.42) * CHORD, -0.05, 0), 0.62), _spot(x, (z - 0.42) * CHORD, -0.05, 0), 0.0035)
	st.generate_normals()
	return st.commit()

func _init() -> void:
	if cloth == null: cloth = _make()
	mi.mesh = cloth
	mat.shader = load("res://world/shaders/canopy.gdshader")
	mi.material_override = mat
	add_child(mi)
	visible = false

func tint(c: Color) -> void: mat.set_shader_parameter("accent", c)

func show_state(on: bool, vel: Vector3, dt: float) -> void: # vel in the avatar's frame
	if on and not flying:
		open = 0.0
		opened.emit()
	if flying and not on: gone = 0.0
	flying = on
	if on:
		visible = true
		open = minf(open + dt * 1.9, 1.0)
		var full := 1.0 - pow(1.0 - open, 3.0) * cos(open * 7.0) # overshoots, then settles
		var want := Vector2(clampf(vel.x * 0.022, -0.32, 0.32), clampf(vel.z * 0.010 + (absf(vel.y) - 8.5) * 0.012, -0.25, 0.25))
		sway = sway.lerp(want, 1 - exp(-dt * 3.0))
		transform = Transform3D(Basis.from_euler(Vector3(sway.y, 0, -sway.x)) * Basis.from_scale(Vector3(0.10 + 0.90 * full, 0.62 + 0.38 * full, 0.35 + 0.65 * full)), Vector3.ZERO)
		mat.set_shader_parameter("slack", 1.0 - open)
	elif gone < 1.5: # lets go, spills its air and sinks behind
		gone += dt
		var g := gone / 1.5
		transform = Transform3D(Basis.from_euler(Vector3(0.9 * g + sway.y, 0, -sway.x)) * Basis.from_scale(Vector3(1.0 - 0.55 * g, maxf(1.0 - 0.93 * smoothstep(0.0, 0.8, g), 0.05), 1.0 - 0.3 * g)), Vector3(2.4 * g, 0.1, 1.2 * g))
		mat.set_shader_parameter("slack", minf(g * 2.0, 1.0))
		visible = g < 0.97
	else: visible = false
