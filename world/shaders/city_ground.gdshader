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
	vec3 asphalt = texture(road_a, p / 3.5).rgb * mix(0.75, 1.10, big) * 1.35; asphalt = mix(vec3(dot(asphalt, vec3(0.33))), asphalt, 0.35);
	vec3 slab = texture(pave_a, p / 3.0).rgb; float g = dot(slab, vec3(0.34)); vec3 pave = mix(vec3(0.17, 0.165, 0.16), vec3(0.40, 0.385, 0.36), clamp(g * 5.0 - 0.15, 0.0, 1.0)) * mix(0.80, 1.05, mid) * mix(0.9, 1.08, big); vec2 pj = abs(fract(p / 1.5) - 0.5); pave *= 1.0 - 0.45 * smoothstep(0.488 - aa * 0.4, 0.496, max(pj.x, pj.y)) * (1.0 - smoothstep(0.05, 0.25, aa)); pave *= mix(0.92, 1.06, fract(sin(dot(floor(p / 1.5), vec2(12.9, 78.2))) * 437.5));
	vec3 c = mix(pave, asphalt, is_road); vec3 nm = mix(texture(pave_n, p / 3.0).rgb, texture(road_n, p / 3.5).rgb, is_road); float rough = mix(0.72, 0.86, is_road);
	float kerb = smoothstep(-0.34, -0.30, road) * (1.0 - smoothstep(-0.02, 0.02, road)) * land;
	c = mix(c, vec3(0.42, 0.41, 0.39), kerb); c *= 1.0 - 0.45 * smoothstep(0.35, 0.0, road) * step(0.0, road) * land;
	// --- paint
	float worn = smoothstep(0.30, 0.52, mid * 0.6 + texture(noise_tex, p / 3.0).r * 0.5);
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
	ALBEDO = c; ROUGHNESS = rough; SPECULAR = 0.45; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = 0.8 * (1.0 - ice);
}
