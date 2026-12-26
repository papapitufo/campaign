shader_type spatial;
// A whole building front on a plain box: bays, floors, windows set into the wall, rooms behind the glass that shift as you pass, shops at street level.
uniform sampler2D wall_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wall_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D rooms : source_color, repeat_disable, filter_linear_mipmap; // 4 x 6 pictures from art/city/interiors.py: sixteen shops, then eight rooms
uniform sampler2D signs : source_color, repeat_disable, filter_linear_mipmap_anisotropic; // 2 x 16 from art/city/signs.py
uniform vec3 wall : source_color = vec3(0.8);
uniform vec3 band : source_color = vec3(0.3); // between windows, one above the other
uniform vec3 glass : source_color = vec3(0.3, 0.4, 0.45);
uniform vec3 trim : source_color = vec3(0.55, 0.52, 0.46); // sills and lintels
uniform float mirror = 0.4;
uniform float tile = 3.0;
uniform float bay = 2.4;
uniform float floor_h = 3.4;
uniform vec2 open = vec2(0.5, 0.6); // share of the bay and of the floor that is window
uniform float sash = 1.0; // glazing bars, sills and lintels
uniform float deep = 0.28;
uniform float shop = 4.6; // height of the street floor, 0 for none
uniform float vary = 0.5; // how far one building's colour may stray from the next
varying vec3 lp; varying vec3 ln; varying vec3 size; varying vec3 wp; varying vec3 wn; varying flat float id;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = VERTEX * size; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * (NORMAL / size));
	id = fract(sin(dot(floor(MODEL_MATRIX[3].xz * 4.0), vec2(12.9, 78.2))) * 437.55);
}
float box(vec2 f, vec2 h, vec2 w) { vec2 e = smoothstep(-w, w, h - abs(f)); return e.x * e.y; }
// The room behind a window. at: 0..1 across its opening; ray: sight line in widths, heights and depths of the room.
vec3 room_at(vec2 at, vec3 ray, float which, float flip, float blur) {
	if (flip > 0.5) { at.x = 1.0 - at.x; ray.x = -ray.x; }
	vec3 pos = vec3(at * 2.0 - 1.0, -1.0); ray = mix(ray, sign(ray + 1e-6) * 1e-4, vec3(lessThan(abs(ray), vec3(1e-4))));
	vec3 inv = 1.0 / ray; vec3 k = abs(inv) - pos * inv; pos += min(min(k.x, k.y), k.z) * ray;
	float z = pos.z * 0.5 + 0.5; float back = 2.0 * (1.0 - 1.0 / (clamp(z, 0.0, 1.0) + 1.0));
	vec2 uv = clamp(pos.xy * mix(1.0, 0.5, back) * 0.5 + 0.5, 0.006, 0.994); uv.y = 1.0 - uv.y;
	vec2 cell = vec2(mod(which, 4.0), floor(which / 4.0));
	return textureLod(rooms, (cell + uv) / vec2(4.0, 6.0), min(blur, 5.0)).rgb;
}
void fragment() {
	bool on_x = abs(ln.x) > 0.5;
	vec3 t = on_x ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float along = on_x ? lp.z : lp.x; float wide = on_x ? size.z : size.x;
	float up = wp.y - 3.0; float top = lp.y - size.y * 0.5; // metres below the roof line, negative
	vec2 uv = vec2(on_x ? wp.z : wp.x, -wp.y) / tile;
	if (abs(ln.y) > 0.5) uv = wp.xz / tile;
	vec3 stone = texture(wall_a, uv).rgb;
	float big = texture(noise_tex, vec2(along, up) / 37.0 + id).r; float mid = texture(noise_tex, vec2(along, up) / 7.0 + id * 3.0).r;
	float runs = texture(noise_tex, vec2(along / 5.0 + id, up / 70.0)).r; // rain down the wall
	vec3 stray = mix(vec3(1.0), id < 0.33 ? vec3(1.12, 0.98, 0.86) : (id < 0.66 ? vec3(0.80, 0.82, 0.88) : vec3(1.06, 1.06, 1.02)), vary);
	vec3 c = stone * wall * stray * mix(0.78, 1.12, big) * mix(0.92, 1.06, mid) * mix(0.88, 1.08, fract(id * 7.3));
	vec3 nm = texture(wall_n, uv).rgb; float rough = 0.82; float metal = 0.0; vec3 lit = vec3(0.0); float ndepth = 1.0; float ao = 1.0; float spec = 0.4;
	if (abs(ln.y) > 0.5) { c = mix(vec3(0.22, 0.215, 0.205), vec3(0.40, 0.39, 0.37), big) * mix(0.75, 1.1, mid); rough = 0.95; }
	else {
		float n = max(1.0, floor(wide / bay + 0.5)); float bw = wide / n;
		float foot = up - (lp.y + size.y * 0.5); // where this block starts: only one that stands on the street has shops
		bool street = up < shop && foot < 1.0;
		if (street) { n = max(1.0, floor(wide / 4.2 + 0.5)); bw = wide / n; }
		vec2 cell_size = vec2(bw, street ? shop : floor_h);
		vec2 p = vec2(along + wide * 0.5, street ? up : up - shop);
		vec2 cell = floor(p / cell_size); vec2 f = (p / cell_size - cell - 0.5) * cell_size;
		vec2 h = 0.5 * cell_size * (street ? vec2(0.88, 0.76) : open);
		if (street) f.y += 0.28;
		vec2 aa = max(fwidth(vec2(along, up)) * 0.8, vec2(0.004));
		float outer = box(f, h, aa);
		vec3 v = normalize(CAMERA_POSITION_WORLD - wp); float vn = max(dot(v, wn), 0.10);
		float d = deep * (street ? 1.3 : 1.0);
		vec2 shift = vec2(dot(v, t), v.y) / vn;
		vec2 g = f - shift * d; // where the eye meets the glass, set back in the wall
		float inner = box(g, h, aa);
		float column = smoothstep(-aa.x, aa.x, h.x - abs(f.x));
		float who = hash(cell + floor(id * 91.0) + (on_x ? 17.0 : 0.0) + step(0.0, wn.x + wn.z) * 7.0);
		float far = clamp(max(aa.x, aa.y) * 2.2, 0.0, 1.0);
		if (!street) {
			c = mix(c, band * stray * mix(0.75, 1.1, big), column * (1.0 - outer) * 0.92);
			if (sash > 0.5) { // stone lintel and sill, and the stain that runs down from it
				float edge = smoothstep(-aa.x, aa.x, h.x + 0.14 - abs(f.x));
				float lintel = edge * smoothstep(-aa.y, aa.y, f.y - h.y) * smoothstep(-aa.y, aa.y, h.y + 0.24 - f.y); float sill = edge * smoothstep(-aa.y, aa.y, -h.y - f.y) * smoothstep(-aa.y, aa.y, f.y + h.y + 0.13);
				c = mix(c, trim * mix(0.85, 1.1, mid), max(lintel, sill)); nm = mix(nm, vec3(0.5, 0.5, 1.0), max(lintel, sill) * 0.7);
				float below = edge * (1.0 - step(-h.y - 0.13, f.y)); c *= 1.0 - below * 0.50 * smoothstep(-h.y - 0.95, -h.y - 0.13, f.y) * smoothstep(0.25, 0.7, runs + (mid - 0.5) * 0.6);
				c *= 1.0 - 0.35 * edge * step(-h.y - 0.22, f.y) * (1.0 - step(-h.y - 0.13, f.y)); // shadow under the sill
			} else c = mix(c, c * 0.72, (1.0 - outer) * smoothstep(0.42, 0.47, abs(fract(p.x / bw) - 0.5)) * (1.0 - far));
		} else { // cut blocks up to the first floor
			float row = abs(fract(up / 0.62) - 0.5); float joint = smoothstep(0.5 - 0.022 / 0.62 - aa.y, 0.5 - 0.010 / 0.62, row) * (1.0 - outer); c *= 1.0 - joint * 0.55;
			float plinth = 1.0 - smoothstep(0.50, 0.50 + aa.y, up); c = mix(c, vec3(0.085, 0.083, 0.082) * mix(0.8, 1.3, stone.g), plinth * (1.0 - outer)); rough = mix(rough, 0.35, plinth);
		}
		// bars; in a shop the right-hand pane is the door
		vec2 q = g / h; float bars; vec2 ba = aa / h + 0.004; float door = street ? step(0.33, q.x) : 0.0;
		bars = max(smoothstep(0.95 - ba.x, 0.95 + ba.x, abs(q.x)), smoothstep(0.96 - ba.y, 0.96 + ba.y, abs(q.y)));
		if (sash > 0.5 && !street) bars = max(bars, 1.0 - smoothstep(0.030, 0.030 + ba.y, abs(q.y - 0.05)));
		if (street) {
			bars = max(bars, max(1.0 - smoothstep(0.018, 0.018 + ba.x, abs(q.x - 0.33)), 1.0 - smoothstep(0.022, 0.022 + ba.y, abs(q.y - 0.56))));
			bars = max(bars, (1.0 - door) * max(1.0 - smoothstep(-0.80, -0.80 + ba.y, q.y), 1.0 - smoothstep(0.012, 0.012 + ba.x, abs(q.x + 0.33))));
			bars = max(bars, door * max(1.0 - smoothstep(-0.88, -0.88 + ba.y, q.y), step(q.y, 0.56) * smoothstep(0.12 - ba.x, 0.12 + ba.x, abs(q.x - 0.65) - 0.15)));
		}
		bars *= 1.0 - far * 0.7;
		// what is behind the glass
		float span = street ? bw : bw * max(1.0, floor(3.6 / bw + 0.5)); float tall = cell_size.y;
		vec2 gp = p - shift * d; vec2 rc = vec2(street ? cell.x : floor(gp.x / span), cell.y); vec2 at = vec2(clamp(gp.x / span - rc.x, 0.0, 1.0), clamp(gp.y / tall - cell.y, 0.0, 1.0));
		float which = hash(rc + floor(id * 91.0) + (on_x ? 17.0 : 0.0) + step(0.0, wn.x + wn.z) * 7.0);
		vec3 ray = vec3(-dot(v, t) * 2.0 / span, -v.y * 2.0 / tall, vn * 2.0 / max(span, 3.6));
		float kind = street ? (which < 0.60 ? 8.0 + floor(which / 0.60 * 8.0) : floor((which - 0.60) / 0.40 * 8.0)) : 16.0 + floor(which * 8.0); // brands on more than half the street
		float blur = log2(max(max(aa.x, aa.y) * 512.0 / span / max(vn, 0.3), 1.0));
		vec3 room = room_at(at, ray, kind, step(0.5, fract(which * 13.0)), blur);
		float on = street ? 1.0 : (fract(which * 29.0) < 0.42 ? 1.0 : 0.16); // half the offices have the lights off by day
		float blind = street ? 0.0 : step(0.60, who) * smoothstep(-0.02, 0.02, q.y - mix(-0.8, 0.7, fract(who * 13.0))) * step(mirror, 0.6);
		// the city across the street, seen in the glass: dark blocks below a jagged skyline
		vec3 r = reflect(-v, wn); float az = atan(r.x, r.z); float el = r.y / max(length(r.xz), 0.05);
		float blocks = max(0.16 + 0.55 * hash(vec2(floor(az * 7.0), 1.0)), 0.05 + 0.95 * pow(hash(vec2(floor(az * 11.0 + 0.4), 2.0)), 3.0));
		float skyline = smoothstep(0.02, -0.02, el - blocks);
		vec2 lights = vec2(az * 90.0, el * 60.0); float cells = step(0.35, fract(lights.x)) * step(0.4, fract(lights.y)) * (1.0 - far);
		vec3 mirrored = mix(vec3(1.0), mix(vec3(0.20, 0.21, 0.23), vec3(0.32, 0.34, 0.37), cells * hash(floor(lights))) * mix(0.8, 1.3, hash(vec2(floor(az * 7.0), 5.0))), skyline);
		float gloss = street ? 0.10 : mirror;
		vec3 pane = mix(room * 0.10, glass * mirrored * mix(0.8, 1.1, hash(cell * 1.7 + id)), gloss); pane = mix(pane, vec3(0.42, 0.40, 0.35), blind * 0.9);
		vec3 bar_c = sash > 0.5 && !street ? (id < 0.5 ? vec3(0.035, 0.05, 0.045) : vec3(0.36, 0.35, 0.32)) : vec3(0.035, 0.036, 0.038); if (street && fract(id * 5.0) > 0.6) bar_c = vec3(0.16, 0.10, 0.045);
		pane = mix(pane, bar_c, bars);
		float shade = smoothstep(0.0, 0.55, h.y - g.y) * 0.45 + 0.55; // the head of the window throws a shadow
		vec3 cut = c * 0.40;
		float clear = outer * inner * (1.0 - bars) * (1.0 - blind);
		c = mix(c, mix(cut, pane * shade, inner), outer);
		lit += room * on * clear * (street ? 0.80 : 0.62 * (1.0 - mirror * 0.80)) * shade;
		rough = mix(rough, 0.04 + 0.06 * hash(cell + 3.0), clear); metal = mix(0.0, gloss, clear); spec = mix(spec, 0.75, clear);
		vec3 wavy = vec3(0.5 + (hash(cell + 5.0) - 0.5) * 0.022, 0.5 + (hash(cell + 9.0) - 0.5) * 0.022, 1.0);
		nm = mix(nm, wavy, outer * inner); ao = mix(1.0, 0.5, outer * (1.0 - inner));
		if (street) { // the sign over each shop
			vec2 s = vec2(f.x / h.x, (up - shop + 0.40) / 0.30); float board = smoothstep(-aa.y, aa.y, 0.30 - abs(up - shop + 0.40)) * smoothstep(-aa.x, aa.x, h.x - abs(f.x));
			float side = (on_x == (wn.x + wn.z > 0.0)) ? -1.0 : 1.0; // reads left to right on every wall
			vec2 su = vec2(s.x * side, -s.y) * vec2(0.492, 0.47) + 0.5; vec2 which_sign = vec2(step(0.5, fract(which * 31.0)), kind);
			vec3 paint = textureGrad(signs, (which_sign + su) / vec2(2.0, 16.0), dFdx(vec2(along, up)) / vec2(8.4, 9.6), dFdy(vec2(along, up)) / vec2(8.4, 9.6)).rgb;
			c = mix(c, paint * 0.9, board); lit += paint * board * 0.10; rough = mix(rough, 0.38, board); nm = mix(nm, vec3(0.5, 0.5, 1.0), board);
			c *= 1.0 - 0.5 * smoothstep(0.10, 0.0, -(up - shop + 0.70)) * step(up, shop - 0.70) * (1.0 - far);
		}
		float wallish = 1.0 - outer; // soot where rain never reaches, streaks from the roof edge, splashes at the pavement
		c *= 1.0 - wallish * 0.40 * smoothstep(0.42, 0.78, runs) * smoothstep(-26.0, 0.0, top);
		c *= mix(0.62, 1.0, smoothstep(0.0, 1.1, up + (mid - 0.5) * 0.8)) * mix(0.80, 1.0, smoothstep(0.0, 0.9, -top));
	}
	ALBEDO = c; ROUGHNESS = rough; METALLIC = metal; SPECULAR = spec; EMISSION = lit; AO = ao; AO_LIGHT_AFFECT = 0.6;
	NORMAL_MAP = nm; NORMAL_MAP_DEPTH = ndepth;
	TANGENT = normalize((VIEW_MATRIX * vec4(abs(ln.y) > 0.5 ? vec3(1, 0, 0) : t, 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(abs(ln.y) > 0.5 ? vec3(0, 0, 1) : vec3(0, -1, 0), 0.0)).xyz);
}
