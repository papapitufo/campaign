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
var balms := 1 # repair cells
var kits := 0
var slot := 0
var last_slot := 0
var slots := [[0, 12, 48, 0], [-1, 0, 0, 0], [-1, 0, 0, 0], [-1, 0, 0, 0], [-1, 0, 0, 0], [-1, 0, 0, 0]] # [gun, magazine, reserve, attachments]
var bombs := [0, 0, 0, 0, 1] # how many of each of Rules.BOMBS
var bomb := Rules.RACK # the one ready to throw
var hit_by_car := 0.0 # when last run over
var dealt := 0.0 # damage, shots, hits: for the summary
var shots := 0
var landed := 0
var died_at := 0.0
var paint := 0
var cool := 0.0
var shield := Rules.SHIELD # what it can still stop; the client hears it from the server
var shield_wait := 0.0 # until it mends
var guarding := false
var reload_left := 0.0
var heal_left := 0.0
var mending := 0 # 0 cell, 1 kit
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
var heft := 0 # which of Rules.WEIGHTS
var land := 0.0 # still in its knees after a drop
var land_time := 0.0
var slide_rest := 0.0 # until the next slide gives a push
var arena: Arena # for ladders and cars
# at the wheel: position is then the middle of the car on the road
var car := -1
var car_yaw := 0.0
var car_tilt := 0.0
var bump := 0.0 # speed lost against something in the last step
# aboard a train, or on its roof: which one, and the moment on the clock it was last moved to
var ride := -1
var ride_t := 0.0
var rammed := 0.0 # speed of the train that has just run it over
var stand := CollisionShape3D.new()
var hull := CollisionShape3D.new()
const REACH := 2.65 # highest ledge above the feet that can be grabbed
static var tall: CapsuleShape3D
static var low_: CapsuleShape3D

func _init() -> void:
	var cs := stand
	var cap := CapsuleShape3D.new()
	cap.radius = 0.34
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	hull.shape = BoxShape3D.new()
	hull.disabled = true
	add_child(hull)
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
	heft = mini((b / Rules.HEFT) & 3, 2)
	var gait: Dictionary = Rules.GAIT
	var dir := Basis(Vector3.UP, yaw) * Vector3(i[1], 0, i[2])
	on_ladder = false
	guarding = false
	if car >= 0:
		aiming = false
		crouched = false
		Cars.drive(self, i[1], -i[2], b & Rules.JUMP != 0)
		return
	slide_rest = maxf(0, slide_rest - Rules.DT)
	land = maxf(0, land - Rules.DT)
	if climb_left > 0:
		_climb_on()
		return
	var pressed := b & Rules.JUMP and not (prev & Rules.JUMP)
	if not gliding and ride < 0 and land <= 0 and b & Rules.JUMP and (pressed or not grounded):
		if climb(dir if dir.length() > 0.3 else Rules.forward(yaw, 0), b & Rules.SPRINT != 0): return
		if pressed and not grounded and can_sail():
			gliding = true
			velocity.y = minf(velocity.y, -4.0)
	if not gliding and ride < 0 and _ladder(dir, b, pressed): return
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
		guarding = b & Rules.GUARD != 0 and shield > 0 and land <= 0
		aiming = b & Rules.AIM != 0 and not guarding
		crouched = grounded and (b & Rules.CROUCH != 0 or land > maxf(land_time * 0.45, 0.12))
		var speed: float = gait.walk
		if crouched: speed = 2.5
		elif guarding: speed = 3.0
		elif aiming: speed = minf(3.1, gait.walk * 0.74)
		elif b & Rules.SPRINT and i[2] < -0.3: speed = gait.run
		var depth := Rules.SEA - position.y if arena == null or not arena.dry(position) else -1.0
		speed *= lerpf(1.0, 0.5, clampf(depth / 1.3, 0, 1))
		if land > 0: speed *= clampf(1.0 - land / maxf(land_time, 0.01), 0, 1) ** 3 # legs first, then walking
		var pace := Vector2(velocity.x, velocity.z).length()
		var going := Vector2(velocity.x, velocity.z).dot(Vector2(dir.x, dir.z)) > 0.0 and dir.length() > 0.1
		var acc: float = ((lerpf(gait.off, gait.late, clampf(pace / gait.run, 0, 1)) if going else gait.stop) if grounded else 8.0) * Rules.DT # it has weight: quick off the mark, longer to full speed
		if crouched and pace > 3.0 and land <= 0: # crouching at a run turns into a slide
			acc = 7.0 * Rules.DT
			if not (prev & Rules.CROUCH) and pace > gait.run * 0.84 and slide_rest <= 0:
				slide_rest = 1.3
				velocity.x *= gait.slide / pace
				velocity.z *= gait.slide / pace
		var flat := Vector2(velocity.x, velocity.z).move_toward(Vector2(dir.x, dir.z) * speed, acc)
		velocity.x = flat.x
		velocity.z = flat.y
		if depth > 1.2: # float at the surface
			velocity.y = move_toward(velocity.y, clampf((depth - 1.2) * 3.0, -1.0, 2.5), 30 * Rules.DT)
		else:
			velocity.y -= (17.0 if velocity.y > 0 else 24.0) * Rules.DT
		if pressed and land <= 0 and (grounded or depth > 1.0):
			velocity.y = 6.3
	var falling := -velocity.y
	var was_down := grounded
	if ride >= 0: arena.rail.carry(self, i[6])
	else:
		move_and_slide()
		position.x = clampf(position.x, -Rules.HALF + 4, Rules.HALF - 4)
		position.z = clampf(position.z, -Rules.HALF + 4, Rules.HALF - 4)
		grounded = is_on_floor()
		if arena and arena.rail: arena.rail.meet(self, i[6])
	if grounded and not was_down and (position.y > Rules.SEA - 0.6 or arena.dry(position)): _touch_down(falling)
	if gliding and (grounded or position.y < Rules.SEA - 0.4): gliding = false

# Seconds a heavy robot needs to get out of its knees after hitting the ground at this speed
static func recovery(speed: float) -> float: return clampf(remap(speed, 8.5, 31.0, 0.08, 1.15), 0.0, 1.15) if speed > 8.5 else 0.0

# How many metres it fell to land this fast
static func fell(speed: float) -> float: return speed * speed / 48.0

func _touch_down(speed: float) -> void:
	land_time = recovery(speed)
	land = land_time

# Hands are full: no shooting, throwing or repairing
func busy() -> bool: return gliding or on_ladder or climb_left > 0 or car >= 0

# Take the shape of a car, or of a robot again (-1)
func board(n: int, yaw_: float) -> void:
	car = n
	car_yaw = yaw_
	stand.disabled = n >= 0
	hull.disabled = n < 0
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING if n >= 0 else CharacterBody3D.MOTION_MODE_GROUNDED
	bump = 0.0
	if n < 0:
		car_tilt = 0.0
		return
	gliding = false
	climb_left = 0.0
	land = 0.0
	var k: Dictionary = Cars.KINDS[arena.cars.list[n].kind]
	(hull.shape as BoxShape3D).size = Vector3(k.w * 2, k.waist - Cars.CLEAR + 0.25, k.l * 2)
	hull.position = Vector3(0, (k.waist + Cars.CLEAR + 0.25) / 2, 0)

# Where the robot's feet are, for hitting it: at the wheel it sits low, on the left
func feet() -> Vector3: return position if car < 0 else position + Basis(Vector3.UP, car_yaw) * (Cars.KINDS[arena.cars.list[car].kind].seat as Vector3)

# How far the head is from straight above the feet (x: ahead, y: up), so hits land where the robot is drawn
func lean() -> Vector3:
	var v := Vector2(velocity.x, velocity.z).length()
	var g: Dictionary = Rules.GAIT
	var o := Vector2(0.13, -0.08)
	if crouched: o = Vector2(0.12, -0.10 if land <= 0 else -0.20)
	elif v < g.walk: o = o.lerp(Vector2(0.28, -0.14), smoothstep(g.walk * 0.65, g.walk, v))
	else: o = Vector2(0.28, -0.14).lerp(Vector2(0.34, -0.18), smoothstep(g.walk, g.run * 0.95, v))
	return Vector3(-sin(yaw) * o.x, o.y, -cos(yaw) * o.x) if grounded and car < 0 else Vector3.ZERO

# Is the shield between this robot and something coming from there? facing: which way it looked at that moment
static func covers(facing: float, towards: Vector3) -> bool:
	var flat := Vector3(towards.x, 0, towards.z)
	return flat.length() > 0.45 * towards.length() and flat.normalized().dot(Rules.forward(facing, 0)) > 0.42

func can_sail() -> bool: # stepped off something high: the sails open again
	return ride < 0 and position.y > Rules.SEA + 4.0 and ray(position + Vector3(0, 0.2, 0), position - Vector3(0, 6.5, 0)).is_empty()

func _climb_on() -> void:
	climb_left -= Rules.DT
	aiming = false
	crouched = false
	grounded = false
	var u := clampf(1.0 - climb_left / climb_time, 0, 1)
	var up: float
	var on: float
	if climb_to.y - climb_from.y > 1.1: # gather, jump for the edge, hang for a moment, heave, get a foot up
		up = 0.55 * ease(clampf((u - 0.12) / 0.24, 0, 1), 0.45) + 0.08 * clampf((u - 0.36) / 0.14, 0, 1) + 0.37 * smoothstep(0.48, 0.88, u)
		on = 0.12 * smoothstep(0.05, 0.3, u) + 0.88 * smoothstep(0.44, 0.92, u)
	else: # a hand on it and over
		up = 0.75 * ease(clampf((u - 0.08) / 0.34, 0, 1), 0.5) + 0.25 * smoothstep(0.42, 0.72, u)
		on = smoothstep(0.30, 1.0, u)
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
	if ride >= 0: return Vector3.INF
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
	climb_time = 0.40 + 0.29 * maxf(to.y - position.y, 0.3)
	if fast: climb_time *= 0.8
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

func ray(from: Vector3, to: Vector3, mask := 1) -> Dictionary: # 3 also meets cars being driven
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, mask))
