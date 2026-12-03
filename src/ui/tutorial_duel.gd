extends Node
## Autoload "Tutorial": tutorial singkat yang muncul SEKALI di duel pertama.
## Mendeteksi scene duel lewat node_added, menjeda game (timer ronde ikut berhenti),
## lalu menyorot bagian layar satu per satu.
## Status disimpan di user://pengaturan.cfg [umum] tutorial_duel.

const SCENE_DUEL: String = "res://src/combat/fighting.tscn"
const FILE_PENGATURAN: String = "user://pengaturan.cfg"
const PIXEL_FONT: FontFile = preload("res://assets/ui/main_menu/pixel_font_x3.fnt")

const COL_GELAP := Color(0.03, 0.025, 0.03, 0.78)
const COL_SOROT := Color(0.86, 0.60, 0.16, 1.0)
const COL_PANEL := Color(0.095, 0.082, 0.105, 0.97)
const COL_TEPI := Color(0.38, 0.25, 0.21, 1.0)
const COL_TEKS := Color(0.91, 0.85, 0.71, 1.0)
const COL_REDUP := Color(0.55, 0.50, 0.46, 1.0)
const COL_DARAH := Color(0.92, 0.22, 0.22, 1.0)

## [path node yang disorot, judul, isi]. Teks = key terjemahan (localization/teks.csv).
const LANGKAH: Array = [
	["MainLayout/BottomDock/DockMargin/DockHBox/MovesSection", "CHOOSE YOUR HAND",
		"Press 1 for ROCK, 2 for PAPER, 3 for SCISSORS.\nRock crushes scissors, scissors cut paper, paper wraps rock."],
	["MainLayout/TopBar", "BEAT THE CLOCK",
		"Pick before the timer runs out, or you lose 1 HP.\nEmpty the enemy's HP bar to win the duel."],
	["MainLayout/BottomDock/DockMargin/DockHBox/InventorySection", "SCAVENGED GEAR",
		"Click an item to use it. Each item works once per duel,\nso save it for the right moment."],
]

var sudah_dilihat: bool = false
var _lapisan: CanvasLayer
var _sorot: Control
var _panel: PanelContainer
var _judul: Label
var _isi: Label
var _nomor: Label
var _petunjuk: Label
var _duel: Node
var _langkah: int = 0
var _rect := Rect2()
var _waktu: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	var cfg := ConfigFile.new()
	if cfg.load(FILE_PENGATURAN) == OK:
		sudah_dilihat = bool(cfg.get_value("umum", "tutorial_duel", false))
	if not sudah_dilihat:
		get_tree().node_added.connect(_saat_node_masuk)


func _saat_node_masuk(node: Node) -> void:
	if sudah_dilihat or _lapisan != null or node.scene_file_path != SCENE_DUEL:
		return
	_duel = node
	_mulai.call_deferred()


func _mulai() -> void:
	if not is_instance_valid(_duel):
		return
	get_tree().paused = true  # timer ronde berhenti selama tutorial
	while Transisi.sedang_transisi:  # tunggu layar transisi selesai terbuka
		await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(_duel):
		get_tree().paused = false
		_duel = null
		return
	_buat_overlay()
	_tampilkan(0)


func _buat_overlay() -> void:
	_lapisan = CanvasLayer.new()
	_lapisan.layer = 95  # di atas pause menu (90), di bawah Transisi (100)
	_lapisan.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child(_lapisan)

	_sorot = Control.new()
	_sorot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sorot.mouse_filter = Control.MOUSE_FILTER_STOP
	_sorot.draw.connect(_gambar_sorot)
	_sorot.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_lanjut())
	_lapisan.add_child(_sorot)
	set_process(true)

	_panel = PanelContainer.new()
	var gaya := StyleBoxFlat.new()
	gaya.bg_color = COL_PANEL
	gaya.border_color = COL_TEPI
	gaya.set_border_width_all(4)
	gaya.border_width_top = 8
	gaya.set_content_margin_all(22)
	gaya.shadow_color = Color(0, 0, 0, 0.5)
	gaya.shadow_offset = Vector2(6, 6)
	_panel.add_theme_stylebox_override("panel", gaya)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lapisan.add_child(_panel)

	var kotak := VBoxContainer.new()
	kotak.add_theme_constant_override("separation", 12)
	kotak.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(kotak)

	var atas := HBoxContainer.new()
	atas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kotak.add_child(atas)
	_judul = _label(PIXEL_FONT, 42, COL_SOROT)
	_judul.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atas.add_child(_judul)
	_nomor = _label(PIXEL_FONT, 21, COL_REDUP)
	_nomor.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	atas.add_child(_nomor)

	_isi = _label(PIXEL_FONT, 21, COL_TEKS)
	_isi.add_theme_constant_override("line_spacing", 6)
	_isi.custom_minimum_size.x = 640
	_isi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kotak.add_child(_isi)

	_petunjuk = _label(PIXEL_FONT, 21, COL_REDUP)
	_petunjuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	kotak.add_child(_petunjuk)


func _label(font: Font, ukuran: int, warna: Color) -> Label:
	var l := Label.new()
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", ukuran)
	l.add_theme_color_override("font_color", warna)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _tampilkan(i: int) -> void:
	_langkah = i
	var data: Array = LANGKAH[i]
	var target := _duel.get_node_or_null(data[0]) as Control
	_rect = target.get_global_rect().grow(10) if target else Rect2()
	_rect = _rect.intersection(_sorot.get_viewport_rect().grow(-6.0))
	_judul.text = data[1]
	_isi.text = data[2]
	_nomor.text = "%d/%d" % [i + 1, LANGKAH.size()]
	var akhir := i == LANGKAH.size() - 1
	_petunjuk.text = "SPACE / CLICK  FIGHT!" if akhir else "SPACE / CLICK  NEXT      ESC  SKIP"
	_atur_posisi_panel.call_deferred()
	_sorot.queue_redraw()
	_panel.modulate.a = 0.0
	var t := _panel.create_tween()
	t.tween_property(_panel, "modulate:a", 1.0, 0.15)


## Panel diletakkan di sisi layar yang tidak tertutup sorotan.
func _atur_posisi_panel() -> void:
	if not is_instance_valid(_panel) or not is_instance_valid(_sorot):
		return
	_panel.reset_size()
	var layar := _sorot.get_viewport_rect().size
	var ukuran := _panel.get_combined_minimum_size()
	var x := clampf(_rect.get_center().x - ukuran.x / 2.0, 24.0, layar.x - ukuran.x - 24.0)
	var y: float
	if _rect.get_center().y > layar.y / 2.0:
		y = _rect.position.y - ukuran.y - 28.0
	else:
		y = _rect.end.y + 28.0
	_panel.position = Vector2(x, clampf(y, 24.0, layar.y - ukuran.y - 24.0))


func _gambar_sorot() -> void:
	var layar := _sorot.get_viewport_rect().size
	var r := _rect
	_sorot.draw_rect(Rect2(0, 0, layar.x, r.position.y), COL_GELAP)
	_sorot.draw_rect(Rect2(0, r.end.y, layar.x, layar.y - r.end.y), COL_GELAP)
	_sorot.draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), COL_GELAP)
	_sorot.draw_rect(Rect2(r.end.x, r.position.y, layar.x - r.end.x, r.size.y), COL_GELAP)
	var a := 0.6 + 0.4 * sin(_waktu * 5.0)
	var c := Color(COL_SOROT, a)
	_sorot.draw_rect(r, c, false, 4.0)
	for sudut in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
		var kiri: bool = sudut.x == r.position.x
		var atas: bool = sudut.y == r.position.y
		var x0: float = sudut.x - 3.0 if kiri else sudut.x - 19.0
		var y0: float = sudut.y - 3.0 if atas else sudut.y - 19.0
		_sorot.draw_rect(Rect2(x0, sudut.y - 3.0, 22, 6), COL_DARAH)
		_sorot.draw_rect(Rect2(sudut.x - 3.0, y0, 6, 22), COL_DARAH)


func _process(delta: float) -> void:
	if _sorot:
		_waktu += delta
		_sorot.queue_redraw()
	else:
		set_process(false)


func _input(event: InputEvent) -> void:
	if _lapisan == null or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]:
			_lanjut()
		elif event.keycode == KEY_ESCAPE:
			_selesai()
		get_viewport().set_input_as_handled()


func _lanjut() -> void:
	if _langkah + 1 < LANGKAH.size():
		_tampilkan(_langkah + 1)
	else:
		_selesai()


func _selesai() -> void:
	sudah_dilihat = true
	if get_tree().node_added.is_connected(_saat_node_masuk):
		get_tree().node_added.disconnect(_saat_node_masuk)
	var cfg := ConfigFile.new()
	cfg.load(FILE_PENGATURAN)
	cfg.set_value("umum", "tutorial_duel", true)
	cfg.save(FILE_PENGATURAN)
	if _lapisan != null:
		_lapisan.queue_free()
	_lapisan = null
	_sorot = null
	_duel = null
	set_process(false)
	get_tree().paused = false
