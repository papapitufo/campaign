class_name Parcels
extends RefCounted
# Special deliveries: three times a match a cargo drone drops a crate with the best things in the game, well inside the next
# circle. When and where follow from the match seed alone, like the Front, so the server and every screen agree unasked.
const CALLS := [70.0, 205.0, 330.0] # when everybody is told, seconds into the match
const WAIT := 24.0 # from the call until it lands
const FALL := 11.0 # of which under the parachute
const HIGH := 48.0 # height it is let go at
const LID := 1.1 # whoever stands this close underneath is flattened
var list: Array = [] # {called, lands, at, way}

func _init(sd: int, arena: Arena, zone: Zone) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd * 17 + 3
	for i in CALLS.size():
		var ring := zone.rings[i + 1]
		var at := Vector3.INF
		for t in 900:
			if t == 450: ring = zone.rings[i] # no open ground there: the circle before it
			var a := r.randf() * TAU
			var d := sqrt(r.randf()) * ring.z * 0.8
			var x := ring.x + cos(a) * d
			var z := ring.y + sin(a) * d
			if list.any(func(q): return Vector2(q.at.x - x, q.at.z - z).length() < 30.0) or not _clear(arena, x, z): continue
			at = Vector3(x, arena.height(x, z), z)
			break
		if at.is_finite(): list.append({"called": CALLS[i], "lands": CALLS[i] + WAIT, "at": at, "way": _way(arena, at, r.randf() * TAU)})

# In the city it comes in along the street, not through the towers
static func _way(a: Arena, at: Vector3, any: float) -> float:
	if a.map != 1: return any
	var on_avenue := City.AVENUES.any(func(x): return absf(x - at.x) < 6.5) or absf(City.broadway(at.z) - at.x) < 9.0
	return (0.0 if on_avenue else PI / 2) + (PI if any > PI else 0.0)

# Open sky and level ground
static func _clear(a: Arena, x: float, z: float) -> bool:
	if a.height(x, z) < 1.3: return false
	for q in [[0, 0], [2, 0], [-2, 0], [0, 2], [0, -2]]:
		if not a.open(x + q[0], z + q[1]) or absf(a.height(x + q[0], z + q[1]) - a.height(x, z)) > 0.5: return false
	if a.map == 1:
		if absf(x - City.HIGHLINE) < 5.5 or absf(x - Rail.LINES[1].x) < 8.0 or City.edge(x, z) > 190.0: return false
		for h in a.halls: if absf(x - h[0].origin.x) < h[1] / 2 + 3.0 and absf(z - h[0].origin.z) < h[2] / 2 + 3.0: return false
		for q in a.rail.exits: if Vector2(q.top.x - x, q.top.z - z).length() < 8.0: return false
		return not a.greens.any(func(g): return Vector2(g[0].x - x, g[0].z - z).length() < 3.0)
	for t in a.taken: if Vector2(t.x - x, t.y - z).length() < t.z + 1.5: return false
	return a.houses.all(func(h): return Vector2(h.t.origin.x - x, h.t.origin.z - z).length() > maxf(h.w, h.d) * 0.7 + 2.0)

# The one being talked about at this moment, or {}
func news(t: float) -> Dictionary:
	var out := {}
	for q in list: if t >= q.called and t < q.lands + 60.0: out = q
	return out
