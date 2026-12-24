class_name SaltCharacter
extends Node3D
# Builds an original outfit over a rigged CC0 body. Garments reuse the body's skin weights.
const BASE := "res://assets/characters/base/Superhero_%s_FullBody.gltf"
static var _noise: NoiseTexture2D
var look := {}
var skel: Skeleton3D
var body: MeshInstance3D
var waist := Vector3(0.2, 0.16, 0.0) # belt half-width, half-depth, depth offset
var J := {} # joint positions in bind pose
var bind := {} # bone name -> skin bind index
var grp := PackedInt32Array() # per vertex: 0 torso, 1 arm, 2 leg, 3 head
var A: Array
var ap := AnimationPlayer.new()

func _init(l: Dictionary) -> void:
	look = l

func _ready() -> void:
	if _noise == null:
		_noise = NoiseTexture2D.new()
		_noise.seamless = true
		_noise.generate_mipmaps = true
		var fn := FastNoiseLite.new()
		fn.frequency = 0.02
		fn.fractal_octaves = 5
		_noise.noise = fn
	var root: Node3D = (load(BASE % look.body) as PackedScene).instantiate()
	add_child(root)
	skel = root.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if body == null or mi.mesh.get_faces().size() > body.mesh.get_faces().size(): body = mi
	_analyse()
	_dress()
	_gear()
	_animate()

func _analyse() -> void:
	A = body.mesh.surface_get_arrays(0)
	for c in [Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3]: A[c] = null
	var names: Array[String] = []
	for i in body.skin.get_bind_count():
		var n := String(body.skin.get_bind_name(i))
		if n == "": n = skel.get_bone_name(body.skin.get_bind_bone(i))
		names.append(n)
		bind[n] = i
		J[n] = body.skin.get_bind_pose(i).affine_inverse().origin
	var bones = A[Mesh.ARRAY_BONES]
	var wts = A[Mesh.ARRAY_WEIGHTS]
	var count: int = A[Mesh.ARRAY_VERTEX].size()
	var per: int = bones.size() / count
	for v in count:
		var best := 0
		for k in per:
			if wts[v * per + k] > wts[v * per + best]: best = k
		var n: String = names[bones[v * per + best]]
		var g := 0
		if n.begins_with("upperarm") or n.begins_with("lowerarm") or n.begins_with("hand") or n.begins_with("index") or n.begins_with("middle") or n.begins_with("ring") or n.begins_with("pinky") or n.begins_with("thumb"): g = 1
		elif n.begins_with("thigh") or n.begins_with("calf") or n.begins_with("foot") or n.begins_with("ball"): g = 2
		elif n == "Head" or n == "neck_01": g = 3
		grp.append(g)

func _mat(c: Color, rough := 0.7, trim := Color(0.08, 0.06, 0.05)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/shaders/garment.gdshader")
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("trim", trim)
	m.set_shader_parameter("rough", rough)
	m.set_shader_parameter("noise_tex", _noise)
	return m

# sd(vertex, group) returns metres inside the garment edge; negative is cut away.
func _relax(src: PackedVector3Array, rounds: int) -> PackedVector3Array:
	var weld := {}
	var id := PackedInt32Array()
	var pts := PackedVector3Array()
	for q in src:
		var key := Vector3i((q * 5000.0).round())
		if not weld.has(key):
			weld[key] = pts.size()
			pts.append(q)
		id.append(weld[key])
	var near: Array[Dictionary] = []
	for i in pts.size(): near.append({})
	var idx: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	for t in range(0, idx.size(), 3):
		for e in 3:
			var a := id[idx[t + e]]
			var b := id[idx[t + (e + 1) % 3]]
			near[a][b] = true
			near[b][a] = true
	for k in rounds:
		var nxt := pts.duplicate()
		for i in pts.size():
			var m := Vector3.ZERO
			for j in near[i]: m += pts[j]
			if near[i].size() > 0: nxt[i] = pts[i].lerp(m / near[i].size(), 0.6)
		pts = nxt
	var out := PackedVector3Array()
	for i in src.size(): out.append(pts[id[i]])
	return out

func _shell(offset: float, wrinkle: float, mat: Material, sd: Callable, relax := 0) -> void:
	var arr := A.duplicate()
	var vs: PackedVector3Array = A[Mesh.ARRAY_VERTEX].duplicate()
	var ns: PackedVector3Array = A[Mesh.ARRAY_NORMAL]
	var soft := _relax(vs, relax) if relax > 0 else vs.duplicate()
	var col := PackedColorArray()
	for i in vs.size():
		var p := vs[i]
		var d: float = sd.call(p, grp[i])
		col.append(Color(clampf(0.5 + d * 2.0, 0.0, 1.0), 0, 0))
		var w := sin(p.y * 46.0 + p.x * 21.0) * 0.6 + sin(p.y * 83.0 - p.x * 37.0 + p.z * 25.0) * 0.4
		var q := soft[i]
		var inward := (p - q).dot(ns[i]) # never sink below the body surface
		if inward > 0.0: q += ns[i] * inward * 0.85
		vs[i] = q + ns[i] * (offset + wrinkle * w)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_COLOR] = col if mat is ShaderMaterial else null
	if relax > 0:
		var tmp := []
		tmp.resize(Mesh.ARRAY_MAX)
		tmp[Mesh.ARRAY_VERTEX] = vs
		tmp[Mesh.ARRAY_INDEX] = A[Mesh.ARRAY_INDEX]
		var st := SurfaceTool.new()
		st.create_from_arrays(tmp)
		st.generate_normals()
		var smooth: PackedVector3Array = st.commit_to_arrays()[Mesh.ARRAY_NORMAL]
		if smooth.size() == vs.size(): arr[Mesh.ARRAY_NORMAL] = smooth
	var idx: PackedInt32Array = A[Mesh.ARRAY_INDEX]
	var keep := PackedInt32Array()
	for t in range(0, idx.size(), 3):
		if maxf(col[idx[t]].r, maxf(col[idx[t + 1]].r, col[idx[t + 2]].r)) > 0.5:
			keep.append_array([idx[t], idx[t + 1], idx[t + 2]])
	if keep.is_empty(): return
	arr[Mesh.ARRAY_INDEX] = keep
	_add_skinned(arr, mat)

func _add_skinned(arr: Array, mat: Material) -> void:
	var m := ArrayMesh.new()
	var flags := 0
	if arr[Mesh.ARRAY_BONES].size() / arr[Mesh.ARRAY_VERTEX].size() == 8: flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, flags)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.skin = body.skin
	body.get_parent().add_child(mi)
	mi.transform = body.transform
	mi.skeleton = mi.get_path_to(skel)

func _wrist(p: Vector3) -> float: # metres from the wrist towards the shoulder
	var s := "l" if p.x * J["hand_l"].x > 0 else "r"
	return (J["hand_" + s] - p).dot((J["hand_" + s] - J["lowerarm_" + s]).normalized())

func _dress() -> void:
	var neck: Vector3 = J["neck_01"]
	var hip: Vector3 = J["pelvis"]
	var knee: float = J["calf_l"].y
	var head: Vector3 = J["Head"]
	# only the head and neck of the bare body stay visible
	var skin_mat := body.get_active_material(0)
	_shell(0.0, 0.0, skin_mat, func(p, g): return p.y - neck.y + 0.03 if g == 3 or (g == 0 and p.y > neck.y - 0.05) else -1.0)
	body.visible = false
	_shell(0.020, 0.006, _mat(look.trousers, 0.85), func(p, g): return minf(hip.y + 0.12 - p.y, p.y - 0.12) if g != 1 and g != 3 else -1.0, 8)
	_shell(0.026, 0.002, _mat(look.boots, 0.45, look.boots * 1.6), func(p, g): return knee - 0.10 - p.y if g == 2 else -1.0, 14)
	_shell(0.007, 0.001, _mat(look.gloves, 0.6), func(p, g): return 0.05 - _wrist(p) if g == 1 else -1.0)
	_shell(0.040, 0.007, _mat(look.coat, look.sheen, look.trim), func(p, g):
		if g == 1: return _wrist(p) - 0.01
		if g == 3 or g == 0: return minf(neck.y + 0.045 - p.y, p.y - hip.y + 0.06)
		return p.y - hip.y + 0.06, 30)
	_skirt(hip, knee)
	# scarf: thick wrapped collar
	_shell(0.052, 0.012, _mat(look.scarf, 0.9, look.scarf * 0.5), func(p, g): return minf(p.y - neck.y + 0.015, head.y - 0.005 - maxf(0.0, p.z - head.z) * 0.45 - p.y) if g == 3 or g == 0 else -1.0, 14)
	if look.head == "hood":
		var face := head + Vector3(0, 0.085, 0)
		_shell(0.040, 0.004, _mat(look.coat, look.sheen, look.trim), func(p, g):
			if g != 3 or p.y < neck.y: return -1.0
			var o := Vector2((p.x - face.x) / 0.088, (p.y - face.y) / 0.115).length() - 1.0
			return o * 0.09 if p.z > face.z + 0.01 else 0.1, 10)

func _skirt(hip: Vector3, knee: float) -> void:
	var seg := 48
	var rings := 9
	var top := hip.y + 0.05
	var bottom: float = lerpf(hip.y, knee, look.coat_len)
	var rx := 0.0
	var zmin := 9.0
	var zmax := -9.0
	var vs: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		if grp[i] != 1 and absf(vs[i].y - hip.y) < 0.07:
			rx = maxf(rx, absf(vs[i].x))
			zmin = minf(zmin, vs[i].z)
			zmax = maxf(zmax, vs[i].z)
	var cz := (zmin + zmax) * 0.5
	var rz := (zmax - zmin) * 0.5
	waist = Vector3(rx + 0.068, rz + 0.068, cz - hip.z)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var col := PackedColorArray()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var idx := PackedInt32Array()
	for r in rings:
		var t := float(r) / (rings - 1)
		for s in seg + 1:
			var a := lerpf(0.10 + t * 0.16, TAU - 0.10 - t * 0.16, float(s) / seg) # opening at the front (+Z)
			var flare := 0.050 + t * 0.085 + sin(a * 9.0) * 0.016 * t
			var p := Vector3(sin(a) * (rx + flare), lerpf(top, bottom, t) + sin(a * 5.0) * 0.012 * t, cz + cos(a) * (rz + flare))
			v.append(p)
			uv.append(Vector2(a / TAU * 1.2, t * 0.5))
			col.append(Color(minf(0.5 + (1.0 - t) * 0.6 + 0.001, 0.5 + minf(s, seg - s) * 0.03 + 0.001), 0, 0))
			var leg := t * 0.72
			var left := smoothstep(-0.10, 0.10, p.x * signf(J["thigh_l"].x))
			b.append_array([bind["pelvis"], bind["thigh_l"], bind["thigh_r"], 0])
			w.append_array([1.0 - leg, leg * left, leg * (1.0 - left), 0.0])
			if r > 0 and s > 0:
				var i := r * (seg + 1) + s
				idx.append_array([i, i - 1, i - seg - 2, i, i - seg - 2, i - seg - 1])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	arr[Mesh.ARRAY_NORMAL] = st.commit_to_arrays()[Mesh.ARRAY_NORMAL]
	arr[Mesh.ARRAY_BONES] = b
	arr[Mesh.ARRAY_WEIGHTS] = w
	_add_skinned(arr, _mat(look.coat, look.sheen, look.trim))

func metal(c: Color, rough := 0.32) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.9
	m.roughness = rough
	m.metallic_specular = 0.5
	return m

func plain(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

func part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.scale = sc
	parent.add_child(mi)
	return mi

func cyl(r0: float, r1: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r0
	c.bottom_radius = r1
	c.height = h
	return c

func ring(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	return t

func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

# A holder that follows a bone while its children are placed in bind-pose metres around `at`.
func holder(bone: String, at: Vector3) -> Node3D:
	var ba := BoneAttachment3D.new()
	ba.bone_name = bone
	skel.add_child(ba)
	var n := Node3D.new()
	ba.add_child(n)
	n.transform = body.skin.get_bind_pose(bind[bone]) * Transform3D(Basis.IDENTITY, at)
	return n

func _gear() -> void:
	var belt := waist
	var brass := metal(Color(0.72, 0.47, 0.18))
	var iron := metal(Color(0.20, 0.19, 0.19), 0.5)
	var rope := plain(Color(0.50, 0.38, 0.22), 0.95)
	var leather := plain(Color(0.13, 0.075, 0.045), 0.55)
	var head := holder("Head", J["Head"] + Vector3(0, 0.10, 0))
	var chest := holder("spine_03", J["spine_03"])
	var hips := holder("pelvis", J["pelvis"] + Vector3(0, 0.06, 0))
	# belt, buckle and pouches
	part(hips, ring(0.93, 1.0), leather, Vector3(0, 0.0, belt.z), Vector3.ZERO, Vector3(belt.x, 0.55, belt.y))
	part(hips, box(0.06, 0.05, 0.015), brass, Vector3(0, 0, belt.z + belt.y))
	for x in [-0.15, 0.15]: part(hips, box(0.075, 0.10, 0.05), leather, Vector3(x, -0.05, belt.z + belt.y * 0.80), Vector3(0, x * 220, 0))
	if look.get("goggles", false):
		for x in [-0.034, 0.034]:
			part(head, cyl(0.029, 0.031, 0.03), brass, Vector3(x, 0.032, 0.112), Vector3(90, 0, 0))
			var glass := metal(Color(0.9, 0.45, 0.12), 0.05)
			part(head, cyl(0.023, 0.023, 0.032), glass, Vector3(x, 0.032, 0.113), Vector3(90, 0, 0))
		part(head, box(0.02, 0.012, 0.02), brass, Vector3(0, 0.032, 0.112))
	if look.head == "hat":
		var felt := plain(look.hat, 0.95)
		part(head, cyl(0.27, 0.30, 0.012), felt, Vector3(0, 0.085, -0.01), Vector3(-5, 0, 3))
		part(head, cyl(0.085, 0.112, 0.11), felt, Vector3(0, 0.14, -0.015), Vector3(-5, 0, 3))
		part(head, ring(0.100, 0.122), plain(look.scarf, 0.9), Vector3(0, 0.099, -0.013), Vector3(-5, 0, 3))
	if look.get("rope", false):
		for i in 6: part(chest, ring(0.245 + (i % 2) * 0.006, 0.270 + (i % 2) * 0.006), rope, Vector3(0.012 * (i - 3), 0.0, 0.012 + 0.004 * i), Vector3(0, 0, 48 + i * 2.5), Vector3(1.0, 1.0, 0.72))
	if look.get("tank", false):
		part(chest, cyl(0.085, 0.085, 0.36), brass, Vector3(0, -0.02, -0.235))
		for y in [-0.20, 0.16]: part(chest, SphereMesh.new(), brass, Vector3(0, y, -0.235), Vector3.ZERO, Vector3(0.17, 0.09, 0.17))
		for y in [-0.12, 0.08]: part(chest, ring(0.082, 0.097), iron, Vector3(0, y, -0.235))
		part(chest, cyl(0.018, 0.018, 0.07), iron, Vector3(0, 0.23, -0.235))
	if look.get("lantern", false):
		var at := Vector3(0.21, 0.20, 0.03)
		part(chest, cyl(0.045, 0.045, 0.012), iron, at + Vector3(0, 0.055, 0))
		part(chest, cyl(0.045, 0.045, 0.012), iron, at - Vector3(0, 0.055, 0))
		var glow := plain(Color(1.0, 0.7, 0.3), 0.2)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.55, 0.18)
		glow.emission_energy_multiplier = 5.0
		part(chest, cyl(0.030, 0.030, 0.10), glow, at)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.6, 0.28)
		l.light_energy = 0.7
		l.omni_range = 2.5
		l.position = at + Vector3(0.05, 0.05, 0.08)
		chest.add_child(l)
	if look.hair != "":
		var h: Node3D = (load("res://assets/characters/hair/%s.gltf" % look.hair) as PackedScene).instantiate()
		for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
			var c := mi.duplicate() as MeshInstance3D
			body.get_parent().add_child(c)
			c.transform = body.transform
			c.skeleton = c.get_path_to(skel)
			var hm := plain(look.hair_color, 0.6)
			hm.cull_mode = BaseMaterial3D.CULL_DISABLED
			c.material_override = hm
		h.free()

func _animate() -> void:
	var lib_scene: Node = (load("res://assets/characters/anim/UAL1_Standard.glb") as PackedScene).instantiate()
	var src: AnimationPlayer = lib_scene.find_children("*", "AnimationPlayer", true, false)[0]
	var clip: String = look.anim
	if not src.has_animation(clip): clip = clip.trim_suffix("_Loop") # the importer strips this suffix
	var a: Animation = src.get_animation(clip).duplicate(true)
	var path := String(get_path_to(skel))
	for t in range(a.get_track_count() - 1, -1, -1):
		var bone := String(a.track_get_path(t).get_concatenated_subnames())
		var move := a.track_get_type(t) == Animation.TYPE_POSITION_3D and bone != "pelvis"
		if skel.find_bone(bone) < 0 or move: a.remove_track(t)
		else: a.track_set_path(t, NodePath(path + ":" + bone))
	a.loop_mode = Animation.LOOP_LINEAR
	lib_scene.free()
	add_child(ap)
	ap.root_node = ap.get_path_to(self)
	var lib := AnimationLibrary.new()
	lib.add_animation("a", a)
	ap.add_animation_library("", lib)
	ap.play("a")
	ap.seek(look.get("phase", 0.0), true)
	if look.get("gun", false):
		skel.force_update_all_bone_transforms()
		_gun()

func _gun() -> void:
	var g := Node3D.new()
	g.name = "GunMount"
	var ba := BoneAttachment3D.new()
	ba.bone_name = "hand_r"
	skel.add_child(ba)
	ba.add_child(g)
	var hb := skel.get_bone_global_pose(skel.find_bone("hand_r"))
	var knuckle := skel.get_bone_global_pose(skel.find_bone("middle_01_r")).origin
	var want := Transform3D(Basis.IDENTITY, hb.origin.lerp(knuckle, 0.85))
	g.transform = hb.affine_inverse() * want
	var iron := metal(Color(0.17, 0.17, 0.18), 0.45)
	var brass := metal(Color(0.72, 0.47, 0.18))
	var wood := plain(Color(0.22, 0.10, 0.045), 0.45)
	part(g, box(0.030, 0.115, 0.045), wood, Vector3(0, -0.035, 0.0), Vector3(14, 0, 0))
	part(g, box(0.036, 0.055, 0.17), iron, Vector3(0, 0.045, 0.06))
	part(g, cyl(0.013, 0.015, 0.22), iron, Vector3(0, 0.055, 0.24), Vector3(90, 0, 0))
	part(g, cyl(0.021, 0.021, 0.035), brass, Vector3(0, 0.055, 0.345), Vector3(90, 0, 0))
	part(g, cyl(0.026, 0.026, 0.09), brass, Vector3(0, 0.012, 0.13), Vector3(90, 0, 0))
	part(g, box(0.006, 0.018, 0.012), brass, Vector3(0, 0.082, 0.33))
