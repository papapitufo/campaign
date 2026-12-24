shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// A small dark hole with a ragged ring of chipped surface. COLOR.r = random, COLOR.a = strength.
varying float seed; varying float power;
void vertex() { seed = COLOR.r * 40.0; power = COLOR.a; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	float rough = 0.12 * sin(a * 5.0 + seed) + 0.08 * sin(a * 11.0 + seed * 2.3) + 0.05 * sin(a * 17.0 - seed);
	float hole = 1.0 - smoothstep(0.26, 0.36, r + rough * 0.3);
	float chip = 1.0 - smoothstep(0.50, 0.60, r + rough);
	float soot = (1.0 - smoothstep(0.35, 1.0, r)) * 0.45;
	ALBEDO = mix(mix(vec3(0.01), vec3(0.17, 0.16, 0.15), chip), vec3(0.002), hole);
	ALPHA = max(max(hole, chip * 0.85), soot) * power; ROUGHNESS = 1.0; SPECULAR = 0.05;
}
