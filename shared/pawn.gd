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
# climbing and vaulting: a short fixed path from one clear standing place to another
var climb_left := 0.0
var climb_time := 1.0
var climb_from := Vector3.ZERO
var climb_to := Vector3.ZERO
var on_ladder := false
var slide_rest := 0.0 # until the next slide gives a push
var arena: Arena # for ladders
const REACH := 2.65 # highest ledge above the feet that can be grabbed
static var tall: CapsuleShape3D
static var low_: CapsuleShape3D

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
	if tall == null:
		tall = CapsuleShape3D.new()
		tall.radius = 0.32
		tall.height = 1.72
		low_ = CapsuleShape3D.new()
		low_.radius = 0.27
		low_.height = 1.1

func step(i: PackedFloat32Array) -> void:
	var b := int(i[5])
	yaw = i[3]
	pitch = i[4]
	var dir := Basis(Vector3.UP, yaw) * Vector3(i[1], 0, i[2])
	on_ladder = false
	slide_rest = maxf(0, slide_rest - Rules.DT)
	if climb_left > 0:
		_climb_on()
		return
	var pressed := b & Rules.JUMP and not (prev & Rules.JUMP)
	if not gliding and b & Rules.JUMP and (pressed or not grounded):
		if climb(dir if dir.length() > 0.3 else Rules.forward(yaw, 0), b & Rules.SPRINT != 0): return
		if pressed and not grounded and can_sail():
			gliding = true
			velocity.y = minf(velocity.y, -4.0)
	if not gliding and _ladder(dir, b, pressed): return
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
		var pace := Vector2(velocity.x, velocity.z).length()
		if crouched and pace > 3.0: # crouching at a run turns into a slide
			acc = 7.0 * Rules.DT
			if not (prev & Rules.CROUCH) and pace > 6.0 and slide_rest <= 0:
				slide_rest = 1.3
				velocity.x *= SLIDE / pace
				velocity.z *= SLIDE / pace
		var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(dir.x, dir.z) * speed, acc)
		velocity.x = flat.x
		velocity.z = flat.y
		if depth > 1.2: # float at the surface
			velocity.y = move_toward(velocity.y, clampf((depth - 1.2) * 3.0, -1.0, 2.5), 30 * Rules.DT)
		else:
			velocity.y -= 17.0 * Rules.DT
		if pressed and (grounded or depth > 1.0):
			velocity.y = 6.3
	move_and_slide()
	position.x = clampf(position.x, -Rules.HALF + 4, Rules.HALF - 4)
	position.z = clampf(position.z, -Rules.HALF + 4, Rules.HALF - 4)
	grounded = is_on_floor()
	if gliding and (grounded or position.y < Rules.SEA - 0.4): gliding = false

const SLIDE := 8.8
# Hands are full: no shooting, throwing or repairing
func busy() -> bool: return gliding or on_ladder or climb_left > 0

# How far the head is ahead of the feet while running, so hits land where the robot is drawn
func lean() -> Vector3:
	var v := Vector3(velocity.x, 0, velocity.z)
	return v.normalized() * 0.29 * smoothstep(5.2, 6.8, v.length()) if grounded and not crouched else Vector3.ZERO

func can_sail() -> bool: # stepped off something high: the sails open again
	return position.y > Rules.SEA + 4.0 and ray(position + Vector3(0, 0.2, 0), position - Vector3(0, 6.5, 0)).is_empty()

func _climb_on() -> void:
	climb_left -= Rules.DT
	aiming = false
	crouched = false
	grounded = false
	var u := clampf(1.0 - climb_left / climb_time, 0, 1)
	var up := smoothstep(0.0, 0.68, u)
	var on := smoothstep(0.42, 1.0, u)
	position = Vector3(lerpf(climb_from.x, climb_to.x, on), lerpf(climb_from.y, climb_to.y, up), lerpf(climb_from.z, climb_to.z, on))
	if climb_left <= 0: climb_left = 0.0

func _fits(shape: Shape3D, feet: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, feet + Vector3(0, (shape as CapsuleShape3D).height / 2 + 0.03, 0))
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

# Where a climb towards `f` would end: on top of what is in front, or beyond it if it is thin (a window, a railing).
func ledge(f: Vector3) -> Vector3:
	f = Vector3(f.x, 0, f.z).normalized()
	var face := INF
	var into := f
	for h in [0.55, 1.05, 1.6, 2.2]:
		var from := position + Vector3(0, h, 0)
		var hit := ray(from, from + f * 1.05)
		if hit.is_empty() or hit.normal.y > 0.7: continue
		var d: float = from.distance_to(hit.position)
		if d < face:
			face = d
			into = -Vector3(hit.normal.x, 0, hit.normal.z).normalized()
	if is_inf(face): # nothing at body height, but in the air there may be an edge just above
		if grounded: return Vector3.INF
		face = 0.5
	if into.dot(f) < 0.5: return Vector3.INF
	var side := Vector3(-into.z, 0, into.x)
	for o in [0.0, 0.3, -0.3, 0.6, -0.6]:
		var base: Vector3 = position + f * face + side * o
		for deep in [0.10, 0.32]:
			var top: Vector3 = base + into * deep
			var hit := ray(top + Vector3(0, REACH, 0), top - Vector3(0, 0.25, 0))
			if hit.is_empty() or hit.normal.y < 0.7: continue
			var y: float = hit.position.y
			if y < position.y + 0.45 and _fits(tall, Vector3(top.x, y, top.z)): continue # low enough to step or jump, unless there is a gap to duck through
			if not _fits(low_, Vector3(position.x, maxf(y, position.y) + 0.15, position.z)) or not _fits(low_, Vector3(top.x, y, top.z)): continue
			for d in [0.42, 0.62, 0.85, 1.1]:
				var p: Vector3 = Vector3(base.x, y, base.z) + into * d
				if not _fits(low_, p): break
				if _fits(tall, p): return p + Vector3(0, 0.03, 0)
	return Vector3.INF

func climb(f: Vector3, fast: bool) -> bool:
	var to := ledge(f)
	if not to.is_finite(): return false
	climb_from = position
	climb_to = to
	climb_time = 0.24 + 0.20 * (to.y - position.y)
	if fast: climb_time *= 0.75
	climb_left = climb_time
	var out := to - position
	velocity = Vector3(out.x, 0, out.z).normalized() * (5.5 if fast else 2.5)
	_climb_on()
	return true

# Push towards a ladder to go up, away from it to go down, crouch to slide, jump to let go.
func _ladder(dir: Vector3, b: int, pressed: bool) -> bool:
	if arena == null: return false
	for l in arena.ladders:
		var t: Transform3D = l[0]
		var d := position - t.origin
		if absf(d.x) > 1.2 or absf(d.z) > 1.2 or d.y < -0.6 or d.y > l[1]: continue
		var q := t.basis.inverse() * d
		if absf(q.x) > 0.55 or q.z < -0.2 or q.z > 0.85: continue
		var into := -dir.dot(t.basis.z)
		if grounded and into < 0.35: return false
		if velocity.dot(t.basis.z) > 1.5 or velocity.y < -7.0: return false
		if pressed and not grounded:
			velocity = t.basis.z * 4.0 + Vector3(0, 3.5, 0)
			return false
		if into > 0.35 and d.y > l[1] - 1.9 and climb(-t.basis.z, false): return true
		on_ladder = true
		aiming = false
		crouched = false
		velocity = t.basis * Vector3(clampf(-q.x * 6.0, -2, 2), 0, clampf((0.46 - q.z) * 6.0, -1.4, 1.4))
		velocity.y = 3.6 if into > 0.35 else (-7.0 if b & Rules.CROUCH else (-3.2 if into < -0.35 else 0.0))
		move_and_slide()
		grounded = is_on_floor()
		return true
	return false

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
