extends Node
# A hostile client: sends malformed, impossible and flooding input. The server must hold.
var net: Net
var start := Vector3.INF
var at := Vector3.ZERO
var glide := true
var mine := 0
var n := 0
var t := 0.0
var ground_t := 0.0
var ground_from := Vector3.ZERO
var top := 0.0
var wheels := 0.0
var landing := 0.0 # still carrying speed from the parachute
var down_at := 0.0
var tapping := OS.get_cmdline_user_args().has("tap") # crouch on and off every step, hoping to slide forever
var last := PackedFloat32Array()
func go(port: int) -> void:
	net.owner_obj = self
	multiplayer.connected_to_server.connect(func(): net.c_join.rpc_id(1, "Cheater", Rules.VERSION, 99, -5))
	var e := ENetMultiplayerPeer.new()
	e.create_client("127.0.0.1", port)
	multiplayer.multiplayer_peer = e
func on_event(k: String, d: Array) -> void:
	if k == "match":
		mine = d[1]
		net.c_ready.rpc_id(1, d[5])
func on_fx(_a: int, _b: int, _c: Vector3) -> void: pass
func on_snap(d: PackedFloat32Array) -> void:
	if d[3] == 0 or d[0] < 0: return
	var p := Vector3(d[4], d[5], d[6])
	if d[11] == 0 and last.size() > 0 and last[11] != 0:
		last = d
		down_at = d[0]
	if d[11] == 0 and last.size() > 0 and last[11] == 0 and d[0] - last[0] >= 1.0:
		var pace := Vector2(p.x - last[4], p.z - last[6]).length() / (d[0] - last[0])
		if d[34] >= 0 or last[34] >= 0: wheels = maxf(wheels, pace) # at the wheel of a car
		elif last[0] - down_at < 0.9: landing = maxf(landing, pace)
		else: top = maxf(top, pace)
		if pace > 8.6: print("FAST %.1f m/s, %.1f s after touchdown: car %d then %d, height %.1f then %.1f, on the ground %d then %d, health %.0f" % [pace, last[0] - down_at, last[34], d[34], last[5], d[5], last[10], d[10], d[12]])
		last = d
	elif last.is_empty() or d[11] != 0: last = d
	at = p
func _physics_process(dt: float) -> void:
	if mine == 0: return
	t += dt
	for k in 8: # eight times the legal input rate, with an illegal stick magnitude
		n += 1
		net.c_input.rpc_id(1, PackedFloat32Array([n, 0, -50.0, atan2(at.x, at.z) + 0.6 * sin(t * 0.5), 9.0, (Rules.BUTTONS & ~Rules.JUMP & ~Rules.AIM & ~Rules.CROUCH) | (Rules.CROUCH if tapping and n % 2 else 0), 99999.0]))
	net.c_input.rpc_id(1, PackedFloat32Array([n + 1, NAN, INF, 0, 0, 0, 0]))
	net.c_input.rpc_id(1, PackedFloat32Array([1, 2, 3]))
	if t > 70:
		print("CHEATER top ground speed %.1f m/s (legal: sprint 6.9, slide 8.5), %.1f in a car, %.1f running out a parachute landing, at %s" % [top, wheels, landing, at])
		get_tree().quit()
