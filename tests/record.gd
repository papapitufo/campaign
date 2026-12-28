extends SceneTree
# The saved record: counts matches, hands out paints once each, survives a restart. Uses a file of its own.
# Run: Godot --headless --path . -s res://tests/record.gd
func _initialize() -> void:
	var f := "user://record_test.cfg"
	DirAccess.remove_absolute(f)
	var bad := 0
	var say := func(what: String, ok: bool) -> int:
		print("%s %s" % ["ok  " if ok else "BAD ", what])
		return 0 if ok else 1
	var r := Record.new(f)
	bad += say.call("starts with the six free paints", range(14).filter(r.has) == [0, 1, 2, 3, 4, 5])
	bad += say.call("every earned paint exists", Record.NEEDS.keys().all(func(p): return p < Avatar.PAINTS.size()) and Avatar.PAINTS.size() == Rules.PAINTS)
	bad += say.call("a lost match earns nothing", r.add([9, 16, 1, 120, 30, 9, 200.0]) == [])
	bad += say.call("a win earns chrome", r.add([1, 16, 4, 420, 80, 30, 540.0]) == [11])
	bad += say.call("the third match earns the taxi", r.add([5, 16, 2, 100, 10, 5, 300.0]) == [6])
	bad += say.call("nothing is earned twice", r.add([1, 16, 0, 0, 0, 0, 300.0]) == [])
	var again := Record.new(f)
	bad += say.call("all of it is there after a restart", again.n == r.n and again.n.wins == 2 and again.n.matches == 4 and again.n.best == 1 and again.has(11))
	for i in 3: again.gilded()
	bad += say.call("three golden platings earn race day", again.has(12))
	bad += say.call("next points at something still locked", not again.has(again.next()))
	DirAccess.remove_absolute(f)
	print("RECORD ", "PASS" if bad == 0 else "FAIL")
	quit(bad)
