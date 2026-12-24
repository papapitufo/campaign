shader_type spatial;
// Lit window: frame bars, uneven blinds and a dim room gradient, different for every pane.
uniform vec3 glow : source_color = vec3(1.0, 0.6, 0.3);
uniform float power = 1.0;
varying vec3 lp; varying float id; varying vec3 ln;
void vertex() { lp = VERTEX; ln = abs(NORMAL); id = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9, 78.2, 37.7))) * 43758.5); }
void fragment() {
	vec2 p = vec2(lp.z / 0.675, lp.y / 0.75);
	float bars = max(smoothstep(0.90, 0.93, max(abs(p.x), abs(p.y))), 1.0 - smoothstep(0.03, 0.05, abs(p.x - (id - 0.5) * 0.5)));
	float drop = mix(-0.6, 0.9, fract(id * 7.3));
	float slat = step(drop, p.y) * (0.45 + 0.35 * step(0.5, fract(p.y * 11.0)));
	float room = mix(0.25, 1.0, smoothstep(-1.0, 1.0, p.y)) * (0.75 + 0.25 * sin(p.x * 5.0 + id * 20.0));
	ALBEDO = vec3(0.03); ROUGHNESS = 0.15;
	EMISSION = glow * power * room * (1.0 - slat) * (1.0 - bars) * mix(0.35, 1.0, fract(id * 3.7)) * step(0.6, ln.x);
}
