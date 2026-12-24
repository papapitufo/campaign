shader_type sky;
// Clear morning: deep blue overhead, fair-weather cumulus, and the pale ringed neighbour world by daylight.
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.5);
uniform vec3 planet_dir = vec3(-0.55, 0.42, -0.72);
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y), mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }
float fbm(vec3 p) { float a = 0.5; float s = 0.0; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.07 + 3.1; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR; float up = max(d.y, 0.0); float s = max(dot(d, sun_dir), 0.0);
	vec3 c = mix(vec3(0.62, 0.74, 0.84), vec3(0.22, 0.44, 0.76), smoothstep(0.0, 0.35, up));
	c = mix(c, vec3(0.07, 0.21, 0.52), smoothstep(0.25, 1.0, up));
	c += vec3(1.0, 0.85, 0.62) * pow(s, 9.0) * 0.18;
	vec3 pc = normalize(planet_dir); vec3 px = normalize(cross(vec3(0.28, 1.0, 0.0), pc)); vec3 py = cross(pc, px);
	vec2 q = vec2(dot(d, px), dot(d, py)) / 0.15;
	if (dot(d, pc) > 0.0) {
		float r = length(q); vec2 e = vec2(q.x, q.y * 3.6 + q.x * 0.35); float er = length(e);
		float ring = smoothstep(1.35, 1.42, er) * smoothstep(2.15, 2.05, er) * (0.55 + 0.45 * sin(er * 34.0));
		float disc = smoothstep(1.0, 0.98, r);
		float lit = disc > 0.0 ? clamp(dot(vec3(q, sqrt(max(0.0, 1.0 - r * r))), normalize(vec3(0.6, 0.6, 0.5))), 0.0, 1.0) : 0.0;
		c += vec3(0.50, 0.52, 0.50) * (disc * lit * 0.55 + ring * 0.22 * ((q.y * 3.6 + q.x * 0.35) < 0.0 ? 1.0 : 1.0 - disc));
	}
	c += vec3(1.0, 0.92, 0.80) * smoothstep(0.9994, 0.9998, s) * 30.0;
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.10) * 1.5;
		float n = fbm(vec3(p, 1.0)); float cover = smoothstep(0.50, 0.68, n);
		float thick = smoothstep(0.0, 0.14, fbm(vec3(p + sun_dir.xz * 0.16, 1.0)) - 0.46);
		vec3 cloud = mix(vec3(1.02, 1.0, 0.97), vec3(0.62, 0.68, 0.76), thick * 0.75) + vec3(0.5, 0.42, 0.3) * pow(s, 6.0);
		c = mix(c, cloud, cover * smoothstep(0.02, 0.22, up) * 0.92);
	}
	c = mix(c, vec3(0.40, 0.48, 0.54), smoothstep(0.0, -0.12, d.y));
	COLOR = c;
}
