extends Node
# Entry point. "-- server [solo] [port=N]" runs a dedicated server; otherwise shows the menu.
var net := Net.new()
var game: Game
var args := {}
var server_pid := -1
var menu := CanvasLayer.new()
var box := VBoxContainer.new()
var note := Label.new()
var ip := LineEdit.new()
var target := ["127.0.0.1", Rules.PORT]
var tries := 0
var quality := 1
var level := 0
var shot_n := 0
var elapsed := 0.0
var frames: Array[float] = []

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	net.name = "Net"
	add_child(net)
	if args.has("server"):
		var sv := Server.new()
		sv.net = net
		sv.solo = args.has("solo")
		sv.level = clampi(int(args.get("bots", "0")), 0, 2)
		net.owner_obj = sv
		add_child(sv)
		if sv.listen(int(args.get("port", str(Rules.PORT))), sv.solo) != OK:
			printerr("Could not open the port")
			get_tree().quit(1)
		return
	if args.has("cheat"):
		var ch: Node = load("res://tests/cheater.gd").new()
		ch.net = net
		add_child(ch)
		ch.go(int(args.port))
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for pair in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B], ["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN]]:
		var e := InputEventJoypadButton.new()
		e.device = -1 # any gamepad
		e.button_index = pair[1]
		if not InputMap.action_has_event(pair[0], e): InputMap.action_add_event(pair[0], e)
	quality = int(args.get("quality", "1"))
	level = int(args.get("bots", "0"))
	if not args.has("auto") or args.has("full"): get_window().mode = Window.MODE_FULLSCREEN
	else: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	multiplayer.connected_to_server.connect(func(): net.c_join.rpc_id(1, args.get("name", "You"), Rules.VERSION))
	multiplayer.connection_failed.connect(_retry)
	multiplayer.server_disconnected.connect(func(): _leave("The server closed the match."))
	_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	Sounds.load_all()
	Avatar.prepare(self)
	print("PREPARED in %d ms; gamepads: %s" % [Time.get_ticks_msec() - t, Input.get_connected_joypads().map(func(d): return "%s known=%s" % [Input.get_joy_name(d), Input.is_joy_known(d)])])
	note.text = pad_line()
	Input.joy_connection_changed.connect(func(_d, _c): note.text = pad_line())
	if args.has("solo"): _solo()
	elif args.has("connect"): _connect(args.connect, int(args.get("port", str(Rules.PORT))))

func pad_line() -> String:
	var p := Input.get_connected_joypads()
	return "No gamepad found. Connect it over Bluetooth, then press any button." if p.is_empty() else "Gamepad ready: " + Input.get_joy_name(p[0])

func _button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(460, 62)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(f)
	box.add_child(b)
	return b

func _clear() -> void:
	for c in box.get_children():
		box.remove_child(c)
		if c != note and c != ip: c.queue_free()

func _menu(message := "") -> void:
	if menu.get_parent() == null:
		menu.layer = 10
		add_child(menu)
		var bg := ColorRect.new()
		bg.name = "Bg"
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		menu.add_child(bg)
		var center := CenterContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		menu.add_child(center)
		box.add_theme_constant_override("separation", 14)
		center.add_child(box)
		note.add_theme_font_size_override("font_size", 22)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ip.placeholder_text = "Friend's address, e.g. 192.168.1.20"
		ip.add_theme_font_size_override("font_size", 24)
	menu.get_node("Bg").color = Color(0.03, 0.10, 0.12, 1.0 if game == null else 0.6)
	_clear()
	menu.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var title := Label.new()
	title.text = "SLACK TIDE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 92)
	title.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28))
	box.add_child(title)
	var first: Button
	if game == null:
		first = _button("Play against bots", _solo)
		_button("Host for friends", _host)
		box.add_child(ip)
		_button("Join friend", func(): _connect(ip.text.strip_edges() if ip.text.strip_edges() != "" else "127.0.0.1", Rules.PORT))
		_button("Bots: " + ["Easy", "Normal", "Hard"][level], func():
			level = (level + 1) % 3
			_menu())
		_button("Graphics: " + ["Fast", "Balanced", "Beautiful"][quality], func():
			quality = (quality + 1) % 3
			_menu())
	else:
		first = _button("Resume", _resume)
	var c := game.controls if game else Controls.new()
	_button("Look speed: %d%%" % roundi(c.sens * 100), func():
		c.sens = 0.5 if c.sens >= 1.99 else c.sens + 0.25
		c.save()
		_menu())
	_button("Invert look: " + ("On" if c.invert else "Off"), func():
		c.invert = not c.invert
		c.save()
		_menu())
	_button("Quit" if game == null else "Leave match", func():
		if game: _leave("")
		else: get_tree().quit())
	box.add_child(note)
	note.text = message if message != "" else pad_line()
	first.grab_focus()

func _resume() -> void:
	if args.has("auto"): print("RESUMED")
	menu.visible = false
	game.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _spawn_server(solo: bool, port: int) -> void:
	var a := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--", "server", "port=%d" % port, "bots=%d" % level]
	if solo: a.append("solo")
	server_pid = OS.create_process(OS.get_executable_path(), a)

func _solo() -> void:
	var port := randi_range(20000, 40000)
	_spawn_server(true, port)
	_connect("127.0.0.1", port)

func _host() -> void:
	_spawn_server(false, Rules.PORT)
	_connect("127.0.0.1", Rules.PORT)
	var lan := Array(IP.get_local_addresses()).filter(func(x): return x.begins_with("192.168.") or x.begins_with("10."))
	if lan.size() > 0: game.hud.feed.append(["Friends on your network join: " + lan[0], 40.0])

func _connect(host: String, port: int) -> void:
	target = [host, port]
	tries = 0
	game = Game.new()
	game.net = net
	game.quality = quality
	game.auto = args.has("auto")
	game.lag = float(args.get("lag", "0"))
	game.loss = float(args.get("loss", "0"))
	net.owner_obj = game
	add_child(game)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
	get_viewport().scaling_3d_scale = [0.55, 0.67, 1.0][quality]
	_resume()
	game.hud.say("Loading", 3)
	_dial()

func _dial() -> void:
	var e := ENetMultiplayerPeer.new()
	if e.create_client(target[0], target[1]) != OK: _leave("That address did not work.")
	else: multiplayer.multiplayer_peer = e

func _retry() -> void:
	tries += 1
	if tries < 4 and game: _dial()
	else: _leave("Could not reach the server.")

func _leave(why: String) -> void:
	if args.has("auto"):
		print("CLIENT LEFT: ", why)
		get_tree().quit()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if game:
		game.queue_free()
		game = null
	_stop_server()
	_menu(why)

func _stop_server() -> void:
	if server_pid > 0: OS.kill(server_pid)
	server_pid = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE: _stop_server()

func _input(e: InputEvent) -> void:
	if game and (e.is_action_pressed("ui_cancel") and e is InputEventKey or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START)):
		if menu.visible: _resume()
		else:
			game.paused = true
			_menu()
		get_viewport().set_input_as_handled()

# ---- automated test driver: plays through real gamepad events ----
func _pad_axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)

func _pad_button(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)

func _process(dt: float) -> void:
	if game == null and args.has("padstart"):
		elapsed += dt
		if elapsed > 2: _pad_button(JOY_BUTTON_A, fmod(elapsed, 0.5) < 0.25)
		return
	if game == null or not args.has("auto"): return
	elapsed += dt
	var t := elapsed
	_pad_axis(JOY_AXIS_LEFT_Y, -1.0 if fmod(t, 9) < 7 else 0.2)
	_pad_axis(JOY_AXIS_LEFT_X, sin(t * 0.7) * 0.5)
	_pad_axis(JOY_AXIS_RIGHT_X, 0.35 if fmod(t, 11) > 9.5 else 0.0)
	_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if game.on_target and fmod(t, 0.4) < 0.2 else 0.0)
	_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0 if game.on_target else 0.0)
	_pad_button(JOY_BUTTON_A, fmod(t, 6) < 0.1)
	_pad_button(JOY_BUTTON_X, fmod(t, 1.0) < 0.1)
	_pad_button(JOY_BUTTON_LEFT_STICK, fmod(t, 4) < 0.1)
	if args.has("bench"): # same 3D pixel load as a 1920x1080 screen, whatever the window size
		var vp := get_viewport()
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = minf(2.0, 1920.0 * [0.55, 0.67, 1.0][quality] / vp.get_texture().get_size().x)
		if t > 12: frames.append(dt * 1000)
		if t > 40 and not frames.is_empty():
			frames.sort()
			print("BENCH quality=%d width=%d median=%.1fms p95=%.1fms worst=%.1fms" % [quality, vp.get_texture().get_size().x * vp.scaling_3d_scale, frames[frames.size() / 2], frames[int(frames.size() * 0.95)], frames[-1]])
			get_tree().quit()
			frames.clear()
			return
	if args.has("shots") and t > 6 + shot_n * 7 and shot_n < 9:
		shot_n += 1
		get_viewport().get_texture().get_image().save_png("%s/play_%d.png" % [args.shots, shot_n])
	if args.has("menu") and not menu.visible and fmod(t, 12) > 11.5: _pad_button(JOY_BUTTON_START, true)
	elif menu.visible and fmod(t, 12) < 6: 
		_pad_button(JOY_BUTTON_START, false)
		if fmod(t, 0.5) < 0.25:
			_pad_button(JOY_BUTTON_A, false)
			return
		print("MENU paused=%s focus=%s" % [game.paused, get_viewport().gui_get_focus_owner().text])
		_pad_button(JOY_BUTTON_A, true)
	if t > float(args.get("secs", "60")):
		print("CLIENT pad=%s snaps=%d fixes=%d worst=%.2fm shots=%d hits=%d matches=%d fps=%d size=%s pos=%s alive=%s" % [game.controls.using_pad, game.stats.snaps, game.stats.fixes, game.stats.worst, game.stats.shots, game.stats.hits, game.stats.matches, Engine.get_frames_per_second(), get_viewport().get_texture().get_size(), game.pawn.position if game.pawn else null, game.own.get("alive")])
		get_tree().quit()
