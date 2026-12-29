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
var map := 1
const MAP_NAMES := ["The Harbour", "Meridian (city)", "Both in turn"]
var shot_n := 0
var elapsed := 0.0
var frames: Array[float] = []
var stage: SubViewportContainer
var pad: Node3D
var robot: Avatar
var who := LineEdit.new()
var prefs: Controls

func _ready() -> void:
	for a in OS.get_cmdline_user_args(): args[a.get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	net.name = "Net"
	add_child(net)
	if args.has("server"):
		var sv := Server.new()
		sv.net = net
		sv.solo = args.has("solo")
		sv.handy = args.has("handy")
		sv.test_fall = args.has("fall")
		sv.test_door = args.has("doorstep")
		sv.test_ride = int(args.get("ride", "-1"))
		sv.map = clampi(int(args.get("map", "0")), 0, 2)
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
	map = clampi(int(args.get("map", str(Controls.new().map))), 0, 2)
	if not args.has("auto") or args.has("full"): _place_window(Controls.new())
	else: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	multiplayer.connected_to_server.connect(func(): _hello())
	multiplayer.connection_failed.connect(_retry)
	multiplayer.server_disconnected.connect(func(): _leave("The server closed the match."))
	_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	Sounds.load_all()
	Avatar.prepare(self)
	print("PREPARED in %d ms; gamepads: %s" % [Time.get_ticks_msec() - t, Input.get_connected_joypads().map(func(d): return "%s known=%s vibration=%s" % [Input.get_joy_name(d), Input.is_joy_known(d), Input.has_joy_vibration(d)])])
	note.text = pad_line()
	Input.joy_connection_changed.connect(func(_d, _c): note.text = pad_line())
	if args.has("screentest"): # moves to every monitor and back
		var c := Controls.new()
		for i in DisplayServer.get_screen_count() + 1:
			c.screen = i % DisplayServer.get_screen_count()
			await _place_window(c)
			await get_tree().create_timer(1.5).timeout
			print("SCREENTEST wanted %d got %d mode %d size %s" % [c.screen + 1, get_window().current_screen + 1, get_window().mode, get_window().size])
		get_viewport().get_texture().get_image().save_png(args.screentest)
		get_tree().quit()
	if args.has("solo"): _solo()
	elif args.has("connect"): _connect(args.connect, int(args.get("port", str(Rules.PORT))))

func _hello() -> void:
	var c := game.controls
	net.c_join.rpc_id(1, args.get("name", c.title), Rules.VERSION, c.body, c.paint)

# The chosen robot, turning slowly beside the menu
func _show_robot(c: Controls, try := -1) -> void:
	if stage == null:
		stage = SubViewportContainer.new()
		menu.add_child(stage)
		stage.stretch = true
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.position = Vector2(1080, 60)
		stage.size = Vector2(820, 960)
		var vp := SubViewport.new()
		vp.own_world_3d = true
		vp.transparent_bg = true
		vp.msaa_3d = Viewport.MSAA_4X
		stage.add_child(vp)
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color(0.03, 0.10, 0.12)
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color(0.55, 0.70, 0.80)
		e.ambient_light_energy = 0.7
		e.tonemap_mode = Environment.TONE_MAPPER_AGX
		e.tonemap_exposure = 1.15
		var cam := Camera3D.new()
		cam.environment = e
		cam.fov = 28
		vp.add_child(cam)
		cam.look_at_from_position(Vector3(0, 1.25, 4.6), Vector3(0, 0.88, 0))
		for l in [[Vector3(-40, 40, 0), Color(1.0, 0.90, 0.78), 1.7], [Vector3(-20, -140, 0), Color(0.45, 0.75, 1.0), 2.2]]:
			var d := DirectionalLight3D.new()
			d.rotation_degrees = l[0]
			d.light_color = l[1]
			d.light_energy = l[2]
			vp.add_child(d)
		pad = Node3D.new()
		vp.add_child(pad)
	for n in pad.get_children(): n.queue_free()
	var a := Avatar.new()
	pad.add_child(a)
	a.setup(c.body, 7, c.paint if try < 0 else try)
	robot = a

func pad_line() -> String:
	var p := Input.get_connected_joypads()
	return "No gamepad found. Connect it over Bluetooth, then press any button." if p.is_empty() else "Gamepad ready: " + Input.get_joy_name(p[0])

func _button(t: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(460, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 27)
	b.pressed.connect(f)
	box.add_child(b)
	return b

func _clear() -> void:
	for c in box.get_children():
		box.remove_child(c)
		if c != note and c != ip and c != who: c.queue_free()

# Put the game on the chosen monitor. A full-screen window cannot be moved, so it leaves full screen first.
func _place_window(c: Controls) -> void:
	var w := get_window()
	var n := c.screen if c.screen >= 0 and c.screen < DisplayServer.get_screen_count() else DisplayServer.get_primary_screen()
	if c.screen < 0: # nothing chosen yet: prefer a landscape monitor over a portrait one
		for i in DisplayServer.get_screen_count():
			var had := DisplayServer.screen_get_size(n)
			var size := DisplayServer.screen_get_size(i)
			if had.x < had.y and size.x > size.y: n = i
	if w.mode != Window.MODE_WINDOWED:
		w.mode = Window.MODE_WINDOWED
		await get_tree().create_timer(1.0).timeout # macOS animates out of full screen
	var area := DisplayServer.screen_get_usable_rect(n)
	w.size = Vector2i(Vector2(area.size) * 0.8)
	w.position = area.position + (area.size - w.size) / 2
	if not c.windowed:
		await get_tree().create_timer(0.2).timeout
		w.mode = Window.MODE_FULLSCREEN
	print("WINDOW on screen %d of %d, mode %d" % [w.current_screen + 1, DisplayServer.get_screen_count(), w.mode])

func _named(t: String) -> void:
	prefs.title = t.strip_edges() if t.strip_edges() != "" else "You"
	prefs.save()

func _menu(message := "", keep := "") -> void:
	if menu.get_parent() == null:
		menu.layer = 10
		add_child(menu)
		var bg := ColorRect.new()
		bg.name = "Bg"
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		menu.add_child(bg)
		var center := CenterContainer.new()
		center.name = "Center"
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		menu.add_child(center)
		box.add_theme_constant_override("separation", 7)
		center.add_child(box)
		note.add_theme_font_size_override("font_size", 22)
		note.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82, 0.55))
		ip.placeholder_text = "Friend's address, e.g. 192.168.1.20"
		ip.add_theme_font_size_override("font_size", 24)
	menu.get_node("Bg").color = Color(0.03, 0.075, 0.09, 1.0 if game == null else 0.6)
	_clear()
	menu.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	box.theme = _theme()
	var c := game.controls if game else Controls.new()
	prefs = c
	var record := Record.new()
	if not record.has(c.paint): c.paint = 0
	if stage: stage.visible = game == null and page not in ["settings", "credits"]
	menu.get_node("Center").offset_right = -620.0 if game == null and page not in ["settings", "credits"] else 0.0
	_title({"": "CAMPAIGN", "robot": "YOUR ROBOT", "settings": "SETTINGS", "credits": "CREDITS"}[page], 84 if page == "" else 60)
	match page:
		"": _front_page(c, record)
		"robot": _robot_page(c, record)
		"settings": _settings_page(c)
		"credits": _credits_page()
	if page != "": _button("Back", func(): _turn_to(""))
	box.add_child(note)
	note.text = message if message != "" else pad_line()
	var buttons := box.get_children().filter(func(b): return b is Button)
	buttons[0].grab_focus()
	if keep != "": # stay on the line that was just changed
		for b in buttons: if b.text.begins_with(keep): b.grab_focus()

var page := "" # "" the front page, "robot", "settings", "credits"
func _turn_to(p: String) -> void:
	var from := page
	page = p
	_menu("", {"robot": "Robot", "settings": "Settings", "credits": "Settings"}.get(from, "") if p == "" else "")

static var look: Theme
func _theme() -> Theme: # flat dark lines; the chosen one turns gold
	if look: return look
	look = Theme.new()
	look.default_font = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
	for q in [["normal", Color(0.02, 0.035, 0.045, 0.55), 0], ["hover", Color(0.10, 0.13, 0.14, 0.8), 0], ["pressed", Color(0.80, 0.52, 0.14), 0], ["focus", Color(1.0, 0.72, 0.28), 5]]:
		var b := StyleBoxFlat.new()
		b.bg_color = q[1]
		b.border_color = Color(1.0, 0.72, 0.28)
		b.border_width_left = q[2]
		b.content_margin_left = 22
		b.content_margin_right = 22
		b.content_margin_top = 5
		b.content_margin_bottom = 5
		if q[0] == "focus": b.draw_center = false
		look.set_stylebox(q[0], "Button", b)
		if q[0] == "normal": look.set_stylebox("normal", "LineEdit", b)
		if q[0] == "focus": look.set_stylebox("focus", "LineEdit", b)
	look.set_color("font_focus_color", "Button", Color(1.0, 0.72, 0.28))
	look.set_color("font_color", "Button", Color(0.93, 0.90, 0.82))
	look.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.85))
	return look

func _title(words: String, px: int) -> void:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", load("res://assets/fonts/BarlowCondensed-Bold.ttf"))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28))
	box.add_child(l)

func _small(words: String, c := Color(0.93, 0.90, 0.82, 0.75)) -> void:
	var l := Label.new()
	l.text = words
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_color_override("font_color", c)
	box.add_child(l)

func _gap(high := 10.0) -> void:
	var g := Control.new()
	g.custom_minimum_size.y = high
	box.add_child(g)

func _front_page(c: Controls, record: Record) -> void:
	_small(record.line())
	_gap()
	if game:
		_button("Resume", _resume)
		_button("Settings", func(): _turn_to("settings"))
		_button("Leave match", func(): _leave(""))
		return
	_button("Play against bots", _solo)
	_button("Host for friends", _host)
	box.add_child(ip)
	_button("Join friend", func(): _connect(ip.text.strip_edges() if ip.text.strip_edges() != "" else "127.0.0.1", Rules.PORT))
	_gap()
	_show_robot.call_deferred(c)
	_button("Map:  " + MAP_NAMES[map], func():
		map = (map + 1) % 3
		c.map = map
		c.save()
		_menu("", "Map"))
	_button("Bots:  " + ["Easy", "Normal", "Hard"][level], func():
		level = (level + 1) % 3
		_menu("", "Bots"))
	_button("Robot and paint", func(): _turn_to("robot"))
	_button("Settings", func(): _turn_to("settings"))
	_button("Quit", func(): get_tree().quit())

func _robot_page(c: Controls, record: Record) -> void:
	_small("Your name")
	who.text = c.title
	who.max_length = 16
	who.placeholder_text = "Your name"
	who.add_theme_font_size_override("font_size", 26)
	if not who.text_changed.is_connected(_named): who.text_changed.connect(_named)
	_button("Robot:  " + String(Avatar.BODIES[c.body].name).capitalize(), func():
		c.body = (c.body + 1) % 3
		c.save()
		_menu("", "Robot"))
	box.add_child(who)
	box.move_child(who, 2)
	_gap()
	_small("Paint   (%d of %d yours)" % [range(Avatar.PAINTS.size()).filter(record.has).size(), Avatar.PAINTS.size()])
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	var says := Label.new()
	says.add_theme_font_size_override("font_size", 25)
	for p in Avatar.PAINTS.size():
		var mine: bool = record.has(p)
		var b := Button.new()
		b.custom_minimum_size = Vector2(70, 62)
		var coat: Array = Avatar.PAINTS[p]
		var skin := StyleBoxFlat.new()
		skin.bg_color = (coat[0] as Color) if mine else (coat[0] as Color).lerp(Color(0.05, 0.07, 0.08), 0.78)
		skin.border_color = coat[1] if mine else Color(0.2, 0.22, 0.23)
		skin.border_width_bottom = 16
		var on := skin.duplicate()
		on.draw_center = false
		on.border_color = Color(1.0, 0.72, 0.28)
		on.set_border_width_all(5)
		on.set_expand_margin_all(4)
		for n in ["normal", "hover", "pressed"]: b.add_theme_stylebox_override(n, skin)
		b.add_theme_stylebox_override("focus", on)
		b.text = "" if mine else "?"
		var tell := func():
			says.text = "%s%s" % [coat[3], "" if mine else ":   " + record.need(p)]
			says.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28) if mine else Color(0.75, 0.75, 0.72))
			_show_robot(c, p) # try it on, earned or not
		b.focus_entered.connect(tell)
		b.mouse_entered.connect(tell)
		b.pressed.connect(func():
			if not mine: return
			c.paint = p
			c.save()
			for q in grid.get_children(): q.text = "" if record.has(q.get_index()) else "?"
			b.text = "ON")
		if p == c.paint: b.text = "ON"
		grid.add_child(b)
	box.add_child(says)
	says.text = Avatar.PAINTS[c.paint][3]
	_show_robot.call_deferred(c)
	_gap()

func _settings_page(c: Controls) -> void:
	if game == null: _button("Graphics:  " + ["Fast", "Balanced", "Beautiful"][quality], func():
		quality = (quality + 1) % 3
		_menu("", "Graphics"))
	var count := DisplayServer.get_screen_count()
	if count > 1:
		_button("Monitor:  %d of %d" % [get_window().current_screen + 1, count], func():
			c.screen = (get_window().current_screen + 1) % count
			c.save()
			await _place_window(c)
			_menu("", "Monitor"))
	_button("Window:  " + ("Movable" if c.windowed else "Full screen"), func():
		c.windowed = not c.windowed
		c.screen = get_window().current_screen
		c.save()
		await _place_window(c)
		_menu("", "Window"))
	_button("Look speed:  %d%%" % roundi(c.sens * 100), func():
		c.sens = 0.5 if c.sens >= 1.99 else c.sens + 0.25
		c.save()
		_menu("", "Look"))
	_button("Invert look:  " + ("On" if c.invert else "Off"), func():
		c.invert = not c.invert
		c.save()
		_menu("", "Invert"))
	_button("Movement:  " + String(Rules.WEIGHTS[c.heft]), func():
		c.heft = (c.heft + 1) % 3
		c.save()
		_menu("", "Movement"))
	_button("Vibration:  " + ["Off", "Light", "Normal", "Strong"][c.buzz], func():
		c.buzz = (c.buzz + 1) % 4
		c.save()
		c.using_pad = true
		c.recoil(Rules.GUNS[4]) # feel the choice at once
		_menu("", "Vibration"))
	_button("Credits", func(): _turn_to("credits"))
	_gap()

# Everything on one screen, so a gamepad has nothing to scroll. The makers under CC BY have to be named; with links in assets/credits.txt.
func _credits_page() -> void:
	var makers := {}
	var who := ""
	var free := false
	var words := ""
	for l in FileAccess.get_file_as_string("res://assets/credits.txt").split("\n"):
		if l.begins_with("Given freely"): free = true
		if free: words += l + "\n"
		elif l.begins_with("  "): makers.get_or_add(who, {})[l.strip_edges().get_slice(" (CC", 0)] = true
		elif l != "": who = l
	var top := "Clothes, hair and glasses of the people: MakeHuman community (makehumancommunity.org), licensed CC BY 3.0 and 4.0 (creativecommons.org), adapted for this game.\n"
	for m in makers: top += "%s:  %s\n" % [m, ", ".join(makers[m].keys())]
	for q in [[top, 20], [words.replace("  ", ""), 20]]:
		var l := Label.new()
		l.text = q[0]
		l.custom_minimum_size.x = 1500
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", q[1])
		l.add_theme_color_override("font_color", Color(0.93, 0.90, 0.82, 0.85))
		box.add_child(l)

func _resume() -> void:
	if args.has("auto"): print("RESUMED")
	menu.visible = false
	game.paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _spawn_server(solo: bool, port: int) -> void:
	var a := ["--headless"]
	if not OS.has_feature("template"): a.append_array(["--path", ProjectSettings.globalize_path("res://")]) # an exported game carries its own files
	a.append_array(["--", "server", "port=%d" % port, "bots=%d" % level, "map=%d" % map])
	if solo: a.append("solo")
	if args.has("handy"): a.append("handy")
	if args.has("fall"): a.append("fall")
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
	_upscale(get_viewport(), quality)
	_resume()
	game.hud.say("Loading" if FileAccess.file_exists(Game.WARMED) else "Preparing the city. The first time takes a minute or two", 200)
	_dial()

# Draw fewer pixels and rebuild the rest from earlier frames: MetalFX on Macs, FSR 2 elsewhere.
static func _upscale(vp: Viewport, q: int) -> void:
	vp.use_taa = false
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL if OS.get_name() == "macOS" else Viewport.SCALING_3D_MODE_FSR2
	vp.scaling_3d_scale = [0.50, 0.58, 0.67][q]

func _dial() -> void:
	var e := ENetMultiplayerPeer.new()
	if e.create_client(target[0], target[1]) != OK: _leave("That address did not work.")
	else:
		multiplayer.multiplayer_peer = e
		e.get_peer(1).set_timeout(0, 180000, 240000) # do not hang up while the map loads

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
	page = ""
	_menu(why)

func _stop_server() -> void:
	if server_pid > 0: OS.kill(server_pid)
	server_pid = -1

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE: _stop_server()

func _input(e: InputEvent) -> void:
	if menu.visible and page != "" and e.is_action_pressed("ui_cancel"):
		_turn_to("")
		get_viewport().set_input_as_handled()
		return
	if game and (e.is_action_pressed("ui_cancel") and e is InputEventKey or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_START)):
		if menu.visible and page != "": _turn_to("")
		elif menu.visible: _resume()
		else:
			game.paused = true
			page = ""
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

# Runs in straight lines at a 75 Hz screen's pace and notes how evenly the picture moves
var steps: Array = []
var was_at := Vector3.INF
func _smooth_test(dt: float, _t: float) -> void:
	Engine.max_fps = int(args.get("smooth", "75"))
	var p := game.pawn
	if p == null or p.gliding or not game.own.get("alive", false): return
	_pad_axis(JOY_AXIS_LEFT_X, 0.0)
	_pad_axis(JOY_AXIS_LEFT_Y, -1.0)
	var pace := Vector2(p.velocity.x, p.velocity.z).length()
	if pace < 4.0: game.yaw += dt * 2.0 # blocked: turn until it runs again
	var at := game.av.position
	if was_at.is_finite() and pace > 4.0 and p.grounded and game.shown_steady: steps.append(Vector2(at.x - was_at.x, at.z - was_at.z).length() / dt / pace)
	was_at = at
	if steps.size() == 200:
		var worst := steps.duplicate()
		worst = worst.map(func(v): return absf(v - 1.0))
		worst.sort()
		print("SMOOTH frame-to-frame speed error: typical %.1f%%, 1 in 20 frames %.1f%%, 1 in 100 %.1f%%" % [worst[100] * 100, worst[190] * 100, worst[198] * 100])

# Back and forth through one door: open it, go through, turn round, shut it, open it again
var passes := 0
var side := 1.0
func _door_test(t: float) -> void:
	var p := game.pawn
	for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK]: _pad_button(b, false)
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]: _pad_axis(a, 0.0)
	_pad_button(JOY_BUTTON_X, false)
	if p == null or p.gliding or t > float(args.get("secs", "60")) - 3.0: return
	var d: Dictionary = game.arena.doors[game.arena.doors.size() / 2]
	var q: Vector3 = (d.o as Transform3D).affine_inverse() * p.position
	var part := fmod(t, 5.0)
	var to: Vector3 = d.o * Vector3(0, 0, -1.5 * side) if part > 1.0 and part < 3.2 else d.o * Vector3(0, 0, 0)
	game.yaw = atan2(-(to.x - p.position.x), -(to.z - p.position.z))
	if part < 1.0: _pad_button(JOY_BUTTON_X, d.state == 0 and part > 0.4 and part < 0.6)
	elif part < 3.2: _pad_axis(JOY_AXIS_LEFT_Y, -1.0 if q.z * side > -1.3 else 0.0)
	elif part < 4.2: _pad_button(JOY_BUTTON_X, d.state != 0 and part > 3.6 and part < 3.8)
	elif q.z * side < -1.0:
		side = -side
		passes += 1

# Waits on a platform, takes the train two stops walking about inside, gets off, and takes the next one
var stops := 0
var aboard := 0
var off := 0
var since := 0 # stops passed on this ride
var was_moving := false
func _ride_test(t: float) -> void:
	var p := game.pawn
	for b in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_STICK]: _pad_button(b, false)
	for a in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_TRIGGER_RIGHT, JOY_AXIS_TRIGGER_LEFT]: _pad_axis(a, 0.0)
	if p == null or p.gliding or not game.own.get("alive", false): return
	var n := int(args.ride)
	var q := Rail.at(n, game.now)
	var walk := func(to: Vector3) -> void:
		var d := to - p.position
		if Vector2(d.x, d.z).length() < 0.25: return
		game.yaw = atan2(-d.x, -d.z)
		_pad_axis(JOY_AXIS_LEFT_Y, -0.9)
	var gate := Vector3(0, 0, 99)
	for g in Rail.GATES: if absf(q[0] + g - p.position.z) < absf(gate.z - p.position.z): gate = Vector3(Rail.mid(n), 0, q[0] + g)
	var out := Vector3(Rail.side(n) * 2.7, 0, 0)
	if p.ride < 0:
		if was_moving: off += 1
		was_moving = false
		since = 0
		if q[2] > 0.8 and absf(q[0] - p.position.z) < 14.0 and game.now > 0: walk.call(gate if absf(p.position.z - gate.z) < 0.4 else gate + out)
		else: walk.call(Vector3(Rail.mid(n), 0, roundf((p.position.z + 88.0) / 80.0) * 80.0 - 88.0 - 3.4) + out)
	else:
		if not was_moving: aboard += 1
		was_moving = true
		if q[1] != 0.0:
			since = maxi(since, 0) if since >= 0 else -since
			game.yaw = PI * 0.5 + sin(t * 0.8) * 1.2
			_pad_axis(JOY_AXIS_LEFT_X, sin(t * 1.7) * 0.8)
			_pad_axis(JOY_AXIS_LEFT_Y, cos(t * 1.1) * 0.8)
			if since == stops_seen: since += 1; stops += 1
		elif q[2] > 0.8 and since >= 2: walk.call(gate if absf(p.position.z - gate.z) > 0.4 else gate + out)
		else: stops_seen = since
var stops_seen := 0

# Walks to the nearest car, gets in, drives about, gets out, looks through the weapon wheel, and so on
func _drive_test(t: float) -> void:
	var p := game.pawn
	var part := fmod(t, 24.0)
	_pad_button(JOY_BUTTON_RIGHT_SHOULDER, false)
	_pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	if p.car >= 0:
		_pad_button(JOY_BUTTON_Y, false)
		_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0 if part < 14 else 0.0)
		_pad_axis(JOY_AXIS_TRIGGER_LEFT, 1.0 if part > 14 and p.velocity.length() > 1.0 else 0.0)
		_pad_axis(JOY_AXIS_LEFT_X, sin(t * 1.3) * 0.7)
		_pad_button(JOY_BUTTON_A, false)
		_pad_button(JOY_BUTTON_X, part > 16.5 and fmod(t, 0.6) < 0.2)
		return
	var best := Vector3.INF
	for c in game.arena.cars.list: if c.hp > 0 and c.driver == 0 and c.t.origin.distance_to(p.position) < best.distance_to(p.position): best = c.t.origin
	if part < 16 and best.is_finite():
		game.yaw = atan2(-(best.x - p.position.x), -(best.z - p.position.z))
		_pad_axis(JOY_AXIS_LEFT_X, 0.0)
		_pad_axis(JOY_AXIS_LEFT_Y, -1.0)
		_pad_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		_pad_button(JOY_BUTTON_X, fmod(t, 0.4) < 0.15 and game.near_car >= 0)
	else: _pad_button(JOY_BUTTON_X, fmod(t, 1.0) < 0.1 and game.near_gun > 0)
	_pad_button(JOY_BUTTON_Y, part > 19 and part < 22)
	if part > 19 and part < 22: _pad_axis(JOY_AXIS_RIGHT_X, 1.0)

func _process(dt: float) -> void:
	if menu.visible and robot and is_instance_valid(robot) and game == null:
		robot.show_state(Vector3.ZERO, Time.get_ticks_msec() / 1000.0 * 0.5 + PI, 0, true, false, false, 2, true, 0, dt)
	if game == null and args.has("menushot"):
		if elapsed == 0.0 and args.has("page"): _turn_to(args.page)
		elapsed += dt
		if elapsed > 3.0:
			get_viewport().get_texture().get_image().save_png(args.menushot)
			get_tree().quit()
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
	_pad_button(JOY_BUTTON_A, fmod(t, 3) < 0.7)
	_pad_button(JOY_BUTTON_RIGHT_SHOULDER, fmod(t, 9) < 1.2)
	_pad_button(JOY_BUTTON_LEFT_SHOULDER, args.has("shield") and fmod(t, 9) > 4.0 and fmod(t, 9) < 6.0)
	_pad_button(JOY_BUTTON_B, fmod(t, 7) > 6.9)
	_pad_button(JOY_BUTTON_X, fmod(t, 1.0) < 0.1)
	_pad_button(JOY_BUTTON_LEFT_STICK, fmod(t, 4) < 0.1)
	if args.has("drive") and game.pawn and game.own.get("alive", false) and not game.pawn.gliding: _drive_test(t)
	if args.has("smooth"): _smooth_test(dt, t)
	if args.has("doorstep"): _door_test(t)
	if args.has("ride"): _ride_test(t)
	if args.has("fall"): # keep still and watch from the side
		_pad_axis(JOY_AXIS_LEFT_Y, 0.0)
		_pad_axis(JOY_AXIS_LEFT_X, 0.0)
		_pad_button(JOY_BUTTON_A, false)
		_pad_axis(JOY_AXIS_RIGHT_X, 0.0)
	if args.has("peek") and game.pawn: # runs on while the view goes round
		var part := fmod(t, 8.0)
		_pad_button(JOY_BUTTON_RIGHT_STICK, part > 1.0 and part < 1.15 or part > 5.0 and part < 5.15)
		_pad_axis(JOY_AXIS_LEFT_X, 0.0)
		_pad_axis(JOY_AXIS_LEFT_Y, -1.0)
		_pad_axis(JOY_AXIS_RIGHT_X, 0.8 if game.peeking and game.glance.x > -1.5 else 0.0)
		for b in [JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X]: _pad_button(b, false)
		if fmod(part, 1.0) < dt: print("PEEK %.0f heading %.0f view %.0f speed %.1f peeking %s" % [part, rad_to_deg(game.yaw), rad_to_deg(game.yaw + game.glance.x), Vector2(game.pawn.velocity.x, game.pawn.velocity.z).length(), game.peeking])
	if args.has("big") and t < 1: get_window().size = Vector2i(1600, 900)
	if args.has("bench"): # same 3D pixel load as a 1920x1080 screen, whatever the window size
		var vp := get_viewport()
		if t < 3:
			get_window().size = Vector2i(1920, 1080)
			RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), true)
		if t > 12: frames.append(dt * 1000)
		if t > 12 and dt > 0.017: print("HITCH %.0f ms at %.1f s: folk %d, craters %d" % [dt * 1000, t, game.scenery.folk.size(), game.shots.holes.size()])
		if t > 40 and not frames.is_empty():
			frames.sort()
			print("BENCH work per frame: script %.1f ms, physics %.1f ms, drawing set-up %.1f ms, graphics chip %.1f ms, %d draws" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, RenderingServer.viewport_get_measured_render_time_cpu(vp.get_viewport_rid()), RenderingServer.viewport_get_measured_render_time_gpu(vp.get_viewport_rid()), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
			print("BENCH quality=%d size=%s scale=%.2f median=%.1fms p95=%.1fms worst=%.1fms" % [quality, vp.get_texture().get_size(), vp.scaling_3d_scale, frames[frames.size() / 2], frames[int(frames.size() * 0.95)], frames[-1]])
			get_tree().quit()
			frames.clear()
			return
	if args.has("shots") and t > 6 + shot_n * float(args.get("every", "7")) and shot_n < 40:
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
		if args.has("ride"): print("RIDE stops %d, times aboard %d, times off %d" % [stops, aboard, off])
		if args.has("doorstep"): print("DOORS client: open %s, walked through %d times" % [range(game.arena.doors.size()).filter(func(i): return game.arena.doors[i].state != 0), passes])
		get_tree().quit()
