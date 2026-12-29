class_name Rules
# Every number the client and server must agree on.
const VERSION := 16
const PORT := 7777
const DT := 1.0 / 60.0
const MAX_PLAYERS := 16
const HALF := 240.0 # map half-size in metres
const GRAVITY := 11.0 # on bullets
enum { JUMP = 1, SPRINT = 2, CROUCH = 4, FIRE = 8, AIM = 16, RELOAD = 32, USE = 64, SWAP = 128, HEAL = 256, FRAG = 512, SMOKE = 1024, DROP = 2048 }
const PICK := 4096 # times 1 to 6: take that weapon in hand
const BOMB := 32768 # times 1 to 5: have that canister ready to throw
const HEFT := 262144 # times 0 to 2: how weighty this robot looks when it moves, see WEIGHTS
const GUARD := 1048576 # shield up
const BUTTONS := 2097151
# Moving is the same for everybody. walk and run: m/s; off: pull away from standing, late: pull near full speed, stop: braking, all m/s2; slide: m/s
const GAIT := {"walk": 4.5, "run": 6.9, "off": 40.0, "late": 14.0, "stop": 32.0, "slide": 8.5}
const WEIGHTS := ["Balanced", "Heavy", "Light"] # only how the body carries it, never how fast it goes
const PAINTS := 14 # see Avatar.PAINTS
const SLOTS := 6 # weapons a robot can carry
# loot numbers below 100 are guns
enum { AMMO = 100, BALM = 101, PLATE = 102, FRAGS = 103, SMOKES = 104, SKIPS = 105, KETTLES = 106, KIT = 107, CORE = 108, GOLD = 109, FIT = 110, HORNETS = 120 } # FIT + n is attachment n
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
	{"name": "Rattler", "dmg": 15, "rpm": 720, "mag": 75, "res": 150, "reload": 3.6, "hip": 3.4, "aim": 1.0, "pellets": 1, "auto": true, "kick": 0.60, "far": 50.0, "speed": 430.0, "big": 0.95},
	{"name": "Hailstorm", "dmg": 9, "rpm": 1200, "mag": 120, "res": 240, "reload": 5.0, "hip": 3.0, "aim": 1.9, "pellets": 1, "auto": true, "kick": 0.30, "far": 30.0, "speed": 380.0, "big": 0.9},
	{"name": "Anvil", "dmg": 30, "rpm": 330, "mag": 20, "res": 80, "reload": 2.6, "hip": 3.4, "aim": 0.45, "pellets": 1, "auto": true, "kick": 1.35, "far": 80.0, "speed": 520.0, "big": 1.15},
	{"name": "Cricket", "dmg": 13, "rpm": 950, "mag": 22, "res": 110, "reload": 1.4, "hip": 2.4, "aim": 1.7, "pellets": 1, "auto": true, "kick": 0.75, "far": 14.0, "speed": 280.0, "big": 0.6},
	{"name": "Tumbler", "dmg": 7, "rpm": 210, "mag": 8, "res": 32, "reload": 3.2, "hip": 4.6, "aim": 3.6, "pellets": 8, "auto": true, "kick": 2.2, "far": 10.0, "speed": 260.0, "big": 1.2},
]
# Things to throw or launch; loot number: see bomb_loot. speed m/s, blast radius m, damage at the middle, bounce, goes off on contact
const BOMBS := [
	{"name": "Frag", "hint": "", "speed": 17.0, "fuse": 2.4, "blast": 7.5, "harm": 115.0, "bounce": 0.42, "touch": false, "most": 4},
	{"name": "Smoke", "hint": "hides you", "speed": 17.0, "fuse": 2.4, "blast": 5.5, "harm": 0.0, "bounce": 0.42, "touch": false, "most": 4},
	{"name": "Skipper", "hint": "long range, bursts on contact", "speed": 31.0, "fuse": 6.0, "blast": 4.6, "harm": 88.0, "bounce": 0.4, "touch": true, "most": 4},
	{"name": "Kettle", "hint": "short range, huge blast", "speed": 11.5, "fuse": 3.2, "blast": 12.0, "harm": 170.0, "bounce": 0.18, "touch": false, "most": 2},
	{"name": "Hornets", "hint": "four small rockets, very long range", "speed": 42.0, "fuse": 8.0, "blast": 3.4, "harm": 30.0, "bounce": 0.0, "touch": true, "most": 3}]
const RACK := 4 # the one that comes out of the back, see Server._racks
const SALVO := 4 # rockets at a time,
const SALVO_GAP := 0.11 # seconds apart
# The shield on the left arm: what it stops before it breaks, how long it then takes to come back, how long until a scratched one mends, and how fast
const SHIELD := 180.0
const SHIELD_LOST := 10.0
const SHIELD_REST := 4.0
const SHIELD_MEND := 18.0
const FINDS := {2: 14, 1: 9, 5: 11, 6: 8, 3: 13, 4: 9, 7: 10, 8: 5, 9: 9, 10: 7, 11: 5} # how often each gun lies about, of 100
const CELL := 45.0 # health from a repair cell; a repair kit restores everything
const CELL_T := 2.2
const KIT_T := 4.0
const SMOKE_R := 5.5
const SMOKE_T := 14.0
const OWN := 67 # numbers in a snapshot before the list of other players
const EACH := 10 # numbers for each of those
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
	return not (bit == SCOPE and (GUNS[g].has("scope") or GUNS[g].pellets > 1))

static func bomb_loot(n: int) -> int: return HORNETS if n == RACK else FRAGS + n
static func bomb_of(t: int) -> int: return RACK if t == HORNETS else (t - FRAGS if t >= FRAGS and t < FRAGS + RACK else -1)

static func loot_name(t: int) -> String:
	if t < 100: return GUNS[t].name + ("  (%dx scope)" % int(GUNS[t].scope[0]) if GUNS[t].has("scope") else "")
	if t >= FIT and t < FIT + 4: return FITS[t - FIT]
	var n := bomb_of(t)
	if n >= 0: return BOMBS[n].name + (": " + BOMBS[n].hint if BOMBS[n].hint != "" else "")
	return {AMMO: "Ammunition", BALM: "Repair cell  +%d health" % int(CELL), KIT: "Repair kit  full health", PLATE: "Armour  +50", CORE: "Salvage core", GOLD: "Golden plating  armour to 150"}.get(t, "")

# One step of a thrown canister: position and velocity after dt, bouncing off the world, and whether it went off on contact.
static func lob(p: Pawn, at: Vector3, vel: Vector3, dt: float, kind: int) -> Array:
	vel.y -= 15.0 * dt
	var to := at + vel * dt
	var hit := p.ray(at, to + vel.normalized() * 0.09)
	if hit.is_empty(): return [to, vel, false]
	if BOMBS[kind].touch: return [hit.position + hit.normal * 0.1, Vector3.ZERO, true]
	var n: Vector3 = hit.normal
	vel = vel.bounce(n) * BOMBS[kind].bounce
	if n.y > 0.7 and vel.length() < 1.2: vel = Vector3.ZERO
	return [hit.position + n * 0.1, vel, false]

# Where a throw starts and how fast, for the server, the thrower's screen and the aiming arc alike.
static func throw_from(p: Pawn, kind := 0) -> Vector3:
	var hand := p.eye() + Basis(Vector3.UP, p.yaw) * Vector3(-0.25, 0.1, -0.2)
	if kind != RACK: return hand
	var rack := p.eye() + Basis(Vector3.UP, p.yaw) * Vector3(0, 0.35, 0.22) # from the back, over its own head
	return rack if p.ray(p.eye(), rack + Vector3(0, 0.12, 0)).is_empty() else hand
static func throw_speed(p: Pawn, kind: int) -> Vector3: return forward(p.yaw, clampf(p.pitch + 0.22, -1.2, 1.3)) * BOMBS[kind].speed + p.velocity * 0.5

const SEA := 0.0 # still water around the island

static func forward(yaw: float, pitch: float) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
