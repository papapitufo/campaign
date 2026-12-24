shader_type spatial;
render_mode cull_disabled;
varying float tint;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float h = UV.y;
	float t = TIME * 0.9 + o.x * 0.3 + o.z * 0.2;
	VERTEX.x += sin(t + h * 2.5) * 0.22 * h * h;
	VERTEX.z += cos(t * 0.7 + h * 2.0) * 0.16 * h * h;
	tint = fract(sin(dot(o.xz, vec2(12.99, 78.23))) * 43758.5);
}
void fragment() {
	vec3 c = mix(vec3(0.03, 0.065, 0.03), vec3(0.13, 0.12, 0.03), tint * 0.6 + UV.y * 0.4);
	float rib = 1.0 - smoothstep(0.0, 0.16, abs(UV.x - 0.5));
	ALBEDO = c * mix(0.5, 1.1, UV.y) * (1.0 + rib * 0.5);
	ROUGHNESS = 0.3;
	BACKLIGHT = vec3(0.14, 0.17, 0.04);
}
