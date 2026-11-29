shader_type canvas_item;

// Pixel-snapped iris transition with a crisp gold border ring.
// radius = 1.35 -> fully open (transparent), radius = 0.0 -> fully closed (solid dark).

uniform float radius : hint_range(0.0, 1.5) = 1.35;
uniform vec4 warna : source_color = vec4(0.051, 0.043, 0.078, 1.0);
uniform vec4 warna_ring : source_color = vec4(0.95, 0.78, 0.28, 1.0);
uniform float aspect = 1.7777778;
uniform float pixel_w = 384.0;
uniform float pixel_h = 216.0;

void fragment() {
	vec2 puv = (floor(UV * vec2(pixel_w, pixel_h)) + 0.5) / vec2(pixel_w, pixel_h);
	vec2 d = (puv - 0.5) * vec2(aspect, 1.0);
	float dist = length(d);

	if (dist < radius) {
		COLOR = vec4(0.0);
	} else if (radius > 0.015 && radius < 1.15 && dist < radius + 0.022) {
		COLOR = warna_ring;
	} else {
		COLOR = warna;
	}
}
