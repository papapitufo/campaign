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
	over.mouse_filter = MOUSE_FILTER_IGNORE
	over.draw.connect(_draw_map)
	over.clip_contents = true
	add_child(over)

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
	if banner_left > 0: text(Vector2(0, size.y * 0.24), banner, 50, Color(GOLD, clampf(banner_left, 0, 1)), HORIZONTAL_ALIGNMENT_CENTER, size.x)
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
	text(Vector2(x0, size.y - 98), "Repair cells x%d    Frag x%d    Smoke x%d%s" % [o.balms, o.frags, o.smokes, "    repairing..." if o.heal_left > 0 else ""], 23)
	var gun: Dictionary = o.stat
	text(Vector2(size.x - 420, size.y - 100), gun.name, 29, INK, HORIZONTAL_ALIGNMENT_RIGHT, 390)
	text(Vector2(size.x - 420, size.y - 50), "%d / %d" % [g.shown_mag(), o.res], 48, GOLD if g.shown_mag() > 0 else Color(1, 0.3, 0.2), HORIZONTAL_ALIGNMENT_RIGHT, 390)
	var fitted := []
	for k in 4: if int(o.fits) & (1 << k): fitted.append(Rules.FITS[k])
	if not fitted.is_empty(): text(Vector2(size.x - 620, size.y - 142), "  +  ".join(fitted), 20, Color(0.85, 0.72, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 590)
	var pad: bool = g.controls.using_pad
	var tip := ""
	if g.pawn.gliding: tip = "Left stick turns.  Right stick: look down to dive, up to float" if pad else "A and D turn.  Look down to dive, up to float"
	elif g.controls.winding >= 0: tip = "Release to throw.  [%s]  Put away" % ("B" if pad else "C")
	elif g.near_gun > 0 and g.loot.has(g.near_gun): tip = "[%s]  Take %s" % ["X" if pad else "E", _gun_name(g.loot[g.near_gun].type)]
	elif o.reload_left > 0: tip = "Reloading"
	elif o.hp < 60 and o.balms > 0 and o.heal_left <= 0: tip = "[%s]  Use repair cell" % ("D-pad up" if pad else "H")
	elif g.can_climb != "": tip = "[%s]  %s" % ["A" if pad else "Space", g.can_climb]
	text(Vector2(0, mid.y + 150), tip, 28, INK, HORIZONTAL_ALIGNMENT_CENTER, size.x)

func _gun_name(t: int) -> String:
	var gun: Dictionary = Rules.GUNS[t]
	return gun.name + ("  (%dx scope)" % int(gun.scope[0]) if gun.has("scope") else "")

func _report() -> void:
	var r := report
	var w := 560.0
	var at := Vector2(size.x / 2 - w / 2, size.y * 0.36)
	draw_rect(Rect2(at, Vector2(w, 300)), Color(0.02, 0.05, 0.06, 0.82))
	draw_rect(Rect2(at, Vector2(6, 300)), GOLD)
	text(at + Vector2(34, 74), "#%d" % r[0], 64, GOLD)
	text(at + Vector2(34, 74), "of %d" % r[1], 28, INK, HORIZONTAL_ALIGNMENT_RIGHT, w - 68)
	var rows := [["Robots destroyed", str(r[2])], ["Damage dealt", str(r[3])], ["Accuracy", "%d%%  (%d of %d shots)" % [roundi(100.0 * r[5] / maxi(r[4], 1)), r[5], r[4]]], ["Survived", "%d:%02d" % [int(r[6]) / 60, int(r[6]) % 60]]]
	for i in rows.size():
		text(at + Vector2(34, 132 + i * 42), rows[i][0], 25, Color(INK, 0.75))
		text(at + Vector2(34, 132 + i * 42), rows[i][1], 25, INK, HORIZONTAL_ALIGNMENT_RIGHT, w - 68)
