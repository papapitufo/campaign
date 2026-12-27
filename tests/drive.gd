extends SceneTree
# Drives cars wildly all over both maps: they must stay out of walls, on the ground, and always let the driver out.
# Run: Godot --headless --path . --fixed-fps 60 -s res://tests/drive.gd [-- map=1]
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var map := 0
	for q in OS.get_cmdline_user_args(): if q.begins_with("map="): map = int(q.trim_prefix("map="))
	var r := RandomNumberGenerator.new(); r.seed = 4
	var n := 0; var inside := 0; var under := 0; var shut := 0; var stuck := 0; var top := 0.0; var far := 0.0; var knocks := 0; var slow := 0
	for sd in [5, 23, 101, 777]:
		var a := Arena.new(); a.map = map; root.add_child(a); a.build(sd)
		var p := Pawn.new(); p.arena = a; root.add_child(p); p.gliding = false
		for i in 3: await physics_frame
		for c in a.cars.list:
			if c.hp <= 0: continue
			n += 1
			a.cars.seat(c, 1); p.board(c.id, c.t.basis.get_euler().y); p.position = c.t.origin; p.velocity = Vector3.ZERO; p.grounded = true
			var from := p.position; var steer := 0.0; var gas := 1.0; var went := 0.0
			for i in 60 * 14:
				if i % 40 == 0: steer = r.randf_range(-1, 1); gas = 1.0 if r.randf() < 0.75 else -1.0
				var was := p.position
				p.step(PackedFloat32Array([0, steer, -gas, 0, 0, Rules.JUMP if r.randf() < 0.05 else 0, 0]))
				went += was.distance_to(p.position); top = maxf(top, p.velocity.length()); if p.bump > 6: knocks += 1
				if i % 30 == 0: await physics_frame
			far += went
			if went < 12: # did random steering just waste its time, or is the car really shut in? Shuffle back and forth on purpose
				var here := p.position; var best := 0.0
				for side in [1.0, -1.0]:
					for i in 60 * 10:
						var on := i % 150 < 80
						p.step(PackedFloat32Array([0, side * (1.0 if on else -1.0) * (0.0 if i < 60 else 1.0), -1.0 if on else 1.0, 0, 0, 0, 0]))
						best = maxf(best, here.distance_to(p.position))
						if i % 30 == 0: await physics_frame
				print("SLOW seed %d kind %d at %s: %.0f m at random, then got %.0f m away when trying" % [sd, c.kind, from, went, best])
				if best > 7.0: went = 99.0; slow += 1
			if went < 12: stuck += 1; if stuck < 6: print("STUCK seed %d kind %d at %s went %.1f" % [sd, c.kind, from, went])
			if p.position.y < a.height(p.position.x, p.position.z) - 0.6: under += 1; print("UNDER seed %d %s" % [sd, p.position])
			var mid := p.position + Vector3(0, 1.0, 0)
			if not p.ray(mid, mid + Vector3(0.05, 0, 0)).is_empty() or (a.house_at(p.position) >= 0 and not a.houses[a.house_at(p.position)].has("plan")): inside += 1; print("INSIDE seed %d kind %d %s" % [sd, c.kind, p.position])
			if not Cars.way_out(p).is_finite(): shut += 1; if shut < 6: print("SHUT IN seed %d kind %d %s" % [sd, c.kind, p.position])
			a.cars.place(c, Transform3D(Basis(Vector3.UP, p.car_yaw) * Basis(Vector3.RIGHT, p.car_tilt), p.position)); a.cars.seat(c, 0); p.board(-1, 0)
		p.queue_free(); a.queue_free(); await physics_frame
	print("DRIVE map %d: %d cars, %.0f m each, top %.1f m/s, %d hard knocks | in walls %d, under ground %d, no way out %d, stuck %d (%d more only slow)" % [map, n, far / maxi(n, 1), top, knocks, inside, under, shut, stuck, slow])
	quit()
