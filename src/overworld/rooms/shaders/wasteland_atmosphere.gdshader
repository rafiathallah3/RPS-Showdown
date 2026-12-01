shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 0.8) = 0.34;
uniform float grain_strength : hint_range(0.0, 0.12) = 0.028;
uniform vec4 tint_color : source_color = vec4(0.08, 0.06, 0.04, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	vec2 centered = uv - vec2(0.5);
	float dist = length(centered * vec2(1.15, 1.0));
	float vig = smoothstep(0.36, 0.88, dist) * vignette_strength;

	float grain = (hash(floor(uv * 320.0) + vec2(floor(TIME * 8.0), 0.0)) - 0.5) * grain_strength;
	float alpha = clamp(vig + abs(grain), 0.0, 0.75);

	COLOR = vec4(tint_color.rgb, alpha);
}
