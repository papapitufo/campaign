class_name Hud
extends Control
# Draws everything on screen from the fields the game sets each frame.
var g: Node
var map := TextureRect.new()
var over := Control.new()
var lens := ColorRect.new()
var feed: Array = [] # [text, time left]
var bare := false # for films: sights, scope and hits, nothing else
var marker := 0.0
var marker_head := false
var marker_stopped := false # by a shield
var hurt := 0.0
var hurt_from := Vector3.ZERO
var banner := ""
var banner_left := 0.0
var icons := Icons.new()
var news: Array = [] # what was just picked up: [text, colour, time left]
var report: Array = [] # [place, players, kills, damage, shots, hits, seconds]
var earned: Array = [] # paints won in this match
var record: Record
static var plain: Font = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
static var bold: Font = load("res://assets/fonts/BarlowCondensed-Bold.ttf")
var edge: GradientTexture2D # darkness creeping in from the rim of the screen
var was_hp := 100.0 # the part of the bar just lost drains away behind it
const DIM := Color(0.02, 0.035, 0.045)
const INK := Color(0.98, 0.94, 0.85)
const GOLD := Color(1.0, 0.72, 0.28)
const SEA := Color(0.35, 0.80, 0.85)
const HOT := Color(1.0, 0.42, 0.18)

func _ready() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var g2 := Gradient.new()
	g2.offsets = PackedFloat32Array([0.58, 1.0])
	g2.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1)])
	edge = GradientTexture2D.new()
	edge.gradient = g2
	edge.fill = GradientTexture2D.FILL_RADIAL
	edge.fill_from = Vector2(0.5, 0.5)
	edge.fill_to = Vector2(1.12, 0.5)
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
	var c: Color = LEAF if type in [Rules.BALM, Rules.KIT] else (SEA if type == Rules.PLATE else (GOLD if type in [Rules.CORE, Rules.GOLD] else INK))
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
	map.size = Vector2(250, 250)
	map.position = Vector2(size.x - 282, 32)
	over.position = map.position
	over.size = map.size
	map.visible = g.scenery != null and not bare
	over.visible = not bare
	if g.scenery:
		map.texture = g.scenery.map_image
		map.material.set_shader_parameter("painted", 1.0 if g.scenery.town else 0.0)
		var r: Vector3 = g.zone.ring(g.now)
		map.material.set_shader_parameter("ring", Vector3(r.x + Rules.HALF, r.y + Rules.HALF, r.z) / (Rules.HALF * 2))
	over.queue_redraw()
	queue_redraw()

func text(at: Vector2, s: String, px: int, c := INK, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0, heavy := false) -> void:
	var f := bold if heavy else plain
	px = roundi(px * 1.12) # a narrow face reads smaller than it is
	draw_string(f, at + Vector2(0, 2), s, align, w, px, Color(0, 0, 0, 0.5 * c.a))
	draw_string_outline(f, at, s, align, w, px, 4, Color(0, 0, 0, 0.32 * c.a))
	draw_string(f, at, s, align, w, px, c)

func wide(s: String, px: int, heavy := false) -> float: return (bold if heavy else plain).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(px * 1.12)).x

# A sloping bar: how much is left, what was just lost, and notches every quarter
func _bar(at: Vector2, long: float, high: float, share: float, c: Color, lost := 0.0) -> void:
	var lean := high * 0.45
	var piece := func(x0: float, x1: float, tint: Color) -> void:
		if x1 - x0 > 0.5: draw_colored_polygon(PackedVector2Array([at + Vector2(x0 + lean, 0), at + Vector2(x1 + lean, 0), at + Vector2(x1, high), at + Vector2(x0, high)]), tint)
	piece.call(0.0, long, Color(DIM, 0.62))
	piece.call(0.0, long * clampf(lost, 0, 1), Color(1.0, 0.35, 0.2, 0.75))
	piece.call(0.0, long * clampf(share, 0, 1), c)
	for k in range(1, 4): piece.call(long * k / 4.0 - 1.5, long * k / 4.0 + 1.5, Color(DIM, 0.85))

# "[X]  Open the door": buttons in brackets are drawn as caps, all of it centred on a dark strip
func _prompt(at: Vector2, line: String, tint: Color) -> void:
	if line == "": return
	var bits: Array = []
	var rest := line
	while "[" in rest:
		var a := rest.find("[")
		var b := rest.find("]", a)
		if a > 0: bits.append([false, rest.substr(0, a).strip_edges()])
		bits.append([true, rest.substr(a + 1, b - a - 1)])
		rest = rest.substr(b + 1)
	if rest.strip_edges() != "": bits.append([false, rest.strip_edges()])
	var total := 0.0
	for q in bits: total += (maxf(34.0, wide(q[1], 21, true) + 20.0) if q[0] else wide(q[1], 24)) + 12.0
	total -= 12.0
	var x := at.x - total / 2
	draw_rect(Rect2(x - 16, at.y - 25, total + 32, 50), Color(DIM, 0.58))
	draw_rect(Rect2(x - 16, at.y - 25, 3, 50), tint)
	for q in bits:
		if q[0]:
			var w := maxf(34.0, wide(q[1], 21, true) + 20.0)
			draw_rect(Rect2(x, at.y - 17, w, 34), Color(INK, 0.94))
			draw_string(bold, Vector2(x, at.y + 9), q[1], HORIZONTAL_ALIGNMENT_CENTER, w, 24, DIM)
			x += w + 12.0
		else:
			text(Vector2(x, at.y + 9), q[1], 24, tint)
			x += wide(q[1], 24) + 12.0

func _rim(c: Color) -> void: draw_texture_rect(edge, Rect2(Vector2.ZERO, size), false, c)

# Along the top: which way this player looks, and where to find what matters
func _compass() -> void:
	if is_inf(g.yaw): return # not placed yet
	var mid := Vector2(size.x / 2, 34)
	var half := 300.0
	var per := half / deg_to_rad(68.0)
	var put := func(bearing: float) -> float: return angle_difference(g.yaw + g.glance.x, bearing) * -per # yaw grows to the left
	for k in 24:
		var x: float = put.call(-k * TAU / 24.0)
		if absf(x) > half: continue
		var fade := 1.0 - pow(absf(x) / half, 3.0)
		var name_: String = {0: "N", 3: "NE", 6: "E", 9: "SE", 12: "S", 15: "SW", 18: "W", 21: "NW"}.get(k, "")
		if name_ != "": text(mid + Vector2(x - 40, 8), name_, 24 if name_.length() == 1 else 17, Color(INK, fade * (1.0 if name_.length() == 1 else 0.7)), HORIZONTAL_ALIGNMENT_CENTER, 80, true)
		else: draw_line(mid + Vector2(x, -3), mid + Vector2(x, 5), Color(INK, 0.45 * fade), 2)
	draw_colored_polygon(PackedVector2Array([mid + Vector2(-6, 18), mid + Vector2(6, 18), mid + Vector2(0, 11)]), GOLD)
	var at: Vector3 = g.focus_pos()
	var r1: Vector3 = g.zone.next_ring(g.now)
	var spots: Array = []
	if Vector2(at.x - r1.x, at.z - r1.y).length() > r1.z: spots.append([Vector3(r1.x, at.y, r1.y), INK, "SAFE", Vector2(at.x - r1.x, at.z - r1.y).length() - r1.z])
	var post: Dictionary = g.parcels.news(g.now)
	if not post.is_empty(): spots.append([post.at, GOLD, "PARCEL", at.distance_to(post.at)])
	for q in spots:
		var d: Vector3 = q[0] - at
		if Vector2(d.x, d.z).length() < 6.0: continue
		var x := clampf(put.call(atan2(-d.x, -d.z)), -half, half)
		draw_colored_polygon(PackedVector2Array([mid + Vector2(x, 20), mid + Vector2(x + 7, 27), mid + Vector2(x, 34), mid + Vector2(x - 7, 27)]), q[1])
		text(mid + Vector2(x - 70, 54), "%s  %d m" % [q[2], roundi(q[3])], 16, q[1], HORIZONTAL_ALIGNMENT_CENTER, 140)

# Under the map: the Front's clock as a line that runs out, then who is left
func _match(o: Dictionary) -> void:
	var st: Array = g.zone.status(g.now)
	var x := size.x - 282
	var stage: Array = Zone.STAGES[st[0]]
	var c := HOT if st[2] else INK
	var line := "FRONT CLOSING" if st[2] else "FRONT MOVES IN"
	if g.now < 0: line = "WAITING FOR PLAYERS" if g.now < -5.9 else "DROP IN"
	text(Vector2(x, 310), line, 20, c, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	if g.now >= 0: text(Vector2(x, 310), "%d:%02d" % [ceili(st[1]) / 60, ceili(st[1]) % 60], 24, c, HORIZONTAL_ALIGNMENT_RIGHT, 250, true)
	elif g.now >= -5.9: text(Vector2(x, 310), "%d" % ceili(-g.now), 24, GOLD, HORIZONTAL_ALIGNMENT_RIGHT, 250, true)
	draw_rect(Rect2(x, 319, 250, 4), Color(DIM, 0.6))
	if g.now >= 0: draw_rect(Rect2(x, 319, 250 * clampf(st[1] / stage[1 if st[2] else 0], 0, 1), 4), c)
	text(Vector2(x, 355), "%d" % g.alive_count, 29, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	text(Vector2(x + wide(str(g.alive_count), 29, true) + 7, 355), "LEFT", 17, Color(INK, 0.7))
	var outs := str(o.get("kills", 0))
	text(Vector2(x, 355), "BEATEN", 17, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 250 - wide(outs, 29, true) - 7)
	text(Vector2(x, 355), outs, 29, GOLD if outs != "0" else INK, HORIZONTAL_ALIGNMENT_RIGHT, 250, true)

func _draw_map() -> void:
	if g.scenery == null: return
	var c := func(p: Vector3) -> Vector2: return Vector2(p.x + Rules.HALF, p.z + Rules.HALF) / (Rules.HALF * 2) * over.size
	var at: Vector2 = c.call(g.focus_pos())
	if g.glance != Vector2.ZERO: # which way the view is turned
		var see := Vector2(-sin(g.yaw + g.glance.x), -cos(g.yaw + g.glance.x))
		over.draw_colored_polygon(PackedVector2Array([at, at + see.rotated(-0.55) * 30, at + see.rotated(0.55) * 30]), Color(INK, 0.35))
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
	var post: Dictionary = g.parcels.news(g.now)
	if not post.is_empty():
		var p: Vector2 = c.call(post.at)
		var k := 1.0 + 0.25 * sin(g.now * 5.0)
		over.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(8, 0) * k, p + Vector2(0, 8) * k, p + Vector2(-8, 0) * k]), GOLD)
		over.draw_polyline(PackedVector2Array([p + Vector2(0, -8) * k, p + Vector2(8, 0) * k, p + Vector2(0, 8) * k, p + Vector2(-8, 0) * k, p + Vector2(0, -8) * k]), DIM, 2)
	over.draw_rect(Rect2(Vector2.ZERO, over.size), Color(DIM, 0.85), false, 4)

# The cross, the numbers in the scope and the mark of a hit
func _sights(o: Dictionary, mid: Vector2) -> void:
	if g.scoped:
		var r := size.y * 0.455
		text(mid + Vector2(r * 0.40, r * 0.52), "%dx%s" % [int(g.power), ("   right stick click" if g.controls.using_pad else "   V") if o.stat.get("scope", []).size() > 1 else ""], 22)
		text(mid + Vector2(r * 0.40, r * 0.52 + 30), "%d m" % roundi(g.reach) if g.reach > 0 else "-- m", 26)
	elif not g.pawn.busy() and g.glance.length() < 0.05: # no sights while looking elsewhere
		var gap: float = 6.0 + g.bloom * 9.0
		var c := Color(1.0, 0.42, 0.25) if g.on_target else INK
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(mid + d * (gap - 1), mid + d * (gap + 10), Color(0, 0, 0, 0.45), 4)
			draw_line(mid + d * gap, mid + d * (gap + 9), c, 2)
		draw_circle(mid, 1.7, c)
	if marker > 0:
		var c := Color(SEA, marker) if marker_stopped else Color(1, 0.35, 0.2, marker) if marker_head else Color(1, 1, 1, marker)
		var grow := 10.0 + (1.0 - marker) * 5.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]: draw_line(mid + d * grow, mid + d * (grow + 10), c, 3)
		if marker_stopped: draw_arc(mid, grow + 12, PI * 1.15, PI * 1.85, 14, c, 4, true) # it hit a shield

func _draw() -> void:
	if g.scenery == null: return
	var mid := size / 2
	var o: Dictionary = g.own
	if g.burn > 0 and o.get("alive", false):
		_rim(Color(1.0, 0.24, 0.03, 0.75 + 0.2 * sin(g.now * 9.0)))
		text(Vector2(0, size.y * 0.17), "BEHIND THE FRONT", 38, HOT, HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
		text(Vector2(0, size.y * 0.17 + 36), "get back inside, %d m" % ceili(g.burn), 25, INK, HORIZONTAL_ALIGNMENT_CENTER, size.x)
	if bare:
		if o.get("alive", false): _sights(o, mid)
		return
	if not (g.controls.wheel and o.get("alive", false)) and not g.scoped: _compass()
	_match(o)
	var y := 392.0
	for f in feed:
		var a := clampf(f[1], 0, 1)
		var c: Color = f[2] if f.size() > 2 else INK
		var w := wide(f[0], 19)
		draw_rect(Rect2(size.x - 32 - w - 18, y - 20, w + 18, 28), Color(DIM, 0.45 * a))
		text(Vector2(size.x - 32 - w - 9, y), f[0], 19, Color(c, a))
		y += 32
	if banner_left > 0 and report.is_empty():
		var a := clampf(banner_left, 0, 1)
		var w := wide(banner, 46, true)
		text(Vector2(0, size.y * 0.235), banner, 46, Color(GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, size.x, true)
		for e in [-1, 1]: draw_line(Vector2(mid.x + e * (w / 2 + 24), size.y * 0.235 - 16), Vector2(mid.x + e * (w / 2 + 104), size.y * 0.235 - 16), Color(GOLD, a * 0.7), 3)
	if hurt > 0:
		_rim(Color(0.85, 0.04, 0.0, hurt * 0.7))
		var d: Vector3 = hurt_from - g.focus_pos()
		if d.length() > 1:
			var a: float = atan2(d.x, -d.z) + g.yaw + g.glance.x
			draw_arc(mid, 150, a - PI / 2 - 0.3, a - PI / 2 + 0.3, 16, Color(1, 0.2, 0.1, hurt), 7, true)
	if not report.is_empty(): _report()
	if not o.get("alive", false):
		if g.now > 0: _prompt(Vector2(mid.x, size.y - 96), "Watching %s" % g.watch_name(), INK)
		return
	if o.hp < 30: _rim(Color(0.7, 0.03, 0.0, 0.20 + 0.10 * sin(g.now * 5.0)))
	_marks(o)
	_sights(o, mid)
	if g.controls.wheel:
		_wheel(o)
		return
	_life(o)
	_arms(o)
	var pad: bool = g.controls.using_pad
	var tip := ""
	var tint := INK
	if g.pawn.car >= 0:
		_dash(o)
		tip = "[%s]  Get out" % ("X" if pad else "E") if absf(g.arena.cars.list[g.pawn.car].speed) < 6.0 else ""
	elif g.pawn.gliding: tip = "[Left stick] turn   [Right stick] down to dive, up to float" if pad else "[A] [D] turn   look down to dive, up to float"
	elif g.controls.winding >= 0: tip = "%s%s   %d m   Release to %s   [%s] put away" % [Rules.BOMBS[g.controls.winding].name, ": " + Rules.BOMBS[g.controls.winding].hint if Rules.BOMBS[g.controls.winding].hint != "" else "", roundi(g.arc.far), "fire" if g.controls.winding == Rules.RACK else "throw", "B" if pad else "C"]
	elif g.near_door >= 0: tip = "[%s]  %s" % ["X" if pad else "E", "Open the door" if g.arena.doors[g.near_door].state == 0 else "Close the door"]
	elif g.near_gun > 0 and g.loot.has(g.near_gun): tip = "[%s]  %s" % ["X" if pad else "E", _take_text(o, g.loot[g.near_gun].type)]
	elif g.near_car >= 0: tip = "[%s]  Drive the %s" % ["X" if pad else "E", Cars.KINDS[g.arena.cars.list[g.near_car].kind].name]
	elif o.hp < 75 and o.balms + o.kits > 0 and o.heal_left <= 0:
		tip = "[%s]  Repair yourself" % ("D-pad up" if pad else "H")
		tint = LEAF
	elif o.hp < 75 and o.heal_left <= 0 and not g.cure.is_empty():
		tip = "No repair cells left. Follow the green cross, %d m" % roundi(g.cure.far)
		tint = LEAF
	elif g.controls.peeking: tip = "Looking around   [Right stick click] back"
	elif not g.controls.guarded and g.now > 0: tip = "Hold [%s]  Shield" % ("LB" if pad else "Ctrl")
	elif not g.controls.racked and o.bomb == Rules.RACK and o.bombs[Rules.RACK] > 0: tip = "Hold [%s]  Rockets from your back" % ("RB" if pad else "G")
	elif not g.controls.peeked and g.now > 20 and g.now < 90: tip = "[%s]  Look around as you run" % "Right stick click" if pad else "Hold [Alt]  Look around as you run"
	elif g.can_climb != "": tip = "[%s]  %s" % ["A" if pad else "Space", g.can_climb]
	_prompt(Vector2(mid.x, size.y - 150 if g.pawn.car < 0 else size.y - 226), tip, tint)

var mending_kit := false

func _take_text(o: Dictionary, t: int) -> String:
	var n := Rules.loot_name(t)
	if o.guns.has(t): return "Take %s: ammunition and parts for yours" % Rules.GUNS[t].name
	if o.guns.has(-1): return "Take " + n
	return "Swap your %s for %s" % [o.stat.name, n]

func _pic(id: int, r: Rect2, c := Color.WHITE) -> void: # fitted into the box, keeping its shape
	if not icons.made.has(id): return
	var t: Texture2D = icons.made[id]
	var k := minf(r.size.x / t.get_width(), r.size.y / t.get_height())
	var s := Vector2(t.get_size()) * k
	draw_texture_rect(t, Rect2(r.position + (r.size - s) / 2, s), false, c)

# Bottom left: health, armour, and what heals
func _life(o: Dictionary) -> void:
	var at := Vector2(40, size.y - 58)
	was_hp = o.hp if o.hp > was_hp else move_toward(was_hp, o.hp, 0.5)
	var c := INK if o.hp > 35 else Color(1, 0.32, 0.2)
	text(at + Vector2(0, 19), "%d" % ceili(o.hp), 40, c, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	var x := 78.0
	_bar(at + Vector2(x, 0), 330, 18, o.hp / 100.0, c, was_hp / 100.0)
	_bar(at + Vector2(x + 5, -13), 330, 8, o.armor / 100.0, SEA)
	var up: bool = g.pawn.guarding
	var steel := Color(0.72, 0.78, 0.84) if o.shield > Rules.SHIELD * 0.3 else HOT
	_bar(at + Vector2(x - 3, 25), 330, 7, o.shield / Rules.SHIELD, Color(steel, 1.0 if up else 0.65))
	text(at + Vector2(x + 348, 33), "SHIELD" if o.shield > 0 else "SHIELD BROKEN", 15, Color(steel, 1.0 if up else 0.65))
	if o.armor > 100.0: _bar(at + Vector2(x + 5, -13), 330, 8, 1.0, GOLD)
	if o.armor > 0: text(at + Vector2(x + 348, -4), "%d" % ceili(o.armor), 18, GOLD if o.armor > 100.0 else SEA)
	if o.heal_left > 0:
		if o.heal_left > Rules.CELL_T: mending_kit = true
		var whole: float = Rules.KIT_T if mending_kit else Rules.CELL_T
		_bar(at + Vector2(x, 0), 330, 18, clampf(1.0 - o.heal_left / whole, 0, 1), Color(LEAF, 0.6))
		text(at + Vector2(x, -26), "REPAIRING  %.1f" % o.heal_left, 20, LEAF, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	else: mending_kit = false
	var px := x + 392.0
	for q in [[Rules.BALM, o.balms], [Rules.KIT, o.kits]]:
		if q[1] == 0: continue
		_pic(q[0], Rect2(at + Vector2(px, -22), Vector2(44, 44)))
		text(at + Vector2(px + 44, 19), str(q[1]), 23, INK, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		px += 76
	var y := at.y - 66
	for k in range(news.size() - 1, -1, -1):
		text(Vector2(40, y), news[k][0], 22, Color(news[k][1], clampf(news[k][2], 0, 1)))
		y -= 30

# Bottom right: the gun in hand and its ammunition; the others and the canisters small above it
func _arms(o: Dictionary) -> void:
	var gun: Dictionary = o.stat
	var right := size.x - 40
	var base := size.y - 40
	var mag := str(g.shown_mag())
	var rest := "/ %d" % o.res
	var low: bool = g.shown_mag() <= maxi(1, gun.mag / 5)
	text(Vector2(right - 300, base), rest, 24, Color(INK, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, 300)
	var w := wide(rest, 24)
	text(Vector2(right - 300 - w - 10, base), mag, 56, Color(1, 0.35, 0.22) if low else INK, HORIZONTAL_ALIGNMENT_RIGHT, 300, true)
	var left := right - w - 10 - wide("000", 56, true) - 16
	_pic(o.gun, Rect2(left - 190, base - 66, 180, 74))
	var name_ := String(gun.name).to_upper()
	if o.reload_left > 0:
		name_ = "RELOADING"
		_bar(Vector2(right - 150, base + 10), 150, 5, 1.0 - o.reload_left / gun.reload, GOLD)
	text(Vector2(left - 190, base + 22), name_, 19, GOLD if o.reload_left > 0 else INK, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	for k in 4: # attachments: four dots
		if int(o.fits) & (1 << k): text(Vector2(left - 190 + wide(name_, 19, true) + 14 + 0, base + 22), "  ".join(range(4).filter(func(q): return int(o.fits) & (1 << q)).map(func(q): return ["SCOPE", "GRIP", "LONG", "QUIET"][q])), 14, Color(0.85, 0.72, 1.0)); break
	var y := base - 104
	var x := right
	for k in range(Rules.SLOTS - 1, -1, -1):
		var s: Array = o.slots[k]
		if s[0] < 0: continue
		x -= 98
		var on: bool = k == o.slot
		_pic(s[0], Rect2(x, y - 8, 92, 38), Color(1.25, 1.25, 1.25, 1.0 if on else 0.75) if s[1] + s[2] > 0 else Color(1, 0.4, 0.3, 0.6))
		draw_rect(Rect2(x + 4, y + 33, 84, 3), GOLD if on else Color(INK, 0.22))
		text(Vector2(x, y + 2), str(k + 1), 13, Color(INK, 0.6))
	y -= 66
	x = right
	for k in range(o.bombs.size() - 1, -1, -1):
		if o.bombs[k] == 0: continue
		x -= 62
		var on: bool = k == o.bomb
		_pic(Rules.bomb_loot(k), Rect2(x, y, 42, 42), Color(1, 1, 1, 1.0 if on else 0.5))
		text(Vector2(x + 38, y + 38), str(o.bombs[k]), 20, GOLD if on else Color(INK, 0.65), HORIZONTAL_ALIGNMENT_LEFT, -1, true)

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
			text(p - Vector2(150, 0), Rules.loot_name(l.type).get_slice(":", 0), 18, Color(LEAF if heals else (GOLD if l.type in [Rules.CORE, Rules.GOLD] else INK), clampf((7.0 - d) * 0.8, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, 300)
	var post: Dictionary = g.parcels.news(g.now)
	if not post.is_empty() and me.distance_to(post.at) > 7.0: # the delivery: a diamond over its place, and how long it still takes
		var at: Vector3 = post.at + Vector3(0, 2.6, 0)
		if not cam.is_position_behind(at):
			var p := cam.unproject_position(at)
			if Rect2(Vector2(60, 100), size - Vector2(120, 300)).has_point(p):
				draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11), p + Vector2(11, 0), p + Vector2(0, 11), p + Vector2(-11, 0)]), GOLD)
				text(p + Vector2(-80, 32), "%d m" % roundi(me.distance_to(post.at)) if g.now > post.lands else "lands in %d" % ceili(post.lands - g.now), 18, GOLD, HORIZONTAL_ALIGNMENT_CENTER, 160)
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
	var at := Vector2(40, 40)
	var more: Array = []
	if banner_left > 0: more.append([banner, GOLD])
	for p in earned: more.append(["New paint:  %s" % Avatar.PAINTS[p][3], LEAF])
	var to := record.next() if record else -1
	var high := 306.0 + more.size() * 34.0 + (64.0 if to >= 0 else 0.0)
	draw_rect(Rect2(at, Vector2(w, high)), Color(DIM, 0.76))
	draw_rect(Rect2(at, Vector2(4, high)), GOLD)
	text(at + Vector2(24, 62), "#%d" % r[0], 58, GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, true)
	text(at + Vector2(24, 62), "of %d" % r[1], 24, Color(INK, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, w - 48)
	var rows := [["Robots beaten", str(r[2])], ["Damage dealt", str(r[3])], ["Accuracy", "%d%%  (%d of %d)" % [roundi(100.0 * r[5] / maxi(r[4], 1)), r[5], r[4]]], ["Survived", "%d:%02d" % [int(r[6]) / 60, int(r[6]) % 60]]]
	if record: rows.append(["All matches", "%d won of %d" % [record.n.wins, record.n.matches]])
	for i in rows.size():
		var y := at.y + 104 + i * 38
		draw_rect(Rect2(at.x + 24, y + 11, w - 48, 1), Color(INK, 0.12))
		text(Vector2(at.x + 24, y), rows[i][0], 21, Color(INK, 0.72))
		text(Vector2(at.x + 24, y), rows[i][1], 21, INK, HORIZONTAL_ALIGNMENT_RIGHT, w - 48, true)
	var y := at.y + 104 + rows.size() * 38 + 4
	for q in more:
		text(Vector2(at.x + 24, y), q[0], 24, q[1], HORIZONTAL_ALIGNMENT_LEFT, -1, true)
		y += 34
	if to >= 0:
		var need: Array = Record.NEEDS[to]
		text(Vector2(at.x + 24, y), "Next paint:  %s" % Avatar.PAINTS[to][3], 19, Color(INK, 0.85))
		text(Vector2(at.x + 24, y), "%d / %d" % [mini(record.n[need[0]], need[1]), need[1]], 19, Color(INK, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, w - 48)
		_bar(Vector2(at.x + 24, y + 12), w - 52, 8, float(record.n[need[0]]) / need[1], GOLD)
