shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Muzzle fire. COLOR.r = random, COLOR.g = 0 star facing the camera / 1 jet along the barrel (model -Z), COLOR.a = strength.
varying float seed; varying flat float jet; varying float power;
void vertex() {
	seed = COLOR.r * 37.0; jet = COLOR.g; power = COLOR.a;
	vec3 c = MODEL_MATRIX[3].xyz; vec3 z = -MODEL_MATRIX[2].xyz; float w = length(MODEL_MATRIX[0].xyz);
	vec3 to = normalize(CAMERA_POSITION_WORLD - c); vec3 p;
	if (jet > 0.5) { p = c + z * (VERTEX.y + 0.5) + normalize(cross(z, to) + vec3(1e-5)) * VERTEX.x * w; }
	else { vec3 r = INV_VIEW_MATRIX[0].xyz; vec3 u = INV_VIEW_MATRIX[1].xyz; p = c + (r * VERTEX.x + u * VERTEX.y) * w + to * 0.03; }
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz; POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}
float h(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float n1(float x) { float i = floor(x); return mix(h(i), h(i + 1.0), smoothstep(0.0, 1.0, fract(x))); }
void fragment() {
	float v;
	if (jet > 0.5) {
		float t = 1.0 - UV.y; float x = abs(UV.x - 0.5) * 2.0;
		float wide = (0.16 + 0.62 * sin(pow(t, 0.7) * 3.1416)) * (0.65 + 0.6 * n1(t * 7.0 + seed + UV.x * 2.0));
		v = clamp(1.0 - x / max(wide, 0.02), 0.0, 1.0) * (1.0 - t * t);
	} else {
		vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x) / 6.2832 + 0.5;
		float k = 7.0; float spike = pow(abs(cos((a + seed) * 3.1416 * 5.0)), 5.0) * (0.45 + 0.55 * h(floor((a + seed) * 5.0 + 0.5)));
		float reach_ = 0.22 + 0.75 * spike;
		v = clamp(1.0 - r / reach_, 0.0, 1.0);
	}
	v *= power;
	ALBEDO = mix(vec3(1.0, 0.22, 0.03), vec3(1.0, 0.72, 0.34), smoothstep(0.1, 0.65, v)) * (0.4 + v * 5.0);
	ALPHA = smoothstep(0.0, 0.25, v);
}
