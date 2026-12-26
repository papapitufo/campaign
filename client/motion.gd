class_name Motion
extends Resource
# Human movement for the robots, baked by art/motion/bake.gd from the Universal Animation Library (CC0).
# Every frame: pelvis shift, then turns away from a T-pose, then where knees and ankles are. Already in robot space (faces -Z), in human metres.
enum { PELVIS, CHEST, HEAD, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, FOOT_L, FOOT_R }
const TURNS := 11
const WIDE := 3 + TURNS * 4 + 12 # numbers in a frame
@export var clips := {} # name -> {from, count, secs, speed (m/s it was made for), loop}
@export var data := PackedFloat32Array()

class Pose:
	var shift := Vector3.ZERO
	var turn: Array[Quaternion] = []
	var joint: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO] # knee, ankle left; knee, ankle right
	func _init() -> void:
		for i in TURNS: turn.append(Quaternion.IDENTITY)
	func blend(o: Pose, w: float) -> void:
		if w <= 0.0: return
		shift = shift.lerp(o.shift, w)
		for i in TURNS: turn[i] = turn[i].slerp(o.turn[i], w)
		for i in 4: joint[i] = joint[i].lerp(o.joint[i], w)

# u: 0 to 1 through the clip
func sample(clip: String, u: float, out: Pose) -> void:
	var c: Dictionary = clips[clip]
	var n: int = c.count
	var f := fposmod(u, 1.0) * n if c.loop else clampf(u, 0, 1) * (n - 1)
	var i := int(f)
	var a: int = (c.from + i % n) * WIDE
	var b: int = (c.from + ((i + 1) % n if c.loop else mini(i + 1, n - 1))) * WIDE
	var w := f - i
	out.shift = Vector3(lerpf(data[a], data[b], w), lerpf(data[a + 1], data[b + 1], w), lerpf(data[a + 2], data[b + 2], w))
	for k in TURNS:
		var p := a + 3 + k * 4
		var q := b + 3 + k * 4
		out.turn[k] = Quaternion(data[p], data[p + 1], data[p + 2], data[p + 3]).slerp(Quaternion(data[q], data[q + 1], data[q + 2], data[q + 3]), w)
	for k in 4:
		var p := a + 3 + TURNS * 4 + k * 3
		var q := b + 3 + TURNS * 4 + k * 3
		out.joint[k] = Vector3(lerpf(data[p], data[q], w), lerpf(data[p + 1], data[q + 1], w), lerpf(data[p + 2], data[q + 2], w))
