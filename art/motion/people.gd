extends SceneTree
# Fits the human clips of the Universal Animation Library to the people in assets/people, and adds the work they do.
# Run: Godot --headless --path . -s res://art/motion/people.gd   ->  assets/people/<name>.res (an AnimationLibrary each)
const TAKE := ["Idle", "Idle_Talking", "Interact", "Sitting_Idle", "Sitting_Talking", "Walk", "Fixing_Kneeling", "Crouch_Idle"]
const WORK := {"Sweep": ["Idle", 2.4], "Tray": ["Idle", 3.2], "Push": ["Walk", 0.0], "Wipe": ["Idle", 1.6], "Type": ["Sitting_Idle", 2.0], "Cower": ["Crouch_Idle", 1.2], "Hold": ["Idle", 3.2], "Strum": ["Idle", 1.8], "Lead": ["Walk", 0.0], "Carry": ["Walk", 0.0], "Water": ["Idle", 3.0], "Phone": ["Idle", 4.0]}
const FPS := 20.0
var src: Skeleton3D
var sid := {}
func _init() -> void: _run.call_deferred()

func _child(sk: Skeleton3D, b: String) -> String: # the joint a bone points at
	return {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head", "clavicle_l": "upperarm_l", "upperarm_l": "lowerarm_l", "lowerarm_l": "hand_l", "hand_l": "middle_01_l", "thigh_l": "calf_l", "calf_l": "foot_l", "foot_l": "ball_l",
		"clavicle_r": "upperarm_r", "upperarm_r": "lowerarm_r", "lowerarm_r": "hand_r", "hand_r": "middle_01_r", "thigh_r": "calf_r", "calf_r": "foot_r", "foot_r": "ball_r"}.get(b, b.replace("_02_", "_03_") if "_02_" in b else (b.replace("_01_", "_02_") if "_01_" in b else ""))

func _run() -> void:
	var n: Node = (load("res://assets/characters/anim/UAL1_Standard.glb") as PackedScene).instantiate()
	root.add_child(n)
	var pl: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	src = n.find_children("*", "Skeleton3D", true, false)[0]
	for i in src.get_bone_count(): sid[src.get_bone_name(i).to_lower()] = i
	for f in DirAccess.get_files_at("res://assets/people"):
		if f.ends_with(".gltf"): _fit(f.get_basename(), pl)
	quit()

func _fit(who: String, pl: AnimationPlayer) -> void:
	var p: Node = (load("res://assets/people/%s.gltf" % who) as PackedScene).instantiate()
	root.add_child(p)
	var sk: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0]
	var id := {}
	for i in sk.get_bone_count(): id[sk.get_bone_name(i).to_lower()] = i
	var fit := {} # bone -> turn from its own rest direction to the library's
	for b in id:
		if not sid.has(b): continue
		var c := _child(sk, b).to_lower()
		var turn := Quaternion.IDENTITY
		if id.has(c) and sid.has(c) and (b.contains("arm") or b.contains("thigh") or b.contains("calf") or b.contains("hand") or b.contains("_0") and not b.contains("spine") and not b.contains("neck")): # limbs rest at other angles; the trunk stands upright in both
			var mine := (sk.get_bone_global_rest(id[c]).origin - sk.get_bone_global_rest(id[b]).origin).normalized()
			var theirs := (src.get_bone_global_rest(sid[c]).origin - src.get_bone_global_rest(sid[b]).origin).normalized()
			turn = Quaternion(mine, theirs)
		fit[b] = turn
	var tall: float = sk.get_bone_global_rest(id.pelvis).origin.y / src.get_bone_global_rest(sid.pelvis).origin.y
	var path := "%s:" % p.get_path_to(sk)
	var lib := AnimationLibrary.new()
	for clip in TAKE + WORK.keys():
		var base: String = WORK[clip][0] if WORK.has(clip) else clip
		var from := pl.get_animation(base if pl.has_animation(base) else base + "_Loop")
		var secs: float = WORK[clip][1] if WORK.has(clip) and WORK[clip][1] > 0 else from.length
		var a := Animation.new()
		a.length = secs
		a.loop_mode = Animation.LOOP_LINEAR
		var tracks := {}
		for b in fit:
			tracks[b] = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(tracks[b], path + sk.get_bone_name(id[b]))
		var move := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(move, path + sk.get_bone_name(id.pelvis))
		pl.play(base if pl.has_animation(base) else base + "_Loop")
		var count := maxi(2, roundi(secs * FPS))
		for k in count + 1:
			var u := float(k % count) / count
			pl.seek(minf(u * from.length, from.length - 0.001), true)
			for i in sk.get_bone_count(): # parents come first
				var b := sk.get_bone_name(i).to_lower()
				if not fit.has(b): continue
				var now := src.get_bone_global_pose(sid[b]).basis.orthonormalized().get_rotation_quaternion()
				var rest := src.get_bone_global_rest(sid[b]).basis.orthonormalized().get_rotation_quaternion()
				_turn(sk, i, now * rest.inverse() * (fit[b] as Quaternion) * sk.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion())
			var d := src.get_bone_global_pose(sid.pelvis).origin - src.get_bone_global_rest(sid.pelvis).origin
			var par := sk.get_bone_parent(id.pelvis)
			var up := sk.get_bone_global_pose(par).affine_inverse() if par >= 0 else Transform3D.IDENTITY
			sk.set_bone_pose_position(id.pelvis, up * (sk.get_bone_global_rest(id.pelvis).origin + d * tall))
			if base in ["Idle", "Idle_Talking", "Interact"]: _stand(sk, id)
			if WORK.has(clip): _work(sk, id, clip, u)
			for b in fit: a.rotation_track_insert_key(tracks[b], k / FPS * secs * FPS / count, sk.get_bone_pose_rotation(id[b]))
			a.position_track_insert_key(move, k / FPS * secs * FPS / count, sk.get_bone_pose_position(id.pelvis))
		a.compress() if false else null
		lib.add_animation(clip, a)
	print("PEOPLE %s: %d clips, %d of %d bones, legs %.2f of the library's, saved %s" % [who, lib.get_animation_list().size(), fit.size(), sk.get_bone_count(), tall, ResourceSaver.save(lib, "res://assets/people/%s.res" % who, ResourceSaver.FLAG_COMPRESS)])
	p.free()

func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void: # sets which way a bone points in the body's frame
	var par := sk.get_bone_parent(i)
	var up := sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (up.inverse() * q).normalized())

# An arm reaches for a point; the elbow drops towards `bend`. grip: the way the fingers point, palm: the way the palm faces
func _reach(sk: Skeleton3D, id: Dictionary, s: String, to: Vector3, bend: Vector3, grip: Vector3, palm: Vector3) -> void:
	var ua: int = id["upperarm_" + s]
	var la: int = id["lowerarm_" + s]
	var ha: int = id["hand_" + s]
	var a := sk.get_bone_global_pose(ua).origin
	var l1 := sk.get_bone_global_rest(ua).origin.distance_to(sk.get_bone_global_rest(la).origin)
	var l2 := sk.get_bone_global_rest(la).origin.distance_to(sk.get_bone_global_rest(ha).origin)
	var v := to - a
	var d := clampf(v.length(), 0.1, (l1 + l2) * 0.995)
	var dir := v.normalized()
	var side := (bend - dir * bend.dot(dir)).normalized()
	var c := clampf((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
	var elbow := a + dir * (l1 * c) + side * (l1 * sqrt(1 - c * c))
	_point(sk, ua, la, elbow - a)
	_point(sk, la, ha, a + dir * d - elbow)
	# the hand: from its rest frame (fingers, palm) to the one asked for
	var r := sk.get_bone_global_rest(ha)
	var f0 := (sk.get_bone_global_rest(id["middle_01_" + s]).origin - r.origin).normalized()
	var across := (sk.get_bone_global_rest(id["index_01_" + s]).origin - sk.get_bone_global_rest(id["pinky_01_" + s]).origin).normalized()
	var p0 := f0.cross(across) * (1.0 if s == "l" else -1.0)
	if p0.dot(Vector3(-1 if s == "l" else 1, -0.3, 0)) < 0: p0 = -p0 # faces the thigh when hanging
	var rest := Basis.looking_at(f0, p0)
	var want := Basis.looking_at(grip.normalized(), palm.normalized())
	_turn(sk, ha, ((want * rest.inverse()) * r.basis.orthonormalized()).get_rotation_quaternion())

# The library stands with its legs apart, ready to fight. People at work do not.
func _stand(sk: Skeleton3D, id: Dictionary) -> void:
	var feet := {}
	for s in ["l", "r"]:
		var i: int = id["foot_" + s]
		feet[s] = [sk.get_bone_global_pose(i).origin, sk.get_bone_global_pose(i).basis.orthonormalized().get_rotation_quaternion()]
	var hip := sk.get_bone_global_pose(id.pelvis).origin
	var rise := 0.985 * sk.get_bone_global_rest(id.pelvis).origin.y - hip.y
	sk.set_bone_pose_position(id.pelvis, sk.get_bone_pose_position(id.pelvis) + sk.get_bone_global_pose(sk.get_bone_parent(id.pelvis)).basis.orthonormalized().inverse() * Vector3(0, rise, 0))
	for s in ["l", "r"]:
		var th: int = id["thigh_" + s]
		var kn: int = id["calf_" + s]
		var fo: int = id["foot_" + s]
		var to := Vector3(feet[s][0].x * 0.42 + hip.x * 0.4, feet[s][0].y, hip.z - 0.02 + (feet[s][0].z - hip.z) * 0.35)
		var a := sk.get_bone_global_pose(th).origin
		var l1 := sk.get_bone_global_rest(th).origin.distance_to(sk.get_bone_global_rest(kn).origin)
		var l2 := sk.get_bone_global_rest(kn).origin.distance_to(sk.get_bone_global_rest(fo).origin)
		var d := clampf(a.distance_to(to), 0.1, (l1 + l2) * 0.999)
		var dir := (to - a).normalized()
		var fwd := Vector3(0.15 if s == "l" else -0.15, 0, 1)
		var side := (fwd - dir * fwd.dot(dir)).normalized()
		var c := clampf((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
		var knee := a + dir * (l1 * c) + side * (l1 * sqrt(1 - c * c))
		_point(sk, th, kn, knee - a)
		_point(sk, kn, fo, a + dir * d - knee)
		_turn(sk, fo, Quaternion.IDENTITY.slerp(feet[s][1] * sk.get_bone_global_rest(fo).basis.orthonormalized().get_rotation_quaternion().inverse(), 0.4) * sk.get_bone_global_rest(fo).basis.orthonormalized().get_rotation_quaternion())

func _point(sk: Skeleton3D, i: int, child: int, dir: Vector3) -> void:
	var r := sk.get_bone_global_rest(i)
	var was := (sk.get_bone_global_rest(child).origin - r.origin).normalized()
	_turn(sk, i, Quaternion(was, dir.normalized()) * r.basis.orthonormalized().get_rotation_quaternion())

func _curl(sk: Skeleton3D, id: Dictionary, s: String, much: float) -> void: # fingers round a handle
	for f in ["index", "middle", "ring", "pinky"]:
		for k in [1, 2, 3]:
			var b := "%s_0%d_%s" % [f, k, s]
			if not id.has(b): continue
			var i: int = id[b]
			var h := sk.get_bone_global_rest(id["hand_" + s])
			var f0 := (sk.get_bone_global_rest(id["middle_01_" + s]).origin - h.origin).normalized()
			var across := (sk.get_bone_global_rest(id["index_01_" + s]).origin - sk.get_bone_global_rest(id["pinky_01_" + s]).origin).normalized()
			var palm := f0.cross(across)
			if palm.dot(Vector3(-1 if s == "l" else 1, -0.3, 0)) < 0: palm = -palm
			var axis := f0.cross(palm).normalized() # in the resting body's frame
			var r := sk.get_bone_global_rest(i).basis.orthonormalized()
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion((r.inverse() * axis).normalized(), much))

# People face +Z here; left is +X. Metres of a person about 1.7 tall.
func _work(sk: Skeleton3D, id: Dictionary, clip: String, u: float) -> void:
	var w := sin(u * TAU)
	var hips := sk.get_bone_global_pose(id.pelvis).origin
	match clip:
		"Sweep": # broom from the right shoulder down to the left foot, drawn to and fro
			for b in ["spine_01", "spine_02", "spine_03"]: _lean(sk, id[b], Vector3(1, 0, 0), 0.09)
			_lean(sk, id.spine_02, Vector3(0, 1, 0), 0.14 * w)
			var top := hips + Vector3(-0.10 + 0.05 * w, 0.38, 0.26)
			var foot := Vector3(0.12 + 0.30 * w, 0.03, 0.72)
			var way := (foot - top).normalized()
			_reach(sk, id, "r", top + Vector3(0, 0, -0.05), Vector3(-0.8, -0.6, -0.2), Vector3(0.75, 0.1, 0.35), way.cross(Vector3(0.75, 0.1, 0.35)).normalized())
			_reach(sk, id, "l", top + way * 0.42 + Vector3(0.03, 0, -0.05), Vector3(0.8, -0.7, -0.2), Vector3(-0.75, 0.1, 0.35), Vector3(-0.75, 0.1, 0.35).cross(way).normalized())
			for s in ["l", "r"]: _curl(sk, id, s, 0.95)
		"Tray":
			var at := sk.get_bone_global_pose(id.upperarm_l).origin
			_reach(sk, id, "l", at + Vector3(0.14, 0.02 + 0.008 * w, 0.24), Vector3(0.4, -1, 0), Vector3(0.45, 0.05, 0.6), Vector3(0, 1, 0))
			_reach(sk, id, "r", hips + Vector3(-0.10, 0.18, 0.18), Vector3(-1, -0.3, -0.4), Vector3(1, -0.1, 0.2), Vector3(0, 0, -1))
		"Push":
			for b in ["spine_01", "spine_02"]: _lean(sk, id[b], Vector3(1, 0, 0), 0.07)
			for s in ["l", "r"]:
				_reach(sk, id, s, Vector3(0.22 if s == "l" else -0.22, 1.0, 0.44), Vector3(0.5 if s == "l" else -0.5, -1, -0.3), Vector3(0, 0.25, 1), Vector3(0, -1, 0.25))
				_curl(sk, id, s, 0.9)
		"Wipe":
			for b in ["spine_01", "spine_02"]: _lean(sk, id[b], Vector3(1, 0, 0), 0.10)
			_reach(sk, id, "r", Vector3(-0.12 + 0.16 * w, 1.12, 0.46 + 0.06 * cos(u * TAU)), Vector3(-1, -0.4, -0.3), Vector3(0.2, 0, 1), Vector3(0, -1, 0))
			_reach(sk, id, "l", Vector3(0.28, 1.12, 0.34), Vector3(1, -0.3, -0.4), Vector3(-0.2, 0, 1), Vector3(0, -1, 0))
		"Type":
			for s in ["l", "r"]:
				var beat := 0.012 * sin(u * TAU * (6 if s == "l" else 7))
				_reach(sk, id, s, hips + Vector3(0.13 if s == "l" else -0.13, 0.27 + beat, 0.42), Vector3(0.7 if s == "l" else -0.7, -1, -0.2), Vector3(-0.15 if s == "l" else 0.15, -0.1, 1), Vector3(0, -1, -0.1))
				_curl(sk, id, s, 0.35)
		"Cower":
			for b in ["spine_01", "spine_02", "spine_03"]: _lean(sk, id[b], Vector3(1, 0, 0), 0.05)
			var head := sk.get_bone_global_pose(id.head).origin
			for s in ["l", "r"]:
				var x := 1.0 if s == "l" else -1.0
				_reach(sk, id, s, head + Vector3(x * 0.12, 0.13 + 0.006 * sin(u * TAU * 5), -0.02), Vector3(x, -0.2, 0.9), Vector3(-x * 0.8, 0.4, -0.4), Vector3(-x * 0.4, -1, 0))
		"Hold": # a pole held upright in front
			_reach(sk, id, "r", hips + Vector3(-0.06, 0.30, 0.30), Vector3(-1, -0.6, 0), Vector3(0.8, 0, 0.6), Vector3(0.6, 0, -0.8))
			_reach(sk, id, "l", hips + Vector3(0.02, 0.14, 0.30), Vector3(1, -0.6, 0), Vector3(-0.8, 0, 0.6), Vector3(-0.6, 0, -0.8))
			for s in ["l", "r"]: _curl(sk, id, s, 1.0)

		"Strum":
			_lean(sk, id.spine_02, Vector3(0, 0, 1), 0.03 * w)
			_lean(sk, id.head, Vector3(1, 0, 0), 0.16)
			_lean(sk, id.head, Vector3(0, 1, 0), 0.22)
			_reach(sk, id, "l", hips + Vector3(0.44, 0.36, 0.24), Vector3(0.5, -1, -0.1), Vector3(-0.35, 0.5, 0.5), Vector3(-0.3, 0.4, -0.8))
			_curl(sk, id, "l", 0.75)
			_reach(sk, id, "r", hips + Vector3(-0.10, 0.17 + 0.055 * sin(u * TAU * 3.0), 0.30), Vector3(-1, -0.2, -0.2), Vector3(0.95, -0.25, 0.1), Vector3(0, -0.2, -1))
			_curl(sk, id, "r", 0.55)
		"Lead":
			_reach(sk, id, "r", hips + Vector3(-0.20, 0.16 + 0.012 * w, 0.30), Vector3(-0.4, -1, -0.3), Vector3(0.1, -0.1, 1), Vector3(0.9, 0, 0))
			_curl(sk, id, "r", 1.0)
		"Carry":
			_lean(sk, id.spine_02, Vector3(1, 0, 0), -0.05)
			for s in ["l", "r"]:
				var x := 1.0 if s == "l" else -1.0
				_reach(sk, id, s, hips + Vector3(x * 0.20, 0.17, 0.27), Vector3(x * 0.7, -1, -0.3), Vector3(-x * 0.2, 0.0, 1), Vector3(-x * 0.7, 0.7, 0))
				_curl(sk, id, s, 0.35)
		"Water":
			for b in ["spine_01", "spine_02"]: _lean(sk, id[b], Vector3(1, 0, 0), 0.09)
			_lean(sk, id.head, Vector3(1, 0, 0), 0.20)
			_reach(sk, id, "r", hips + Vector3(-0.10 + 0.06 * w, 0.10, 0.40), Vector3(-0.6, -0.8, -0.3), Vector3(0.1, -0.2, 1), Vector3(0.9, -0.2, 0))
			_curl(sk, id, "r", 1.0)
		"Phone":
			_lean(sk, id.head, Vector3(1, 0, 0), 0.32)
			_lean(sk, id.neck_01, Vector3(1, 0, 0), 0.12)
			_reach(sk, id, "l", hips + Vector3(0.07, 0.36, 0.30), Vector3(0.5, -1, 0), Vector3(-0.25, 0.85, 0.35), Vector3(-0.2, 0.35, -0.9))
			_curl(sk, id, "l", 0.45)

func _lean(sk: Skeleton3D, i: int, axis: Vector3, much: float) -> void:
	_turn(sk, i, Quaternion(axis, much) * sk.get_bone_global_pose(i).basis.orthonormalized().get_rotation_quaternion())
