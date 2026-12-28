shader_type spatial;
// Whole robot in one material. COLOR.r = bevelled edge (chips first), COLOR.g = material number / 16.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform vec3 paint : source_color = vec3(0.42, 0.43, 0.40);
instance uniform vec3 accent : source_color = vec3(0.72, 0.45, 0.03);
instance uniform vec3 tone : source_color = vec3(1.0, 0.42, 0.08);
instance uniform float finish = 0.0; // 0 plain, 1 checks, 2 hazard stripes, 3 tiles, 4 camouflage, 5 polished metal, 6 woven carbon
//                      paint sulphur graphite steel chrome rubber glass marking stencil wire amber tone
const float ROUGH[12] = {0.46, 0.46, 0.44, 0.32, 0.12, 0.68, 0.08, 0.60, 0.60, 0.50, 0.40, 0.40};
const float METAL[12] = {0.0, 0.0, 0.45, 1.0, 1.0, 0.0, 0.3, 0.0, 0.0, 0.0, 0.0, 0.0};
const float CHIP[12] = {1.0, 1.0, 0.6, 0.0, 0.0, 0.0, 0.0, 0.5, 0.5, 0.0, 0.0, 0.0};
const float GRIME[12] = {1.0, 0.8, 0.5, 0.45, 0.0, 0.5, 0.0, 0.3, 0.3, 0.3, 0.0, 0.0};
const vec3 FLAT[12] = {vec3(0.0), vec3(0.0), vec3(0.008, 0.0085, 0.010), vec3(0.147, 0.147, 0.155), vec3(0.47, 0.47, 0.49), vec3(0.003), vec3(0.001), vec3(0.005), vec3(0.45, 0.45, 0.40), vec3(0.21, 0.005, 0.002), vec3(1.0, 0.15, 0.007), vec3(0.0)};
varying vec3 lp; varying vec3 ln; varying flat int id;
void vertex() { lp = VERTEX; ln = abs(NORMAL); id = clamp(int(COLOR.g * 16.0 + 0.5), 0, 11); }
float tri(vec3 p, vec3 w) { return texture(noise_tex, p.zy).r * w.x + texture(noise_tex, p.xz).r * w.y + texture(noise_tex, p.xy).r * w.z; }
void fragment() {
	vec3 w = pow(ln, vec3(4.0)); w /= w.x + w.y + w.z;
	float big = tri(lp * 1.1, w); float mid = tri(lp * 4.0 + 0.37, w); float fine = tri(lp * 13.0 + 0.71, w); float streak = tri(lp * vec3(9.0, 0.7, 9.0), w);
	vec3 c = id == 0 ? paint : (id == 1 ? accent : (id == 11 ? tone : FLAT[id]));
	float chip = CHIP[id] * (finish > 4.5 ? 0.25 : 1.0); int f = int(finish + 0.5); float shiny = 0.0;
	vec2 flat_ = w.y > 0.55 ? lp.xz : (w.x > w.z ? lp.zy : lp.xy);
	if (f == 1 && id == 1) { vec2 q = step(0.5, fract(flat_ / 0.075)); c = abs(q.x - q.y) > 0.5 ? vec3(0.012) : vec3(0.75, 0.74, 0.68); }
	if (f == 2 && id == 1) c = fract((flat_.x + flat_.y) / 0.11) > 0.5 ? vec3(0.012, 0.012, 0.013) : c;
	if (f == 3 && id == 0) { vec2 q = flat_ / vec2(0.090, 0.045); q.x += 0.5 * mod(floor(q.y), 2.0); vec2 e = abs(fract(q) - 0.5); c = mix(c * mix(0.92, 1.05, fract(sin(dot(floor(q), vec2(12.9, 78.2))) * 437.5)), vec3(0.10, 0.11, 0.11), max(smoothstep(0.455, 0.475, e.x), smoothstep(0.41, 0.45, e.y))); shiny = 0.6; }
	if (f == 4 && id == 0) { float q = tri(lp * 2.3 + 3.1, w); float k = tri(lp * 3.1 + 7.7, w); c = q > 0.54 ? accent * 0.8 : (k > 0.55 ? c * 0.35 : c); }
	if (f == 5 && id == 0) shiny = 1.0;
	if (f == 6 && id == 0) { vec2 q = flat_ / 0.012; float k = step(0.5, fract((floor(q.x) + floor(q.y)) * 0.25)); c = mix(vec3(0.010), vec3(0.045, 0.047, 0.052), k); shiny = 0.5; }
	c *= mix(0.82, 1.14, big) * mix(0.93, 1.06, fine);
	float r = ROUGH[id] + (mid - 0.5) * 0.35;
	float g = clamp(smoothstep(0.50, 0.95, streak) * 0.42 * (1.0 - smoothstep(0.35, 0.75, w.y)) + smoothstep(0.45, 0.95, mid) * 0.40 + smoothstep(0.45, 0.8, big) * 0.2, 0.0, 0.8) * GRIME[id];
	c = mix(c, vec3(0.022, 0.013, 0.008) * mix(0.7, 1.2, fine), g); r = mix(r, 0.85, g * 0.7);
	float e = COLOR.r;
	float k = clamp(smoothstep(0.50, 0.60, fine * 0.4 + mid * 0.6) * e * 0.8 + smoothstep(0.74, 0.77, fine * 0.45 + mid * 0.55) * 0.8, 0.0, 1.0) * chip;
	c *= 1.0 + e * 0.16 * chip;
	c = mix(c, (id == 2 ? vec3(0.14) : vec3(0.024)) * mix(0.7, 1.4, fine), k);
	ALBEDO = c; ROUGHNESS = clamp(mix(r, 0.40, k), 0.08, 1.0); METALLIC = mix(METAL[id], 0.75, k) * (1.0 - g * 0.6);
	if (shiny > 0.0) { ROUGHNESS = mix(ROUGHNESS, 0.20, shiny); METALLIC = max(METALLIC, f == 5 ? 0.92 : 0.0); }
	// a faint sky rim keeps robots readable in dark streets
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	EMISSION = (c + 0.04) * (0.10 + rim * 0.75) * vec3(0.85, 0.95, 1.05) + (id == 10 ? c * 6.0 : (id == 11 ? c * 5.0 : vec3(0.0)));
}
