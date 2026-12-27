class_name Hud
extends Control
# Draws everything on screen from the fields the game sets each frame.
var g: Node
var map := TextureRect.new()
var over := Control.new()
var lens := ColorRect.new()
var feed: Array = [] # [text, time left]
var marker := 0.0
var marker_head := false
var hurt := 0.0
var hurt_from := Vector3.ZERO
var banner := ""
var banner_left := 0.0
var icons := Icons.new()
var news: Array = [] # what was just picked up: [text, colour, time left]
var report: Array = [] # [place, players, kills, damage, shots, hits, seconds]
const INK := Color(0.98, 0.94, 0.85)
const GOLD := Color(1.0, 0.72, 0.28)
const SEA := Color(0.35, 0.80, 0.85)
const HOT := Color(1.0, 0.42, 0.18)

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	map.mouse_filter = MOUSE_FILTER_IGNORE
	map.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map.material = ShaderMaterial.new()
	map.material.shader = load("res://world/shaders/minimap.gdshader")
	lens.material = ShaderMaterial.new()
	lens.material.shader = load("res://world/shaders/scope.gdshader")
	lens.mouse_filter = MOUSE_FILTER_IGNORE
	lens.show_behind_parent = true
	lens.visible = false
	add_child(lens)
	add_child(map)
	add_child(icons)
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_map)
	over.clip_contents = true
	add_child(over)

const LEAF := Color(0.35, 1.0, 0.5)
func got(type: int) -> void:
	var c: Color = LEAF if type in [Rules.BALM, Rules.KIT] else (SEA if type == Rules.PLATE else (GOLD if type == Rules.CORE else INK))
	var t := Rules.loot_name(type)
	if type == Rules.CORE: t = "Salvage: ammunition and +25 armour"
	news.append(["+  " + t, c, 2.6])
	if news.size() > 4: news.pop_front()

func say(t: String, secs := 3.0) -> void:
	banner = t
	banner_left = secs

func _process(dt: float) -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	lens.size = size
	lens.material.set_shader_parameter("size", size)
	lens.visible = g.scoped
	marker = maxf(0, marker - dt * 4)
	hurt = maxf(0, hurt - dt * 1.4)
	banner_left -= dt
	for f in feed: f[1] -= dt
	feed = feed.filter(func(f): return f[1] > 0)
	for f in news: f[2] -= dt
	news = news.filter(func(f): return f[2] > 0)
	map.size = Vector2(270, 270)
	map.position = Vector2(size.x - 300, 30)
	over.position = map.position
	over.size = map.size
	map.visible = g.scenery != null
	if g.scenery:
		map.texture = g.scenery.map_image
		map.material.set_shader_parameter("painted", 1.0 if g.scenery.town else 0.0)
		var r: Vector3 = g.zone.ring(g.now)
		map.material.set_shader_parameter("ring", Vector3(r.x + Rules.HALF, r.y + Rules.HALF, r.z) / (Rules.HALF * 2))
	over.queue_redraw()
	queue_redraw()

func text(at: Vector2, s: String, px: int, c := INK, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	var f := ThemeDB.fallback_font
	draw_string_outline(f, at, s, align, w, px, 7, Color(0, 0, 0, 0.55))
	draw_string(f, at, s, align, w, px, c)

func _draw_map() -> void:
	if g.scenery == null: return
	var c := func(p: Vector3) -> Vector2: return Vector2(p.x + Rules.HALF, p.z + Rules.HALF) / (Rules.HALF * 2) * over.size
	var at: Vector2 = c.call(g.focus_pos())
	var f := Vector2(-sin(g.yaw), -cos(g.yaw))
	var s := Vector2(-f.y, f.x)
	over.draw_colored_polygon(PackedVector2Array([at + f * 11, at - f * 6 + s * 7, at - f * 6 - s * 7]), GOLD)
	var px: float = over.size.x / (Rules.HALF * 2)
	var r0: Vector3 = g.zone.ring(g.now)
	var r1: Vector3 = g.zone.next_ring(g.now)
	if r1.z > 0: over.draw_arc(c.call(Vector3(r1.x, 0, r1.y)), r1.z * px, 0, TAU, 64, INK, 2, true)
	if r0.z > 0: over.draw_arc(c.call(Vector3(r0.x, 0, r0.y)), r0.z * px, 0, TAU, 96, HOT, 3, true)
	if Vector2(g.focus_pos().x - r1.x, g.focus_pos().z - r1.y).length() > r1.z: over.draw_dashed_line(at, c.call(Vector3(r1.x, 0, r1.y)), Color(INK, 0.7), 2, 6)
	for k in g.loot: # repair cells and kits close by, and what beaten robots left
		var l: Dictionary = g.loot[k]
		if l.type != Rules.BALM and l.type != Rules.KIT and l.type != Rules.CORE: continue
		if l.type != Rules.CORE and l.node.position.distance_to(g.focus_pos()) > 70: continue
		if l.type == Rules.CORE and l.node.position.distance_to(g.focus_pos()) > 120: continue
		var p: Vector2 = c.call(l.node.position)
		if l.type == Rules.CORE: over.draw_circle(p, 3.0, GOLD)
		else:
			over.draw_rect(Rect2(p - Vector2(4, 1.5), Vector2(8, 3)), LEAF)
			over.draw_rect(Rect2(p - Vector2(1.5, 4), Vector2(3, 8)), LEAF)
	over.draw_rect(Rect2(Vector2.ZERO, over.size), Color(0, 0, 0, 0.6), false, 3)

func _draw() -> void:
	if g.scenery == null: return
	var mid := size / 2
	var o: Dictionary = g.own
	var st: Array = g.zone.status(g.now)
	var line := "FRONT CLOSING  %ds" % ceili(st[1]) if st[2] else "Front moves in %ds" % ceili(st[1])
	if g.now < 0: line = "Waiting for players" if g.now < -5.9 else "Drop in %d" % ceili(-g.now)
	text(Vector2(size.x - 300, 335), line, 25, INK if not st[2] else HOT)
	if g.burn > 0 and g.own.get("alive", false):
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.18, 0.03, 0.16 + 0.05 * sin(g.now * 9.0)))
		text(Vector2(0, size.y * 0.17), "Behind the Front: get back inside, %d m" % ceili(g.burn), 34, HOT, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	text(Vector2(size.x - 300, 366), "%d alive    %d kills" % [g.alive_count, o.get("kills", 0)], 25)
	var y := 412.0
	for f in feed:
		text(Vector2(size.x - 560, y), f[0], 21, Color(INK, clampf(f[1], 0, 1)), HORIZONTAL_ALIGNMENT_RIGHT, 530)
		y += 28
	if banner_left > 0 and report.is_empty(): text(Vector2(0, size.y * 0.24), banner, 50, Color(GOLD, clampf(banner_left, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if hurt > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.6, 0.02, 0.0, hurt * 0.22))
		var d: Vector3 = hurt_from - g.focus_pos()
		if d.length() > 1:
			var a: float = atan2(d.x, -d.z) + g.yaw
			draw_arc(mid, 150, a - PI / 2 - 0.3, a - PI / 2 + 0.3, 16, Color(1, 0.2, 0.1, hurt), 9)
	if not report.is_empty(): _report()
	if not o.get("alive", false):
		if g.now > 0: text(Vector2(0, size.y - 90), "Watching %s" % g.watch_name(), 30, INK, HORIZONTAL_ALIGNMENT_CENTER, size.x)
		return
	_marks(o)
	if g.scoped:
		var r := size.y * 0.455
		text(mid + Vector2(r * 0.40, r * 0.52), "%dx%s" % [int(g.power), ("   right stick click" if g.controls.using_pad else "   V") if o.stat.get("scope", []).size() > 1 else ""], 22)
		text(mid + Vector2(r * 0.40, r * 0.52 + 30), "%d m" % roundi(g.reach) if g.reach > 0 else "-- m", 26)
	elif not g.pawn.busy():
		var gap: float = 5.0 + g.bloom * 9.0
		var c := GOLD if g.on_target else INK
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: draw_line(mid + d * gap, mid + d * (gap + 11), c, 3)
		draw_circle(mid, 2, c)
	if marker > 0:
		var c := Color(1, 0.25, 0.15, marker) if marker_head else Color(1, 1, 1, marker)
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(mid + d * 11, mid + d * 24, c, 4)
	var x0 := mid.x - 230
	draw_rect(Rect2(x0 - 4, size.y - 74, 468, 30), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(x0, size.y - 70, 460 * o.hp / 100.0, 22), INK if o.hp > 35 else Color(1, 0.3, 0.2))
	draw_rect(Rect2(x0, size.y - 88, 460 * o.armor / 100.0, 9), SEA)
	text(Vector2(x0, size.y - 53), "%d" % ceili(o.hp), 19, Color(0.05, 0.06, 0.07) if o.hp > 35 else INK, HORIZONTAL_ALIGNMENT_CENTER, 460)
	if o.heal_left > 0:
		var whole: float = Rules.CELL_T if o.heal_left <= Rules.CELL_T and not mending_kit else Rules.KIT_T
		if o.heal_left > Rules.CELL_T: mending_kit = true
		draw_rect(Rect2(x0, size.y - 70, 460 * clampf(1.0 - o.heal_left / whole, 0, 1), 22), Color(LEAF, 0.55))
		text(Vector2(0, size.y - 104), "Repairing  %.1f" % o.heal_left, 24, LEAF, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	else: mending_kit = false
	_pouch(o)
	_belt(o)
	var gun: Dictionary = o.stat
	text(Vector2(size.x - 420, size.y - 166), gun.name, 29, INK, HORIZONTAL_ALIGNMENT_RIGHT, 390)
	text(Vector2(size.x - 420, size.y - 116), "%d / %d" % [g.shown_mag(), o.res], 48, GOLD if g.shown_mag() > 0 else Color(1, 0.3, 0.2), HORIZONTAL_ALIGNMENT_RIGHT, 390)
	var fitted := []
	for k in 4: if int(o.fits) & (1 << k): fitted.append(Rules.FITS[k])
	if not fitted.is_empty(): text(Vector2(size.x - 620, size.y - 204), "  +  ".join(fitted), 20, Color(0.85, 0.72, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 590)
	var pad: bool = g.controls.using_pad
	var tip := ""
	var tint := INK
	if g.controls.wheel:
		_wheel(o)
		return
	if g.pawn.car >= 0:
		_dash(o)
		tip = "[%s]  Get out" % ("X" if pad else "E") if absf(g.arena.cars.list[g.pawn.car].speed) < 6.0 else ""
	elif g.pawn.gliding: tip = "Left stick turns.  Right stick: look down to dive, up to float" if pad else "A and D turn.  Look down to dive, up to float"
	elif g.controls.winding >= 0: tip = "%s%s.   Release to throw,  [%s] put away" % [Rules.BOMBS[g.controls.winding].name, ": " + Rules.BOMBS[g.controls.winding].hint if Rules.BOMBS[g.controls.winding].hint != "" else "", "B" if pad else "C"]
	elif g.near_door >= 0: tip = "[%s]  %s" % ["X" if pad else "E", "Open the door" if g.arena.doors[g.near_door].state == 0 else "Close the door"]
	elif g.near_gun > 0 and g.loot.has(g.near_gun): tip = "[%s]  %s" % ["X" if pad else "E", _take_text(o, g.loot[g.near_gun].type)]
	elif g.near_car >= 0: tip = "[%s]  Drive the %s" % ["X" if pad else "E", Cars.KINDS[g.arena.cars.list[g.near_car].kind].name]
	elif o.reload_left > 0: tip = "Reloading"
	elif o.hp < 75 and o.balms + o.kits > 0 and o.heal_left <= 0:
		tip = "[%s]  Repair yourself" % ("D-pad up" if pad else "H")
		tint = LEAF
	elif o.hp < 75 and o.heal_left <= 0 and not g.cure.is_empty():
		tip = "No repair cells left. Follow the green cross, %d m" % roundi(g.cure.far)
		tint = LEAF
	elif g.can_climb != "": tip = "[%s]  %s" % ["A" if pad else "Space", g.can_climb]
	text(Vector2(0, mid.y + 150 if g.pawn.car < 0 else size.y - 232), tip, 28, tint, HORIZONTAL_ALIGNMENT_CENTER, size.x)

var mending_kit := false

func _take_text(o: Dictionary, t: int) -> String:
	var n := Rules.loot_name(t)
	if o.guns.has(t): return "Take %s: ammunition and parts for yours" % Rules.GUNS[t].name
	if o.guns.has(-1): return "Take " + n
	return "Swap your %s for %s" % [o.stat.name, n]

func _card(r: Rect2, on: bool, faint := false) -> void:
	draw_rect(r, Color(0.02, 0.05, 0.06, 0.72 if on else (0.30 if faint else 0.52)))
	if on: draw_rect(r, GOLD, false, 3)

func _pic(id: int, r: Rect2, c := Color.WHITE) -> void: # fitted into the box, keeping its shape
	if not icons.made.has(id): return
	var t: Texture2D = icons.made[id]
	var k := minf(r.size.x / t.get_width(), r.size.y / t.get_height())
	var s := Vector2(t.get_size()) * k
	draw_texture_rect(t, Rect2(r.position + (r.size - s) / 2, s), false, c)

# Bottom right: the six weapons
func _belt(o: Dictionary) -> void:
	var w := 98.0
	for k in Rules.SLOTS:
		var r := Rect2(size.x - 30 - (Rules.SLOTS - k) * w, size.y - 82, w - 6, 54)
		var s: Array = o.slots[k]
		_card(r, k == o.slot, s[0] < 0)
		if s[0] >= 0:
			_pic(s[0], r.grow(-4), Color.WHITE if s[1] + s[2] > 0 else Color(1, 0.4, 0.3, 0.7))
		text(r.position + Vector2(5, 15), str(k + 1), 14, Color(INK, 0.8 if s[0] >= 0 else 0.35))

# Bottom left: what heals, and what can be thrown
func _pouch(o: Dictionary) -> void:
	var at := Vector2(30, size.y - 104)
	var pad: bool = g.controls.using_pad
	var items := [[Rules.BALM, o.balms, false], [Rules.KIT, o.kits, false]]
	for k in 4: items.append([Rules.FRAGS + k, o.bombs[k], k == o.bomb and o.bombs[k] > 0])
	for i in items.size():
		var r := Rect2(at + Vector2(i * 78 + (18 if i > 1 else 0), 0), Vector2(72, 76))
		_card(r, items[i][2], items[i][1] == 0)
		_pic(items[i][0], Rect2(r.position + Vector2(6, 3), Vector2(60, 60)), Color.WHITE if items[i][1] > 0 else Color(1, 1, 1, 0.22))
		text(r.position + Vector2(0, 70), "%d" % items[i][1], 20, INK if items[i][1] > 0 else Color(INK, 0.35), HORIZONTAL_ALIGNMENT_RIGHT, 66)
	text(at + Vector2(0, -10), "Repair  %s" % ("D-pad up" if pad else "H"), 17, LEAF if o.balms + o.kits > 0 else Color(INK, 0.5))
	if o.bombs.max() > 0: text(at + Vector2(174, -10), "Throw  %s     Next  %s" % (["RB", "D-pad down"] if pad else ["G", "T"]), 17, Color(INK, 0.85))
	var y := at.y - 44
	for k in range(news.size() - 1, -1, -1):
		text(Vector2(30, y), news[k][0], 23, Color(news[k][1], clampf(news[k][2], 0, 1)))
		y -= 30

# Names over things lying close by, and a cross over the nearest repair item when it is needed
func _marks(o: Dictionary) -> void:
	var cam: Camera3D = g.cam
	var me: Vector3 = g.pawn.position
	if g.pawn.car < 0 and not g.scoped:
		var used: Array[Vector2] = [] # names of things in a heap go one above the other
		for k in g.loot:
			var l: Dictionary = g.loot[k]
			var at: Vector3 = l.node.position + Vector3(0, 0.75, 0)
			var d := me.distance_to(at)
			if d > 7.0 or cam.is_position_behind(at): continue
			var heals: bool = l.type == Rules.BALM or l.type == Rules.KIT
			var p := cam.unproject_position(at)
			for q in 8: for u in used: if absf(u.x - p.x) < 200 and absf(u.y - p.y) < 21: p.y = u.y - 21
			used.append(p)
			text(p - Vector2(150, 0), Rules.loot_name(l.type).get_slice(":", 0), 18, Color(LEAF if heals else (GOLD if l.type == Rules.CORE else INK), clampf((7.0 - d) * 0.8, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, 300)
	if o.hp < 75 and o.balms + o.kits == 0 and not g.cure.is_empty():
		var at: Vector3 = g.cure.at + Vector3(0, 1.4, 0)
		var p := cam.unproject_position(at)
		var mid := size / 2
		if cam.is_position_behind(at): p = mid + (mid - p).normalized() * size.length()
		var edge := Rect2(Vector2(70, 110), size - Vector2(140, 330))
		if not edge.has_point(p): # off screen: pinned to the edge, on the side to turn to
			var dir := (p - mid).normalized()
			var k := minf(edge.size.x / 2 / maxf(absf(dir.x), 0.001), edge.size.y / 2 / maxf(absf(dir.y), 0.001))
			p = edge.get_center() + dir * k
		draw_circle(p, 22, Color(0.02, 0.08, 0.05, 0.6))
		draw_rect(Rect2(p - Vector2(13, 4.5), Vector2(26, 9)), LEAF)
		draw_rect(Rect2(p - Vector2(4.5, 13), Vector2(9, 26)), LEAF)
		text(p + Vector2(-60, 44), "%d m" % roundi(me.distance_to(g.cure.at)), 19, LEAF, HORIZONTAL_ALIGNMENT_CENTER, 120)

# Hold to choose: six weapons round the middle, canisters underneath
func _wheel(o: Dictionary) -> void:
	var mid := size / 2 - Vector2(0, 20)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0.02, 0.03, 0.30))
	var pad: bool = g.controls.using_pad and not g.controls.wheel_by_key
	draw_circle(mid, 114, Color(0.02, 0.05, 0.06, 0.88))
	for k in Rules.SLOTS:
		var a := k * TAU / Rules.SLOTS - PI / 2
		var half := TAU / Rules.SLOTS / 2 - 0.02
		var on: bool = k == g.controls.wheel_at
		var s: Array = o.slots[k]
		var ring := PackedVector2Array()
		var outer := 312.0 if on else 300.0
		for i in 17: ring.append(mid + Vector2.from_angle(a - half + i * half / 8) * outer)
		for i in 17: ring.append(mid + Vector2.from_angle(a + half - i * half / 8) * 118.0)
		draw_colored_polygon(ring, Color(0.30, 0.20, 0.05, 0.86) if on else Color(0.02, 0.06, 0.07, 0.86 if s[0] >= 0 else 0.5))
		if on: draw_polyline(ring, GOLD, 3, true)
		var c := mid + Vector2.from_angle(a) * 212.0
		if s[0] < 0:
			text(c - Vector2(60, -8), "empty", 19, Color(INK, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 120)
			continue
		_pic(s[0], Rect2(c - Vector2(68, 46), Vector2(136, 56)))
		text(c + Vector2(-80, 30), Rules.GUNS[s[0]].name, 21, GOLD if on else INK, HORIZONTAL_ALIGNMENT_CENTER, 160)
		text(c + Vector2(-80, 52), "%d / %d" % [s[1], s[2]], 17, Color(INK, 0.8) if s[1] + s[2] > 0 else HOT, HORIZONTAL_ALIGNMENT_CENTER, 160)
	var at: int = g.controls.wheel_at
	if at >= 0 and o.slots[at][0] >= 0:
		var s: Array = o.slots[at]
		var gun: Dictionary = Rules.tuned(s[0], s[3])
		var rows := ["Damage %d%s" % [gun.dmg, " x%d" % gun.pellets if gun.pellets > 1 else ""], "%d a minute" % gun.rpm, "Best to %d m" % gun.far]
		for k in 4: if s[3] & (1 << k): rows.append(Rules.FITS[k])
		for i in rows.size(): text(mid + Vector2(-110, 14 + (i - rows.size() / 2.0) * 23), rows[i], 18, INK if i < 3 else Color(0.85, 0.72, 1.0), HORIZONTAL_ALIGNMENT_CENTER, 220)
	text(Vector2(0, mid.y + 352), "Point with the right stick, let go to take it.   [X] drop it" if pad else "Point with the mouse, let go to take it.   [X] drop it", 23, INK, HORIZONTAL_ALIGNMENT_CENTER, size.x)

func _dash(_o: Dictionary) -> void:
	var c: Dictionary = g.arena.cars.list[g.pawn.car]
	var at := Vector2(size.x / 2, size.y - 128)
	text(at - Vector2(150, 0), "%d km/h" % roundi(absf(c.speed) * 3.6), 44, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 300)
	var left: float = _o.car_hp
	draw_rect(Rect2(at + Vector2(-120, 14), Vector2(240, 10)), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(at + Vector2(-120, 14), Vector2(240 * left, 10)), INK if left > 0.4 else HOT)
	if left < 0.35: text(at - Vector2(300, 60), "It is about to blow. Get out!", 30, HOT, HORIZONTAL_ALIGNMENT_CENTER, 600)

func _report() -> void:
	var r := report
	var w := 430.0 # top left, so the fight stays in view
	var at := Vector2(30, 30)
	var lines := banner if banner_left > 0 else ""
	draw_rect(Rect2(at, Vector2(w, 252 + (40 if lines != "" else 0))), Color(0.02, 0.05, 0.06, 0.72))
	draw_rect(Rect2(at, Vector2(5, 252 + (40 if lines != "" else 0))), GOLD)
	if lines != "": text(at + Vector2(24, 270), lines, 25, GOLD)
	text(at + Vector2(24, 58), "#%d" % r[0], 50, GOLD)
	text(at + Vector2(24, 58), "of %d" % r[1], 23, INK, HORIZONTAL_ALIGNMENT_RIGHT, w - 48)
	var rows := [["Robots destroyed", str(r[2])], ["Damage dealt", str(r[3])], ["Accuracy", "%d%%  (%d of %d shots)" % [roundi(100.0 * r[5] / maxi(r[4], 1)), r[5], r[4]]], ["Survived", "%d:%02d" % [int(r[6]) / 60, int(r[6]) % 60]]]
	for i in rows.size():
		text(at + Vector2(24, 104 + i * 36), rows[i][0], 21, Color(INK, 0.75))
		text(at + Vector2(24, 104 + i * 36), rows[i][1], 21, INK, HORIZONTAL_ALIGNMENT_RIGHT, w - 48)
