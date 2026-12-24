shader_type spatial;
// Painted hull plates: seams every 1.5 m, darker worn edges, faint streaks.
uniform vec3 paint : source_color = vec3(0.8);
uniform vec3 trim : source_color = vec3(0.2);
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
varying vec3 half_size;
varying vec3 ln;
void vertex() {
	half_size = 0.5 * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * half_size * 2.0;
	ln = abs(NORMAL);
}
void fragment() {
	vec2 p = ln.x > 0.5 ? lp.zy : (ln.y > 0.5 ? lp.xz : lp.xy);
	vec2 h = ln.x > 0.5 ? half_size.zy : (ln.y > 0.5 ? half_size.xz : half_size.xy);
	vec2 e = h - abs(p);
	float edge = 1.0 - smoothstep(0.05, 0.08, min(e.x, e.y));
	vec2 g = abs(fract(p / 1.5) - 0.5) * 1.5;
	float seam = smoothstep(0.735, 0.745, max(g.x, g.y));
	float n = texture(noise_tex, p * vec2(0.22, 0.07)).r;
	float f = texture(noise_tex, p * 0.8).r;
	ALBEDO = mix(paint * mix(0.62, 1.12, n) * mix(0.88, 1.06, f), trim, max(edge * 0.85, seam * 0.7));
	ROUGHNESS = mix(0.42, 0.75, n);
	METALLIC = 0.15;
}
