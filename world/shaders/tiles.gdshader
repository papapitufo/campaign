shader_type spatial;
// Glazed wall tiles of the subway: white bricks laid in bond, a coloured band with a thin line above and below, soot in the corners.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.86, 0.85, 0.80);
uniform vec3 band : source_color = vec3(0.05, 0.30, 0.32);
uniform float floor_y = -3.0;
uniform float band_y = 2.55;
varying vec3 wp; varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec2 p = abs(wn.x) > 0.5 ? vec2(wp.z, wp.y - floor_y) : (abs(wn.z) > 0.5 ? vec2(wp.x, wp.y - floor_y) : wp.xz);
	vec2 size = vec2(0.20, 0.10); float in_band = step(band_y, p.y) * step(p.y, band_y + 0.5); if (in_band > 0.5) size = vec2(0.05);
	vec2 q = p / size; float row = floor(q.y); if (in_band < 0.5) q.x += 0.5 * mod(row, 2.0);
	vec2 id = floor(q); vec2 e = min(fract(q), 1.0 - fract(q)) * size; float far = clamp(max(fwidth(p.x), fwidth(p.y)) / size.y * 1.6, 0.0, 1.0);
	float grout = (1.0 - smoothstep(0.003, 0.006, min(e.x, e.y))) * (1.0 - far);
	float soot = texture(noise_tex, p / 5.3).r; float drip = texture(noise_tex, vec2(p.x / 1.7, p.y / 14.0)).r;
	vec3 c = tone * mix(0.90, 1.04, hash(id));
	float edge = min(p.y - band_y, band_y + 0.5 - p.y);
	vec3 mosaic = band * mix(0.7, 1.35, hash(id + 3.0)); if (edge < 0.10 && edge > 0.05) mosaic = vec3(0.80, 0.66, 0.34) * mix(0.8, 1.1, hash(id));
	c = mix(c, mosaic, in_band); c = mix(c, band * 0.75, step(p.y, 0.30) * step(0.0, p.y));
	c *= mix(1.0, 0.42, grout); c *= mix(0.72, 1.05, smoothstep(0.2, 0.7, soot)) * mix(0.82, 1.0, smoothstep(0.15, 0.5, drip)); c *= mix(0.62, 1.0, smoothstep(0.0, 0.5, p.y));
	ALBEDO = c; ROUGHNESS = mix(0.16, 0.6, max(grout, 1.0 - soot)); SPECULAR = 0.5;
}
