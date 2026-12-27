shader_type spatial;
render_mode cull_disabled, depth_draw_always;
// Shallow sea: summed directional waves, colour by depth, foam where it meets land.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 shallow : source_color = vec3(0.20, 0.42, 0.40);
uniform vec3 deep : source_color = vec3(0.02, 0.09, 0.12);
uniform vec4 dug = vec4(0.0); // x0, z0, x1, z1: dry rooms below the waterline
varying vec3 wp;
vec3 wave(vec2 p, vec2 d, float len, float amp, float spd) {
	float k = TAU / len;
	float f = k * dot(d, p) + TIME * spd;
	return vec3(k * amp * cos(f) * d.x, amp * sin(f), k * amp * cos(f) * d.y);
}
vec3 waves(vec2 p) {
	return wave(p, normalize(vec2(0.2, 1.0)), 17.0, 0.10, -1.1)
		+ wave(p, normalize(vec2(-0.5, 1.0)), 9.0, 0.05, -1.6)
		+ wave(p, normalize(vec2(0.8, 0.7)), 4.7, 0.022, -2.2);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += waves(wp.xz).y;
	wp.y += waves(wp.xz).y;
}
void fragment() {
	if (wp.x > dug.x && wp.z > dug.y && wp.x < dug.z && wp.z < dug.w) discard;
	vec3 w = waves(wp.xz);
	vec2 r1 = texture(noise_tex, wp.xz / 7.0 + TIME * vec2(0.012, 0.020)).rg - 0.5;
	vec2 r2 = texture(noise_tex, wp.xz / 3.1 - TIME * vec2(0.021, 0.010)).rg - 0.5;
	vec3 n = normalize(vec3(-w.x - r1.r * 0.25 - r2.r * 0.18, 1.0, -w.z - r1.r * 0.18 + r2.r * 0.22));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float d = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float thick = max(0.0, VERTEX.z - v.z / v.w);
	float absorb = 1.0 - exp(-thick * 0.55);
	vec3 behind = textureLod(screen_tex, SCREEN_UV + n.xz * 0.03 * absorb, 0.0).rgb;
	vec3 body = mix(shallow, deep, smoothstep(0.0, 0.95, absorb));
	float fn = texture(noise_tex, wp.xz / 5.0 + TIME * 0.02).r;
	float lap = 0.5 + 0.5 * sin(TIME * 0.9 + thick * 5.0);
	float foam = smoothstep(0.55, 0.0, thick) * smoothstep(0.35, 0.62, fn + lap * 0.18);
	ALBEDO = mix(body * absorb, vec3(0.92), foam);
	EMISSION = behind * (1.0 - absorb) * (1.0 - foam);
	ROUGHNESS = mix(0.05, 0.7, foam);
	SPECULAR = 0.5;
}
