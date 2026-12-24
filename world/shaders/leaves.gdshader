shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Leaf clusters on cards; normals point away from the crown so the whole tree shades softly.
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tone : source_color = vec3(0.20, 0.38, 0.10);
uniform vec3 tone2 : source_color = vec3(0.42, 0.52, 0.14);
varying float mixv; varying float deep;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.3 + w.x * 0.6 + w.z * 0.5) * 0.5 + sin(TIME * 2.9 + w.y * 1.7 + w.x) * 0.25;
	VERTEX += vec3(s, 0.0, s * 0.6) * 0.045 * COLOR.r;
	mixv = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5) * 0.6 + COLOR.g * 0.4; deep = COLOR.b;
}
void fragment() {
	vec4 t = texture(leaf, UV);
	ALBEDO = mix(tone, tone2, mixv) * (0.55 + 0.75 * t.r) * mix(0.35, 1.0, deep);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = 0.75; SPECULAR = 0.25; BACKLIGHT = ALBEDO * 0.55;
}
