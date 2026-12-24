extends CharacterBody3D
# Simple look-around walker. WASD move, Shift run, Space jump, T raise tide, R lower, Esc release mouse.
var cam := Camera3D.new()

func _ready() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	cam.position.y = 1.65
	cam.fov = 75
	cam.far = 1500
	add_child(cam)
	cam.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-e.relative.x * 0.0022)
		cam.rotation.x = clampf(cam.rotation.x - e.relative.y * 0.0022, -1.45, 1.45)
	elif e is InputEventMouseButton and e.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif e.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _physics_process(dt: float) -> void:
	var k := func(c: Key) -> float: return 1.0 if Input.is_physical_key_pressed(c) else 0.0
	var dir := transform.basis * Vector3(k.call(KEY_D) - k.call(KEY_A), 0, k.call(KEY_S) - k.call(KEY_W))
	dir = dir.normalized() * (8.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.2)
	velocity.x = move_toward(velocity.x, dir.x, 40.0 * dt)
	velocity.z = move_toward(velocity.z, dir.z, 40.0 * dt)
	velocity.y -= 18.0 * dt
	if is_on_floor() and Input.is_physical_key_pressed(KEY_SPACE): velocity.y = 6.5
	move_and_slide()
	var tide: float = k.call(KEY_T) - k.call(KEY_R)
	if tide != 0.0:
		var w := get_parent()
		w.set_tide(clampf(w.sea_level + tide * 0.5 * dt, 0.0, 4.0))
