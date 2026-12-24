shader_type spatial;
// World-projected scan texture with rain streaks, a tide line and optional standing water.
uniform sampler2D tex_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform float tile = 3.0;
uniform float puddles = 0.0;
uniform float tide_line = 2.4;
uniform float crust_amt = 0.45;
uniform float grime = 1.0; // 0 = clean and well kept
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 a = abs(wn); vec2 uv = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy); uv.y = a.y > 0.6 ? uv.y : -uv.y;
	vec2 t = uv / tile;
	float n = texture(noise_tex, uv / 23.0).r; float f = texture(noise_tex, uv / 5.0 + 0.3).r;
	vec3 c = texture(tex_a, t).rgb * tint * mix(mix(0.90, 0.55, grime), mix(1.06, 1.15, grime), n);
	float side = 1.0 - smoothstep(0.5, 0.7, a.y);
	float streak = texture(noise_tex, vec2(uv.x / 2.2, uv.y / 40.0)).r;
	c *= mix(1.0, smoothstep(0.30, 0.62, streak) * 0.6 + 0.4, side * grime);
	float line = wp.y + (f - 0.5) * 0.16 + (n - 0.5) * 0.12;
	float below = side * (1.0 - smoothstep(tide_line - 0.1, tide_line + 0.1, line));
	float crust = side * smoothstep(tide_line - 0.10, tide_line, line) * (1.0 - smoothstep(tide_line, tide_line + 0.55, line)) * smoothstep(0.35, 0.65, f);
	c = mix(c, c * vec3(0.42, 0.47, 0.42), below); c = mix(c, vec3(0.50, 0.49, 0.45), crust * crust_amt);
	float r = texture(tex_r, t).r;
	float wet = puddles * (1.0 - side) * smoothstep(0.56, 0.44, n * 0.6 + f * 0.4);
	c *= mix(1.0, 0.5, max(wet, puddles * (1.0 - side) * 0.6));
	ALBEDO = c; ROUGHNESS = mix(mix(r, r * 0.55, max(below, puddles * (1.0 - side))), 0.02, wet);
	vec3 nm = texture(tex_n, t).rgb; NORMAL_MAP = nm; NORMAL_MAP_DEPTH = mix(1.0, 0.0, wet);
	TANGENT = normalize((VIEW_MATRIX * vec4(a.y > 0.6 ? vec3(1,0,0) : (a.x > a.z ? vec3(0,0,1) : vec3(1,0,0)), 0.0)).xyz);
	BINORMAL = normalize((VIEW_MATRIX * vec4(a.y > 0.6 ? vec3(0,0,1) : vec3(0,-1,0), 0.0)).xyz);
}
