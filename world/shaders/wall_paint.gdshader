shader_type spatial;
render_mode depth_draw_opaque;
// Paint and paper on walls, from art/city/grit.py: it fades, flakes off and runs. INSTANCE_CUSTOM: corner and size in the picture.
// COLOR.r random, COLOR.g how worn, COLOR.b 1 for paper.
uniform sampler2D art : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying flat vec4 cut; varying vec3 seed; varying vec2 metres;
void vertex() { cut = INSTANCE_CUSTOM; seed = COLOR.rgb; metres = UV * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz)); }
void fragment() {
	vec2 q = metres + seed.r * 19.0; float paper = step(0.5, seed.b);
	float big = texture(noise_tex, q / 9.0).r; float mid = texture(noise_tex, q / 2.1 + 0.3).r; float fine = texture(noise_tex, q / 0.45).r;
	float run = texture(noise_tex, vec2(q.x / 1.3, q.y / 30.0)).r;
	vec2 uv = UV; uv.x += paper * (mid - 0.5) * 0.012;
	vec4 c = texture(art, cut.xy + uv * cut.zw);
	float worn = seed.g; float left = big * 0.45 + mid * 0.35 + fine * 0.20; // what has not flaked off yet
	vec2 e = min(UV, 1.0 - UV) * vec2(cut.z, cut.w) * 24.0; float rim = min(e.x, e.y);
	float gone = mix(smoothstep(worn * 0.34 + 0.27, worn * 0.34 + 0.21, left), smoothstep(0.42, 0.36, left + min(rim, 0.6) * 0.35 - worn * 0.12), paper);
	vec3 p = c.rgb; float grey = dot(p, vec3(0.3, 0.5, 0.2)); p = mix(p, vec3(grey), 0.12 + 0.28 * worn); p = mix(p, vec3(0.42, 0.40, 0.36), 0.10 + 0.22 * worn * (1.0 - paper));
	p *= mix(0.72, 1.08, big) * (1.0 - 0.45 * smoothstep(0.5, 0.75, run) * (0.4 + worn));
	ALBEDO = p; ROUGHNESS = 0.9; SPECULAR = 0.2;
	ALPHA = smoothstep(0.35, 0.65, c.a) * (1.0 - gone); ALPHA_SCISSOR_THRESHOLD = 0.5;
}
