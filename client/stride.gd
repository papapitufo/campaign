class_name Stride
extends RefCounted
# A heavy walk and run. Feet are nailed to the spot they land on until they lift again; the body sinks onto each step and
# has to be pushed back up; everything above follows a moment late. Works in studio metres in the avatar's own frame (faces -Z).
var at: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO] # where each foot is, in the world (metres / SCALE)
var from: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var turned: Array[float] = [0.0, 0.0] # which way each foot points in the world
var turned_from: Array[float] = [0.0, 0.0]
var up: Array[float] = [-1.0, -1.0] # how far through its swing, -1 on the ground
var alone: Array[bool] = [false, false] # a single step, not part of walking
var u := 0.0 # through the stride: the left foot lands at 0, the right one at a half
var root := Vector3.ZERO
var going := false
var goal: Array[Vector3] = [Vector3.INF, Vector3.INF] # where a foot in the air will land; eased, so a sharp turn bends the step instead of snapping it
# springs: [value, speed]
var sink := Vector2.ZERO # pelvis under load, metres
var bow := Vector2.ZERO # chest thrown forward by each step, radians
var tote := Vector2.ZERO # the gun, later still
var side := 0.0 # which leg carries the weight: -1 left, 1 right
var steps_a_second := 0.0
# results
var ankle: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var pitch: Array[float] = [0.0, 0.0]
var yaw: Array[float] = [0.0, 0.0]
var fell := 0.0 # force of a footfall this frame

static func spring(s: Vector2, stiff: float, damp: float, dt: float) -> Vector2:
	var n := maxi(1, ceili(dt / 0.009))
	var h := dt / n
	for i in n:
		s.y += (-stiff * stiff * s.x - 2.0 * damp * stiff * s.y) * h
		s.x += s.y * h
	return s

func _rest(i: int, width: float, low: float) -> Vector3: return Vector3((-1.0 if i == 0 else 1.0) * width, 0, (-0.10 if i == 0 else 0.11) * (1.0 + low))

func plant(facing: float, width: float) -> void: # both feet down where they belong
	for i in 2:
		at[i] = root + Basis(Vector3.UP, facing) * _rest(i, width, 0.0)
		turned[i] = facing
		up[i] = -1.0
		alone[i] = false

# vel: in the world, already divided by SCALE like everything here. bulk: 0 balanced, 1 heavy
func advance(vel: Vector3, facing: float, bulk: float, width: float, low: float, dt: float) -> void:
	fell = 0.0
	var pace := Vector2(vel.x, vel.z).length()
	root += Vector3(vel.x, 0, vel.z) * dt
	var way := Vector3(vel.x, 0, vel.z) / maxf(pace, 0.6)
	var b := Basis(Vector3.UP, facing)
	# short, quick, planted steps: the faster it goes the longer they get, but never longer than the legs can carry it
	steps_a_second = lerpf(1.55 + 0.275 * pace + 0.25 * smoothstep(0.6, 2.0, pace) * (1.0 - smoothstep(3.6, 5.1, pace)), 1.45 + 0.36 * pace, bulk)
	var long := pace / steps_a_second # one step
	var reach := clampf(long * 0.56, 0.0, lerpf(lerpf(0.42, 0.50, smoothstep(2.5, 4.5, pace)), 0.54, bulk) * (1.0 - 0.35 * low))
	var stand := clampf(reach / maxf(long, 0.01), 0.20, 0.60) # share of the stride each foot is on the ground
	stand = lerpf(0.58, stand, smoothstep(2.0, 3.6, pace)) # walking: always a foot down, and both for a moment
	var moving := pace > (0.35 if going else 0.55)
	if moving and not going: # the foot further back pushes off first
		var back := 0 if (at[0] - at[1]).dot(way) < 0 else 1
		u = fposmod(stand - 0.5 * back, 1.0)
	going = moving
	if moving: u = fposmod(u + dt * steps_a_second * 0.5, 1.0)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var p := fposmod(u + 0.5 * i, 1.0)
		var beside := b * Vector3(s * width * lerpf(1.0, 0.62, smoothstep(1.0, 5.0, pace)), 0, 0)
		if moving and not alone[i]:
			if p < stand:
				if up[i] >= 0.0: # should be down by now; caught in the air by a change of pace it still finishes its step
					up[i] += dt * 3.6
					if up[i] >= 0.94: _down(i, pace, bulk)
			else:
				if up[i] < 0.0: _lift(i)
				up[i] = clampf((p - stand) / (1.0 - stand), up[i], up[i] + dt * 3.6) # never jumps, never goes back
		elif up[i] >= 0.0: # finish a step that was under way
			up[i] += dt * 4.2 * (1.0 - 0.2 * bulk)
			if up[i] >= 1.0: _down(i, maxf(pace, 0.8), bulk)
		var home := root + b * _rest(i, width, low)
		if not moving and up[i] < 0.0 and up[1 - i] < 0.0 and (at[i].distance_to(home) > 0.17 or absf(angle_difference(turned[i], facing)) > 0.55):
			_lift(i)
			alone[i] = true
			up[i] = 0.0
		if up[i] >= 0.0: # on its way to where the body will be
			var w := clampf(up[i], 0, 1)
			var left := (1.0 - w) * (1.0 - stand) / maxf(steps_a_second * 0.5, 0.1)
			var to := home if not moving else root + Vector3(vel.x, 0, vel.z) * left + way * reach + beside
			var e := smoothstep(0.0, 1.0, pow(w, 0.86))
			goal[i] = goal[i].lerp(to, 1 - exp(-dt * 13)) if goal[i].is_finite() else to
			at[i] = from[i].lerp(goal[i], e)
			turned[i] = lerp_angle(turned_from[i], facing, e)
			var high := lerpf(0.085, 0.40 - 0.10 * bulk, smoothstep(0.8, 5.5, pace)) * (1.0 - 0.45 * low)
			at[i].y = high * sin(PI * pow(w, 0.95 + 0.30 * bulk)) # the heel comes up behind first; a heavy one goes up slowly, down hard
			pitch[i] = lerpf(-1.05 + 0.30 * bulk, 0.26, smoothstep(0.05, 0.75, w)) * smoothstep(0.4, 2.6, pace) * (1.0 - smoothstep(0.88, 1.0, w) * 0.5)
		else:
			at[i].y = 0.0
			var hang := at[i] - root # dragged only if the leg cannot reach
			hang.y = 0
			if hang.length() > 0.80: at[i] = root + hang.normalized() * 0.80
			var q := p / stand if moving else 0.4
			var roll := smoothstep(0.62, 1.0, q) if moving else 0.0
			at[i].y = roll * 0.085 * smoothstep(0.4, 1.6, pace) # onto the toes
			pitch[i] = lerpf(lerpf(0.26, 0.15, smoothstep(2.5, 4.5, pace)) * smoothstep(0.4, 1.6, pace), 0.0, smoothstep(0.0, 0.20, q)) - roll * 0.62 * smoothstep(0.4, 1.8, pace) # heel first
		ankle[i] = b.inverse() * (at[i] - root)
		yaw[i] = angle_difference(facing, turned[i])
	var load := float(up[1] < 0.0) - float(up[0] < 0.0)
	side = lerpf(side, load, 1 - exp(-dt * 13))
	sink = spring(sink, 18.0 - 2.0 * bulk, 0.58 - 0.14 * bulk, dt)
	bow = spring(bow, 14.0 - 2.0 * bulk, 0.60 - 0.18 * bulk, dt)
	tote = spring(tote, 12.0 - 1.5 * bulk, 0.55 - 0.17 * bulk, dt)

func _lift(i: int) -> void:
	from[i] = at[i]
	goal[i] = Vector3.INF
	turned_from[i] = turned[i]
	up[i] = 0.0

func _down(i: int, pace: float, bulk: float) -> void:
	at[i].y = 0.0
	up[i] = -1.0
	alone[i] = false
	fell = lerpf(0.25, 1.0, smoothstep(0.8, 6.0, pace)) * lerpf(0.60, 1.05, bulk)
	sink.y = minf(sink.y, 0.0) - 2.9 * fell
	bow.y -= 1.4 * fell
	tote.y -= 1.9 * fell
