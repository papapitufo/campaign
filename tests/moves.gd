extends Node3D
# Climbs, jumps and drops with the real movement code, as strips of moments from the side; and the parachute.
# Run: Godot --path . res://tests/moves.tscn -- shots=<dir> [film=1]
var vp := SubViewport.new()
var cam := Camera3D.new()
func _ready() -> void:
	var o := {"shots": "", "film": ""}
	for a in OS.get_cmdline_user_args(): o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.42, 0.47, 0.52); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.8, 0.85, 0.9); e.ambient_light_energy = 0.7; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.tonemap_exposure = 1.2
	var w := WorldEnvironment.new(); w.environment = e; add_child(w)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-48, 50, 0); sun.light_energy = 2.4; sun.shadow_enabled = true; add_child(sun)
	vp.size = Vector2i(700, 700); vp.world_3d = get_world_3d(); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.msaa_3d = Viewport.MSAA_4X; add_child(vp); vp.add_child(cam); cam.make_current()
	_box(Vector3(0, -0.5, 0), Vector3(60, 1, 60), Color(0.33, 0.33, 0.34))
	var arena := Arena.new() # only for the car and its body
	add_child(arena)
	arena.cars.add(arena, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0, 0, -3)), 0, 3)
	var cv := CarView.new(); add_child(cv); cv.setup(arena.cars.list[0], true)
	_box(Vector3(10, 1.2, -3), Vector3(4, 2.4, 2.4), Color(0.50, 0.40, 0.32))
	_box(Vector3(20, 0.5, -3), Vector3(4, 1.0, 0.4), Color(0.50, 0.40, 0.32))
	var shots := Shots.new(); add_child(shots)
	for q in [["car", Vector3(0.9, 0, -0.5), 0.0, true], ["car_run", Vector3(0.9, 0, 2.5), 0.0, true], ["wall", Vector3(10, 0, -0.8), 0.0, true], ["rail", Vector3(20, 0, -2.0), 0.0, true], ["hop", Vector3(-10, 0, 0), 0.0, false], ["drop_car", Vector3(-10, 1.5, 0), 0.0, false], ["drop_floor", Vector3(-14, 3.6, 0), 0.0, false], ["drop_three", Vector3(-20, 10.0, 0), 0.0, false], ["drop_tower", Vector3(-26, 45.0, 0), 0.0, false]]:
		var p := Pawn.new(); p.arena = arena; add_child(p); p.gliding = false; p.position = q[1] + Vector3(0, 0.02, 0)
		var a := Avatar.new(); add_child(a); a.setup(0, 7, 1); a.aiming = false
		a.landed.connect(func(f: float): print("LANDED %s from %.1f m, knees %.2f s" % [q[0], Pawn.fell(f), Pawn.recovery(f)]); shots.crater(a.global_position, Pawn.fell(f)))
		for i in 3: await get_tree().physics_frame
		var n := 0; var prev := 0; var took := 0
		var goal: float = q[1].z - 3.0
		for i in 70 if not String(q[0]).begins_with("drop_t") else 170:
			await get_tree().physics_frame
			var b := 0
			var go := -1.0 if q[3] else 0.0
			if q[0] == "hop" and i == 6: b = Rules.JUMP
			if q[3] and (i == 6 if not q[0].begins_with("car") else p.position.z < -0.9): b = Rules.JUMP
			if q[0] == "car_run": b |= Rules.SPRINT
			if q[3] and p.position.y > 0.5 and p.climb_left <= 0: go = 0.0
			p.step(PackedFloat32Array([i, 0, go, 0, 0, b, 0])); p.prev = b
			took += int(p.climb_left > 0)
			a.position = p.position; a.doing = 1 if p.climb_left > 0 else 0; a.haul = 1.0 - p.climb_left / p.climb_time; a.ledge_up = p.climb_to.y - p.position.y
			a.show_state(p.velocity, 0, 0, p.grounded, false, p.crouched, 2, true, 0, 1 / 60.0)
			var mid := Vector3(q[1].x, 1.1 if not q[0].begins_with("drop_t") else 1.0, -1.6 if q[3] else q[1].z)
			if q[0] in ["car", "car_run", "wall", "rail"]: cam.look_at_from_position(mid + Vector3(6.5, 0.8, 1.6), mid + Vector3(0, 0.3, 0)); cam.fov = 34
			else: cam.look_at_from_position(mid + Vector3(5.0, 2.6, 5.0), mid); cam.fov = 40
			var want := i % 6 == 4 if not q[0].begins_with("drop_t") else i > 160 and i % 8 == 1
			if o.film != "": want = i % 2 == 0
			if want:
				await RenderingServer.frame_post_draw
				vp.get_texture().get_image().save_jpg("%s/mv_%s_%02d.jpg" % [o.shots, q[0], n], 0.9); n += 1
		if q[3]: print("CLIMB %s took %.2f s, ends %s" % [q[0], took / 60.0, p.position])
		p.queue_free(); a.queue_free()
	var a := Avatar.new(); add_child(a); a.setup(0, 7, 1); a.position = Vector3(0, 30, 0)
	for f in 150: a.show_state(Vector3(1.0, -8.5, -9.0), 0, 0, false, true, false, 2, true, 0, 1 / 60.0)
	for v in [["front", Vector3(3.5, 1.2, -9.5)], ["behind", Vector3(0.45, 1.6, 8.6)], ["side", Vector3(9, 0.0, 1)], ["below", Vector3(2.5, -4.5, 5)]]:
		var look := Vector3(0.45, 1.6, -4) if v[0] == "behind" else Vector3(0, 2.6, 0)
		cam.look_at_from_position(a.position + v[1], a.position + look); cam.fov = 60 if v[0] != "behind" else 72
		for i in 3: await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/mv_chute_%s.jpg" % [o.shots, v[0]], 0.92)
	get_tree().quit()

func _box(at: Vector3, size: Vector3, c: Color) -> void:
	var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; cs.shape = s; b.add_child(cs); b.position = at; add_child(b)
	var m := Kit.node(b, BoxMesh.new()); m.scale = size; m.material_override = Kit.shell(c, 0.9, 0.0)
