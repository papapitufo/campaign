# old tide rules
# Every number the client and server must agree on.
const VERSION := 2
const PORT := 7777
const DT := 1.0 / 60.0
const MAX_PLAYERS := 16
const HALF := 240.0 # map half-size in metres
enum { JUMP = 1, SPRINT = 2, CROUCH = 4, FIRE = 8, AIM = 16, RELOAD = 32, USE = 64, SWAP = 128, HEAL = 256 }
enum { AMMO = 100, BALM = 101, PLATE = 102 }
# dmg, rounds per minute, magazine, spare ammo, reload s, hip spread deg, aim spread deg, pellets, automatic, recoil deg, falloff start m
const GUNS := [
	{"name": "Pip", "dmg": 21, "rpm": 330, "mag": 12, "res": 48, "reload": 1.3, "hip": 1.8, "aim": 0.5, "pellets": 1, "auto": false, "kick": 0.9, "far": 35.0},
	{"name": "Scatterbell", "dmg": 11, "rpm": 75, "mag": 5, "res": 20, "reload": 2.2, "hip": 4.2, "aim": 3.0, "pellets": 9, "auto": false, "kick": 3.2, "far": 12.0},
	{"name": "Chatterbox", "dmg": 16, "rpm": 600, "mag": 30, "res": 90, "reload": 2.0, "hip": 2.6, "aim": 0.9, "pellets": 1, "auto": true, "kick": 0.55, "far": 45.0},
	{"name": "Longwave", "dmg": 42, "rpm": 140, "mag": 8, "res": 32, "reload": 2.3, "hip": 3.2, "aim": 0.12, "pellets": 1, "auto": false, "kick": 1.9, "far": 120.0, "scope": [4.0]},
	{"name": "Needle", "dmg": 90, "rpm": 38, "mag": 5, "res": 15, "reload": 2.9, "hip": 5.0, "aim": 0.05, "pellets": 1, "auto": false, "kick": 4.0, "far": 200.0, "scope": [8.0, 4.0]},
]
# [time, sea level]; linear in between. The last step drowns every hill, so a match always ends.
const TIDE := [[0.0, 0.0], [80.0, 0.0], [110.0, 2.6], [150.0, 2.6], [180.0, 5.2], [215.0, 5.2], [240.0, 8.0], [270.0, 8.0], [295.0, 11.0], [320.0, 11.0], [345.0, 14.0], [365.0, 14.0], [395.0, 19.0]]

static func sea(t: float) -> float:
	for i in range(1, TIDE.size()):
		if t < TIDE[i][0]:
			return lerpf(TIDE[i - 1][1], TIDE[i][1], clampf((t - TIDE[i - 1][0]) / (TIDE[i][0] - TIDE[i - 1][0]), 0, 1))
	return TIDE[-1][1]

# [seconds until the next change, is it rising now, level it is heading to]
static func forecast(t: float) -> Array:
	for i in range(1, TIDE.size()):
		if t < TIDE[i][0]:
			var rising: bool = TIDE[i][1] > TIDE[i - 1][1]
			var goal: float = TIDE[i][1] if rising else (TIDE[i + 1][1] if i + 1 < TIDE.size() else TIDE[i][1])
			return [TIDE[i][0] - t, rising, goal]
	return [0.0, false, TIDE[-1][1]]

static func forward(yaw: float, pitch: float) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
