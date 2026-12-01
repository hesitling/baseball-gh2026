shader_type canvas_item;

uniform vec2 size_px = vec2(1760.0, 920.0);

void fragment() {
	vec2 point = UV * size_px;
	vec2 fine = min(mod(point, 40.0), 40.0 - mod(point, 40.0));
	vec2 coarse = min(mod(point, 160.0), 160.0 - mod(point, 160.0));
	vec2 edge = min(point, size_px - point);
	float grid = 1.0 - smoothstep(0.0, 1.7, min(fine.x, fine.y));
	float seams = 1.0 - smoothstep(0.0, 2.1, min(coarse.x, coarse.y));
	float border = 1.0 - smoothstep(1.0, 3.0, min(edge.x, edge.y));
	float center = length(point - size_px * 0.5);
	float marking = 1.0 - smoothstep(0.35, 2.15, abs(center - 106.0));
	COLOR.rgb += vec3(0.085, 0.125, 0.13) * (grid * 0.35 + seams * 0.55 + border + marking * 0.7);
}
