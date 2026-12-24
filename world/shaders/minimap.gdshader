shader_type canvas_item;
uniform vec3 ring = vec3(0.5, 0.5, 2.0); // the Front, in map units
uniform float painted = 0.0; // 1 = the texture is already a finished map
uniform float line = 0.0; // 1 = draw height rings (full map)
void fragment() {
	float h = texture(TEXTURE, UV).r; vec2 e = TEXTURE_PIXEL_SIZE;
	float slope = texture(TEXTURE, UV + vec2(e.x, 0.0)).r - texture(TEXTURE, UV - vec2(e.x, 0.0)).r + texture(TEXTURE, UV + vec2(0.0, e.y)).r - texture(TEXTURE, UV - vec2(0.0, e.y)).r;
	vec3 c = mix(vec3(0.27, 0.27, 0.24), vec3(0.68, 0.65, 0.55), clamp(h / 17.0, 0.0, 1.0)) * clamp(1.0 + slope * 0.28, 0.5, 1.5);
	if (h < 0.0) c = mix(vec3(0.07, 0.17, 0.20), vec3(0.03, 0.08, 0.11), clamp(-h / 3.0, 0.0, 1.0));
	if (painted > 0.5) c = texture(TEXTURE, UV).rgb;
	if (distance(UV, ring.xy) > ring.z) c = mix(c, vec3(0.75, 0.16, 0.05), 0.45);
	COLOR = vec4(c, 0.9);
}
