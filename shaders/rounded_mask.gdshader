shader_type canvas_item;

uniform vec2 rect_size = vec2(352.0, 440.0);
uniform float radius = 13.0;

void fragment() {
	vec2 p = UV * rect_size;
	vec2 half_size = rect_size * 0.5;
	vec2 q = abs(p - half_size) - (half_size - vec2(radius));
	float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius;
	float mask = 1.0 - smoothstep(-1.0, 1.0, dist);
	COLOR.a *= mask;
}
