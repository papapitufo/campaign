shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
// One billow of a smoke cloud: ragged edge, lit from above, drifting inside.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float amount = 0.0;
instance uniform float seed = 0.0;
void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz; float w = length(MODEL_MATRIX[0].xyz); float a = seed * 6.28;
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy * w;
	VERTEX = (VIEW_MATRIX * vec4(c + INV_VIEW_MATRIX[0].xyz * q.x + INV_VIEW_MATRIX[1].xyz * q.y, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	UV2 = q / max(w, 0.01);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float n = texture(noise_tex, UV * 0.42 + seed + TIME * 0.012).r; float f = texture(noise_tex, UV * 1.3 - seed * 3.0 - TIME * 0.02).r;
	float r = length(p) + (n - 0.5) * 0.9 + (f - 0.5) * 0.35;
	float d = texture(depth_tex, SCREEN_UV).r; vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0); float gap = -v.z / v.w + VERTEX.z;
	float light = clamp(0.55 + UV2.y * 0.05 + (f - 0.5) * 1.1 + (n - 0.5) * 0.8 + (seed - 0.5) * 0.25, 0.0, 1.0);
	ALBEDO = mix(vec3(0.17, 0.165, 0.165), vec3(0.52, 0.49, 0.46), light);
	ALPHA = (1.0 - smoothstep(0.45, 0.95, r)) * amount * clamp(gap * 1.2, 0.0, 1.0) * smoothstep(0.1, 1.0, -VERTEX.z);
}
