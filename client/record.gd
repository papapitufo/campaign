class_name Record
extends RefCounted
# What this player has done, kept on this computer, and the paints that come with it. Only looks: nothing here makes anybody stronger.
const FILE := "user://record.cfg"
const KEYS := ["matches", "wins", "podium", "outs", "dealt", "gold", "best", "time"]
# Paints beyond the first six: what has to reach how much, and how that is said
const NEEDS := {6: ["matches", 3, "Play 3 matches"], 7: ["outs", 10, "Beat 10 robots"], 8: ["podium", 3, "Finish in the top 3 three times"], 9: ["matches", 10, "Play 10 matches"],
	10: ["dealt", 2500, "Deal 2,500 damage"], 11: ["wins", 1, "Win a match"], 12: ["gold", 3, "Pick up 3 golden platings"], 13: ["wins", 5, "Win 5 matches"]}
var n := {}
var file := FILE

func _init(where := FILE) -> void:
	file = where
	var c := ConfigFile.new()
	c.load(file)
	for k in KEYS: n[k] = maxi(0, int(c.get_value("record", k, 0)))

func save() -> void:
	var c := ConfigFile.new()
	for k in KEYS: c.set_value("record", k, n[k])
	c.save(file)

func has(paint: int) -> bool: return not NEEDS.has(paint) or n[NEEDS[paint][0]] >= NEEDS[paint][1]

func need(paint: int) -> String:
	var q: Array = NEEDS[paint]
	return "%s  (%d of %d)" % [q[2], mini(n[q[0]], q[1]), q[1]]

# One finished match: [place, players, robots beaten, damage, shots, hits, seconds]. Returns the paints it earned.
func add(r: Array) -> Array:
	var had := NEEDS.keys().filter(has)
	n.matches += 1
	n.wins += int(r[0] == 1)
	n.podium += int(r[0] <= 3)
	n.outs += int(r[2])
	n.dealt += int(r[3])
	n.time += int(r[6])
	n.best = r[0] if n.best == 0 else mini(n.best, r[0])
	save()
	return NEEDS.keys().filter(func(p): return has(p) and not had.has(p))

func gilded() -> Array:
	var had := NEEDS.keys().filter(has)
	n.gold += 1
	save()
	return NEEDS.keys().filter(func(p): return has(p) and not had.has(p))

# The next paint within reach: the one with the largest share done
func next() -> int:
	var best := -1
	var most := -1.0
	for p in NEEDS:
		if has(p): continue
		var share: float = float(n[NEEDS[p][0]]) / NEEDS[p][1]
		if share > most:
			most = share
			best = p
	return best

func line() -> String:
	if n.matches == 0: return "No matches yet. Your first is waiting."
	return "%d played     %d won     %d robots beaten     best place #%d" % [n.matches, n.wins, n.outs, n.best]
