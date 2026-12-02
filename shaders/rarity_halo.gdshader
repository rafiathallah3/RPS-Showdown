shader_type canvas_item;
// Soft pixel-dithered radial halo for WorldItem rarity drops (no hard square edges).

uniform vec4 halo_color : source_color = vec4(0.95, 0.78, 0.28, 1.0);
uniform float base_alpha : hint_range(0.0, 1.0) = 0.45;
uniform float pulse_amp : hint_range(0.0, 0.5) = 0.16;
uniform float pulse_speed : hint_range(0.2, 6.0) = 2.2;
uniform float pixel_steps : hint_range(8.0, 32.0) = 18.0;

void fragment() {
	vec2 p = floor(UV * pixel_steps) / pixel_steps;
	vec2 centered = (p + vec2(0.5 / pixel_steps) - vec2(0.5)) * 2.0;
	float dist = length(centered);

	float pulse = 0.5 + 0.5 * sin(TIME * pulse_speed);
	float radius = 0.88 + pulse * 0.10;
	float radial = clamp(1.0 - (dist / radius), 0.0, 1.0);
	radial = radial * radial;

	// Subtle crisp inner ring highlight
	float ring = smoothstep(0.18, 0.0, abs(dist - (0.48 + pulse * 0.06))) * 0.28;

	// Pixel checkerboard dither at outer rim for authentic pixel-art falloff
	vec2 cell = floor(UV * pixel_steps);
	float checker = mod(cell.x + cell.y, 2.0);
	float dither_mask = step(0.12 + checker * 0.08, radial + ring);

	float alpha = (radial + ring) * (base_alpha + pulse * pulse_amp) * dither_mask;
	COLOR = vec4(halo_color.rgb, clamp(alpha, 0.0, 0.88));
}
