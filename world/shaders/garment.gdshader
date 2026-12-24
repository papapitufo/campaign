shader_type spatial;
render_mode cull_disabled;
// COLOR.r stores signed distance to the garment edge (0.5 = edge), so hems cut cleanly.
uniform vec3 tint : source_color = vec3(0.5);
uniform vec3 trim : source_color = vec3(0.2);
uniform float rough = 0.7;
uniform float weave = 60.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
void fragment() {
	if (COLOR.r < 0.5) discard;
	float edge = smoothstep(0.56, 0.54, COLOR.r);
	float n = texture(noise_tex, UV * 3.0).r;
	float fine = texture(noise_tex, UV * 17.0).r;
	float thread = 0.5 + 0.25 * (sin(UV.x * weave * TAU) + sin(UV.y * weave * TAU));
	vec3 c = mix(tint, trim, edge);
	c *= mix(0.62, 1.18, n) * mix(0.88, 1.08, fine) * mix(0.93, 1.03, thread);
	ALBEDO = c;
	ROUGHNESS = clamp(rough + (n - 0.5) * 0.35, 0.08, 1.0);
	if (!FRONT_FACING) { NORMAL = -NORMAL; ALBEDO *= 0.4; }
}
