class_name Pawn
extends CharacterBody3D
# One player or bot. step() is run identically by the server and by the predicting client.
# Input layout: [seq, move x, move y, yaw, pitch, buttons, view time]
var id := 0
var title := ""
var look := 0
var peer := 0 # 0 = bot
var yaw := 0.0
var pitch := 0.0
var grounded := false
var gliding := true
var crouched := false
var aiming := false
var alive := true
# server-side only
var hp := 100.0
var armor := 0.0
var balms := 1
var slot := 0
var slots := [[0, 12, 48, 0], [-1, 0, 0, 0]] # [gun, magazine, reserve, attachments]
var frags := 0
var smokes := 0
var dealt := 0.0 # damage, shots, hits: for the summary
var shots := 0
var landed := 0
var died_at := 0.0
var paint := 0
var cool := 0.0
var reload_left := 0.0
var heal_left := 0.0
var prev := 0
var kills := 0
var queue: Array[PackedFloat32Array] = []
var ack := 0
var tokens := 0.0
var idle_ticks := 0
var brain: RefCounted

func _init() -> void:
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	collision_layer = 0 # players pass through each other: keeps prediction exact
	collision_mask = 1
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.35

func step(i: PackedFloat32Array) -> void:
	var b := int(i[5])
	yaw = i[3]
	pitch = i[4]
	var dir := Basis(Vector3.UP, yaw) * Vector3(i[1], 0, i[2])
	if gliding:
		aiming = false
		crouched = false
		# look down to dive, look up to float: 5 to 22 m/s of fall, 8.5 at the starting angle
		var fall := lerpf(8.5, 5.0, clampf((pitch + 0.2) / 0.7, 0, 1)) if pitch > -0.2 else lerpf(8.5, 22.0, clampf((-0.2 - pitch) / 0.9, 0, 1))
		var cruise := lerpf(9.0, 6.0, clampf((pitch + 0.2) / 0.7, 0, 1))
		var want := dir * 11.0 + Vector3(-sin(yaw), 0, -cos(yaw)) * cruise
		velocity.x = move_toward(velocity.x, want.x, 26 * Rules.DT)
		velocity.z = move_toward(velocity.z, want.z, 26 * Rules.DT)
		velocity.y = move_toward(velocity.y, -fall, 20 * Rules.DT)
	else:
		aiming = b & Rules.AIM != 0
		crouched = b & Rules.CROUCH != 0 and grounded
		var speed := 4.6
		if crouched: speed = 2.5
		elif aiming: speed = 3.1
		elif b & Rules.SPRINT and i[2] < -0.3: speed = 7.2
		var depth := Rules.SEA - position.y
		speed *= lerpf(1.0, 0.5, clampf(depth / 1.3, 0, 1))
		var acc := (48.0 if grounded else 11.0) * Rules.DT
		var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(dir.x, dir.z) * speed, acc)
		velocity.x = flat.x
		velocity.z = flat.y
		if depth > 1.2: # float at the surface
			velocity.y = move_toward(velocity.y, clampf((depth - 1.2) * 3.0, -1.0, 2.5), 30 * Rules.DT)
		else:
			velocity.y -= 17.0 * Rules.DT
		if b & Rules.JUMP and not (prev & Rules.JUMP) and (grounded or depth > 1.0):
			velocity.y = 6.3
	move_and_slide()
	position.x = clampf(position.x, -Rules.HALF + 4, Rules.HALF - 4)
	position.z = clampf(position.z, -Rules.HALF + 4, Rules.HALF - 4)
	grounded = is_on_floor()
	if gliding and (grounded or position.y < Rules.SEA - 0.4): gliding = false

func eye() -> Vector3:
	return position + Vector3(0, 1.15 if crouched else 1.6, 0)

# The shot leaves from the over-the-shoulder camera line, so the crosshair is always honest.
func aim_origin() -> Vector3:
	var e := eye()
	var side := e + Basis(Vector3.UP, yaw) * Vector3(0.45, 0.05, 0)
	var hit := ray(e, side)
	return e if not hit.is_empty() else side

func ray(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
