shader_type spatial;
render_mode cull_disabled;
// UV.y runs 0 at the root to 1 at the tip.
varying float tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = UV.y;
	float t = TIME * 0.8 + o.x * 0.35 + o.z * 0.22;
	VERTEX.x += (sin(t) * 0.35 + sin(t * 2.3 + h * 4.0) * 0.10) * h * h;
	VERTEX.z += cos(t * 0.8 + h * 2.0) * 0.22 * h * h;
	tint = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 43758.5);
}
void fragment() {
	vec3 c = mix(vec3(0.045, 0.075, 0.022), vec3(0.17, 0.125, 0.03), tint * 0.55 + UV.y * 0.3);
	ALBEDO = c * mix(0.45, 1.0, UV.y);
	ROUGHNESS = 0.22;
	BACKLIGHT = vec3(0.20, 0.19, 0.04);
}
