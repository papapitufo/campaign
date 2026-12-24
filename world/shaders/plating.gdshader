shader_type spatial;
// Robot surfaces. COLOR.r marks bevelled edges, where paint chips first. Noise is in part space, so it stays put when limbs move.
uniform vec3 base : source_color = vec3(0.3); uniform vec3 under : source_color = vec3(0.10); uniform vec3 dirt : source_color = vec3(0.16, 0.12, 0.085);
uniform float rough = 0.5; uniform float metal = 0.0; uniform float chip = 1.0; uniform float grime = 1.0; uniform float salt = 0.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 lp; varying vec3 ln; varying float wy;
void vertex() { lp = VERTEX; ln = abs(NORMAL); wy = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; }
float tri(vec3 p, vec3 w) { return texture(noise_tex, p.zy).r * w.x + texture(noise_tex, p.xz).r * w.y + texture(noise_tex, p.xy).r * w.z; }
void fragment() {
	vec3 w = pow(ln, vec3(4.0)); w /= w.x + w.y + w.z;
	float big = tri(lp * 1.1, w); float mid = tri(lp * 4.0 + 0.37, w); float fine = tri(lp * 13.0 + 0.71, w);
	float streak = tri(lp * vec3(9.0, 0.7, 9.0), w);
	vec3 c = base * mix(0.82, 1.14, big) * mix(0.93, 1.06, fine);
	float r = rough + (mid - 0.5) * 0.35;
	// grime: vertical runs, blotches, and more of it low down
	float low = smoothstep(0.75, 0.05, wy + (mid - 0.5) * 0.5);
	float side = 1.0 - smoothstep(0.35, 0.75, w.y);
	float g = clamp(smoothstep(0.50, 0.95, streak) * 0.42 * side + smoothstep(0.45, 0.95, mid) * 0.45 + smoothstep(0.45, 0.8, big) * 0.22 + low * 0.55, 0.0, 0.85) * grime;
	c = mix(c, dirt * mix(0.7, 1.2, fine), g); r = mix(r, 0.85, g * 0.7);
	// chips: ragged along edges, rare on flats
	float e = COLOR.r;
	float k = clamp(smoothstep(0.50, 0.60, fine * 0.4 + mid * 0.6) * e * 0.8 + smoothstep(0.74, 0.77, fine * 0.45 + mid * 0.55) * 0.8, 0.0, 1.0) * chip;
	c *= 1.0 + e * 0.16 * chip; // rubbed, slightly lighter edge
	c = mix(c, under * mix(0.7, 1.4, fine), k); r = mix(r, 0.40, k);
	float line = wy - 0.40 - (big - 0.5) * 0.25 - (fine - 0.5) * 0.04; // dried tide mark, soft below and crisp on top
	c = mix(c, vec3(0.50, 0.48, 0.44), salt * smoothstep(-0.16, 0.0, line) * smoothstep(0.012, 0.0, line) * mix(0.35, 0.8, fine));
	ALBEDO = c; ROUGHNESS = clamp(r, 0.08, 1.0); METALLIC = mix(metal, 0.75, k) * (1.0 - g * 0.6);
}
