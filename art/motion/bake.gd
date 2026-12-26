extends SceneTree
# Turns human animation clips into joint movement for the robots: assets/motion/human.res
# Run: Godot --headless --path . -s res://art/motion/bake.gd
const TAKE := ["Idle", "Walk", "Jog_Fwd", "Sprint", "Crouch_Idle", "Crouch_Fwd", "Jump_Start", "Jump", "Jump_Land", "Death01", "Driving", "Idle_Talking", "Interact", "Sitting_Idle", "Sitting_Talking", "Walk_Formal", "Fixing_Kneeling", "Dance"]
const STEPPING := ["Walk", "Jog_Fwd", "Sprint", "Crouch_Fwd", "Walk_Formal"]
const BONES := ["pelvis", "spine_03", "Head", "upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r", "foot_l", "foot_r"]
func _init() -> void: _run.call_deferred()
func _run() -> void:
	var n: Node = (load("res://assets/characters/anim/UAL1_Standard.glb") as PackedScene).instantiate()
	root.add_child(n)
	var pl: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var rest := {}
	for i in sk.get_bone_count(): rest[sk.get_bone_name(i)] = sk.get_bone_global_rest(i)
	var id := {}
	for i in sk.get_bone_count(): id[sk.get_bone_name(i)] = i
	var out := Motion.new()
	for clip: String in TAKE:
		var a := pl.get_animation(clip)
		var steps: bool = clip in STEPPING
		var count := 40 if steps else maxi(2, roundi(a.length * 30))
		var loop: bool = steps or a.loop_mode != 0
		pl.play(clip)
		# a stepping clip starts where the left foot is furthest ahead
		var start := 0.0
		var pace := 0.0
		if steps:
			var trail := []
			for i in 120:
				pl.seek(a.length * i / 120.0, true)
				trail.append(sk.get_bone_global_pose(id.foot_l).origin)
			var best := 0
			for i in 120: if trail[i].z > trail[best].z: best = i
			start = best / 120.0
			var low := INF
			for p in trail: low = minf(low, p.y)
			var v := []
			for i in 120: # speed of the foot while it is on the ground
				var p: Vector3 = trail[i]
				var q: Vector3 = trail[(i + 1) % 120]
				if p.y < low + 0.035 and q.z < p.z: v.append((p.z - q.z) / (a.length / 120.0))
			v.sort()
			pace = v[v.size() / 2]
		out.clips[clip] = {"from": out.data.size() / Motion.WIDE, "count": count, "secs": a.length, "speed": pace, "loop": loop}
		for i in count:
			var u := fposmod(start + float(i) / count, 1.0) if loop else float(i) / (count - 1)
			pl.seek(minf(u * a.length, a.length - 0.0005), true)
			var d: Vector3 = sk.get_bone_global_pose(id.pelvis).origin - rest.pelvis.origin
			out.data.append_array([-d.x, d.y, -d.z])
			for b in BONES:
				var q := (sk.get_bone_global_pose(id[b]).basis.orthonormalized() * (rest[b] as Transform3D).basis.orthonormalized().inverse()).get_rotation_quaternion()
				out.data.append_array([-q.x, q.y, -q.z, q.w])
			for b in ["calf_l", "foot_l", "calf_r", "foot_r"]:
				var p := sk.get_bone_global_pose(id[b]).origin
				out.data.append_array([-p.x, p.y, -p.z])
		if clip == "Sprint": out.clips[clip].speed = 8.1 # read off mid-stance: the foot barely rests
		elif clip == "Jog_Fwd": out.clips[clip].speed = 5.1
		print("%-16s %.2f s  %2d frames  made for %.2f m/s" % [clip, a.length, count, pace])
	print(ResourceSaver.save(out, "res://assets/motion/human.res", ResourceSaver.FLAG_COMPRESS), " ", out.data.size() * 4 / 1024, " KB")
	quit()
