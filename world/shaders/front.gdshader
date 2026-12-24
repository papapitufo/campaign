shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
// The Front: a curtain of burning static. Bright where it cuts the ground, thinning with height.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform float moving = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float u = UV.x; float y = wp.y;
	float d = texture(depth_tex, SCREEN_UV).r; vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float gap = max(0.0, -q.z / q.w + VERTEX.z); float cut = exp(-gap * 2.6) ; // glow where it meets things
	float far = clamp(-VERTEX.z / 140.0, 0.0, 1.0);
	float a = texture(noise_tex, vec2(u * 0.055, y * 0.022 - TIME * 0.10)).r;
	float b = texture(noise_tex, vec2(u * 0.19 + 0.3, y * 0.011 - TIME * 0.31)).r;
	float veil = smoothstep(0.30, 0.85, a * 0.55 + b * 0.55);
	float cell = floor(u * 1.6); float beam = smoothstep(0.75, 1.0, texture(noise_tex, vec2(cell * 0.0371, TIME * 0.045)).r + 0.22) * smoothstep(0.5, 0.1, abs(fract(u * 1.6) - 0.5));
	float scan = 0.82 + 0.18 * sin(y * 9.0 - TIME * 7.0) * (1.0 - far);
	float up = exp(-max(y, 0.0) * 0.022);
	float v = (0.16 + veil * 0.62 + beam * 0.30) * up * scan;
	vec3 hot = vec3(1.0, 0.10, 0.012); vec3 pale = vec3(1.0, 0.34, 0.07);
	ALBEDO = mix(hot, pale, clamp(veil * 0.5 + cut, 0.0, 1.0)) * (0.55 + veil * 0.7 + cut * 2.2) * (1.0 + moving * 0.35);
	ALPHA = clamp(v * mix(0.62, 0.85, far) + cut * 0.75, 0.0, 0.94) * smoothstep(0.35, 2.2, -VERTEX.z);
}
