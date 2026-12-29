extends Node
# Firing range and glide check: runs the real client, without a server, through gamepad events.
# Run: Godot --path . res://tests/range.tscn -- shots=<dir>
var g := Game.new()
var at := Vector3.ZERO
var gun := 4
var fits := 0
var bomb := 0
var gliding := false
var foes := []
var dir := ""
var only_arc := false
func hold(b: JoyButton, on: bool) -> void:
	var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; Input.parse_input_event(e)
func axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e)
func click(b: JoyButton) -> void:
	for d in [true, false]:
		var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = d; Input.parse_input_event(e)
		for i in 4: await get_tree().process_frame
func snap() -> void:
	var d := PackedFloat32Array(); d.resize(Rules.OWN); d.fill(0)
	var head := [g.clock(), 0, 116, 1, at.x, at.y, at.z, 0, 0, 0, 1, int(gliding), 100, 50, 1, 0, 1, 0, 0, 0, 2, 2, 2, 1, bomb, 0, 1]
	for k in head.size(): d[k] = head[k]
	d[34] = -1; d[63] = -1; d[65] = Rules.SHIELD * 0.7; d[66] = 2
	for k in 6: d[37 + k * 4] = -1
	d[37] = 0; d[38] = 12; d[39] = 48
	d[41] = gun; d[42] = Rules.GUNS[gun].mag; d[43] = 20; d[44] = fits
	for k in foes.size(): d.append_array(PackedFloat32Array([k + 2, foes[k].x, foes[k].y, foes[k].z, k * 1.3, 0, 1, 2, -1, 0]))
	g._take_snap(d)
func wait(s: float) -> void:
	var end := g.clock() + s
	while g.clock() < end:
		if not gliding: snap()
		await get_tree().process_frame
func still(n: String) -> void:
	await RenderingServer.frame_post_draw
	if dir: get_viewport().get_texture().get_image().save_png("%s/range_%s.png" % [dir, n])
func trigger(on: bool) -> void: axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if on else 0.0)
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("shots="): dir = a.trim_prefix("shots=")
	only_arc = OS.get_cmdline_user_args().has("arc")
	get_window().size = Vector2i(1600, 900)
	Sounds.load_all(); Avatar.prepare(self)
	g.quality = 2; g.lag = 1.0; g.loss = 100.0; add_child(g)
	g.on_event("match", [5, 1, [[1, "You", 0, 1], [2, "A", 1, 4], [3, "B", 2, 3], [4, "C", 0, 0]], [], 0.0, 1])
	var h := func(x: float, z: float) -> Vector3: return Vector3(x, g.arena.height(x, z), z)
	# --- glide
	gliding = true; at = Vector3(0, 95, 205); snap()
	g.controls.using_pad = true
	await wait(1.5)
	var y0 := g.yaw; print("GLIDE level  fall %.1f m/s  speed %.1f" % [-g.pawn.velocity.y, Vector2(g.pawn.velocity.x, g.pawn.velocity.z).length()])
	axis(JOY_AXIS_LEFT_X, 1.0); await wait(1.0); await still("glide")
	print("GLIDE left stick right: turned %.0f deg (negative = right), heading error %.0f deg" % [rad_to_deg(angle_difference(y0, g.yaw)), rad_to_deg(angle_difference(g.yaw, atan2(-g.pawn.velocity.x, -g.pawn.velocity.z)))])
	axis(JOY_AXIS_LEFT_X, 0.0); axis(JOY_AXIS_RIGHT_Y, 1.0); await wait(1.0)
	print("GLIDE right stick down: pitch %.2f fall %.1f" % [g.pitch, -g.pawn.velocity.y])
	axis(JOY_AXIS_RIGHT_Y, -1.0); await wait(1.3)
	print("GLIDE right stick up: pitch %.2f fall %.1f" % [g.pitch, -g.pawn.velocity.y])
	axis(JOY_AXIS_RIGHT_Y, 0.0)
	# --- range, down the harbour street
	gliding = false; g.pawn.gliding = false; at = h.call(-19.3, 40); foes = [h.call(-19.8, -30), h.call(-17.6, 5), h.call(-20.8, 28)]
	g.pawn.position = at; g.pawn.velocity = Vector3.ZERO; g.prev_pos = at; g.pending.clear(); g.trace.clear()
	g.yaw = 0.0; g.pitch = -0.01; g.now = 10.0
	await wait(1.2); await still("hip")
	if OS.get_cmdline_user_args().has("arsenal"): # every gun in the hands, and the end-of-match card
		var eye := Camera3D.new(); add_child(eye); eye.fov = 34
		for q in Rules.GUNS.size():
			gun = q; g.fired.clear(); g.yaw = 0.0; g.pitch = 0.0; await wait(0.7)
			eye.look_at_from_position(at + Vector3(2.7, 1.55, -0.9), at + Vector3(0, 1.22, -0.45)); eye.make_current(); await wait(0.15); await still("hold%02d" % q)
			g.fired.clear(); Engine.time_scale = 0.05; trigger(true); await wait(0.3); await still("fire%02d" % q); trigger(false); Engine.time_scale = 1.0
		g.cam.make_current(); g.hud.say("Pocket wins", 9); g.hud.report = [3, 16, 4, 512, 61, 22, 187.0]; await wait(0.3); await still("report")
		get_tree().quit(); return
	if OS.get_cmdline_user_args().has("kick"): # the player's own view through a shot
		for q in [1, 2, 4, 6]:
			gun = q; g.fired.clear(); g.yaw = 0.0; g.pitch = -0.02; await wait(0.8); var p0 := g.pitch; var top := 0.0
			trigger(true); Engine.time_scale = 0.1
			for k in 5:
				await wait(0.04 if k == 0 else 0.35); await still("kick%d_%d" % [q, k]); top = maxf(top, g.pitch - p0)
			trigger(false); Engine.time_scale = 1.0; await wait(1.2); print("KICK %s view jumps %.1f deg, rests %.1f deg higher after %d shots" % [Rules.GUNS[q].name, rad_to_deg(top), rad_to_deg(g.pitch - p0), g.stats.shots]); g.stats.shots = 0
		get_tree().quit(); return
	# throw held ready, then thrown: does it land where the circle was?
	for q in [[JOY_BUTTON_RIGHT_SHOULDER, "frag", 0.10, 0], [JOY_BUTTON_RIGHT_SHOULDER, "smoke", -0.15, 1], [JOY_BUTTON_RIGHT_SHOULDER, "skipper", 0.05, 2], [JOY_BUTTON_RIGHT_SHOULDER, "kettle", 0.2, 3]]:
		bomb = q[3]
		g.pitch = q[2]; hold(q[0], true); await wait(0.5); await still("arc_" + q[1])
		var spot: Vector3 = g.arc.spot.position; g.cans.clear(); hold(q[0], false); await wait(0.1)
		if g.cans.is_empty(): print("THROW nothing left the hand"); continue
		await wait(Rules.BOMBS[0].fuse - 0.15); print("THROW %s landed %.2f m from the circle" % [q[1], g.cans[0][0].position.distance_to(spot)]); await wait(1.0)
	bomb = Rules.RACK; g.pitch = 0.04; hold(JOY_BUTTON_RIGHT_SHOULDER, true); await wait(0.8); await still("rack"); hold(JOY_BUTTON_RIGHT_SHOULDER, false); await wait(0.05)
	var base := Rules.throw_from(g.pawn, 4); var vel := Rules.throw_speed(g.pawn, 4)
	for k in 4:
		g.on_event("can", [1, 4, base, vel.rotated(Vector3.UP, (k - 1.5) * 0.02)]); await wait(0.11)
	var by := Camera3D.new(); add_child(by); by.fov = 60; by.look_at_from_position(at + Vector3(5.5, 2.2, 2.5), at + Vector3(0, 3.0, -5)); by.make_current()
	for k in 4: g.on_event("can", [1, 4, base, vel.rotated(Vector3.UP, (k - 1.5) * 0.03)]); await wait(0.11)
	await still("rockets"); g.cam.make_current(); await wait(0.5); await still("rockets_far"); await wait(1.2)
	for c in g.cans.duplicate(): g.on_event("boom", [4, c[0].position])
	await wait(0.08); await still("rockets_hit"); await wait(0.6)
	hold(JOY_BUTTON_LEFT_SHOULDER, true); await wait(0.6); await still("shield")
	for k in 6: g.on_event("blocked", [20.0, at + Vector3(randf_range(-2, 2), 0, -20)]); await wait(0.07)
	await still("shield_hit"); hold(JOY_BUTTON_LEFT_SHOULDER, false); await wait(0.4); g.on_event("hurt", [30.0, at + Vector3(2, 0, -20), false]); await wait(0.04); await still("hurt"); await wait(0.5)
	gun = 2; foes = [h.call(-19.3, 33), h.call(-17.6, 5), h.call(-20.8, 28)]; g.yaw = 0.0; g.pitch = -0.06; await wait(0.6); by.look_at_from_position(foes[0] + Vector3(2.6, 1.6, 2.2), foes[0] + Vector3(0, 1.1, 0)); by.fov = 45; by.make_current(); trigger(true); await wait(0.45); await still("foe_hit"); trigger(false)
	if only_arc: get_tree().quit(); return
	axis(JOY_AXIS_TRIGGER_LEFT, 1.0); await wait(0.6)
	var to: Vector3 = foes[0] + Vector3(0, 1.1, 0) - g.pawn.aim_origin(); g.yaw = atan2(-to.x, -to.z); g.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await wait(0.4); print("SCOPE on=%s power=%d fov=%.1f range=%.0f m" % [g.scoped, g.power, g.cam.fov, g.reach]); await still("scope8")
	trigger(true); await wait(0.03); await still("scope_shot"); trigger(false); await wait(0.25); await still("scope_after")
	await click(JOY_BUTTON_RIGHT_STICK); await wait(0.4); print("SCOPE power=%d after right-stick click" % g.power); await still("scope4")
	axis(JOY_AXIS_TRIGGER_LEFT, 0.0); await wait(0.5); print("SCOPE on=%s after release" % g.scoped)
	for q in [[2, "auto"], [1, "shotgun"], [3, "rifle"]]:
		gun = q[0]; g.yaw = 0.09; g.pitch = -0.03; await wait(0.7)
		trigger(true); g.fired.clear(); await wait(0.25 if gun == 2 else 0.02); await still(q[1]); trigger(false)
		await wait(0.12); await still(q[1] + "_after"); await wait(0.5)
	# slow motion from the side: flash, round in flight, brass, impact
	var side := Camera3D.new(); add_child(side); side.fov = 50
	for q in [2, 1, 3, 0]:
		gun = q; g.fired.clear(); g.yaw = 0.0; g.pitch = -0.05; await wait(0.8)
		side.look_at_from_position(at + Vector3(2.6, 1.7, -2.2), at + Vector3(0, 1.25, -1.0)); side.make_current(); await wait(0.1)
		g.fired.clear(); Engine.time_scale = 0.03; trigger(true); await wait(0.45); await still("side%d" % q); trigger(false)
		print("live ", g.shots.rounds.size(), " ", g.shots.bits.keys().map(func(k): return "%s %d" % [k, g.shots.bits[k].size()]))
		Engine.time_scale = 1.0; g.cam.make_current()
	for q in [2, 4]:
		gun = q; g.yaw = 0.0; g.pitch = -0.01; await wait(0.8); g.fired.clear()
		Engine.time_scale = 0.03; trigger(true); await wait(0.35); await still("flightA%d" % q); await wait(0.5); await still("flight%d" % q); trigger(false); Engine.time_scale = 1.0
	# impacts on a wall close by
	gun = 2; g.yaw = 0.9; g.pitch = -0.12; await wait(0.7); g.fired.clear(); trigger(true); await wait(0.5); await still("wall"); trigger(false); await wait(0.6); await still("wall_after")
	var m: Array = g.shots.bits.mark[-1]; print("MARK at ", m[0], " facing ", m[8].z)
	side.look_at_from_position(m[0] + m[8].z * 1.6 + Vector3(0.7, 0.3, 0.5), m[0]); side.make_current(); await wait(0.2); await still("mark")
	# grenade, smoke, fitted gun
	g.cam.make_current(); fits = 11; gun = 2; g.yaw = 0.05; g.pitch = 0.1; await wait(0.7); await click(JOY_BUTTON_RIGHT_SHOULDER); await wait(0.5); await still("can"); await wait(1.6)
	g.on_event("boom", [0, h.call(-19, 28) + Vector3(0, 0.1, 0)]); await wait(0.07); await still("boom"); await wait(0.4); await still("boom2")
	g.on_event("boom", [1, h.call(-19, 26)]); await wait(2.0); await still("smoke")
	side.look_at_from_position(at + Vector3(1.6, 1.6, -1.6), at + Vector3(0, 1.3, -0.5)); side.make_current(); await wait(0.3); await still("fitted")
	for q in [5, 6]: gun = q; fits = 0; await wait(0.4); await still("gun%d" % q)
	g.hud.report = [3, 16, 4, 512, 61, 22, 187.0]; g.cam.make_current(); await wait(0.2); await still("report")
	print("DONE shots=%d" % g.stats.shots); get_tree().quit()
