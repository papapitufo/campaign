extends Node3D
# Stills of what unfolds from a robot and of rounds striking it. Run: Godot --path . res://tests/arms.tscn -- shots=<dir>
class Stub extends Node: # what Shots asks of the game
	var av: Avatar; var others := {}; var mine := 0; var scenery = null
	func sound_at(_n: String, _a: Vector3, _s: float, _f: float, _d := 0.0, _b := "") -> void: pass
	func tick_sound(_a: Vector3, _m: bool) -> void: pass
var vp := SubViewport.new()
var cam := Camera3D.new()
var dir := ""
func still(n: String) -> void:
	for k in 2: await RenderingServer.frame_post_draw
	if dir: vp.get_texture().get_image().save_png("%s/arms_%s.png" % [dir, n])
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): dir = a.trim_prefix("shots=")
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.47, 0.52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.85, 0.9); e.ambient_light_energy = 0.6
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 150, 0); sun.light_energy = 2.4; sun.shadow_enabled = true; add_child(sun)
	vp.size = Vector2i(560, 640); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); vp.add_child(cam); cam.make_current(); cam.fov = 28
	var eye := Camera3D.new(); add_child(eye); eye.make_current(); eye.position = Vector3(-3, 1.4, -3) # Shots measures from the main one
	var floor_ := Kit.node(self, BoxMesh.new(), Vector3(0, -0.5, 0)); floor_.scale = Vector3(60, 1, 60); floor_.material_override = Kit.shell(Color(0.33, 0.33, 0.34), 0.9, 0.0)
	Sounds.load_all()
	var g := Stub.new(); add_child(g)
	var shots := Shots.new(); shots.game = g; add_child(shots); shots.set_process(false)
	var views := {"front": Vector3(-2.4, 1.5, -4.0), "side": Vector3(-4.6, 1.35, -0.2), "back": Vector3(2.2, 2.0, 3.8)}
	var bad := 0
	for look in 3:
		var a := Avatar.new(); add_child(a); a.setup(look, 7, [0, 4, 3][look]); a.aiming = false; g.av = a
		var tick := func(n: int) -> void: for i in n: a.show_state(Vector3.ZERO, 0, 0, true, false, false, 2, true, -9.0, 1.0 / 60)
		tick.call(90)
		var see := func(v: String) -> void: cam.look_at_from_position(views[v], Vector3(0, 0.95, -0.15))
		for v in ["back", "front"]: see.call(v); await still("%d_rest_%s" % [look, v])
		a.rack_for = 9.0; tick.call(6); see.call("back"); await still("%d_rack_half" % look); tick.call(30)
		for v in ["back", "side"]: see.call(v); await still("%d_rack_%s" % [look, v])
		a.rack_for = 0.0; tick.call(60)
		a.guarding = true; tick.call(5); see.call("front"); await still("%d_guard_half" % look); tick.call(40)
		for v in views: see.call(v); await still("%d_guard_%s" % [look, v])
		for i in 7:
			shots._meet(a, Vector3(randf_range(-0.25, 0.25), randf_range(0.6, 1.4), -0.4), Vector3(0, 0, 1), 0.5, true, false); tick.call(3); shots._process(0.02)
		see.call("front"); await still("%d_guard_hit" % look)
		a.guarding = false; tick.call(60); for d in a.dents: d[0].queue_free()
		a.dents.clear(); a.aiming = true; tick.call(60); for i in 200: shots._process(0.05)
		# rounds from the front: how far does it give, and does it come back to rest?
		var head: Vector3 = a.part.head.global_position; var foot: Vector3 = a.part.foot_l.global_position
		for q in [["chest", Vector3(0.12, 1.2, 0), 0.4], ["arm", Vector3(-0.27, 1.2, 0), 0.55], ["head", Vector3(0.02, 1.62, 0), 0.6], ["leg", Vector3(0.12, 0.45, 0), 0.5], ["burst", Vector3(0, 1.2, 0), 0.37]]:
			see.call("side" if q[0] != "burst" else "front"); var far := 0.0; var skate := 0.0
			for i in 60:
				if i == 0 or q[0] == "burst" and i % 6 == 0 and i < 36: shots._meet(a, q[1] + Vector3(randf_range(-0.12, 0.12), randf_range(-0.2, 0.2), 0) * float(q[0] == "burst"), Vector3(0, 0, 1), q[2], false, false)
				tick.call(1); shots._process(1.0 / 60)
				far = maxf(far, a.part.head.global_position.distance_to(head)); skate = maxf(skate, a.part.foot_l.global_position.distance_to(foot))
				if look != 1 and i in ([1, 5, 9] if q[0] != "burst" else [2, 20, 33]): await still("%d_hit_%s_%d" % [look, q[0], i])
			tick.call(120)
			var off: float = a.part.head.global_position.distance_to(head)
			var fine := off < 0.02 and skate < 0.03 and far > 0.008 and far < 0.22; bad += int(not fine)
			print("STRUCK %s %s: head moves %.1f cm, foot %.1f cm, off by %.1f cm afterwards, %d dents%s" % [a.body.name, q[0], far * 100, skate * 100, off * 100, a.dents.size(), "" if fine else "   BAD"])
		a.queue_free()
	print("ARMS PASS" if bad == 0 else "ARMS %d bad" % bad)
	get_tree().quit()
