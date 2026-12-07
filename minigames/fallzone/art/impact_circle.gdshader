shader_type canvas_item;

void fragment() {
	vec2 offset = UV * 2.0 - 1.0;
	float radius = length(offset);
	float aa = max(fwidth(radius), 0.0001);
	COLOR.a *= 1.0 - smoothstep(1.0 - aa, 1.0, radius);
}
