shader_type canvas_item;
// Pixel-quantized wasteland burn & shatter dissolve for consumed combat item slots.

uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_size : hint_range(8.0, 64.0) = 24.0;
uniform vec4 edge_color : source_color = vec4(0.98, 0.72, 0.22, 1.0);
uniform float edge_width : hint_range(0.02, 0.25) = 0.12;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	if (dissolve <= 0.001) {
		COLOR = tex;
	} else {
		vec2 cell = floor(UV * pixel_size);
		float n = hash21(cell);
		// Bias slightly so edges and random pixels burn outward dramatically
		float radial = length((UV - vec2(0.5)) * 1.4);
		float threshold = mix(n, clamp(1.0 - radial * 0.45 + n * 0.55, 0.0, 1.0), 0.35);

		if (threshold < dissolve) {
			discard;
		}
		float edge = smoothstep(dissolve + edge_width, dissolve, threshold);
		vec3 col = mix(tex.rgb, edge_color.rgb * 1.35, edge);
		COLOR = vec4(col, tex.a);
	}
}
