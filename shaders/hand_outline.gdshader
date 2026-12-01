shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.95, 0.86, 0.65, 0.62);
uniform float outline_width : hint_range(1.0, 4.0) = 2.0;
uniform float fill_alpha : hint_range(0.0, 0.35) = 0.08;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.5;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
	float center_a = texture(TEXTURE, UV).a;

	float max_a = 0.0;
	max_a = max(max_a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);

	float min_a = 1.0;
	min_a = min(min_a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	min_a = min(min_a, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
	min_a = min(min_a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	min_a = min(min_a, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);

	float outer_edge = step(0.1, max_a) * (1.0 - step(0.1, center_a));
	float inner_edge = step(0.1, center_a) * (1.0 - step(0.1, min_a));
	float edge = clamp(outer_edge + inner_edge, 0.0, 1.0);

	float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);
	float alpha = (edge * outline_color.a + step(0.1, center_a) * (1.0 - edge) * fill_alpha) * pulse;
	COLOR = vec4(outline_color.rgb, alpha);
}
