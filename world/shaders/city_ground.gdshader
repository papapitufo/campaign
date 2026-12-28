shader_type spatial;
// Streets, crossings, pavements, park and shore, all laid out from the same street plan the server uses.
uniform sampler2D road_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D road_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pave_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pave_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float avenues[6]; uniform float streets[8]; uniform float wide[8]; uniform vec2 bway[5];
uniform vec4 park; uniform vec2 lake; uniform vec2 rink;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float line(float x, float at, float w, float a) { return 1.0 - smoothstep(w, w + a, abs(x - at)); }
void fragment() {
	vec2 p = wp.xz; vec2 fw = max(fwidth(p), vec2(0.002)); float aa = max(fw.x, fw.y);
	float big = texture(noise_tex, p / 71.0).r; float mid = texture(noise_tex, p / 13.0 + 0.3).r;
	float ax = 99.0; for (int i = 0; i < 6; i++) if (abs(p.x - avenues[i]) < abs(ax)) ax = p.x - avenues[i];
	float sz = 99.0; float sw = 5.0; for (int i = 0; i < 8; i++) if (abs(p.y - streets[i]) < abs(sz)) { sz = p.y - streets[i]; sw = wide[i]; }
	float bx = 99.0; for (int i = 0; i < 4; i++) { vec2 a = bway[i]; vec2 d = bway[i + 1] - a; float k = clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0); vec2 o = p - a - d * k; if (length(o) < abs(bx)) bx = length(o) * sign(o.x); }
	vec2 in_park = min(p - park.xy, park.zw - p); float inner = min(in_park.x, in_park.y);
	float shore = pow(pow(abs(p.x), 4.0) + pow(abs(p.y), 4.0), 0.25);
	float land = 1.0 - smoothstep(196.0, 196.2, shore);
	float lane = 4.7; float curb = sw - 2.35; float ring = length(p - vec2(-78.0, -88.0));
	float ra = lane - abs(ax); float rs = curb - abs(sz); float rb = 4.4 - abs(bx);
	if (inner > -1.0) { ra = -9.0; rs = -9.0; rb = -9.0; }
	float road = max(max(ra, rs), max(rb, min(9.5 - ring, ring - 3.4)));
	if (ring < 3.4) road = ring - 3.4;
	float is_road = smoothstep(-aa, aa, road) * land;
	// --- surfaces
	vec3 asphalt = texture(road_a, p / 3.5).rgb * mix(0.75, 1.10, big) * 1.16; asphalt = mix(vec3(dot(asphalt, vec3(0.33))), asphalt, 0.35);
	vec3 slab = texture(pave_a, p / 3.0).rgb; float g = dot(slab, vec3(0.34)); vec3 pave = mix(vec3(0.17, 0.165, 0.16), vec3(0.40, 0.385, 0.36), clamp(g * 5.0 - 0.15, 0.0, 1.0)) * mix(0.80, 1.05, mid) * mix(0.9, 1.08, big); vec2 pj = abs(fract(p / 1.5) - 0.5); pave *= 1.0 - 0.45 * smoothstep(0.488 - aa * 0.4, 0.496, max(pj.x, pj.y)) * (1.0 - smoothstep(0.05, 0.25, aa)); pave *= mix(0.92, 1.06, fract(sin(dot(floor(p / 1.5), vec2(12.9, 78.2))) * 437.5));
	vec3 c = mix(pave, asphalt, is_road); vec3 nm = mix(texture(pave_n, p / 3.0).rgb, texture(road_n, p / 3.5).rgb, is_road); float rough = mix(0.72, 0.86, is_road);
	float kerb = smoothstep(-0.34, -0.30, road) * (1.0 - smoothstep(-0.02, 0.02, road)) * land;
	c = mix(c, vec3(0.42, 0.41, 0.39), kerb); c *= 1.0 - 0.45 * smoothstep(0.35, 0.0, road) * step(0.0, road) * land;
	// --- years of use
	float tiny = 1.0 - smoothstep(0.02, 0.10, aa); float n1 = texture(noise_tex, p / 17.0 + 0.61).r; float n2 = texture(noise_tex, p / 5.3 + 0.17).r;
	float on_road = is_road * smoothstep(0.0, 0.05, road); float wet = 0.0;
	{ // squares dug up and filled in again, each a little different, with a tarred seam
		vec2 k = p / vec2(6.7, 9.1); vec2 id = floor(k); float who = hash(id); vec2 half_ = vec2(0.10 + 0.22 * hash(id + 3.0), 0.08 + 0.24 * hash(id + 7.0));
		vec2 d = abs(fract(k) - 0.5 - (vec2(hash(id + 11.0), hash(id + 13.0)) - 0.5) * 0.3) - half_; float edge = max(d.x * 6.7, d.y * 9.1) + (n2 - 0.5) * 0.05;
		float in_ = step(who, 0.42) * smoothstep(aa, -aa, edge) * on_road; c = mix(c, c * (who < 0.24 ? 0.62 : 1.30) + (who < 0.24 ? 0.0 : 0.012), in_);
		c *= 1.0 - 0.6 * step(who, 0.42) * smoothstep(0.05 + aa, 0.02, abs(edge)) * on_road;
	}
	float seam1 = 1.0 - smoothstep(0.004, 0.007 + aa * 0.05, abs(n1 - 0.52)); float crack = (1.0 - smoothstep(0.004, 0.009 + aa * 0.12, abs(n2 - 0.47))) * smoothstep(0.45, 0.62, mid);
	c = mix(c, vec3(0.020, 0.020, 0.022), seam1 * on_road * 0.85); c *= 1.0 - 0.75 * crack * tiny * mix(0.75, 1.0, is_road); rough = mix(rough, 0.62, seam1 * on_road);
	{ // oil where cars wait, wheel tracks where they run
		float trail_ = max(1.0 - smoothstep(0.2, 0.9, abs(abs(ax) - 3.1)), 0.0) * step(0.0, ra) + max(1.0 - smoothstep(0.2, 0.9, abs(abs(sz) - curb * 0.55)), 0.0) * step(0.0, rs) * step(ra, 0.0);
		c *= 1.0 - 0.62 * on_road * trail_ * smoothstep(0.54, 0.68, n2 * 0.55 + texture(noise_tex, p / 2.3).r * 0.5);
		c *= 1.0 - 0.16 * on_road * smoothstep(0.45, 0.15, abs(abs(abs(ax) - 1.7) - 0.75)) * step(0.0, ra);
	}
	{ // iron covers in the road
		vec2 k = p / vec2(11.0, 17.0); vec2 id = floor(k); vec2 o = (fract(k) - 0.5 - (vec2(hash(id + 21.0), hash(id + 23.0)) - 0.5) * 0.6) * vec2(11.0, 17.0); float far_ = length(o);
		float lid = smoothstep(0.42 + aa, 0.42, far_) * step(hash(id + 25.0), 0.6) * on_road; float knobs = step(0.0, sin(o.x * 42.0) * sin(o.y * 42.0)) * tiny;
		c = mix(c, vec3(0.055, 0.052, 0.050) * mix(0.75, 1.35, knobs) * mix(0.35, 1.0, smoothstep(0.42, 0.37, far_)), lid); rough = mix(rough, 0.42, lid);
	}
	{ // pavement: gum, spills, a cracked slab, moss in the joints, dirt along the house fronts
		float walk = 1.0 - is_road; vec2 k = p / 0.55; vec2 id = floor(k); float gum = step(hash(id), 0.17) * smoothstep(0.055 + aa, 0.03, length((fract(k) - 0.5 - (vec2(hash(id + 1.0), hash(id + 2.0)) - 0.5) * 0.7) * 0.55)) * tiny;
		c *= 1.0 - walk * 0.55 * gum; c *= 1.0 - walk * 0.42 * smoothstep(0.50, 0.66, mid * 0.5 + n2 * 0.5);
		float moss = smoothstep(0.470, 0.492, max(pj.x, pj.y)) * smoothstep(0.48, 0.60, n1); c = mix(c, vec3(0.07, 0.085, 0.035), walk * moss * 0.45 * tiny);
		float house = smoothstep(-1.55, -2.35, road); c *= 1.0 - walk * house * mix(0.15, 0.50, n2);
	}
	{ // the gutter: grit, wet in places
		float gut = smoothstep(0.75, 0.0, road) * on_road; c = mix(c, vec3(0.115, 0.100, 0.082) * mix(0.6, 1.3, n2), gut * smoothstep(0.35, 0.6, n1) * 0.8);
		float pool = smoothstep(0.60, 0.66, big * 0.45 + n1 * 0.40 + 0.22 * smoothstep(0.9, 0.0, road)) * on_road; wet = pool; c *= 1.0 - 0.62 * smoothstep(0.52, 0.64, big * 0.45 + n1 * 0.40 + 0.22 * smoothstep(0.9, 0.0, road)) * on_road;
	}
	// --- paint
	float worn = smoothstep(0.38, 0.56, mid * 0.6 + texture(noise_tex, p / 3.0).r * 0.5) * (1.0 - 0.8 * crack) * (1.0 - 0.5 * seam1) * (0.82 + 0.18 * texture(noise_tex, p / 0.9).r);
	float cross_s = step(0.0, rs) * step(0.0, lane + 2.6 - abs(ax)) * step(lane + 0.2, abs(ax)); // over the side street
	float cross_a = step(0.0, ra) * step(0.0, curb + 2.6 - abs(sz)) * step(curb + 0.2, abs(sz)); // over the avenue
	float zebra = max(cross_s * smoothstep(0.24, 0.28, abs(fract(sz / 1.1) - 0.5)), cross_a * smoothstep(0.24, 0.28, abs(fract(ax / 1.1) - 0.5)));
	float middle = step(max(rs, 0.0), 0.01) * step(0.0, ra) * step(curb + 3.0, abs(sz));
	float dash = step(0.5, fract(p.y / 5.0));
	float white = max(zebra, middle * dash * line(abs(ax), 1.45, 0.06, aa));
	white = max(white, step(0.0, rb) * step(rs, 0.0) * step(ra, 0.0) * dash * line(bx, 0.0, 0.06, aa));
	float cycle = middle * step(3.35, ax) * step(ax, 4.55); // green cycle lane along every avenue
	c = mix(c, vec3(0.10, 0.36, 0.24), cycle * 0.8 * worn);
	c = mix(c, vec3(0.80, 0.80, 0.77), clamp(white, 0.0, 1.0) * worn * is_road);
	float yellow = step(ra, 0.0) * step(0.0, rs) * step(lane + 3.0, abs(ax)) * line(abs(sz), 0.12, 0.05, aa) * step(6.0, sw);
	c = mix(c, vec3(0.80, 0.55, 0.08), yellow * worn * is_road);
	// red square on Broadway between 42nd and 50th: no cars, coloured paving
	float plaza = step(p.y, 66.0) * step(-2.0, p.y) * step(abs(bx), 9.6) * step(rs, 0.0);
	c = mix(c, mix(vec3(0.25, 0.13, 0.105), vec3(0.30, 0.19, 0.15), step(0.5, fract((p.x + p.y) / 3.0))) * (pave / 0.30) * mix(0.85, 1.05, mid), plaza * 0.85);
	// --- park
	float lk = length(vec2((p.x - lake.x) / 1.5, p.y - lake.y));
	float way = min(abs(lk - 27.0), min(abs(p.x - lake.x - 2.0 - sin(p.y * 0.07) * 9.0 * smoothstep(24.0, 34.0, abs(p.y - lake.y))), abs(p.y + 108.0 + sin(p.x * 0.08) * 5.0)));
	vec3 lawn = texture(grass_a, p / 2.6).rgb; lawn = mix(vec3(dot(lawn, vec3(0.35, 0.5, 0.15))), lawn, 0.5) * vec3(0.55, 0.92, 0.28) * mix(0.65, 1.15, big) * 0.75;
	vec3 grit = mix(vec3(0.33, 0.28, 0.21), vec3(0.42, 0.37, 0.29), mid);
	float path = 1.0 - smoothstep(1.3, 1.6, way + (mid - 0.5) * 0.5);
	vec3 green = mix(lawn, grit, path); green = mix(green, vec3(0.30, 0.27, 0.20), smoothstep(1.2, 0.2, wp.y));
	float is_park = smoothstep(0.0, 0.25, inner) * land;
	vec2 lawn2 = min(p - vec2(-2.0, 82.5), vec2(23.0, 103.5) - p); is_park = max(is_park, smoothstep(0.0, 0.2, min(lawn2.x, lawn2.y))); if (min(lawn2.x, lawn2.y) > 0.0) green = lawn;
	c = mix(c, green, is_park); nm = mix(nm, texture(grass_n, p / 2.6).rgb, is_park); rough = mix(rough, 0.92, is_park);
	// --- rink and shore
	vec2 rk = abs(p - rink) - vec2(4.4, 5.4); float ice = smoothstep(0.15, 0.0, max(rk.x, rk.y));
	c = mix(c, vec3(0.60, 0.70, 0.75), ice); rough = mix(rough, 0.08, ice);
	c = mix(c, vec3(0.36, 0.34, 0.30) * mix(0.7, 1.1, mid), 1.0 - land);
	float seam = smoothstep(196.2, 197.2, shore) * (1.0 - smoothstep(198.0, 198.4, shore)); c = mix(c, vec3(0.62, 0.61, 0.58), seam);
	wet *= (1.0 - is_park) * land; rough = mix(rough, 0.03, wet);
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.45; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.8 * (1.0 - ice) * (1.0 - wet);
}
