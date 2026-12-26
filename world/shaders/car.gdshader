shader_type spatial;
// A whole car in one material. COLOR.g = material number / 16, see art/blender/cars.py.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
instance uniform vec3 paint : source_color = vec3(0.8, 0.5, 0.02);
instance uniform vec3 second : source_color = vec3(0.02, 0.10, 0.30);
instance uniform float livery = 0.0; // 1 taxi chequers, 2 bus band
instance uniform float burnt = 0.0;
instance uniform float brake = 0.0;
instance uniform float lamps = 0.35;
//                      paint black chrome rubber rim lens tail inside plate amber steel glass
const float ROUGH[12] = {0.42, 0.48, 0.10, 0.82, 0.26, 0.06, 0.10, 0.80, 0.45, 0.25, 0.42, 0.05};
const float METAL[12] = {0.15, 0.0, 1.0, 0.0, 0.9, 0.0, 0.0, 0.0, 0.0, 0.0, 0.8, 0.0};
const vec3 FLAT[12] = {vec3(0.0), vec3(0.012), vec3(0.60, 0.61, 0.63), vec3(0.014), vec3(0.42, 0.43, 0.45), vec3(0.30, 0.33, 0.36), vec3(0.26, 0.004, 0.004), vec3(0.040, 0.036, 0.033), vec3(0.62, 0.60, 0.50), vec3(0.70, 0.20, 0.01), vec3(0.10, 0.10, 0.11), vec3(0.01)};
varying vec3 lp; varying vec3 ln; varying flat int id;
void vertex() { lp = VERTEX; ln = NORMAL; id = clamp(int(COLOR.g * 16.0 + 0.5), 0, 11); }
float tri(vec3 p, vec3 w) { return texture(noise_tex, p.zy).r * w.x + texture(noise_tex, p.xz).r * w.y + texture(noise_tex, p.xy).r * w.z; }
void fragment() {
	vec3 w = pow(abs(ln), vec3(4.0)); w /= w.x + w.y + w.z;
	float big = tri(lp * 0.7, w); float fine = tri(lp * 7.0, w);
	vec3 c = id == 0 ? paint : FLAT[id]; float r = ROUGH[id]; float m = METAL[id]; float coat = id == 0 ? 1.0 : 0.0; vec3 glow = vec3(0.0);
	if (id == 0) {
		float side = smoothstep(0.55, 0.75, abs(ln.x));
		if (livery > 1.5) { float band = side * step(0.72, lp.y) * step(lp.y, 1.16); c = mix(c, second, band); }
		else if (livery > 0.5) { // two rows of chequers along the doors
			vec2 q = vec2(lp.z / 0.085, (lp.y - 0.640) / 0.062); float in_band = side * step(0.0, q.y) * step(q.y, 2.0) * step(abs(lp.z - 0.05), 1.02);
			c = mix(c, vec3(0.012), in_band * step(0.5, fract((floor(q.x) + floor(q.y)) * 0.5)));
		}
		float flake = fract(sin(dot(floor(lp * 900.0), vec3(12.9, 78.2, 37.7))) * 43758.5); c *= 1.0 + (flake - 0.5) * 0.10 * smoothstep(9.0, 2.0, length(VERTEX));
	}
	if (id == 5) { // lamp glass: a bright ring and two reflector bowls behind it
		vec2 q = vec2(fract(abs(lp.x) / 0.17) - 0.5, (lp.y - floor(lp.y / 0.12) * 0.12) / 0.12 - 0.5) * vec2(1.0, 0.75); float d = length(q);
		c = mix(vec3(0.42, 0.45, 0.48), vec3(0.06), smoothstep(0.20, 0.24, d) * smoothstep(0.40, 0.33, d)); m = 0.7; r = 0.12; coat = 1.0; glow = vec3(1.0, 0.95, 0.85) * lamps * (smoothstep(0.22, 0.05, d) * 5.0 + 0.6);
	}
	if (id == 6) { float rib = 0.75 + 0.25 * step(0.35, fract(lp.x * 38.0)); c *= rib; coat = 1.0; glow = vec3(1.0, 0.015, 0.01) * rib * (0.20 + brake * 3.0); }
	if (id == 9) glow = vec3(1.0, 0.3, 0.02) * 0.25;
	if (id == 8) { // plate: dark characters
		vec2 q = vec2(lp.x / 0.042 + 40.0, fract(lp.y * 1.0) ); float on = step(0.30, fract(sin(floor(q.x) * 91.7 + floor(lp.y * 200.0)) * 43.7)); float row = abs(ln.z) * step(abs(lp.x), 0.13) * step(0.2, fract(q.x)); c = mix(c, vec3(0.03, 0.05, 0.16), row * on * 0.85);
	}
	// road dirt low down, dust on what faces up
	float low = smoothstep(0.62, 0.22, lp.y) * smoothstep(0.25, 0.75, fine * 0.5 + big * 0.5); float dust = smoothstep(0.4, 0.8, big) * 0.10 * max(ln.y, 0.0);
	float dirt = id == 7 || id == 5 || id == 6 ? 0.0 : clamp(low * 0.55 + dust, 0.0, 0.7); c = mix(c, vec3(0.10, 0.085, 0.07), dirt); r = mix(r, 0.85, dirt); coat *= 1.0 - dirt; m *= 1.0 - dirt;
	if (id == 1 || id == 7) c *= mix(0.75, 1.2, fine);
	float char_ = burnt * smoothstep(0.15, 0.45, fine * 0.6 + big * 0.6 + burnt * 0.25);
	c = mix(c, mix(vec3(0.012), vec3(0.11, 0.055, 0.03), smoothstep(0.5, 0.75, fine)), char_); r = mix(r, 0.92, char_); m *= 1.0 - char_; coat *= 1.0 - burnt; glow *= 1.0 - burnt;
	ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = 0.5; CLEARCOAT = coat; CLEARCOAT_ROUGHNESS = 0.04; EMISSION = glow;
	AO = mix(0.45, 1.0, smoothstep(0.12, 0.42, lp.y)) * (id == 7 ? 0.7 : 1.0); AO_LIGHT_AFFECT = 0.25;
}
