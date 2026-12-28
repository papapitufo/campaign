shader_type spatial;
render_mode depth_draw_never, cull_back;
// Tinted glass: see-through face on, a mirror at a glance.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 lp;
// What the bodywork mirrors: road below, a ragged skyline with lit windows round about, sky above
vec3 street(vec3 r, vec3 at) {
	float az = atan(r.z, r.x) + (at.x + at.z) * 0.012; float slot = floor(az * 5.5); float tall = 0.16 + 0.55 * fract(sin(slot * 12.9898) * 43758.5);
	float edge = 0.012; float up = r.y; vec3 sky = mix(vec3(0.62, 0.70, 0.78), vec3(0.20, 0.36, 0.62), clamp(up * 1.25, 0.0, 1.0));
	vec2 w = vec2(fract(az * 38.0), fract(up * 26.0)); float win = step(0.35, w.x) * step(0.4, w.y); vec3 wall = mix(vec3(0.085, 0.078, 0.072), vec3(0.16, 0.13, 0.105), fract(sin(slot * 7.7) * 91.3)) * mix(1.25, 0.55, win);
	vec3 c = mix(wall, sky, smoothstep(tall - edge, tall + edge, up)); return mix(vec3(0.050, 0.050, 0.052), c, smoothstep(-0.03, 0.02, up));
}
void vertex() { lp = VERTEX; }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float dust = smoothstep(0.45, 0.85, texture(noise_tex, lp.zy * 0.6).r) * 0.10;
	ALBEDO = mix(vec3(0.010, 0.016, 0.018), vec3(0.3, 0.28, 0.25), dust); ROUGHNESS = 0.03 + dust; METALLIC = 0.0; SPECULAR = 0.9;
	vec3 rr = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz; RADIANCE = vec4(street(rr, (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 1.1, 1.0);
	ALPHA = clamp(mix(0.55, 0.96, f) + dust, 0.0, 1.0);
}
