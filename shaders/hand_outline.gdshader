shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.95, 0.86, 0.65, 0.62);
uniform float outline_width : hint_range(1.0, 4.0) = 2.0;
uniform float fill_alpha : hint_range(0.0, 0.35) = 0.08;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.5;

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * outline_width;
	float center_a = texture(TEXTURE, UV).a;

	float a_r = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
	float a_l = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
	float a_d = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
	float a_u = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;

	float max_a = max(max(a_r, a_l), max(a_d, a_u));
	max_a = max(max_a, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
	max_a = max(max_a, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);

	float min_a = min(min(a_r, a_l), min(a_d, a_u));

	float outer_edge = step(0.1, max_a) * (1.0 - step(0.1, center_a));
	float inner_edge = step(0.1, center_a) * (1.0 - step(0.1, min_a));
	float edge = clamp(outer_edge + inner_edge, 0.0, 1.0);

	float pulse = 0.82 + 0.18 * sin(TIME * pulse_speed);
	float alpha = (edge * outline_color.a + step(0.1, center_a) * (1.0 - edge) * fill_alpha) * pulse;
	COLOR = vec4(outline_color.rgb, alpha);
}
