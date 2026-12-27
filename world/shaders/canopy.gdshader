shader_type spatial;
render_mode cull_disabled;
// Parachute cloth. COLOR: r = which colour (0 white, 0.5 dark, 1 accent), g = 1 for lines, b = how loose the cloth is here. UV.x runs from seam to seam of a cell.
uniform vec3 accent : source_color = vec3(0.7, 0.4, 0.05);
uniform float slack = 0.0; // 0 flying, 1 collapsed
void vertex() {
	float loose = COLOR.b * (1.0 - COLOR.g);
	VERTEX += NORMAL * loose * (sin(TIME * 11.0 + VERTEX.x * 3.1 + VERTEX.z * 5.0) * 0.022 + sin(TIME * 23.0 + VERTEX.x * 7.0) * 0.008) * (1.0 + slack * 7.0);
}
void fragment() {
	vec3 c = COLOR.r > 0.75 ? accent : (COLOR.r > 0.25 ? vec3(0.035, 0.038, 0.045) : vec3(0.74, 0.72, 0.67));
	float seam = smoothstep(0.045, 0.0, min(UV.x, 1.0 - UV.x));
	vec2 g = abs(fract(UV * vec2(9.0, 22.0)) - 0.5);
	float grid = smoothstep(0.44, 0.5, max(g.x, g.y)) * (1.0 - smoothstep(0.02, 0.10, fwidth(UV.y)));
	c *= 1.0 - seam * 0.45 - grid * 0.10;
	if (COLOR.g > 0.5) c = vec3(0.10, 0.10, 0.11);
	ALBEDO = c;
	ROUGHNESS = 0.62;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	BACKLIGHT = c * 0.75 * (1.0 - COLOR.g); // the sun shines through
}
