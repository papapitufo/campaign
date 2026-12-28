class_name Zone
extends RefCounted
# The Front: a wall that closes in on a random place. A pure function of match seed and time,
# so the server and every client always agree without sending anything.
# [seconds it holds, seconds it closes, radius it closes to, damage per second outside]
const STAGES := [[120.0, 60.0, 145.0, 1.2], [75.0, 48.0, 92.0, 2.5], [58.0, 40.0, 56.0, 4.5], [48.0, 32.0, 31.0, 8.0], [35.0, 26.0, 14.0, 13.0], [26.0, 32.0, 0.0, 22.0]] # ten minutes at most
var rings: Array[Vector3] = [Vector3(0, 0, 262)] # x, z, radius

func _init(sd: int, arena: Arena) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd * 31 + 7
	for s in STAGES:
		var was: Vector3 = rings[-1]
		var pick := Vector3(was.x, was.y, s[2])
		for t in 40: # the next ring lies inside this one, on dry land
			var a := rng.randf() * TAU
			var d: float = sqrt(rng.randf()) * (was.z - s[2]) * (0.55 if rings.size() == 1 else 0.9)
			var c := Vector2(was.x + cos(a) * d, was.y + sin(a) * d)
			if arena.height(c.x, c.y) > 1.2 and (s[2] > 30.0 or arena.open(c.x, c.y)):
				pick = Vector3(c.x, c.y, s[2])
				break
		rings.append(pick)

# [stage, seconds left in this part, closing now?, share closed]
func status(t: float) -> Array:
	t = maxf(t, 0)
	for i in STAGES.size():
		if t < STAGES[i][0]: return [i, STAGES[i][0] - t, false, 0.0]
		t -= STAGES[i][0]
		if t < STAGES[i][1]: return [i, STAGES[i][1] - t, true, t / STAGES[i][1]]
		t -= STAGES[i][1]
	return [STAGES.size() - 1, 0.0, true, 1.0]

func ring(t: float) -> Vector3:
	var s := status(t)
	return rings[s[0]].lerp(rings[s[0] + 1], s[3])

func next_ring(t: float) -> Vector3: return rings[status(t)[0] + 1]

func damage(t: float) -> float: return STAGES[status(t)[0]][3]

# Metres past the wall; negative inside.
func outside(p: Vector3, t: float) -> float:
	var r := ring(t)
	return Vector2(p.x - r.x, p.z - r.y).length() - r.z
