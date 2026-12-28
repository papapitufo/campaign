shader_type spatial;
render_mode cull_disabled;
// Grass: COLOR r = sway, g = its own number, b = how far up the blade
uniform vec3 low : source_color = vec3(0.07, 0.11, 0.03);
uniform vec3 high : source_color = vec3(0.32, 0.42, 0.13);
uniform vec3 dry : source_color = vec3(0.52, 0.48, 0.24);
uniform float seeds = 0.0;
varying float one; varying float up;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; one = fract(COLOR.g + fract(sin(dot(MODEL_MATRIX[3].xz, vec2(12.9, 78.2))) * 437.5)); up = COLOR.b;
	float s = sin(TIME * 1.5 + w.x * 0.5 + w.z * 0.4) + 0.5 * sin(TIME * 3.7 + w.x * 2.0 + COLOR.g * 6.0);
	VERTEX += vec3(s, 0.0, s * 0.6) * 0.13 * COLOR.r * up;
}
void fragment() {
	vec3 c = mix(low, mix(high, dry, smoothstep(0.55, 1.0, one)), up); c = mix(c, vec3(0.62, 0.52, 0.34), seeds * smoothstep(0.80, 0.95, up) * step(0.5, one));
	ALBEDO = c; ROUGHNESS = 0.7; SPECULAR = 0.2; BACKLIGHT = c * 0.5; AO = mix(0.5, 1.0, up); AO_LIGHT_AFFECT = 0.4;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
