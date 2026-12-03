shader_type canvas_item;
// Keeps only what is drawn inside a circle (in the node's local coordinates).

uniform vec2 center = vec2(75.0, 75.0);
uniform float radius = 71.0;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	float d = distance(local_pos, center);
	COLOR.a *= 1.0 - smoothstep(radius - 1.5, radius, d);
}
