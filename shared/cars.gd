class_name Cars
extends RefCounted
# Every car on the map: its solid body, and how it drives. A driven car is simply the shape its driver's Pawn takes,
# so it is predicted and corrected exactly like running. Cars face -Z.
enum { SEDAN, BUS, SUV, COUPE, VAN, TRUCK }
# half width, half length, roof height, bonnet height, top speed m/s, pull m/s2, health, metres between axles, where the driver sits
const KINDS := [
	{"name": "sedan", "w": 0.93, "l": 2.36, "roof": 1.46, "waist": 0.92, "top": 21.0, "pull": 7.5, "hp": 420.0, "base": 2.80, "seat": Vector3(-0.38, 0.02, -0.05)},
	{"name": "bus", "w": 1.24, "l": 4.85, "roof": 2.95, "waist": 1.30, "top": 14.0, "pull": 3.6, "hp": 1100.0, "base": 6.0, "seat": Vector3(-0.38, 0.42, -3.70)},
	{"name": "SUV", "w": 0.98, "l": 2.38, "roof": 1.74, "waist": 1.08, "top": 20.0, "pull": 6.8, "hp": 560.0, "base": 2.85, "seat": Vector3(-0.38, 0.17, -0.07)},
	{"name": "coupe", "w": 0.94, "l": 2.22, "roof": 1.28, "waist": 0.86, "top": 26.0, "pull": 10.5, "hp": 340.0, "base": 2.60, "seat": Vector3(-0.38, -0.10, 0.13)},
	{"name": "van", "w": 1.00, "l": 2.62, "roof": 2.05, "waist": 1.10, "top": 18.0, "pull": 5.6, "hp": 640.0, "base": 3.20, "seat": Vector3(-0.38, 0.22, -0.84)},
	{"name": "truck", "w": 1.07, "l": 2.95, "roof": 3.05, "waist": 1.12, "top": 15.0, "pull": 4.4, "hp": 820.0, "base": 3.74, "seat": Vector3(-0.38, 0.32, -1.32)}]
const CLEAR := 0.42 # the body starts this far above the road, so kerbs and bumps pass underneath
const DOOR := 1.35 # how close to the bodywork the driver has to stand
const PARKED := 1 # collision layer that stops everything
const DRIVEN := 2 # collision layer that stops only bullets
var list: Array = [] # {kind, t, hp, driver, body, low, high, tint}

func add(host: Node3D, t: Transform3D, kind: int, tint: int) -> void:
	var k: Dictionary = KINDS[kind]
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_mask = 0
	var c := {"id": list.size(), "kind": kind, "t": t, "hp": k.hp, "driver": 0, "body": body, "tint": tint, "speed": 0.0, "moved": false}
	c.low = _part(body, Vector3(k.w * 2, k.waist - 0.24, k.l * 2), Vector3(0, (k.waist + 0.24) / 2, 0))
	c.high = _part(body, Vector3(k.w * 1.72, k.roof - k.waist, k.l * [1.0, 2.0, 1.45, 0.85, 1.55, 1.75][kind]), Vector3(0, (k.waist + k.roof) / 2, [0.25, 0.0, 0.45, 0.2, 0.55, 0.38][kind]))
	body.set_meta("car", list.size())
	host.add_child(body)
	list.append(c)
	place(c, t)

func _part(body: Node3D, size: Vector3, at: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	body.add_child(cs)
	return cs

func place(c: Dictionary, t: Transform3D) -> void:
	c.t = t
	c.body.transform = t

# Taken: bullets still hit the bodywork, but the windows are open to the driver's head, and nobody trips over it.
func seat(c: Dictionary, driver: int) -> void:
	c.driver = driver
	c.moved = true
	c.body.collision_layer = DRIVEN if driver != 0 else PARKED
	c.high.disabled = driver != 0

static func way(yaw: float) -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))

# The car a robot standing here could get into, or -1
func near(p: Vector3) -> int:
	var best := -1
	var least := DOOR
	for c in list:
		if c.driver != 0 or c.hp <= 0 or absf(p.x - c.t.origin.x) > 7 or absf(p.z - c.t.origin.z) > 7: continue
		var q: Vector3 = c.t.affine_inverse() * p
		if q.y < -1.2 or q.y > KINDS[c.kind].roof + 0.5: continue
		var gap := Vector2(maxf(absf(q.x) - KINDS[c.kind].w, 0), maxf(absf(q.z) - KINDS[c.kind].l, 0)).length()
		if gap < least:
			least = gap
			best = c.id
	return best

# One step at the wheel. steer 1 = right, gas 1 = forwards; hand = handbrake.
static func drive(p: Pawn, steer: float, gas: float, hand: bool) -> void:
	var dt := Rules.DT
	var k: Dictionary = KINDS[p.arena.cars.list[p.car].kind]
	var f := way(p.car_yaw)
	var flat := Vector3(p.velocity.x, 0, p.velocity.z)
	var go := flat.dot(f)
	var slip := flat - f * go
	var fall := p.velocity.y
	if p.grounded:
		if hand: go = move_toward(go, 0, 9.0 * dt)
		elif gas > 0.05: go = move_toward(go, k.top * gas, (18.0 if go < 0 else k.pull * (1.15 - 0.75 * clampf(go / k.top, 0, 1)) if go < k.top * gas else 3.0) * dt)
		elif gas < -0.05: go = move_toward(go, 7.0 * gas, (18.0 if go > 0 else k.pull * 0.7) * dt)
		else: go = move_toward(go, 0, 2.6 * dt)
		var turn: float = -steer * go * 0.62 / k.base
		var most: float = (20.0 if hand else 13.0) / maxf(absf(go), 1.0)
		var to := wrapf(p.car_yaw + clampf(turn * (1.5 if hand else 1.0), -most, most) * dt, -PI, PI)
		if absf(turn) > 0.001 and not _room(p, k, to): # swinging a corner into a wall would push the car through it
			var out := way(to).cross(Vector3.UP)
			var free := false
			for o in [0.06, -0.06, 0.13, -0.13]: # the tail pushes off the wall instead
				if not free and absf(go) > 1.8 and _room(p, k, to, out * o): # not while wedged: it would rattle
					p.position += out * o
					free = true
			if not free and _room(p, k, p.car_yaw): to = p.car_yaw
		p.car_yaw = to
		slip *= 1.0 - (1.8 if hand else 7.5) * dt
	if p.position.y < Rules.SEA - 0.5: # wading
		go *= 0.95
		slip *= 0.95
	p.hull.rotation = Vector3(p.car_tilt, p.car_yaw, 0)
	p.velocity = f * go + slip
	var before := p.velocity.length()
	var push := p.velocity
	p.move_and_slide()
	for i in p.get_slide_collision_count(): # whatever it ran into takes that part of its speed
		var n := p.get_slide_collision(i).get_normal()
		n = Vector3(n.x, 0, n.z).normalized()
		if push.dot(n) < 0: push -= n * push.dot(n) * 1.08
	p.velocity = push
	p.bump = maxf(0.0, before - p.velocity.length())
	p.position.x = clampf(p.position.x, -Rules.HALF + 4, Rules.HALF - 4)
	p.position.z = clampf(p.position.z, -Rules.HALF + 4, Rules.HALF - 4)
	# wheels on the ground, front and back
	f = way(p.car_yaw) * k.base * 0.5
	var h: Array = [0.0, 0.0]
	for i in 2:
		var at := p.position + f * (1 - i * 2)
		var hit := p.ray(at + Vector3(0, 1.2, 0), at - Vector3(0, 12, 0))
		h[i] = hit.position.y if not hit.is_empty() else p.position.y - 12.0
	var ground: float = (h[0] + h[1]) / 2 if absf(h[0] - h[1]) < 1.6 else maxf(h[0], h[1]) - 0.3
	if p.position.y - ground < 0.25 and fall <= 0.5:
		p.position.y = lerpf(p.position.y, ground, 0.4)
		p.velocity.y = 0
		p.grounded = true
		p.car_tilt = lerpf(p.car_tilt, atan2(h[0] - h[1], k.base) if absf(h[0] - h[1]) < 1.6 else 0.0, 0.25)
	else:
		p.velocity.y = maxf(fall - 17.0 * dt, -30.0)
		p.position.y = maxf(p.position.y + p.velocity.y * dt, ground)
		p.grounded = false

static func _room(p: Pawn, k: Dictionary, yaw: float, off := Vector3.ZERO) -> bool:
	var b := BoxShape3D.new()
	b.size = Vector3(k.w * 2 - 0.10, k.waist - CLEAR, k.l * 2 - 0.10)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = b
	q.collision_mask = 1
	q.transform = Transform3D(Basis.from_euler(Vector3(p.car_tilt, yaw, 0)), p.position + off + Vector3(0, (k.waist + CLEAR) / 2 + 0.2, 0))
	return p.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

# Where someone getting out would stand, or INF
static func way_out(p: Pawn) -> Vector3:
	var k: Dictionary = KINDS[p.arena.cars.list[p.car].kind]
	var b := Basis(Vector3.UP, p.car_yaw)
	for q in [Vector3(-k.w - 0.55, 0, -0.1), Vector3(k.w + 0.55, 0, -0.1), Vector3(-k.w - 0.55, 0, k.l * 0.7), Vector3(k.w + 0.55, 0, k.l * 0.7), Vector3(-k.w - 0.55, 0, -k.l * 0.7), Vector3(k.w + 0.55, 0, -k.l * 0.7), Vector3(0, 0, k.l + 0.6), Vector3(0, 0, -k.l - 0.6)]:
		var at: Vector3 = p.position + b * q
		var mid := p.position + Vector3(0, 1.1, 0)
		if not p.ray(mid, Vector3(at.x, mid.y, at.z)).is_empty(): continue
		var hit := p.ray(Vector3(at.x, mid.y, at.z), at - Vector3(0, 2.5, 0))
		if hit.is_empty(): continue
		var feet: Vector3 = hit.position + Vector3(0, 0.03, 0)
		if p._fits(Pawn.tall, feet): return feet
	var top := p.position + Vector3(0, k.roof + 0.05, 0) # nowhere beside it, or in the water: onto the roof
	if p._fits(Pawn.low_, top): return top
	return Vector3.INF
