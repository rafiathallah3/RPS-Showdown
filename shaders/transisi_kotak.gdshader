shader_type canvas_item;

// Column-cascade 1:1 square grid transition.
// Cover (membalik = false): squares grow top-to-bottom per column until filling screen.
// Reveal (membalik = true): squares shrink top-to-bottom per column to reveal target scene.

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 warna : source_color = vec4(0.051, 0.043, 0.078, 1.0);
uniform vec4 warna_tepi : source_color = vec4(0.145, 0.118, 0.220, 1.0);
uniform float cols = 16.0;
uniform float rows = 9.0;
uniform bool membalik = false;

void fragment() {
	vec2 grid_uv = vec2(UV.x * cols, UV.y * rows);
	vec2 cell = floor(grid_uv);
	vec2 local = fract(grid_uv) - 0.5;

	float row_t = cell.y / max(rows - 1.0, 1.0);
	float col_t = cell.x / max(cols - 1.0, 1.0);

	// Top-to-bottom cascade in every column with a subtle left-to-right wave.
	float delay = row_t * 0.52 + col_t * 0.06;
	float local_p = clamp((progress - delay) / 0.42, 0.0, 1.0);

	float half_size = membalik ? ((1.0 - local_p) * 0.505) : (local_p * 0.505);
	float dist = max(abs(local.x), abs(local.y));

	if (half_size <= 0.002 || dist > half_size) {
		COLOR = vec4(0.0);
	} else {
		// Subtle 1-pixel inner highlight while squares are actively growing/shrinking.
		bool is_edge = (half_size < 0.495) && (dist > half_size - 0.055);
		COLOR = is_edge ? warna_tepi : warna;
	}
}
