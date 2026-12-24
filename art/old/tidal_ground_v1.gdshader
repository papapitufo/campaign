shader_type spatial;
// Sand and rock blended by slope and noise, wet near the sea, with mirror-flat puddles.
uniform sampler2D sand_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rock_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform float sea_level = 0.0;
uniform float recolor = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 uv = wp.xz / 3.5;
	float big = texture(noise_tex, wp.xz / 90.0).r;
	float mid = texture(noise_tex, wp.xz / 23.0 + 0.37).r;
	float rock = smoothstep(0.56, 0.66, big * 0.65 + mid * 0.35);
	vec3 sand = mix(texture(sand_a, uv).rgb, texture(sand_a, uv * 0.23 + 0.5).rgb, 0.4);
	vec3 alb = mix(sand, texture(rock_a, uv * 0.8).rgb, rock);
	float rough = mix(texture(sand_r, uv).r, texture(rock_r, uv * 0.8).r, rock);
	vec3 nrm = mix(texture(sand_n, uv).rgb, texture(rock_n, uv * 0.8).rgb, rock);
	float lum = dot(alb, vec3(0.35, 0.45, 0.2));
	vec3 alien = mix(mix(vec3(1.10, 0.62, 0.78), vec3(1.25, 0.92, 0.72), smoothstep(3.0, 14.0, wp.y)), vec3(0.42, 0.40, 0.95), rock) * lum * 1.5;
	alb = mix(alb, alien, recolor);
	float above = wp.y - sea_level;
	float wet = 1.0 - smoothstep(0.1, 3.2, above + (mid - 0.5) * 2.0);
	float puddle = smoothstep(0.50, 0.42, mid * 0.6 + big * 0.4) * (1.0 - rock) * wet;
	alb *= mix(1.0, 0.45, wet);
	alb = mix(alb, alb * vec3(0.55, 0.62, 0.62), puddle);
	rough = mix(rough, max(rough * 0.6, 0.38), wet);
	rough = mix(rough, 0.03, smoothstep(0.35, 0.6, puddle));
	ALBEDO = alb;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = mix(1.1, 0.0, puddle);
}
