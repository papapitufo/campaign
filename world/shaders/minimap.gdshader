shader_type canvas_item;
uniform float sea = 0.0;
uniform float goal = 0.0;
void fragment() {
	float h = texture(TEXTURE, UV).r;
	vec3 land = mix(vec3(0.42, 0.36, 0.27), vec3(0.95, 0.88, 0.70), clamp(h / 17.0, 0.0, 1.0));
	vec3 c = h < goal ? mix(land, vec3(0.85, 0.35, 0.15), 0.40) : land;
	if (h < sea) c = mix(vec3(0.05, 0.24, 0.30), vec3(0.01, 0.10, 0.15), clamp((sea - h) / 5.0, 0.0, 1.0));
	COLOR = vec4(c, 0.88);
}
