class_name Controls
extends RefCounted
# Reads whichever gamepad is connected, plus keyboard and mouse.
# Pad: left stick move, right stick look, RT fire, LT aim, A jump, B crouch, X pick up / reload,
# Y swap, L3 sprint, R3 scope zoom, D-pad up heal, Menu pause. RB / LB: hold to aim a throw, release to throw, B cancels. Gliding: left stick turns, right stick dives.
var sens := 1.0
var invert := false
var body := 0
var paint := 0
var title := "You"
var screen := -1 # which monitor, -1 = the main one
var windowed := false
var map := 1
var using_pad := false
var buzz := 2 # vibration: 0 off, 1 light, 2 normal, 3 strong
const BUZZ := [0.0, 0.5, 1.0, 1.7]
var winding := -1 # canister being aimed: 0 frag, 1 smoke
var spent := false # throw cancelled, wait for the button to come up
static var helper := {} # small program that shakes a Stadia pad when the system cannot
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
		screen = cfg.get_value("display", "screen", -1)
		windowed = cfg.get_value("display", "windowed", false)
		map = clampi(cfg.get_value("match", "map", 1), 0, 2)
		buzz = clampi(cfg.get_value("pad", "vibration", 2), 0, 3)

func save() -> void:
	cfg.set_value("look", "sens", sens)
	cfg.set_value("look", "invert", invert)
	cfg.set_value("robot", "body", body)
	cfg.set_value("robot", "paint", paint)
	cfg.set_value("robot", "name", title)
	cfg.set_value("display", "screen", screen)
	cfg.set_value("display", "windowed", windowed)
	cfg.set_value("match", "map", map)
	cfg.set_value("pad", "vibration", buzz)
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
func sample(near_gun: bool, frags := 0, smokes := 0) -> Array:
	var m := stick(Vector2(axis(JOY_AXIS_LEFT_X), axis(JOY_AXIS_LEFT_Y)), 0.15, 1.2)
	if m != Vector2.ZERO: using_pad = true
	m += Vector2(int(key(KEY_D)) - int(key(KEY_A)), int(key(KEY_S)) - int(key(KEY_W)))
	m = m.limit_length(1)
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var b := 0
	if edge("sprint", button(JOY_BUTTON_LEFT_STICK)): sprint_on = true
	if m.y > -0.3: sprint_on = false
	if edge("crouch", button(JOY_BUTTON_B) or key(KEY_C)):
		if winding >= 0: # put it away again
			winding = -1
			spent = true
		else:
			crouch_on = not crouch_on
			sprint_on = false
	if sprint_on or (key(KEY_SHIFT) and not crouch_on):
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
	var holds := [button(JOY_BUTTON_RIGHT_SHOULDER) or key(KEY_G), button(JOY_BUTTON_LEFT_SHOULDER) or key(KEY_F)]
	if winding >= 0 and not holds[winding]: # let go: throw
		b |= [Rules.FRAG, Rules.SMOKE][winding]
		winding = -1
	elif not holds[0] and not holds[1]: spent = false
	elif winding < 0 and not spent:
		if holds[0] and frags > 0: winding = 0
		elif holds[1] and smokes > 0: winding = 1
	return [m, b]

func rumble(weak: float, strong: float, secs: float) -> void:
	if not using_pad or buzz == 0: return
	weak = clampf(weak * BUZZ[buzz], 0, 1)
	strong = clampf(strong * BUZZ[buzz], 0, 1)
	for d in Input.get_connected_joypads():
		if Input.has_joy_vibration(d): Input.start_joy_vibration(d, weak, strong, secs)
		elif Input.get_joy_name(d).containsn("stadia"): _shake(weak, strong, secs)

# The kick of each gun: a sharp knock for heavy guns, a light patter for fast ones.
func recoil(gun: Dictionary) -> void:
	var k := clampf(gun.kick / 4.0, 0, 1)
	rumble(lerpf(0.45, 0.8, k), lerpf(0.28, 1.0, sqrt(k)), lerpf(0.055, 0.24, k))

static func _shake(weak: float, strong: float, secs: float) -> void:
	if helper.is_empty():
		var exe := OS.get_executable_path().get_base_dir().path_join("padbuzz")
		if not FileAccess.file_exists(exe): exe = ProjectSettings.globalize_path("res://tools/padbuzz")
		if OS.get_name() == "macOS" and FileAccess.file_exists(exe): helper = OS.execute_with_pipe(exe, [], false)
		if helper.is_empty(): helper = {"none": true}
	if helper.has("stdio") and OS.is_process_running(helper.pid):
		helper.stdio.store_line("%d %d %d" % [int(strong * 65535), int(weak * 65535), int(secs * 1000)])
		helper.stdio.flush()
