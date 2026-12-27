extends SceneTree
# The railways: every stair both ways, aboard and off at every stop, doors, roof, and what happens to somebody on the tracks.
# Run: Godot --headless --path . --fixed-fps 60 -s res://tests/rail.gd
var p: Pawn
var a: Arena
var bad := 0
var done := {}
func check(ok: bool, what: String, more := "") -> void:
	var q: Array = done.get_or_add(what, [0, 0]); q[1] += 1
	if ok: q[0] += 1
	else: bad += 1; print("BAD %s %s" % [what, more])
func fresh(at: Vector3) -> void:
	p.ride = -1; p.rammed = 0.0; p.velocity = Vector3.ZERO; p.climb_left = 0.0; p.land = 0.0; p.gliding = false; p.prev = 0; p.position = at
func go(to: Vector3, t: float, limit := 8.0, button := 0) -> bool:
	var n := 0.0
	while n < limit:
		var d := to - p.position
		if Vector2(d.x, d.z).length() < 0.35: return true
		p.step(PackedFloat32Array([0, 0, -1, atan2(-d.x, -d.z), 0, button, t + n])); n += Rules.DT
	return false
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	for sd in [5, 42, 777]:
		a = Arena.new(); a.map = 1; root.add_child(a); a.build(sd)
		p = Pawn.new(); p.arena = a; root.add_child(p)
		for i in 3: await physics_frame
		for e in a.rail.exits:
			var n := "%s %s side %d end %d" % [Rail.LINES[e.line].name, Rail.STOP_NAMES[e.stop], e.side, e.end]
			var fl: float = Rail.LINES[e.line].floor
			fresh(e.out + Vector3(0, 0.1, 0))
			check(go(e.top, 14.0) and go(e.foot, 14.0) and absf(p.position.y - fl) < 0.2, "street to platform", "%s ended %s" % [n, p.position])
			check(go(e.top, 14.0) and go(e.out, 14.0) and absf(p.position.y - Rail.Y) < 0.2, "platform to street", "%s ended %s" % [n, p.position])
			check(p.ray(e.out + Vector3(0, 0.5, 0), e.out + Vector3(0, 6.0, 0)).is_empty(), "open sky at the exit", n)
		for sp in a.rail.spots:
			fresh(sp + Vector3(0, 0.1, 0)); for k in 20: p.step(PackedFloat32Array([0, 0, 0, 0, 0, 0, 14.0]))
			check(p.grounded and p.position.distance_to(sp) < 0.2, "loot stands on the platform", "%s %s" % [sp, p.position])
		for q in 24: # solid ground everywhere on 5 Avenue
			var at := Vector3(50 + (q % 6 - 2.5) * 2.4, 5, -100 + q * 11.0)
			check(not p.ray(at, at - Vector3(0, 2.6, 0)).is_empty() or Rail.STOPS.any(func(z): return absf(at.z - z) < 24), "no unexpected hole", str(at))
		for n in 4:
			for lap in 6: # wait where the train stops, step in, ride one stop, step out
				var t0: float = lap * 20.0 + fposmod(-(60.0 if n % 2 else 0.0) - (10.0 if n > 1 else 0.0), 20.0) + 120.0
				var z: float = Rail.at(n, t0 + 3)[0]
				var x := Rail.mid(n)
				var out := Rail.side(n)
				var gate: float = Rail.GATES[lap % 4]
				fresh(Vector3(x + out * 2.4, Rail.level(n) + 0.05, z + gate))
				go(Vector3(x, 0, z + gate), t0 + 0.1, 0.6)
				var early := p.ride >= 0
				go(Vector3(x, 0, z + gate), t0 + 2.0, 1.4)
				check(p.ride == n and not early, "boards when the doors are open", "train %d lap %d ride %d early %s at %s" % [n, lap, p.ride, early, p.position - Vector3(x, 0, z)])
				var worst := 0.0
				var t := t0 + 3.4
				while t < t0 + 22.0:
					p.step(PackedFloat32Array([0, sin(t * 3), cos(t * 2), t, 0, Rules.JUMP if fmod(t, 3.0) < 0.1 else 0, t]) if t > t0 + 8.7 and t < t0 + 20.3 else PackedFloat32Array([0, 0, 0, 0, 0, 0, t])); p.prev = 0
					worst = maxf(worst, maxf(absf(p.position.x - x) - 1.0, absf(p.position.z - Rail.at(n, t)[0]) - 13.0)); t += Rules.DT
					if t > t0 + 8.0 and p.ride != n: break
				var z2: float = Rail.at(n, t)[0]
				check(p.ride == n and worst < 0.0 or p.ride == n and absf(p.position.x - x) < 1.7, "stays aboard", "train %d lap %d ride %d out by %.2f" % [n, lap, p.ride, worst])
				check(absf(z2 - z) > 70, "goes one stop")
				go(Vector3(x, 0, z2 + gate), t, 4.0); go(Vector3(x + out * 2.8, 0, z2 + gate), t, 2.0)
				check(p.ride < 0 and absf(p.position.y - Rail.level(n)) < 0.2, "gets off", "train %d lap %d ride %d %s" % [n, lap, p.ride, p.position])
			var m := 131.0 + fposmod(-(60.0 if n % 2 else 0.0) - (10.0 if n > 1 else 0.0), 20.0)
			fresh(Rail.where(n, m) + Vector3(0, -Rail.BED + 0.05, 0)); p.step(PackedFloat32Array([0, 0, 0, 0, 0, 0, m]))
			check(p.rammed > 2.0, "run over on the tracks", str(p.rammed))
			fresh(Vector3(Rail.LINES[n / 2].x, Rail.level(n) - Rail.BED + 0.05, Rail.STOPS[1] + 30.0 + 0.0))
			for k in 7200: p.step(PackedFloat32Array([0, 0, 0, 0, 0, 0, k / 60.0]))
			check(p.rammed == 0.0, "safe between the tracks", str(p.position))
			fresh(Vector3(Rail.mid(n), Rail.level(n) - Rail.BED + 0.05, Rail.STOPS[1]))
			p.position.z = Rail.STOPS[1] + 6; p.velocity = Vector3.ZERO
			var up_at := Vector3(Rail.mid(n) + Rail.side(n) * 2.6, 0, Rail.STOPS[1] + 6)
			for k in 200: # climb out onto the platform while no train is near
				var tt := 0.0
				while tt < 120 and absf(Rail.at(n, tt)[0] - Rail.STOPS[1]) < 60: tt += 1
				var d := up_at - p.position; p.step(PackedFloat32Array([0, 0, -1, atan2(-d.x, -d.z), 0, Rules.JUMP if k % 20 > 10 else 0, tt])); p.prev = 0 if k % 20 <= 10 else Rules.JUMP
				if Vector2(d.x, d.z).length() < 0.4: break
			check(absf(p.position.y - Rail.level(n)) < 0.3, "climbs off the tracks", str(p.position))
			if n > 1:
				fresh(Rail.where(n, m) + Vector3(0, 5.5, 0)); p.gliding = true
				var t := m
				while t < m + 60.0:
					p.step(PackedFloat32Array([0, 0, 0, PI if Rail.at(n, t)[4] > 0 else 0.0, 0, 0, t]) if p.ride < 0 else PackedFloat32Array([0, 0, 0, 0, 0, 0, t])); t += Rules.DT
				check(p.ride == n and p.position.y > Rail.level(n) + 2.4, "rides on the roof", "%d %s" % [p.ride, p.position])
		a.queue_free(); p.queue_free(); await physics_frame
	print("RAIL ", "PASS " if bad == 0 else "FAILED %d " % bad, done); quit()
