shader_type spatial;
// Floors: wooden boards (kind 0), herringbone parquet (1), chequered tiles (2), small hexagon-like mosaic (3), patterned carpet (4). Laid out in the world, so any slab can wear it.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.42, 0.26, 0.14);
uniform vec3 other : source_color = vec3(0.85, 0.83, 0.78);
uniform int kind = 0;
varying vec3 wp;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wp.xz; float far = clamp(fwidth(p.x) * 9.0, 0.0, 1.0); vec3 c; float gap = 0.0; float rough = 0.42;
	if (kind < 2) {
		vec2 q = p; float wide = 0.14; float board = 1.7;
		if (kind == 1) { float z = floor(p.x / 0.5); q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * p; if (mod(z, 2.0) > 0.5) q = q.yx; board = 0.6; wide = 0.11; }
		float row = floor(q.x / wide); float along = q.y / board + hash(vec2(row, 3.0)); vec2 id = vec2(row, floor(along));
		vec2 e = vec2(fract(q.x / wide), fract(along)); gap = max(smoothstep(0.035, 0.0, min(e.x, 1.0 - e.x)), smoothstep(0.004, 0.0, min(e.y, 1.0 - e.y))) * (1.0 - far);
		float grain = texture(noise_tex, vec2(q.x * 2.6 + hash(id) * 7.0, q.y * 0.16)).r;
		c = tone * mix(0.70, 1.20, hash(id + 0.5)) * mix(0.72, 1.18, grain); rough = 0.36 + grain * 0.2;
	} else {
		float size = kind == 2 ? 0.45 : 0.16; vec2 q = p / size; vec2 id = floor(q); vec2 e = fract(q);
		c = mod(id.x + id.y, 2.0) > 0.5 ? tone : other; if (kind == 3) c = hash(id) > 0.82 ? tone : other;
		gap = max(smoothstep(0.03, 0.0, min(e.x, 1.0 - e.x)), smoothstep(0.03, 0.0, min(e.y, 1.0 - e.y))) * (1.0 - far) * 0.6; c *= mix(0.92, 1.05, hash(id + 2.0)); rough = 0.22;
	}
	if (kind == 4) { // carpet: lozenges with a dot in each
		vec2 q = vec2(p.x + p.y, p.x - p.y) * 1.25; vec2 e = abs(fract(q) - 0.5); float line = smoothstep(0.44, 0.47, max(e.x, e.y)); float dot_ = smoothstep(0.11, 0.08, max(e.x, e.y));
		c = mix(tone, other, max(line, dot_) * (1.0 - clamp(fwidth(p.x) * 2.0, 0.0, 1.0)) * 0.75) * mix(0.85, 1.1, texture(noise_tex, p * 9.0).r); gap = 0.0; rough = 0.92;
	}
	float wear = texture(noise_tex, p / 3.1).r;
	ALBEDO = c * (1.0 - gap * 0.65) * mix(0.86, 1.06, wear); ROUGHNESS = rough + wear * 0.12;
}
