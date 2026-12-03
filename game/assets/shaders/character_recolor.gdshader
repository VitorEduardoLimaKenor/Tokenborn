shader_type canvas_item;
// Recolors a painted character drawn with grey clothes and cyan light:
// - cyan pixels (the "light") take the chosen light color;
// - everything else (the grey cloak) is tinted with the chosen cloak color.

uniform vec4 cloak_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 light_color : source_color = vec4(0.247, 0.941, 0.878, 1.0);
uniform float cloak_strength : hint_range(0.0, 1.0) = 0.85;

// In fragment(), COLOR already includes the texture; keep the plain vertex color (modulate) here.
varying vec4 modulate_color;

void vertex() {
	modulate_color = COLOR;
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 src = texture(TEXTURE, UV);
	float v = max(src.r, max(src.g, src.b));

	// How "cyan light" a pixel is: green and blue clearly above red. Greys score 0.
	float cyanness = clamp(min(src.g, src.b) - src.r, 0.0, 1.0);
	float is_light = smoothstep(0.02, 0.18, cyanness);

	// Light: painted brightness in the new color; white-hot cores (high red) stay white.
	float whiteness = clamp(src.r / max(v, 0.001), 0.0, 1.0);
	vec3 light = mix(light_color.rgb * v * 1.1, vec3(v), whiteness * whiteness);

	// Cloak: painted shading tinted toward the chosen color (any leftover cyan is dropped).
	float l = luma(src.rgb);
	vec3 tint = cloak_color.rgb / max(luma(cloak_color.rgb), 0.05);
	vec3 cloak = mix(vec3(l), clamp(l * tint, 0.0, 1.0), cloak_strength);

	COLOR = vec4(mix(cloak, light, is_light), src.a) * modulate_color;
}
