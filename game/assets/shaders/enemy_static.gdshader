shader_type canvas_item;
// Provisional look for the "Fantasma de Ruído": grey, see-through, crawling with TV static.

uniform float strength : hint_range(0.0, 1.0) = 0.55;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float grey = dot(src.rgb, vec3(0.3, 0.59, 0.11));
	float frame = floor(TIME * 18.0);
	float n = hash(floor(UV * vec2(90.0, 120.0)) + frame);
	float band = step(0.93, hash(vec2(floor(UV.y * 40.0), frame)));
	vec3 col = mix(vec3(grey * 0.9), vec3(n), strength * 0.6);
	col = mix(col, vec3(1.0, 0.24, 0.55), band * 0.6);
	float a = src.a * (0.55 + 0.35 * n);
	COLOR = vec4(col, a);
}
