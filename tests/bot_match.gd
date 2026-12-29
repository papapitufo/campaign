extends SceneTree
# Plays whole matches with 16 bots and no clients, faster than real time.
var sv: Server
var left := 4
func _initialize() -> void:
	var net := Net.new()
	sv = Server.new()
	sv.net = net
	net.owner_obj = sv
	root.add_child(net)
	root.add_child(sv)
	sv.finished.connect(_done)
	_next.call_deferred()
func _next() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("map="): sv.map = int(a.trim_prefix("map="))
	sv.fixed_seed = 100 + left
	sv.rng.seed = left
	sv.stats = {"shots": 0, "hits": 0, "max_ms": 0.0, "sum_ms": 0.0, "ticks": 0, "burned": 0, "boom": 0}
	sv.start_match()
	for t in [60, 120, 200]: pass
func _done(w: Pawn) -> void:
	var alive := sv.pawns.values().filter(func(q): return q.alive).size()
	print("RESULT alive=%d winner_hp=%.0f shots=%d hits=%d burned=%d boom=%d parcels=%d armed=%d tick avg=%.2fms max=%.1fms" % [alive, w.hp, sv.stats.shots, sv.stats.hits, sv.stats.burned, sv.stats.get("boom", 0), sv.stats.get("parcels", 0),
		sv.pawns.values().filter(func(q): return q.slots[1][0] >= 0).size(), sv.stats.sum_ms / sv.stats.ticks, sv.stats.max_ms])
	print("RESULT   salvos %d, stopped by shields %d" % [sv.stats.get("salvos", 0), sv.stats.get("blocked", 0)])
	print("RESULT   lost without a fight: ", sv.stats.keys().filter(func(k): return k.begins_with("lost")).map(func(k): return [k, sv.stats[k]]))
	left -= 1
	sv.running = false
	if left == 0: quit()
	else: _next.call_deferred()
