class_name Icons
extends Node
# Pictures of every weapon and item, taken once from their real models.
var made := {} # loot number -> Texture2D

func _ready() -> void:
	for g in Rules.GUNS.size(): _shoot(g, Avatar.gun_model(g), Vector2i(256, 112), true)
	for t in [Rules.BALM, Rules.KIT, Rules.FRAGS, Rules.SMOKES, Rules.SKIPS, Rules.KETTLES, Rules.HORNETS, Rules.GOLD]: _shoot(t, Loot.model(t), Vector2i(128, 128), false)

func _shoot(id: int, model: Node3D, size: Vector2i, side: bool) -> void:
	var vp := SubViewport.new()
	vp.size = size
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.92, 1.0)
	e.ambient_light_energy = 1.7
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-35, 60, 0)
	l.light_energy = 3.2
	vp.add_child(l)
	vp.add_child(model)
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var b := mi.transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var cam := Camera3D.new()
	cam.environment = e
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var mid := box.get_center()
	cam.look_at_from_position(mid + (Vector3(4, 0.5, 0) if side else Vector3(2.4, 1.5, -3.0)), mid)
	var wide := box.size.z if side else maxf(box.size.x, box.size.z) * 1.15
	cam.size = maxf(box.size.y * 1.25, wide * 1.10 * size.y / size.x) # height of the view
	made[id] = vp.get_texture()
