class_name FloatingCombatText
extends Label
## Teks tempur melayang bergaya pixel-art wasteland untuk damage, crit, heal, blok perisai, dan bleed.

const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")


static func spawn(
	parent: Control,
	pos: Vector2,
	teks: String,
	warna: Color,
	ukuran_font: int = 22,
	crit: bool = false
) -> void:
	if parent == null or not is_instance_valid(parent) or teks.strip_edges() == "":
		return

	var lbl := FloatingCombatText.new()
	lbl.text = teks
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.z_index = 65
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", PIXEL_FONT)
	lbl.add_theme_font_size_override("font_size", ukuran_font + (4 if crit else 0))
	lbl.add_theme_color_override("font_color", warna)
	lbl.add_theme_color_override("font_outline_color", Color(0.051, 0.043, 0.078, 1.0))
	lbl.add_theme_constant_override("outline_size", 5 if crit else 4)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
	lbl.add_theme_constant_override("shadow_offset_x", 2)
	lbl.add_theme_constant_override("shadow_offset_y", 2)

	parent.add_child(lbl)
	lbl.reset_size()
	var ukuran: Vector2 = lbl.get_combined_minimum_size()
	lbl.size = ukuran
	lbl.pivot_offset = ukuran * 0.5

	var geser_acak_x: float = randf_range(-18.0, 18.0)
	var awal: Vector2 = Vector2(roundf(pos.x - ukuran.x * 0.5 + geser_acak_x), roundf(pos.y - ukuran.y * 0.5))
	var naik_y: float = 52.0 if crit else 42.0
	lbl.position = awal
	lbl.scale = Vector2(1.42, 1.42) if crit else Vector2(1.24, 1.24)
	lbl.modulate.a = 0.0

	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "modulate:a", 1.0, 0.08)
	tw.tween_property(lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(lbl):
			var eased: float = 1.0 - pow(1.0 - t, 2.4)
			lbl.position = Vector2(awal.x, roundf(awal.y - naik_y * eased))
	, 0.0, 1.0, 0.85)
	tw.chain().set_parallel(false)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if is_instance_valid(lbl):
			lbl.queue_free()
	)
