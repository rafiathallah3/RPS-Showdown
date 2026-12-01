shader_type canvas_item;

uniform vec4 color_edge : source_color = vec4(0.055, 0.043, 0.063, 1.0);
uniform vec4 color_center : source_color = vec4(0.145, 0.118, 0.125, 1.0);
uniform vec4 color_spotlight : source_color = vec4(0.24, 0.18, 0.15, 1.0);
uniform vec4 color_blood : source_color = vec4(0.62, 0.08, 0.10, 1.0);
uniform float damage_flash : hint_range(0.0, 1.0) = 0.0;
uniform float pixel_size : hint_range(1.0, 8.0) = 3.0;
uniform float grime_strength : hint_range(0.0, 0.25) = 0.075;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 pix_uv = floor(UV * res / pixel_size) * pixel_size / res;

	// Dim overhead spotlight slightly above center
	vec2 spot_center = vec2(0.5, 0.44);
	vec2 d = (pix_uv - spot_center) * vec2(1.15, 1.35);
	float dist = length(d);

	// Subtle Isaac/basement flickering overhead bulb
	float flicker = 0.94 + 0.04 * sin(TIME * 7.3) + 0.02 * sin(TIME * 19.1);

	float spot = smoothstep(0.82, 0.08, dist) * flicker;
	vec3 col = mix(color_edge.rgb, color_center.rgb, smoothstep(0.95, 0.15, dist));
	col = mix(col, color_spotlight.rgb, spot * 0.48);

	// Subtle pixel grime / concrete grain
	float n = hash21(floor(UV * res / pixel_size) + floor(TIME * 4.0) * 0.01);
	float static_grime = hash21(floor(UV * res / (pixel_size * 2.0)));
	col += (static_grime - 0.5) * grime_strength;
	col += (n - 0.5) * 0.018;

	// Subtle horizontal scan/concrete floor horizon line
	float floor_band = smoothstep(0.62, 0.65, pix_uv.y);
	col = mix(col, col * 0.78, floor_band * 0.45);

	// Heavy dark vignette
	float vig = smoothstep(0.35, 1.05, length((UV - 0.5) * vec2(1.35, 1.25)));
	col = mix(col, color_edge.rgb * 0.55, vig * 0.72);

	// Blood-red damage vignette flash
	if (damage_flash > 0.001) {
		float blood_ring = smoothstep(0.20, 0.95, length((UV - 0.5) * vec2(1.25, 1.2)));
		col = mix(col, color_blood.rgb, blood_ring * damage_flash * 0.85);
	}

	COLOR = vec4(col, 1.0);
}
