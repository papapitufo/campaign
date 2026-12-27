extends SceneTree
# Walks a robot through every door, up every staircase to the roof, and across every rooftop walkway.
var p: Pawn
func go(to: Vector3, limit := 6.0) -> bool:
	var t := 0.0
	while t < limit:
		var d := to - p.position
		if Vector2(d.x, d.z).length() < 0.35: return true
		p.step(PackedFloat32Array([0, 0, -1, atan2(-d.x, -d.z), 0, 0, 0]))
		t += Rules.DT
	return false
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var map := 0
	for q in OS.get_cmdline_user_args(): if q.begins_with("map="): map = int(q.trim_prefix("map="))
	var kinds := {}
	var tally := {"doors": [0, 0], "shut": [0, 0], "flights": [0, 0], "decks": [0, 0]}
	for sd in [5, 11, 23, 42, 101, 202, 303, 404, 505, 606, 7777, 88888, 123456, 430699, 999999, 1]:
		var a := Arena.new(); a.map = map; root.add_child(a); a.build(sd)
		p = Pawn.new(); root.add_child(p); p.gliding = false
		for i in 3: await physics_frame
		for h in a.houses:
			var t: Transform3D = h.t
			for d: Transform3D in h.doors + h.get("inner", []):
				var room := 1.7 if h.doors.has(d) else 1.0 # a corridor leaves less of a run-up
				p.position = d * Vector3(0, 0.1, room); p.velocity = Vector3.ZERO
				tally.doors[1] += 1
				var way := d.basis.z
				var q := a.door_near(p.position, atan2(way.x, way.z))
				if q[0] >= 0: # shut, it must stop a robot and a bullet; used, it must let both by
					tally.shut[1] += 1
					var held := not go(d * Vector3(0, 0, -1.3), 0.7) and not p.ray(d * Vector3(0.3, 1.2, room - 0.2), d * Vector3(0.3, 1.2, -0.3), 3).is_empty()
					if held: tally.shut[0] += 1
					else: print("DOOR does not hold, seed %d %s" % [sd, d.origin])
					a.set_door(q[0], a.door_next(q[0], p.position, []))
				elif h.get("plan", "") not in ["garage", "firehouse"]: print("DOOR out of reach seed %d %s" % [sd, d.origin])
				if go(d * Vector3(0, 0, -1.3), 3.0): tally.doors[0] += 1
				else: print("DOOR blocked seed %d %s %.1f at %s, stopped at %s" % [sd, h.get("plan", "house"), h.w, t.affine_inverse() * d.origin, d.affine_inverse() * p.position])
			for q in h.get("flights", []): # buildings with their own plan
				var foot: Vector3 = q[0]
				var head: Vector3 = q[1]
				var way := Vector3(head.x - foot.x, 0, head.z - foot.z).normalized()
				p.position = foot - way * 0.5 + Vector3(0, 0.15, 0); p.velocity = Vector3.ZERO
				tally.flights[1] += 1
				if go(head + way * 0.5, 5.0) and absf(p.position.y - head.y) < 0.3: tally.flights[0] += 1
				else: print("STAIR failed seed %d %s at %s, ended %s of %s" % [sd, h.plan, t.origin, t.affine_inverse() * p.position, t.affine_inverse() * head])
			if h.has("plan"):
				kinds[h.plan] = kinds.get(h.plan, 0) + 1
				continue
			var x: float = -h.w / 2 + Buildings.T + Buildings.LANE / 2 - 0.05
			for f in h.floors:
				p.position = t * Vector3(x, f * Buildings.H + 0.15, -Buildings.RUN - 0.9); p.velocity = Vector3.ZERO
				tally.flights[1] += 1
				var ok := go(t * Vector3(x, 0, Buildings.RUN + 0.9), 5.0)
				if ok and absf(p.position.y - t.origin.y - (f + 1) * Buildings.H) < 0.25: tally.flights[0] += 1
				else: print("STAIR failed seed %d floor %d of %d at %s, ended %s" % [sd, f, h.floors, t.origin, t.affine_inverse() * p.position])
		for d: Transform3D in a.decks:
			var w := d.basis.get_scale().x / 2 + 1.2
			p.position = d.origin + Vector3(-w, 0.3, 0); p.velocity = Vector3.ZERO
			tally.decks[1] += 1
			if go(d.origin + Vector3(w, 0, 0), 6.0) and absf(p.position.y - d.origin.y) < 0.6: tally.decks[0] += 1
			else: print("DECK failed seed %d at %s, ended %s" % [sd, d.origin, p.position - d.origin])
		a.queue_free(); p.queue_free()
		await physics_frame
	print("WALK ", tally, " ", kinds)
	quit()
