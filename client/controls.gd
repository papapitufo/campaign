class_name Controls
extends RefCounted
# Reads whichever gamepad is connected, plus keyboard and mouse.
# Pad: left stick move, right stick look, RT fire, LT aim, A jump, B crouch, X pick up / reload,
# Y swap, L3 sprint, R3 scope zoom, D-pad up heal, Menu pause. Gliding: left stick turns, right stick dives.
var sens := 1.0
var invert := false
var body := 0
var paint := 0
var title := "You"
var using_pad := false
var sprint_on := false
var crouch_on := false
var held := {}
var mouse := Vector2.ZERO
var cfg := ConfigFile.new()

func _init() -> void:
	if cfg.load("user://settings.cfg") == OK:
		sens = cfg.get_value("look", "sens", 1.0)
		invert = cfg.get_value("look", "invert", false)
		body = cfg.get_value("robot", "body", 0)
		paint = cfg.get_value("robot", "paint", 0)
		title = cfg.get_value("robot", "name", "You")

func save() -> void:
	cfg.set_value("look", "sens", sens)
	cfg.set_value("look", "invert", invert)
	cfg.set_value("robot", "body", body)
	cfg.set_value("robot", "paint", paint)
	cfg.set_value("robot", "name", title)
	cfg.save("user://settings.cfg")

func pads() -> Array:
	var p := Input.get_connected_joypads()
	return p if p.size() > 0 else [0]

func axis(a: JoyAxis) -> float:
	var best := 0.0
	for d in pads():
		var v := Input.get_joy_axis(d, a)
		if absf(v) > absf(best): best = v
	return best

func button(b: JoyButton) -> bool:
	for d in pads():
		if Input.is_joy_button_pressed(d, b): return true
	return false

static func stick(v: Vector2, dead: float, curve: float) -> Vector2:
	var l := v.length()
	if l < dead: return Vector2.ZERO
	return v / l * pow(clampf((l - dead) / (0.97 - dead), 0, 1), curve)

func key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)

func edge(id: String, down: bool) -> bool:
	var was: bool = held.get(id, false)
	held[id] = down
	return down and not was

func look(dt: float, aiming: bool, slow: float) -> Vector2:
	var r := stick(Vector2(axis(JOY_AXIS_RIGHT_X), axis(JOY_AXIS_RIGHT_Y)), 0.12, 1.8)
	if r != Vector2.ZERO: using_pad = true
	var rate := Vector2(3.6, 2.3) * sens * (0.45 if aiming else 1.0) * slow
	var out := -r * rate * dt
	out -= mouse * 0.0022 * sens * (0.55 if aiming else 1.0)
	mouse = Vector2.ZERO
	if invert: out.y = -out.y
	return out

# While gliding, left and right on the left stick (or A and D) turn the sail.
func steer(dt: float) -> float:
	var x := stick(Vector2(axis(JOY_AXIS_LEFT_X), axis(JOY_AXIS_LEFT_Y)), 0.15, 1.2).x
	return clampf(x + int(key(KEY_D)) - int(key(KEY_A)), -1, 1)

func zoom_pressed() -> bool:
	return edge("zoom", button(JOY_BUTTON_RIGHT_STICK) or key(KEY_V))

# Returns [move, buttons]
func sample(near_gun: bool) -> Array:
	var m := stick(Vector2(axis(JOY_AXIS_LEFT_X), axis(JOY_AXIS_LEFT_Y)), 0.15, 1.2)
	if m != Vector2.ZERO: using_pad = true
	m += Vector2(int(key(KEY_D)) - int(key(KEY_A)), int(key(KEY_S)) - int(key(KEY_W)))
	m = m.limit_length(1)
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var b := 0
	if edge("sprint", button(JOY_BUTTON_LEFT_STICK)): sprint_on = true
	if m.y > -0.3: sprint_on = false
	if edge("crouch", button(JOY_BUTTON_B) or key(KEY_C)): crouch_on = not crouch_on
	if sprint_on or key(KEY_SHIFT):
		b |= Rules.SPRINT
		crouch_on = false
	if button(JOY_BUTTON_A) or key(KEY_SPACE):
		b |= Rules.JUMP
		crouch_on = false
	if crouch_on: b |= Rules.CROUCH
	if axis(JOY_AXIS_TRIGGER_RIGHT) > 0.35 or (captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)): b |= Rules.FIRE
	if axis(JOY_AXIS_TRIGGER_LEFT) > 0.35 or (captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)): b |= Rules.AIM
	if button(JOY_BUTTON_X): b |= Rules.USE if near_gun else Rules.RELOAD
	if key(KEY_E): b |= Rules.USE
	if key(KEY_R): b |= Rules.RELOAD
	if button(JOY_BUTTON_Y) or key(KEY_Q): b |= Rules.SWAP
	if button(JOY_BUTTON_DPAD_UP) or key(KEY_H): b |= Rules.HEAL
	if button(JOY_BUTTON_RIGHT_SHOULDER) or key(KEY_G): b |= Rules.FRAG
	if button(JOY_BUTTON_LEFT_SHOULDER) or key(KEY_F): b |= Rules.SMOKE
	return [m, b]

func rumble(weak: float, strong: float, secs: float) -> void:
	if not using_pad: return
	for d in Input.get_connected_joypads(): Input.start_joy_vibration(d, weak, strong, secs)
