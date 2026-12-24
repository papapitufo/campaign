shader_type canvas_item;
// The view through a telescopic sight: black tube, soft lens edge, fine etched lines.
uniform vec2 size = vec2(1920.0, 1080.0);
float line(float d, float w) { return 1.0 - smoothstep(w, w + 1.0, abs(d)); }
void fragment() {
	vec2 p = (UV - 0.5) * size; float px = size.y / 1080.0; float r = length(p); float R = size.y * 0.455;
	float shade = smoothstep(R * 0.80, R, r) * 0.55; // lens falls off towards the rim
	float tube = smoothstep(R - 1.5, R + 1.5, r);
	vec2 a = abs(p); float ink = 0.0;
	float gap = 9.0 * px; float thick = R * 0.42;
	ink = max(ink, line(p.y, 0.6 * px) * step(gap, a.x)); ink = max(ink, line(p.x, 0.6 * px) * step(gap, a.y));
	ink = max(ink, line(p.y, 3.0 * px) * step(thick, a.x)); ink = max(ink, line(p.x, 3.0 * px) * step(thick, a.y));
	float s = R * 0.084; // small ticks along both lines
	ink = max(ink, line(mod(p.x + s * 0.5, s) - s * 0.5, 0.6 * px) * step(a.y, 5.0 * px) * step(s * 0.5, a.x) * step(a.x, thick));
	ink = max(ink, line(mod(p.y + s * 0.5, s) - s * 0.5, 0.6 * px) * step(a.x, 5.0 * px) * step(s * 0.5, a.y) * step(a.y, thick));
	float dot_ = 1.0 - smoothstep(1.6 * px, 1.6 * px + 1.2, r);
	vec4 c = vec4(0.0, 0.0, 0.0, max(shade, ink * 0.85));
	c = mix(c, vec4(0.95, 0.10, 0.04, 1.0), dot_);
	COLOR = mix(c, vec4(0.004, 0.004, 0.005, 1.0), tube);
}
