shader_type spatial;
render_mode depth_draw_never, cull_back;
// Tinted glass: see-through face on, a mirror at a glance.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float dust = smoothstep(0.45, 0.85, texture(noise_tex, lp.zy * 0.6).r) * 0.10;
	ALBEDO = mix(vec3(0.010, 0.016, 0.018), vec3(0.3, 0.28, 0.25), dust); ROUGHNESS = 0.03 + dust; METALLIC = 0.0; SPECULAR = 0.9;
	ALPHA = clamp(mix(0.42, 0.95, f) + dust, 0.0, 1.0);
}
