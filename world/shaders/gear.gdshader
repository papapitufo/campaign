shader_type spatial;
// Character surfaces: COLOR.r is baked edge wear.
uniform vec3 base : source_color = vec3(0.2); uniform vec3 worn : source_color = vec3(0.5);
uniform float rough = 0.5; uniform float metal = 0.0; uniform float weave = 0.0; uniform float salt = 0.2; uniform float chip = 1.0;
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
varying vec3 op; varying vec3 on;
void vertex() { op = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; on = abs(NORMAL); }
float tri(float s) { vec3 w = on / (on.x + on.y + on.z); return texture(noise_tex, op.zy * s).r * w.x + texture(noise_tex, op.xz * s).r * w.y + texture(noise_tex, op.xy * s).r * w.z; }
void fragment() {
	float n = tri(1.3); float f = tri(6.0);
	vec3 c = base * mix(0.75, 1.30, n) * mix(0.85, 1.12, f);
	float w = smoothstep(0.35, 0.75, COLOR.r + (f - 0.5) * 0.9) * (1.0 - step(0.5, weave)) + smoothstep(0.74, 0.80, f) * 0.5 * (1.0 - step(0.5, weave));
	w *= chip;
	c = mix(c, worn, clamp(w, 0.0, 1.0));
	c *= 1.0 - weave * 0.22 * (0.5 + 0.5 * sin((op.x + op.y) * 1500.0)) ;
	c = mix(c, vec3(0.42, 0.40, 0.36), salt * smoothstep(0.55, 0.15, op.y + (n - 0.5) * 0.6));
	ALBEDO = c; ROUGHNESS = clamp(rough + (f - 0.5) * 0.4, 0.08, 1.0); METALLIC = mix(metal, 0.85, clamp(w, 0.0, 1.0) * step(0.01, metal));
}
