shader_type spatial;
// A whole building front on a plain box: bays, floors, recessed windows seen at an angle, shopfronts at street level.
uniform sampler2D wall_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 wall : source_color = vec3(0.8);
uniform vec3 band : source_color = vec3(0.3); // between windows, one above the other
uniform vec3 glass : source_color = vec3(0.3, 0.4, 0.45);
uniform float mirror = 0.4;
uniform float tile = 3.0;
uniform float bay = 2.4;
uniform float floor_h = 3.4;
uniform vec2 open = vec2(0.5, 0.6); // share of the bay and of the floor that is window
uniform float sash = 1.0; // glazing bars
uniform float deep = 0.28;
uniform float shop = 4.6; // height of the street floor, 0 for none
varying vec3 lp; varying vec3 ln; varying vec3 size; varying vec3 wp; varying vec3 wn; varying flat float id;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * size; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * (NORMAL / size));
	id = fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 4375.5);
}
float box(vec2 f, vec2 h, vec2 w) { vec2 e = smoothstep(-w, w, h - abs(f)); return e.x * e.y; }
void fragment() {
	bool on_x = abs(ln.x) > 0.5;
	vec3 t = on_x ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float along = on_x ? lp.z : lp.x; float wide = on_x ? size.z : size.x;
	float up = wp.y - 3.0;
	vec2 uv = vec2(on_x ? wp.z : wp.x, -wp.y) / tile;
	if (abs(ln.y) > 0.5) uv = wp.xz / tile;
	vec3 stone = texture(wall_a, uv).rgb;
	float big = texture(noise_tex, vec2(along, up) / 37.0 + id).r;
	vec3 c = stone * wall * mix(0.82, 1.10, big) * mix(0.93, 1.07, id);
	vec3 nm = texture(wall_n, uv).rgb; float rough = 0.78; float metal = 0.0; vec3 lit = vec3(0.0); float ndepth = 0.7; float ao = 1.0;
	if (abs(ln.y) > 0.5) { c = mix(vec3(0.34, 0.33, 0.31), vec3(0.46, 0.45, 0.42), big); rough = 0.95; }
	else {
		float n = max(1.0, floor(wide / bay + 0.5)); float bw = wide / n;
		bool street = up < shop;
		if (street) { n = max(1.0, floor(wide / 4.2 + 0.5)); bw = wide / n; }
		vec2 cell_size = vec2(bw, street ? shop : floor_h);
		vec2 p = vec2(along + wide * 0.5, street ? up : up - shop);
		vec2 cell = floor(p / cell_size); vec2 f = (p / cell_size - cell - 0.5) * cell_size;
		vec2 h = 0.5 * cell_size * (street ? vec2(0.86, 0.74) : open);
		if (street) f.y += 0.25;
		vec2 aa = max(fwidth(p) * 0.8, vec2(0.004));
		float outer = box(f, h, aa);
		vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float vn = max(dot(v, wn), 0.12);
		float d = deep * (street ? 1.4 : 1.0);
		vec2 g = f - vec2(dot(v, t), v.y) / vn * d; // where the eye meets the glass, set back in the wall
		float inner = box(g, h, aa);
		float column = smoothstep(-aa.x, aa.x, h.x - abs(f.x));
		if (!street) c = mix(c, band * mix(0.8, 1.1, big), column * (1.0 - outer));
		float who = hash(cell + floor(id * 91.0) + (on_x ? 17.0 : 0.0) + step(0.0, wn.x + wn.z) * 7.0);
		// bars
		vec2 q = g / h; float bars = 0.0; vec2 ba = aa / h + 0.004;
		bars = max(smoothstep(0.93 - ba.x, 0.93 + ba.x, abs(q.x)), smoothstep(0.95 - ba.y, 0.95 + ba.y, abs(q.y)));
		if (sash > 0.5 && !street) bars = max(bars, 1.0 - smoothstep(0.035, 0.035 + ba.y, abs(q.y - 0.05)));
		if (street) bars = max(bars, max(1.0 - smoothstep(0.03, 0.03 + ba.x, abs(abs(q.x) - 0.33)), 1.0 - smoothstep(0.03, 0.03 + ba.y, abs(q.y - 0.55))));
		float far = clamp(max(aa.x, aa.y) * 2.2, 0.0, 1.0); bars *= 1.0 - far * 0.7;
		// what is behind the glass: a dim room, sometimes a blind or a lamp
		vec3 room = glass * mix(0.55, 1.0, hash(cell * 1.7 + id));
		float blind = step(0.62, who) * smoothstep(-0.02, 0.02, q.y - mix(-0.8, 0.7, fract(who * 13.0)));
		room = mix(room, vec3(0.62, 0.60, 0.54) * 0.55, blind * (1.0 - mirror) * (street ? 0.0 : 1.0));
		float lamp = step(0.90, fract(who * 7.7)) * (1.0 - mirror * 0.6);
		vec3 trade = 0.5 + 0.5 * cos(6.283 * (who + vec3(0.0, 0.33, 0.67)));
		if (street) { // a shop seen through the window: further in, so it slides behind the glass as you walk
			vec2 b = f - vec2(dot(v, t), v.y) / vn * 2.6; vec2 u = b / h;
			float shelf = step(0.10, abs(fract(b.y / 0.52) - 0.5)); float goods = hash(floor(vec2(b.x / 0.17, b.y / 0.52)) + cell * 7.0);
			vec3 stock = mix(vec3(0.16, 0.12, 0.09), 0.5 + 0.5 * cos(6.283 * (goods + vec3(0.0, 0.33, 0.67))), 0.12) * (0.30 + 0.70 * goods);
			vec3 back = mix(vec3(0.09, 0.07, 0.055), stock, shelf * step(abs(u.y), 0.72) * step(0.35, fract(who * 5.0)) * step(0.18, goods) * step(fract(b.y / 0.52), 0.35 + 0.5 * hash(floor(vec2(b.x / 0.17, b.y / 0.52)) + 3.0)) );
			back = mix(back, vec3(0.05), step(u.y, -0.86)); back = mix(back, vec3(0.9, 0.75, 0.5), smoothstep(0.05, 0.0, abs(u.y - 0.92)) * 0.8);
			float near_b = step(f.y - v.y / vn * 1.2, -h.y * 0.45) * step(0.5, fract(who * 9.0)); back = mix(back, trade * trade * 0.12 + 0.03, near_b);
			room = back * 0.75 * step(abs(u.x), 1.25) + 0.012; lamp = 0.0; lit += back * outer * inner * (1.0 - bars) * 0.55;
		}
		vec3 pane = mix(room, vec3(0.05, 0.05, 0.055), bars * 0.85);
		float shade = smoothstep(0.0, 0.5, h.y - g.y) * 0.5 + 0.5; // the head of the window throws a shadow
		vec3 cut = c * 0.42;
		c = mix(c, mix(cut, pane * shade, inner), outer);
		float clear = outer * inner * (1.0 - bars);
		lit += vec3(1.0, 0.72, 0.42) * lamp * clear * (street ? 0.55 : 0.5) * (1.0 - blind);
		rough = mix(rough, 0.05 + 0.10 * hash(cell + 3.0), clear); metal = mix(0.0, street ? 0.12 : mirror, clear);
		nm = mix(nm, vec3(0.5 + (hash(cell + 5.0) - 0.5) * 0.020, 0.5 + (hash(cell + 9.0) - 0.5) * 0.020, 1.0), outer * inner);
		ao = mix(1.0, 0.55, outer * (1.0 - inner));
		if (street) { // sign band over each shop
			float s = smoothstep(-aa.y, aa.y, 0.26 - abs(up - shop + 0.42)) * smoothstep(-aa.x, aa.x, h.x - abs(f.x));
			c = mix(c, mix(trade * trade * 0.5, vec3(0.05, 0.10, 0.08), 0.35), s); rough = mix(rough, 0.45, s);
		}
		c *= mix(0.72, 1.0, smoothstep(0.0, 1.6, up));
	}
	ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; SPECULAR = 0.6; EMISSION = lit; AO = ao;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = ndepth;
	TANGENT = normalize((VIEW_MATRIX * vec4(abs(ln.y) > 0.5 ? vec3(1, 0, 0) : t, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(abs(ln.y) > 0.5 ? vec3(0, 0, 1) : vec3(0, -1, 0), 0.0)).xyz);
}
