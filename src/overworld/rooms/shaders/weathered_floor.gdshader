shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.18, 0.20, 0.24, 1.0);
uniform float tile_count : hint_range(4.0, 24.0) = 10.0;
uniform float grime_strength : hint_range(0.0, 0.6) = 0.26;
uniform float crack_strength : hint_range(0.0, 0.5) = 0.22;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * noise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	vec3 col = base_color.rgb;

	// Subtle weathered concrete/tile grid
	vec2 grid_uv = uv * tile_count;
	vec2 cell_id = floor(grid_uv);
	vec2 cell_f = fract(grid_uv);
	float seam_x = smoothstep(0.0, 0.035, cell_f.x) * smoothstep(0.0, 0.035, 1.0 - cell_f.x);
	float seam_y = smoothstep(0.0, 0.035, cell_f.y) * smoothstep(0.0, 0.035, 1.0 - cell_f.y);
	float seam = seam_x * seam_y;

	// Per-tile tonal variation
	float tile_tint = (hash21(cell_id) - 0.5) * 0.07;
	col += tile_tint;

	// Darken grout/seams
	col *= mix(0.76, 1.0, seam);

	// Organic grime & moisture stains
	float grime = fbm(uv * 5.5 + vec2(2.1, 7.3));
	float grime_mask = smoothstep(0.38, 0.78, grime);
	col *= mix(1.0, 1.0 - grime_strength, grime_mask);

	// Fine surface grit
	float grit = (hash21(floor(uv * 240.0)) - 0.5) * 0.045;
	col += grit;

	// Subtle procedural crack lines
	float c1 = abs(fbm(uv * 9.0 + vec2(11.4, 3.2)) - 0.5);
	float crack = 1.0 - smoothstep(0.0, 0.022, c1);
	col *= mix(1.0, 1.0 - crack_strength, crack * 0.85);

	// Perimeter ambient occlusion near walls
	vec2 edge = min(uv, 1.0 - uv);
	float edge_dist = min(edge.x, edge.y);
	float ao = smoothstep(0.0, 0.12, edge_dist);
	col *= mix(0.58, 1.0, ao);

	COLOR = vec4(clamp(col, 0.0, 1.0), base_color.a);
}
