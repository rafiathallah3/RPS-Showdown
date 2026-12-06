extends CanvasLayer
## Debug-only performance overlay (toggle with F3).
## Zero overhead when hidden or in release builds.

var _label: Label = null
var _accum: float = 0.0


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	if not OS.is_debug_build():
		set_process_unhandled_input(false)
		return
	_label = Label.new()
	_label.visible = false
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.position = Vector2(8, 8)
	_label.add_theme_font_size_override("font_size", 12)
	_label.add_theme_color_override("font_color", Color(0.95, 0.90, 0.55, 1.0))
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.add_theme_constant_override("outline_size", 3)
	add_child(_label)


func _unhandled_input(event: InputEvent) -> void:
	if _label == null:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		_label.visible = not _label.visible
		set_process(_label.visible)
		_accum = 0.25
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.25:
		return
	_accum = 0.0
	var fps := Performance.get_monitor(Performance.TIME_FPS)
	var frame_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var objs := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var mem_mb := Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0
	var vram_mb := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	_label.text = "FPS: %d  (%.2f ms) | Draws: %d | Objs: %d | RAM: %.1f MB | VRAM: %.1f MB" % [
		int(fps), frame_ms, draw_calls, objs, mem_mb, vram_mb
	]
