extends SceneTree
# Climbs in and out of every open window, up every ladder, onto every canopy and cargo stack, and slides.
# Run: Godot --headless --path . -s res://tests/climb.gd [-- map=1]
var p: Pawn
var last := 0
func put(at: Vector3) -> void:
	p.position = at; p.velocity = Vector3.ZERO; p.climb_left = 0.0; p.gliding = false; p.prev = 0; p.grounded = false; last = 0
	for i in 12: tick(Vector3.ZERO, 0)
func tick(way: Vector3, b: int) -> void:
	var y := atan2(-way.x, -way.z) if way != Vector3.ZERO else p.yaw
	p.step(PackedFloat32Array([0, 0, -1 if way != Vector3.ZERO else 0, y, 0, b, 0])); p.prev = b
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var map := 0
	for a in OS.get_cmdline_user_args(): if a.begins_with("map="): map = int(a.trim_prefix("map="))
	var tally := {"window in": [0, 0], "window out": [0, 0], "ladder": [0, 0], "canopy": [0, 0], "cargo": [0, 0]}
	var stuck := 0
	for sd in [5, 23, 101, 777]:
		var a := Arena.new(); root.add_child(a)
		if map: a.set("map", map)
		a.build(sd)
		p = Pawn.new(); p.arena = a; root.add_child(p)
		for i in 3: await physics_frame
		for w in a.windows:
			if w[1]: continue
			var t: Transform3D = w[0]
			for q in [["window in", 1.0], ["window out", -1.0]]:
				var from := t * Vector3(0.1, -1.6, 0.9 * q[1])
				put(from)
				if not p._fits(Pawn.tall, p.position + Vector3(0, 0.1, 0)): continue # furniture or a neighbour stands here
				if q[1] > 0 and not p.grounded or q[1] > 0 and absf((t.affine_inverse() * p.position).y + 1.72) > 0.7: continue # no ground outside: an upper floor
				var way: Vector3 = -t.basis.z * q[1]
				tally[q[0]][1] += 1
				for i in 110: tick(way, Rules.JUMP if i % 30 < 20 else 0)
				if (t.affine_inverse() * p.position).z * q[1] < -0.3: tally[q[0]][0] += 1
				elif tally[q[0]][1] - tally[q[0]][0] < 5: print("MISS %s seed %d ends %s, began %s, window at %s" % [q[0], sd, t.affine_inverse() * p.position, t.affine_inverse() * from, t.origin])
				for i in 60: tick(Vector3.ZERO, 0)
				if not p._fits(Pawn.low_, p.position + Vector3(0, 0.2, 0)):
					stuck += 1; if stuck < 6: print("INSIDE %s seed %d %s" % [q[0], sd, t.affine_inverse() * p.position])
		for l in a.ladders:
			var t: Transform3D = l[0]
			put(t * Vector3(0.1, 0.3, 0.6))
			tally.ladder[1] += 1
			for i in int(l[1] / 3.6 * 60) + 90: tick(-t.basis.z, 0)
			if p.position.y > t.origin.y + l[1] - 1.2 and (t.affine_inverse() * p.position).z < 0: tally.ladder[0] += 1
			elif tally.ladder[1] - tally.ladder[0] < 5: print("MISS ladder seed %d top %.1f ends %s at %s" % [sd, l[1], t.affine_inverse() * p.position, t.origin])
		for h in a.houses:
			for d: Transform3D in h.canopies:
				p.yaw = atan2(d.basis.z.x, d.basis.z.z); put(d * Vector3(0, 0.2, 1.75))
				if not p._fits(Pawn.tall, p.position + Vector3(0, 0.1, 0)): continue
				tally.canopy[1] += 1
				for i in 90: tick(-d.basis.z if i > 60 else Vector3.ZERO, Rules.JUMP if i > 2 else 0) # jump and hold
				if p.position.y > d.origin.y + 2.5: tally.canopy[0] += 1
				elif tally.canopy[1] - tally.canopy[0] < 5:
					put(d * Vector3(0, 0.2, 1.75)); var s := ""; for i in 26: tick(Vector3.ZERO, Rules.JUMP if i > 2 else 0); s += "%.1f%s " % [p.position.y - d.origin.y, "L" if p.on_ladder else ("C" if p.climb_left > 0 else "")]
					print("MISS canopy seed %d %s house %s  %s ray %s" % [sd, d.basis.z, h.t.origin, s, p.ray(d * Vector3(0, 4.5, 1.2), d * Vector3(0, 2, 1.2)).get("position")])
		for b in a.boxes:
			var t: Transform3D = b[0]; var s := t.basis.get_scale()
			if b[1] != 2 or absf(s.y - 2.45) > 0.1: continue
			var o := Transform3D(t.basis.orthonormalized(), t.origin)
			if o.origin.y - a.height(o.origin.x, o.origin.z) > 1.6: continue
			put(o * Vector3(s.x / 2 + 0.6, -1.1, 0))
			if not p._fits(Pawn.tall, p.position + Vector3(0, 0.1, 0)) or not a.boxes.all(func(c): return c[0].origin.distance_to(t.origin + Vector3(0, 2.47, 0)) > 0.5): continue
			tally.cargo[1] += 1
			var top := 0.0
			for i in 110: tick(-o.basis.x, Rules.JUMP if i % 40 < 30 else 0); top = maxf(top, p.position.y)
			if top > o.origin.y + 1.1: tally.cargo[0] += 1
			elif tally.cargo[1] - tally.cargo[0] < 5: print("MISS cargo seed %d ends %s size %s" % [sd, o.affine_inverse() * p.position, s])
		p.queue_free(); a.queue_free()
		await physics_frame
	# slide on open ground
	print("CLIMB map %d " % map, tally, "  left inside something: ", stuck)
	quit()
