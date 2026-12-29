class_name ThrowArc
extends Node3D
# While a canister is held ready: dots along its flight and a circle where it will go off.
# It steps the same flight the server does, bounces included.
var dots := MultiMeshInstance3D.new()
var spot := Decal.new()
var mat := StandardMaterial3D.new()
var pin := MeshInstance3D.new() # a ring that keeps its size on the screen, for throws that go far
var far := 0.0 # metres to where it will strike
const MANY := 70
const GAP := 0.55 # metres between dots

func _ready() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.06
	ball.height = 0.12
	ball.radial_segments = 8
	ball.rings = 4
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dots.multimesh = MultiMesh.new()
	dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	dots.multimesh.mesh = ball
	dots.multimesh.instance_count = MANY
	dots.material_override = mat
	dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dots.custom_aabb = AABB(Vector3.ONE * -400, Vector3.ONE * 800)
	add_child(dots)
	var n := 256
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var lit := Image.create(n, n, false, Image.FORMAT_RGBA8) # glow ignores transparency, so it needs black where there is none
	for y in n:
		for x in n:
			var r := Vector2(x - n / 2 + 0.5, y - n / 2 + 0.5).length() / (n / 2)
			var a := smoothstep(0.93, 0.95, r) * smoothstep(0.995, 0.975, r) + 0.16 * smoothstep(0.96, 0.4, r) * float(r < 0.96) + smoothstep(0.045, 0.03, r)
			a = clampf(a, 0, 1)
			img.set_pixel(x, y, Color(1, 1, 1, a))
			lit.set_pixel(x, y, Color(a, a, a, 1))
	img.generate_mipmaps()
	lit.generate_mipmaps()
	spot.texture_albedo = ImageTexture.create_from_image(img)
	spot.texture_emission = ImageTexture.create_from_image(lit)
	spot.emission_energy = 1.0
	spot.normal_fade = 0.6 # floors only, not walls
	spot.upper_fade = 0.02
	spot.lower_fade = 0.02
	add_child(spot)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.80
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 6
	pin.mesh = ring
	var over := mat.duplicate()
	over.no_depth_test = true
	pin.material_override = over
	pin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(pin)
	visible = false

func show_for(p: Pawn, kind: int, yaw: float, pitch: float) -> void:
	visible = kind >= 0
	if not visible: return
	p.yaw = yaw
	p.pitch = pitch
	var at := Rules.throw_from(p, kind)
	var vel := Rules.throw_speed(p, kind)
	var n := 0
	var gone := 0.0
	var left: float = Rules.BOMBS[kind].fuse
	if kind == 2 or kind == Rules.RACK: left = 4.5
	while left > 0:
		var q := Rules.lob(p, at, vel, Rules.DT, kind)
		gone += at.distance_to(q[0])
		at = q[0]
		vel = q[1]
		left -= Rules.DT
		if gone >= {2: GAP * 1.7, Rules.RACK: GAP * 3.2}.get(kind, GAP) and n < MANY:
			gone = 0.0
			dots.multimesh.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * maxf(0.7 + 0.8 * n / MANY, at.distance_to(p.position) * (0.09 if kind == Rules.RACK else 0.0))), at))
			n += 1
		if vel == Vector3.ZERO or q[2]: break
	dots.multimesh.visible_instance_count = n
	var r: float = Rules.BOMBS[kind].blast
	var c := Color(1.0, 0.62, 0.20) if kind != 1 else Color(0.80, 0.90, 0.95)
	if kind != 1 and p.position.distance_to(at) < r: c = Color(1.0, 0.14, 0.08) # too close to yourself
	mat.albedo_color = Color(c, 0.85)
	spot.modulate = c
	if kind == Rules.RACK: r += 0.8 # four of them, not all in one place
	spot.position = at
	spot.size = Vector3(r * 2, 5.0, r * 2)
	far = Vector2(at.x - p.position.x, at.z - p.position.z).length()
	var eye := get_viewport().get_camera_3d()
	pin.visible = eye != null and (kind == Rules.RACK or kind == 2)
	if pin.visible:
		var d := at - eye.global_position
		var size := d.length() * 0.018 * tan(deg_to_rad(eye.fov * 0.5)) / 0.72
		pin.global_transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * size), at)
		(pin.material_override as StandardMaterial3D).albedo_color = Color(c, 0.95)
