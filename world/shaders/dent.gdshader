shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Where a round has struck a robot: bare metal round a dark dent, glowing for a moment.
instance uniform float heat = 0.0;
instance uniform float seed = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x);
	float rough = 0.12 * sin(a * 5.0 + seed) + 0.08 * sin(a * 9.0 + seed * 2.3) + 0.05 * sin(a * 17.0 - seed);
	float pit = 1.0 - smoothstep(0.14, 0.34, r + rough * 0.3);
	float bare = 1.0 - smoothstep(0.44, 0.56, r + rough);
	float soot = (1.0 - smoothstep(0.30, 1.0, r)) * 0.55;
	ALBEDO = mix(mix(vec3(0.012, 0.010, 0.009), vec3(0.34, 0.34, 0.35), bare), vec3(0.03), pit);
	METALLIC = bare * 0.9; ROUGHNESS = mix(0.9, 0.34, bare);
	EMISSION = (vec3(5.0, 1.15, 0.12) * pit + vec3(1.6, 0.22, 0.02) * bare) * heat * heat;
	ALPHA = max(max(pit, bare * 0.95), soot);
}
