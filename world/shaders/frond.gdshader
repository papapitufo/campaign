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
	// tide-stranded weed: olive to rust, a little light through the thin tips
	vec3 low = mix(vec3(0.020, 0.022, 0.014), vec3(0.030, 0.018, 0.012), tint);
	vec3 tip = mix(vec3(0.110, 0.115, 0.050), vec3(0.165, 0.075, 0.035), step(0.6, tint));
	float rib = 1.0 - smoothstep(0.0, 0.12, abs(UV.x - 0.5));
	ALBEDO = mix(low, tip, UV.y) * mix(1.0, 0.6, rib);
	ROUGHNESS = 0.45;
	BACKLIGHT = tip * 0.5;
}
