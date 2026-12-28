shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
// Twigs on cards, and scanned low plants. COLOR r = sway, g = its own number, b = how much sky it sees. Normals point out of the crown, so a tree shades as one thing.
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 young : source_color = vec3(1.0, 1.0, 0.8); // some twigs, and some trees, lean this way
uniform float sway = 1.0;
uniform float glow = 0.6; // light through the leaves
uniform float cut = 0.42;
uniform float still = 0.0; // 1: always this far from the sky, for ivy flat on a wall
varying float one; varying float sky; varying float tree;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec2 at = MODEL_MATRIX[3].xz;
	tree = fract(sin(dot(floor(at * 3.0), vec2(12.9, 78.2))) * 437.5);
	float gust = 0.55 + 0.45 * sin(TIME * 0.31 + w.x * 0.03 + w.z * 0.02);
	float s = sin(TIME * 1.1 + w.x * 0.35 + w.z * 0.30 + tree * 6.0) * 0.6 + sin(TIME * 2.7 + w.y * 1.3 + COLOR.g * 9.0) * 0.4;
	vec3 push = vec3(s, sin(TIME * 2.1 + COLOR.g * 20.0) * 0.35, s * 0.6) * 0.075 * COLOR.r * gust * sway;
	VERTEX += push * mat3(MODEL_MATRIX) / max(dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), 0.01);
	one = COLOR.g; sky = mix(COLOR.b, 1.0, still);
}
void fragment() {
	vec4 t = texture(leaf, UV);
	vec3 c = t.rgb * mix(tint, young, clamp(one * 0.55 + tree * 0.45, 0.0, 1.0)) * (0.86 + 0.28 * one);
	ALBEDO = c * mix(0.56, 1.0, sky);
	ALPHA = t.a; ALPHA_SCISSOR_THRESHOLD = cut;
	NORMAL = FRONT_FACING ? NORMAL : NORMAL; // the same from both sides
	AO = mix(0.35, 1.0, sky); AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = 0.62; SPECULAR = 0.22; BACKLIGHT = c * glow * mix(0.5, 1.0, sky);
}
