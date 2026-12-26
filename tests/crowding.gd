extends SceneTree
# How crowded matches are: distance to the nearest rival over time, and how long robots go without seeing anyone.
# Run: Godot --headless --path . --fixed-fps 60 -s res://tests/crowding.gd -- map=1
var sv: Server
func _initialize() -> void: _run.call_deferred()
func _run() -> void:
	var net := Net.new(); sv = Server.new(); sv.net = net; net.owner_obj = sv; root.add_child(net); root.add_child(sv)
	for a in OS.get_cmdline_user_args(): if a.begins_with("map="): sv.map = int(a.trim_prefix("map="))
	var near := {}; var calm: Array = []; var first: Array = []; var alive_at := {}
	for m in 6:
		sv.fixed_seed = 300 + m; sv.rng.seed = m; sv.start_match()
		var quiet := {}; var landed := {}; var next := 0.0; var met := {}
		while sv.ending <= 0 and sv.time < 340:
			await physics_frame
			if sv.time < next: continue
			next += 1.0
			var up := sv.pawns.values().filter(func(p): return p.alive and not p.gliding)
			var slot := int(sv.time / 40) * 40; alive_at.get_or_add(slot, []).append(sv.pawns.values().filter(func(p): return p.alive).size())
			for p: Pawn in up:
				if not landed.has(p.id): landed[p.id] = sv.time; quiet[p.id] = sv.time
				var d := INF
				for q: Pawn in up: if q != p: d = minf(d, p.position.distance_to(q.position))
				if is_finite(d): near.get_or_add(slot, []).append(d)
				if p.brain.foe != null:
					if not met.has(p.id): met[p.id] = true; first.append(sv.time - landed[p.id])
					calm.append(sv.time - quiet[p.id]); quiet[p.id] = sv.time
	for k in near: near[k].sort(); print("CROWD from %3d s: %4.1f alive, nearest rival %.0f m (middle of the pack)" % [k, alive_at[k].reduce(func(x, y): return x + y) / float(alive_at[k].size()), near[k][near[k].size() / 2]])
	first.sort(); print("CROWD first sight of a rival after landing: median %.0f s" % first[first.size() / 2]); quit()
