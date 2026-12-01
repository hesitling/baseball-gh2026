shader_type canvas_item;

// Sprites share a unit disc. The scene sets its full size from the impact shape.
uniform bool dashed_outline = false;

void fragment() {
	vec2 offset = UV * 2.0 - 1.0;
	float radius = length(offset);
	float aa = max(fwidth(radius), 0.0001);
	float disc = 1.0 - smoothstep(1.0 - aa, 1.0, radius);
	float rim = smoothstep(0.96 - aa, 0.96, radius);
	if (dashed_outline) {
		float segment = fract(atan(offset.y, offset.x) * 2.54648);
		COLOR.a *= disc * rim * (1.0 - smoothstep(0.59, 0.67, segment));
	} else {
		COLOR.a *= disc * mix(0.28, 1.0, rim);
	}
}
