shader_type canvas_item;
// Soft fog drifting slowly over the area. The texture is a seamless noise.

uniform vec2 tiling = vec2(2.5, 1.2);
uniform vec2 speed = vec2(0.012, 0.004);
uniform vec4 fog_color : source_color = vec4(0.72, 0.82, 0.88, 1.0);
uniform float strength : hint_range(0.0, 1.0) = 0.13;

void fragment() {
	vec2 uv = UV * tiling;
	float a = texture(TEXTURE, uv + TIME * speed).r;
	float b = texture(TEXTURE, uv * 1.7 - TIME * speed * 0.6).r;
	float n = (a + b) * 0.5;
	COLOR = vec4(fog_color.rgb, smoothstep(0.42, 0.8, n) * strength);
}
