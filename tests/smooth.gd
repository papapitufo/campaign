extends Node3D
var trace := OS.get_cmdline_user_args().has("trace")
# Walks through changes of speed and direction and reports the hardest jerk of feet, hips and head. Run: Godot --headless --path . res://tests/smooth.tscn
func note(worst: Dictionary, k: Array, x: float, a: Avatar, t: float) -> void:
	var n := "steady" if k[1] else "changing"
	var part := "feet" if String(k[0]).begins_with("foot") else String(k[0]).left(-1)
	var key := part + " " + n
	worst[key] = snappedf(maxf(worst.get(key, 0.0), x), 0.1)
	if trace and part == "feet" and x > 7.0 and a.heft == 0: print("TRACE %.2f %s %.1f up %.2f %.2f alone %s amble %.2f u %.2f" % [t, k[0], x, a.gait.up[0], a.gait.up[1], a.gait.alone, a.amble, a.gait.u])

func _ready() -> void:
	for h in 3:
		var a := Avatar.new(); add_child(a); a.setup(0, 7); a.heft = h
		var v := Vector3.ZERO; var worst := {}; var was := {}; var speed := {}
		for f in 60 * 16:
			var t := f / 60.0
			var want: Vector3 = [Vector3.ZERO, Vector3(0, 0, -1.4), Vector3(0, 0, -2.6), Vector3(0, 0, -4.5), Vector3(4.5, 0, 0), Vector3(0, 0, 3.1), Vector3(-2.0, 0, -2.0), Vector3.ZERO][int(t / 2.0)]
			v = v.move_toward(want, 34.0 / 60.0); a.position += v / 60.0
			a.show_state(v, 0, 0, true, false, false, 2, true, 0, 1 / 60.0)
			for k in ["foot_l", "foot_r", "pelvis", "head"]:
				var p: Vector3 = a.position + a.part[k].position * Avatar.SCALE if k != "head" else a.part[k].global_position
				if was.has(k):
					var s: Vector3 = (p - was[k]) * 60.0
					if speed.has(k) and f > 5: note(worst, ["%s%d" % [k, int(t / 2.0)], fmod(t, 2.0) > 0.7], (s - speed[k]).length(), a, t)
					speed[k] = s
				was[k] = p
		print("SMOOTH %-9s biggest change of speed in one frame, m/s: %s" % [Rules.WEIGHTS[h], worst])
		a.queue_free()
	get_tree().quit()
