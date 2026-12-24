class_name Rules
# Every number the client and server must agree on.
const VERSION := 5
const PORT := 7777
const DT := 1.0 / 60.0
const MAX_PLAYERS := 16
const HALF := 240.0 # map half-size in metres
const GRAVITY := 11.0 # on bullets
enum { JUMP = 1, SPRINT = 2, CROUCH = 4, FIRE = 8, AIM = 16, RELOAD = 32, USE = 64, SWAP = 128, HEAL = 256, FRAG = 512, SMOKE = 1024 }
const BUTTONS := 2047
# loot numbers below 100 are guns
enum { AMMO = 100, BALM = 101, PLATE = 102, FRAGS = 103, SMOKES = 104, FIT = 110 } # FIT + n is attachment n
enum { SCOPE = 1, GRIP = 2, LONGMAG = 4, QUIET = 8 } # attachment bits
const FITS := ["4x scope", "Steady grip", "Long magazine", "Silencer"]
# dmg, rounds per minute, magazine, spare ammo, reload s, hip spread deg, aim spread deg, pellets, automatic, recoil deg, falloff start m,
# bullet speed m/s, size of flash and sound
const GUNS := [
	{"name": "Pip", "dmg": 21, "rpm": 330, "mag": 12, "res": 48, "reload": 1.3, "hip": 1.8, "aim": 0.5, "pellets": 1, "auto": false, "kick": 0.9, "far": 35.0, "speed": 270.0, "big": 0.7},
	{"name": "Scatterbell", "dmg": 11, "rpm": 75, "mag": 5, "res": 20, "reload": 2.2, "hip": 4.2, "aim": 3.0, "pellets": 9, "auto": false, "kick": 3.2, "far": 12.0, "speed": 260.0, "big": 1.25},
	{"name": "Chatterbox", "dmg": 16, "rpm": 600, "mag": 30, "res": 90, "reload": 2.0, "hip": 2.6, "aim": 0.9, "pellets": 1, "auto": true, "kick": 0.55, "far": 45.0, "speed": 400.0, "big": 0.8},
	{"name": "Longwave", "dmg": 42, "rpm": 140, "mag": 8, "res": 32, "reload": 2.3, "hip": 3.2, "aim": 0.12, "pellets": 1, "auto": false, "kick": 1.9, "far": 120.0, "speed": 560.0, "big": 1.1, "scope": [4.0]},
	{"name": "Needle", "dmg": 90, "rpm": 38, "mag": 5, "res": 15, "reload": 2.9, "hip": 5.0, "aim": 0.05, "pellets": 1, "auto": false, "kick": 4.0, "far": 200.0, "speed": 700.0, "big": 1.4, "scope": [8.0, 4.0]},
	{"name": "Magpie", "dmg": 12, "rpm": 850, "mag": 28, "res": 112, "reload": 1.6, "hip": 2.0, "aim": 1.3, "pellets": 1, "auto": true, "kick": 0.42, "far": 22.0, "speed": 300.0, "big": 0.65},
	{"name": "Foghorn", "dmg": 19, "rpm": 480, "mag": 60, "res": 120, "reload": 4.2, "hip": 4.0, "aim": 0.8, "pellets": 1, "auto": true, "kick": 0.75, "far": 60.0, "speed": 440.0, "big": 1.05},
]
const FUSE := 2.4
const BLAST := 7.5 # metres
const SMOKE_R := 5.5
const SMOKE_T := 14.0
const OWN := 38 # numbers in a snapshot before the list of other players
static var _tuned := {}

# A gun with its attachments taken into account.
static func tuned(g: int, fits: int) -> Dictionary:
	g = clampi(g, 0, GUNS.size() - 1)
	var k := g + fits * 16
	if not _tuned.has(k):
		var d: Dictionary = GUNS[g].duplicate()
		d.loud = 0.3 if fits & QUIET else 1.0
		if fits & SCOPE and not d.has("scope"):
			d.scope = [4.0, 2.0]
			d.aim *= 0.6
		if fits & GRIP:
			d.kick *= 0.62
			d.hip *= 0.75
		if fits & LONGMAG: d.mag = ceili(d.mag * 1.5)
		_tuned[k] = d
	return _tuned[k]

static func can_fit(g: int, bit: int) -> bool:
	return not (bit == SCOPE and (GUNS[g].has("scope") or g == 1))

# One step of a thrown canister: position and velocity after dt, bouncing off the world.
static func lob(p: Pawn, at: Vector3, vel: Vector3, dt: float) -> Array:
	vel.y -= 15.0 * dt
	var to := at + vel * dt
	var hit := p.ray(at, to + vel.normalized() * 0.09)
	if hit.is_empty(): return [to, vel]
	var n: Vector3 = hit.normal
	vel = vel.bounce(n) * 0.42
	if n.y > 0.7 and vel.length() < 1.2: vel = Vector3.ZERO
	return [hit.position + n * 0.1, vel]

# Where a throw starts and how fast, for the server, the thrower's screen and the aiming arc alike.
static func throw_from(p: Pawn) -> Vector3: return p.eye() + Basis(Vector3.UP, p.yaw) * Vector3(-0.25, 0.1, -0.2)
static func throw_speed(p: Pawn) -> Vector3: return forward(p.yaw, clampf(p.pitch + 0.22, -1.2, 1.3)) * 17.0 + p.velocity * 0.5

const SEA := 0.0 # still water around the island

static func forward(yaw: float, pitch: float) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
