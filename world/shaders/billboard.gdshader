shader_type spatial;
// Big moving screens for the square. No real brands: colour, shapes and motion.
varying flat float id; varying vec2 size;
void vertex() { id = fract(sin(dot(MODEL_MATRIX[3].xyz, vec3(12.9, 78.2, 37.7))) * 4375.5); size = vec2(length(MODEL_MATRIX[2].xyz), length(MODEL_MATRIX[1].xyz)); }
vec3 hue(float h) { return 0.5 + 0.5 * cos(6.283 * (h + vec3(0.0, 0.33, 0.67))); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(size.x / size.y, 1.0); float t = TIME * 0.25 + id * 20.0; float k = floor(id * 4.0);
	vec3 a = hue(id + floor(t * 0.4) * 0.17), b = hue(id * 3.0 + 0.45); vec3 c;
	if (k < 1.0) { float r = length(p - vec2(sin(t) * 0.25, 0.0)); c = mix(a * 0.35, b, smoothstep(0.02, 0.0, abs(fract(r * 3.0 - t) - 0.5) - 0.22)); }
	else if (k < 2.0) { float w = sin(p.x * 5.0 + t * 2.0) * 0.12 + sin(p.x * 11.0 - t * 3.0) * 0.05; c = mix(a, b * 0.5, smoothstep(-0.01, 0.01, p.y - w)); c = mix(c, vec3(1.0, 0.95, 0.85), smoothstep(0.03, 0.02, length(p - vec2(0.2, 0.25)) - 0.10)); }
	else if (k < 3.0) { vec2 g = fract((p + vec2(t * 0.15, 0.0)) * 5.0) - 0.5; vec2 i = floor((p + vec2(t * 0.15, 0.0)) * 5.0); float s = 0.15 + 0.3 * (0.5 + 0.5 * sin(t * 3.0 + i.x * 1.3 + i.y * 2.1)); c = mix(a * 0.18, mix(b, a, fract(i.x * 0.37 + i.y * 0.61)), smoothstep(0.02, 0.0, length(g) - s)); }
	else { float d = p.x + p.y; c = mix(a, b, step(0.5, fract(d * 1.5 - t))) * (0.7 + 0.3 * smoothstep(-0.5, 0.5, p.y)); }
	vec2 e = smoothstep(vec2(0.0), fwidth(UV) + 0.006, 0.5 - abs(UV - 0.5)); float dots = 0.88 + 0.12 * step(0.35, fract(UV.y * size.y * 9.0)) ;
	ALBEDO = vec3(0.02); EMISSION = c * c * 1.5 * dots * e.x * e.y; ROUGHNESS = 0.3;
}
