shader_type sky;
// Violet dusk with a banded, ringed neighbour world, a small moon and stars.
uniform vec3 sun_dir = vec3(0.0, 0.2, -1.0);
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vnoise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void sky() {
	vec3 d = EYEDIR;
	float up = max(d.y, 0.0);
	vec3 c = mix(vec3(1.0, 0.50, 0.42), vec3(0.62, 0.28, 0.58), smoothstep(0.0, 0.20, up));
	c = mix(c, vec3(0.16, 0.12, 0.40), smoothstep(0.12, 0.55, up));
	c = mix(c, vec3(0.035, 0.05, 0.17), smoothstep(0.45, 1.0, up));
	float s = max(dot(d, sun_dir), 0.0);
	c += vec3(1.0, 0.55, 0.30) * pow(s, 7.0) * 0.55 + vec3(1.0, 0.85, 0.65) * pow(s, 900.0) * 14.0;
	float cloud = vnoise(vec3(d.xz / (d.y + 0.16) * 1.3, 2.0)) * 0.6 + vnoise(vec3(d.xz / (d.y + 0.16) * vec2(3.1, 5.2), 7.0)) * 0.4;
	c = mix(c, mix(vec3(0.95, 0.55, 0.62), vec3(1.0, 0.80, 0.62), pow(s, 3.0)), smoothstep(0.52, 0.80, cloud) * 0.45 * smoothstep(0.02, 0.18, up) * smoothstep(0.75, 0.25, up));
	vec3 cell = floor(d * 170.0);
	float star = step(0.9972, hash(cell)) * smoothstep(0.25, 0.7, up);
	c += vec3(0.85, 0.9, 1.0) * star * 0.9;
	// ringed world
	vec3 pc = normalize(vec3(-0.62, 0.40, -0.68));
	vec3 px = normalize(cross(vec3(0.28, 1.0, 0.0), pc));
	vec3 py = cross(pc, px);
	vec2 q = vec2(dot(d, px), dot(d, py)) / 0.21;
	if (dot(d, pc) > 0.0) {
		float r = length(q);
		vec2 e = vec2(q.x, q.y * 3.6 + q.x * 0.35);
		float er = length(e);
		float ring = smoothstep(1.35, 1.42, er) * smoothstep(2.15, 2.05, er) * (0.55 + 0.45 * sin(er * 34.0)) * (1.0 - smoothstep(1.70, 1.72, er) * smoothstep(1.80, 1.78, er));
		float disc = smoothstep(1.0, 0.985, r);
		if (disc > 0.0) {
			vec3 n = vec3(q, sqrt(max(0.0, 1.0 - r * r)));
			float lit = clamp(dot(n, normalize(vec3(0.75, 0.15, 0.55))), 0.0, 1.0);
			float band = 0.5 + 0.5 * sin(q.y * 15.0 + q.x * 3.0 + vnoise(vec3(q * 4.0, 1.0)) * 3.0);
			vec3 body = mix(vec3(0.20, 0.55, 0.62), vec3(0.95, 0.72, 0.58), band);
			c = mix(c, body * (lit * 0.95 + 0.10) + c * 0.30, disc);
		}
		float front = (q.y * 3.6 + q.x * 0.35) < 0.0 ? 1.0 : 1.0 - disc;
		c = mix(c, vec3(1.0, 0.80, 0.70), ring * 0.60 * front);
	}
	vec3 mc = normalize(vec3(0.75, 0.55, 0.25));
	float md = length(d - mc) / 0.045;
	c = mix(c, vec3(0.80, 0.86, 0.95) * (0.65 + 0.35 * vnoise(d * 90.0)), smoothstep(1.0, 0.95, md));
	c = mix(c, vec3(0.36, 0.20, 0.36), smoothstep(0.0, -0.10, d.y));
	COLOR = c;
}
